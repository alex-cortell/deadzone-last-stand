#!/bin/sh
set -u

if [ "$#" -ne 1 ]; then
	echo "Usage: sh tests/run_blackout_network_test.sh /path/to/godot" >&2
	exit 2
fi

godot=$1
logs=$(mktemp -d "${TMPDIR:-/tmp}/deadzone-blackout.XXXXXX") || exit 1
server_pid=
cleanup() {
	if [ -n "$server_pid" ]; then
		kill "$server_pid" 2>/dev/null || true
		wait "$server_pid" 2>/dev/null || true
	fi
	rm -f "$logs/server.log" "$logs/client.log" \
		"$logs/profiles.sqlite3" "$logs/profiles.sqlite3.bak" "$logs/profiles.sqlite3.backup-tmp" \
		"$logs/profiles.sqlite3-wal" "$logs/profiles.sqlite3-shm"
	rmdir "$logs"
}
trap cleanup EXIT HUP INT TERM

"$godot" --headless --path . --script res://tests/blackout_server_fixture.gd -- --server "--profile-db=$logs/profiles.sqlite3" >"$logs/server.log" 2>&1 &
server_pid=$!
sleep 1
if ! kill -0 "$server_pid" 2>/dev/null || ! grep -q 'Servidor experimental escuchando' "$logs/server.log"; then
	echo "Server failed to start" >&2
	cat "$logs/server.log"
	exit 1
fi
status=0
"$godot" --headless --path . --script res://tests/blackout_peer_test.gd -- "--profile-scope=blackout-$server_pid" >"$logs/client.log" 2>&1 || status=$?
cat "$logs/server.log" "$logs/client.log"
if [ "$status" -ne 0 ] || ! grep -q 'PASS: blackout state and generator interaction over ENet' "$logs/client.log" || grep -qE 'SCRIPT ERROR|ERROR:' "$logs/server.log" "$logs/client.log"; then
	exit 1
fi
