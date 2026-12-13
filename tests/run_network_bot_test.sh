#!/bin/sh
set -u

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
	echo "Usage: sh tests/run_network_bot_test.sh /path/to/godot [/path/to/dedicated-server]" >&2
	exit 2
fi

godot=$1
dedicated_server=${2:-}
logs=$(mktemp -d "${TMPDIR:-/tmp}/deadzone-bots.XXXXXX") || exit 1
server_pid=
cleanup() {
	if [ -n "$server_pid" ]; then
		kill "$server_pid" 2>/dev/null || true
		wait "$server_pid" 2>/dev/null || true
	fi
	rm -f "$logs/server.log" "$logs/client.log" "$logs/restart.log" "$logs/restart-client.log" \
		"$logs/profiles.sqlite3" "$logs/profiles.sqlite3.bak" "$logs/profiles.sqlite3.backup-tmp" \
		"$logs/profiles.sqlite3-wal" "$logs/profiles.sqlite3-shm"
	rmdir "$logs"
}
trap cleanup EXIT HUP INT TERM


run_server() {
	log=$1
	if [ -n "$dedicated_server" ]; then
		exec "$dedicated_server" --headless -- "--profile-db=$logs/profiles.sqlite3" >"$log" 2>&1
	fi
	exec "$godot" --headless --path . res://scenes/network_game.tscn -- --server "--profile-db=$logs/profiles.sqlite3" >"$log" 2>&1
}


await_server() {
	log=$1
	attempt=0
	while [ "$attempt" -lt 30 ]; do
		kill -0 "$server_pid" 2>/dev/null || return 1
		if grep -q 'Servidor experimental escuchando' "$log"; then
			return 0
		fi
		attempt=$((attempt + 1))
		sleep 0.5
	done
	return 1
}

run_server "$logs/server.log" &
server_pid=$!
if ! await_server "$logs/server.log"; then
	echo "Server failed to start" >&2
	cat "$logs/server.log"
	exit 1
fi
profile_scope="bot-$server_pid"
status=0
"$godot" --headless --path . --script res://tests/network_bot_peer_test.gd -- \
	"--connect=127.0.0.1" "--profile-scope=$profile_scope" >"$logs/client.log" 2>&1 || status=$?
cat "$logs/server.log" "$logs/client.log"
if [ "$status" -ne 0 ] \
	|| ! grep -q 'PASS: pending transport cannot host or enter the match' "$logs/client.log" \
	|| ! grep -q 'PASS: one client, seven server bots, complete round and rematch' "$logs/client.log" \
	|| ! grep -q '^BOT_UNJUSTIFIED_GROUND_JUMPS: 0$' "$logs/server.log" \
	|| grep -q 'ERROR:' "$logs/server.log" "$logs/client.log"; then
	exit 1
fi
kill "$server_pid" 2>/dev/null || true
wait "$server_pid" 2>/dev/null || true
server_pid=
run_server "$logs/restart.log" &
server_pid=$!
if ! await_server "$logs/restart.log"; then
	echo "Server failed to restart against the same profile database" >&2
	cat "$logs/restart.log"
	exit 1
fi
"$godot" --headless --path . --script res://tests/network_profile_persistence_test.gd -- \
	"--profile-scope=$profile_scope" >"$logs/restart-client.log" 2>&1 || status=$?
cat "$logs/restart.log" "$logs/restart-client.log"
if [ "$status" -ne 0 ] || ! grep -q 'PASS: profile, rewards and history persisted' "$logs/restart-client.log" || grep -qE 'SCRIPT ERROR|ERROR:' "$logs/restart.log" "$logs/restart-client.log"; then
	exit 1
fi
