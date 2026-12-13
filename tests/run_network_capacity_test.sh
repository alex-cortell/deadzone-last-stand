#!/bin/sh
set -u

if [ "$#" -ne 2 ] || [ "$2" -lt 2 ] || [ "$2" -gt 16 ]; then
	echo "Usage: sh tests/run_network_capacity_test.sh /path/to/godot player-count" >&2
	exit 2
fi

godot=$1
count=$2
logs=$(mktemp -d "${TMPDIR:-/tmp}/deadzone-capacity.XXXXXX") || exit 1
server_pid=
pids=
cleanup() {
	for pid in $pids; do
		kill "$pid" 2>/dev/null || true
		wait "$pid" 2>/dev/null || true
	done
	if [ -n "$server_pid" ]; then
		kill "$server_pid" 2>/dev/null || true
		wait "$server_pid" 2>/dev/null || true
	fi
	i=1
	while [ "$i" -le "$count" ]; do
		rm -f "$logs/client-$i.log"
		i=$((i + 1))
	done
	rm -f "$logs/server.log" \
		"$logs/profiles.sqlite3" "$logs/profiles.sqlite3.bak" "$logs/profiles.sqlite3.backup-tmp" \
		"$logs/profiles.sqlite3-wal" "$logs/profiles.sqlite3-shm"
	rmdir "$logs"
}
trap cleanup EXIT HUP INT TERM

"$godot" --headless --path . res://scenes/network_game.tscn -- --server "--profile-db=$logs/profiles.sqlite3" >"$logs/server.log" 2>&1 &
server_pid=$!
attempt=0
while [ "$attempt" -lt 40 ] && ! grep -q 'Servidor experimental escuchando' "$logs/server.log"; do
	if ! kill -0 "$server_pid" 2>/dev/null; then
		break
	fi
	sleep 0.25
	attempt=$((attempt + 1))
done
if ! kill -0 "$server_pid" 2>/dev/null || ! grep -q 'Servidor experimental escuchando' "$logs/server.log"; then
	echo "Server failed to start" >&2
	cat "$logs/server.log"
	exit 1
fi
i=1
while [ "$i" -le "$count" ]; do
	"$godot" --headless --path . --script res://tests/network_capacity_peer.gd -- \
		"--players=$count" "--profile-scope=cap-$server_pid-$i" >"$logs/client-$i.log" 2>&1 &
	pids="$pids $!"
	i=$((i + 1))
done
status=0
for pid in $pids; do
	wait "$pid" || status=1
done
pids=
i=1
while [ "$i" -le "$count" ]; do
	if ! grep -q "PASS: capacity client $count" "$logs/client-$i.log" || grep -qE 'SCRIPT ERROR|ERROR:' "$logs/client-$i.log"; then
		status=1
	fi
	i=$((i + 1))
done
if grep -qE 'SCRIPT ERROR|ERROR:|above the MTU' "$logs/server.log"; then
	status=1
fi
if [ "$status" -ne 0 ]; then
	cat "$logs/server.log"
	i=1
	while [ "$i" -le "$count" ]; do
		echo "--- Client $i ---"
		cat "$logs/client-$i.log"
		i=$((i + 1))
	done
	exit 1
fi
echo "PASS: $count automated local clients reached the match"
