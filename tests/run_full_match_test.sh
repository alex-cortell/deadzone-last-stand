#!/bin/sh
set -u

if [ "$#" -ne 1 ]; then
	echo "Usage: sh tests/run_full_match_test.sh /path/to/godot" >&2
	exit 2
fi

godot=$1
counts=${DEADZONE_TEST_COUNTS:-"2 4 8 16"}
for count in $counts; do
	case "$count" in
		2|4|8|16) ;;
		*) echo "DEADZONE_TEST_COUNTS only accepts 2, 4, 8, and 16" >&2; exit 2 ;;
	esac
done
logs=$(mktemp -d "${TMPDIR:-/tmp}/deadzone-full-match.XXXXXX") || exit 1
server_pid=
relay_pid=
monitor_pid=
pids=
run_id="$(date +%s)-$$"
status=0

cleanup() {
	exit_code=$?
	for pid in $pids; do
		kill "$pid" 2>/dev/null || true
		wait "$pid" 2>/dev/null || true
	done
	if [ -n "$monitor_pid" ]; then
		kill "$monitor_pid" 2>/dev/null || true
		wait "$monitor_pid" 2>/dev/null || true
	fi
	if [ -n "$relay_pid" ]; then
		kill "$relay_pid" 2>/dev/null || true
		wait "$relay_pid" 2>/dev/null || true
	fi
	if [ -n "$server_pid" ]; then
		kill "$server_pid" 2>/dev/null || true
		wait "$server_pid" 2>/dev/null || true
	fi
	if [ "$exit_code" -ne 0 ]; then
		echo "Full-match logs preserved at $logs" >&2
		return
	fi
	for count in $counts; do
		i=1
		while [ "$i" -le "$count" ]; do
			rm -f "$logs/client-$count-$i.log" "$logs/persist-$i.log"
			i=$((i + 1))
		done
	done
	rm -f "$logs/server.log" "$logs/restart.log" "$logs/process.csv" \
		"$logs/profiles.sqlite3" "$logs/profiles.sqlite3.bak" \
		"$logs/profiles.sqlite3.backup-tmp" "$logs/profiles.sqlite3-wal" \
			"$logs/profiles.sqlite3-shm" "$logs/invalid-bind.log" \
			"$logs/invalid-bind.sqlite3" "$logs/relay.log"
	rmdir "$logs/pending-rewards" 2>/dev/null || true
	rmdir "$logs" 2>/dev/null || true
}
trap cleanup EXIT HUP INT TERM

start_server() {
	log=$1
	shift
	"$godot" --headless --path . res://scenes/network_game.tscn -- --server \
		"--profile-db=$logs/profiles.sqlite3" "--pending-rewards-dir=$logs/pending-rewards" \
		"$@" >"$log" 2>&1 &
	server_pid=$!
	attempt=0
	while [ "$attempt" -lt 50 ]; do
		if grep -q 'Servidor experimental escuchando en 127.0.0.1:19090 UDP' "$log"; then
			return 0
		fi
		if ! kill -0 "$server_pid" 2>/dev/null; then
			break
		fi
		sleep 0.2
		attempt=$((attempt + 1))
	done
	echo "Server failed to start on loopback UDP 19090" >&2
	cat "$log"
	return 1
}

start_server "$logs/server.log" --test-full-match --test-simulation-scale=4 || exit 1
for address in 0.0.0.0 8.8.8.8 192.168.1.40; do
	if "$godot" --headless --path . res://scenes/network_game.tscn -- --server \
		"--bind=$address" "--profile-db=$logs/invalid-bind.sqlite3" >"$logs/invalid-bind.log" 2>&1; then
		echo "Server accepted a prohibited bind address: $address" >&2
		exit 1
	fi
	if ! grep -q 'servidor experimental solo admite loopback' "$logs/invalid-bind.log"; then
		echo "Bind-address validation failed for the wrong reason: $address" >&2
		cat "$logs/invalid-bind.log"
		exit 1
	fi
done
(
	while kill -0 "$server_pid" 2>/dev/null; do
		ps -o rss= -o %cpu= -p "$server_pid" >>"$logs/process.csv" 2>/dev/null || true
		sleep 0.25
	done
) &
monitor_pid=$!

start_test_relay() {
	"$godot" --headless --path . --script res://tests/private_room_relay_fixture.gd >"$logs/relay.log" 2>&1 &
	relay_pid=$!
	attempt=0
	while ! grep -q 'Private room relay test listening' "$logs/relay.log"; do
		attempt=$((attempt + 1))
		if [ "$attempt" -ge 30 ] || ! kill -0 "$relay_pid" 2>/dev/null; then
			cat "$logs/relay.log"
			return 1
		fi
		sleep 0.1
	done
}

