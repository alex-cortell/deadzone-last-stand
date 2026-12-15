#!/bin/sh
set -eu

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
  echo "Uso: sh scripts/start_browser_lan.sh /ruta/a/godot IP_PRIVADA [PUERTO]" >&2
  exit 2
fi
project=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
state="$project/build/browser-lan"
mkdir -p "$state/web" "$state/pending"
export DEADZONE_GATEWAY_HOST="$2"
export DEADZONE_GATEWAY_PORT="${3:-19194}"
export DEADZONE_BROWSER_LAN=1
node -e 'const {networkInterfaces}=require("node:os"); const ip=process.env.DEADZONE_GATEWAY_HOST; if (!Object.values(networkInterfaces()).flat().some(x=>x.family==="IPv4" && !x.internal && x.address===ip)) process.exit(1);'

"$1" --headless --path "$project" --export-release "Web Local" "$state/web/index.html" >"$state/export.log" 2>&1 || {
  cat "$state/export.log" >&2
  exit 1
}
test -s "$state/web/index.pck"
test -s "$state/web/index.wasm"
vol=$(mktemp -d)
export DEADZONE_READY_FILE="$vol/ready"
server_pid=
gateway_pid=
cleanup() {
  for pid in ${gateway_pid:-} ${server_pid:-}; do
    kill "$pid" 2>/dev/null || true
  done
  wait 2>/dev/null || true
  rm -f "$DEADZONE_READY_FILE"
  rmdir "$vol"
}
trap cleanup EXIT
trap 'exit 0' INT TERM
"$1" --headless --path "$project" res://scenes/network_game.tscn -- --server --web-server \
  "--profile-db=$state/profiles.sqlite3" "--pending-rewards-dir=$state/pending" >"$state/server.log" 2>&1 &
server_pid=$!
while [ ! -f "$DEADZONE_READY_FILE" ]; do
  if ! kill -0 "$server_pid" 2>/dev/null; then
    cat "$state/server.log" >&2
    exit 1
  fi
  sleep 0.2
done
node "$project/scripts/web_room_gateway.cjs" "$state/web" &
gateway_pid=$!
while kill -0 "$server_pid" 2>/dev/null && kill -0 "$gateway_pid" 2>/dev/null; do sleep 1; done
exit 1
