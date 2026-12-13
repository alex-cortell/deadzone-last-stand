#!/bin/sh
set -eu

if [ "$#" -lt 1 ]; then
	printf '%s\n' "Usage: sh tests/run_royale_visual_test.sh /path/to/godot [--complete]" >&2
	exit 2
fi
godot=$1
shift
logs=$(mktemp -d "${TMPDIR:-/tmp}/deadzone-royale-visual.XXXXXX")
"$godot" --headless --path . res://scenes/network_game.tscn -- --server \
	"--bot-fill=${DEADZONE_BOT_FILL:-8}" "--profile-db=$logs/profiles.sqlite3" "--pending-rewards-dir=$logs/pending" >"$logs/server.log" 2>&1 &
server_pid=$!
trap 'kill "$server_pid" 2>/dev/null || true; wait "$server_pid" 2>/dev/null || true' EXIT
attempt=0
while ! grep -q 'Servidor experimental escuchando en 127.0.0.1:19090' "$logs/server.log"; do
	attempt=$((attempt + 1))
	if [ "$attempt" -ge 60 ] || ! kill -0 "$server_pid" 2>/dev/null; then
		cat "$logs/server.log"
		exit 1
	fi
	sleep 0.2
done
status=0
complete_flag=${1:-}
if [ -n "${DEADZONE_ROYALE_MOVIE:-}" ]; then
	set -- --write-movie "$DEADZONE_ROYALE_MOVIE" --fixed-fps 30
else
	set --
fi
"$godot" --path . "$@" --script res://tests/royale_visual_peer_test.gd -- \
	"--profile-scope=visual-$$" "$complete_flag" >"$logs/client.log" 2>&1 || status=$?
cat "$logs/client.log"
printf 'Logs %s\n' "$logs"
test "$status" -eq 0 && grep -q 'PASS: live Battle Royale' "$logs/client.log" && ! grep -q 'ERROR:' "$logs/server.log" "$logs/client.log"