for count in $counts; do
	client_port=19090
	if [ "${DEADZONE_TEST_RELAY:-0}" = 1 ]; then
		start_test_relay || exit 1
		client_port=19091
	fi
	echo "Running two full matches with $count real ENet clients"
	i=1
	while [ "$i" -le "$count" ]; do
		scope="fm-$run_id-$count-$i"
		"$godot" --headless --path . --script res://tests/full_match_peer_test.gd -- \
			"--connect-port=$client_port" "--players=$count" "--client-index=$i" "--profile-scope=$scope" \
			>"$logs/client-$count-$i.log" 2>&1 &
		pids="$pids $!"
		sleep 0.1
		i=$((i + 1))
	done
	for pid in $pids; do
		wait "$pid" || status=1
	done
	pids=
	i=1
	while [ "$i" -le "$count" ]; do
		if ! grep -q "PASS: complete matches x2 for client $i/$count" "$logs/client-$count-$i.log" \
			|| grep -Eq 'ERROR:|FULL_MATCH_FAIL|above the MTU' "$logs/client-$count-$i.log"; then
			status=1
		fi
		i=$((i + 1))
		if [ "$status" -ne 0 ]; then
			cat "$logs/server.log"
			j=1
			while [ "$j" -le "$count" ]; do
				echo "--- Client $j/$count ---"
				cat "$logs/client-$count-$j.log"
				j=$((j + 1))
			done
			exit 1
		fi
	done
	observed_container=0
	collected_weapon=0
	zone_shrank=0
	shots_reported=0
	i=1
	while [ "$i" -le "$count" ]; do
		if grep -Eq '"opened_containers_observed":[1-9]' "$logs/client-$count-$i.log"; then
			observed_container=1
		fi
		if grep -Eq '"weapon_pickups":[1-9]' "$logs/client-$count-$i.log"; then
			collected_weapon=1
		fi
		if grep -Eq '"minimum_zone_radius":([0-9]{1,3}|1[0-4][0-9]{2})(\.[0-9]+)?' "$logs/client-$count-$i.log"; then
			zone_shrank=1
		fi
		if grep -Eq '"shots_reported":[1-9]' "$logs/client-$count-$i.log"; then
			shots_reported=1
		fi
		i=$((i + 1))
	done
	if [ "$observed_container" -ne 1 ] || [ "$collected_weapon" -ne 1 ] || [ "$zone_shrank" -ne 1 ] || [ "$shots_reported" -ne 1 ]; then
		echo "Full-match stage $count did not observe a chest, weapon pickup, shrinking zone, and server-reported shots" >&2
		for i in $(seq 1 "$count"); do
			grep 'FULL_MATCH_CLIENT_METRICS' "$logs/client-$count-$i.log" || true
		done
		exit 1
	fi
	sleep 1
	if [ -n "$relay_pid" ]; then
		if grep -q 'ERROR:' "$logs/relay.log"; then
			cat "$logs/relay.log"
			exit 1
		fi
		kill "$relay_pid" 2>/dev/null || true
		wait "$relay_pid" 2>/dev/null || true
		relay_pid=
	fi
done

if grep -Eq 'ERROR:|FULL_MATCH_FAIL|above the MTU' "$logs/server.log"; then
	echo "Godot reported a server error or packet-size warning" >&2
	cat "$logs/server.log"
	exit 1
fi
awk 'BEGIN { max_rss=0; max_cpu=0; samples=0 }
	{ if ($1 > max_rss) max_rss=$1; if ($2 > max_cpu) max_cpu=$2; samples++ }
	END { printf "PROCESS_METRICS: samples=%d peak_rss_kb=%d peak_cpu_percent=%.1f\n", samples, max_rss, max_cpu }' \
	"$logs/process.csv"

case " $counts " in
	*" 16 "*)
		kill "$monitor_pid" 2>/dev/null || true
		wait "$monitor_pid" 2>/dev/null || true
		monitor_pid=
		kill "$server_pid" 2>/dev/null || true
		wait "$server_pid" 2>/dev/null || true
		server_pid=
		if ! start_server "$logs/restart.log"; then
			exit 1
		fi

		for i in $(seq 1 16); do
			scope="fm-$run_id-16-$i"
			"$godot" --headless --path . --script res://tests/network_profile_persistence_test.gd -- \
				"--profile-scope=$scope" --minimum-matches=2 >"$logs/persist-$i.log" 2>&1 || status=1
			if ! grep -q 'PASS: profile, rewards and history persisted across client and server restart' "$logs/persist-$i.log" \
				|| grep -q 'ERROR:' "$logs/persist-$i.log"; then
				status=1
				echo "--- Persistence client $i/16 ---"
				cat "$logs/persist-$i.log"
				break
			fi
		done
		;;
	*)
		echo "NOTE: server/client restart persistence runs when the 16-client stage is included."
		;;
esac

if [ "$status" -ne 0 ]; then
	cat "$logs/server.log" "$logs/restart.log"
	exit 1
fi
if [ -f "$logs/restart.log" ] && grep -q 'ERROR:' "$logs/restart.log"; then
	cat "$logs/restart.log"
	exit 1
fi
echo "PASS: full matches at $counts clients, two unique rewarded matches each"
case " $counts " in
	*" 16 "*) echo "PASS: all 16 profiles retained match history after a server restart" ;;
esac
echo "SERVER_METRICS:"
grep 'FULL_MATCH_SERVER_METRICS:' "$logs/server.log" || true
echo "CLIENT_NETWORK_METRICS (representative client per capacity):"
for count in $counts; do
	grep 'FULL_MATCH_CLIENT_METRICS' "$logs/client-$count-1.log" || true
done
