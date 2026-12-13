#!/bin/sh
set -u

if [ "$#" -ne 1 ]; then
	echo "Usage: sh tests/run_network_test.sh /path/to/godot" >&2
	exit 2
fi

godot=$1
client_port=${DEADZONE_TEST_CONNECT_PORT:-19090}
logs=$(mktemp -d "${TMPDIR:-/tmp}/deadzone-network.XXXXXX") || exit 1
server_pid=
cleanup() {
	if [ -n "$server_pid" ]; then
		kill "$server_pid" 2>/dev/null || true
		wait "$server_pid" 2>/dev/null || true
	fi
	rm -f "$logs/server.log" "$logs/attacker.log" "$logs/target.log" \
		"$logs/restart.log" "$logs/restart-client.log" \
		"$logs/profiles.sqlite3" "$logs/profiles.sqlite3.bak" "$logs/profiles.sqlite3.backup-tmp" \
		"$logs/profiles.sqlite3-wal" "$logs/profiles.sqlite3-shm"
	rmdir "$logs"
}
trap cleanup EXIT HUP INT TERM

"$godot" --headless --path . res://scenes/network_game.tscn -- --server "--profile-db=$logs/profiles.sqlite3" >"$logs/server.log" 2>&1 &
server_pid=$!
sleep 1
if ! kill -0 "$server_pid" 2>/dev/null || ! grep -q 'Servidor experimental escuchando' "$logs/server.log"; then
	echo "Server failed to start" >&2
	cat "$logs/server.log"
	exit 1
fi
"$godot" --headless --path . --script res://tests/network_peer_test.gd -- "--connect-port=$client_port" --role=attacker "--profile-scope=netattacker-$server_pid" >"$logs/attacker.log" 2>&1 &
attacker_pid=$!
sleep 0.5
"$godot" --headless --path . --script res://tests/network_peer_test.gd -- "--connect-port=$client_port" --role=target "--profile-scope=nettarget-$server_pid" >"$logs/target.log" 2>&1 &
target_pid=$!
attacker_status=0
target_status=0
wait "$attacker_pid" || attacker_status=$?
wait "$target_pid" || target_status=$?
cat "$logs/server.log" "$logs/attacker.log" "$logs/target.log"
if [ "$attacker_status" -ne 0 ] || [ "$target_status" -ne 0 ] ||
	grep -Eq 'SCRIPT ERROR|ERROR:' "$logs/server.log" "$logs/attacker.log" "$logs/target.log"; then
	exit 1
fi
if ! grep -q 'PASS: network attacker' "$logs/attacker.log" || ! grep -q 'PASS: network target' "$logs/target.log"; then
	echo "Network test did not report success" >&2
	exit 1
fi
target_scope="nettarget-$server_pid"
kill "$server_pid" 2>/dev/null || true
wait "$server_pid" 2>/dev/null || true
server_pid=
"$godot" --headless --path . res://scenes/network_game.tscn -- --server "--profile-db=$logs/profiles.sqlite3" >"$logs/restart.log" 2>&1 &
server_pid=$!
sleep 1
if ! kill -0 "$server_pid" 2>/dev/null || ! grep -q 'Servidor experimental escuchando' "$logs/restart.log"; then
	echo "Server failed to restart against the same profile database" >&2
	cat "$logs/restart.log"
	exit 1
fi
"$godot" --headless --path . --script res://tests/network_profile_persistence_test.gd -- \
	"--connect-port=$client_port" "--profile-scope=$target_scope" --minimum-matches=2 >"$logs/restart-client.log" 2>&1
cat "$logs/restart.log" "$logs/restart-client.log"
if ! grep -q 'PASS: profile, rewards and history persisted' "$logs/restart-client.log" \
		|| grep -qE 'SCRIPT ERROR|ERROR:' "$logs/restart.log" "$logs/restart-client.log"; then
	exit 1
fi
