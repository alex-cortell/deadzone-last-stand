#!/bin/sh
set -eu

: "${DEADZONE_WEB_INVITE:?Configure a stable random invitation in the hosting service}"
# Render generates standard base64; the room path uses base64url.
DEADZONE_WEB_INVITE=$(printf '%s' "$DEADZONE_WEB_INVITE" | tr '+/' '\-_' | sed 's/=*$//')
export DEADZONE_WEB_INVITE
state_dir=${DEADZONE_STATE_DIR:-/tmp/deadzone-state}
mkdir -p "$state_dir/pending"
set --
if [ "$state_dir" = /tmp/deadzone-state ]; then
  set -- --ephemeral-profiles
fi
export DEADZONE_GATEWAY_PORT="${PORT:-10000}"
ready_dir=$(mktemp -d)
export DEADZONE_READY_FILE="$ready_dir/ready"

godot --headless --path /app res://scenes/network_game.tscn -- --server --web-server \
  "--profile-db=$state_dir/profiles.sqlite3" "--pending-rewards-dir=$state_dir/pending" "$@" &
game_pid=$!
gateway_pid=
cleanup() {
  kill "$game_pid" 2>/dev/null || true
  if [ -n "$gateway_pid" ]; then kill "$gateway_pid" 2>/dev/null || true; fi
  wait 2>/dev/null || true
  rm -f "$DEADZONE_READY_FILE"
  rmdir "$ready_dir"
}
trap cleanup EXIT
trap 'exit 0' INT TERM
node /app/scripts/web_room_gateway.cjs /web &
gateway_pid=$!

# If either half exits, let the hosting service restart the container.
while kill -0 "$game_pid" 2>/dev/null && kill -0 "$gateway_pid" 2>/dev/null; do
  sleep 1
done
exit 1
