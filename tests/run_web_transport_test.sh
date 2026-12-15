#!/bin/sh
set -eu
if [ "$#" -ne 1 ]; then
  echo "Usage: sh tests/run_web_transport_test.sh /absolute/path/to/godot" >&2
  exit 2
fi
engine=$1
box=$(mktemp -d "${TMPDIR:-/tmp}/dz-test-wss.XXXXXX")
echo "Web transport logs: $box"
cleanup() {
  for pid in ${server:-} ${gateway:-} ${proxy:-} ${alpha:-} ${bravo:-}; do
    kill "$pid" 2>/dev/null || true
  done
  wait 2>/dev/null || true
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
room=localintegrationtestinvite0123456789
mkdir "$box/project"
for entry in project.godot scripts tests scenes assets addons .godot; do
  ln -s "$PWD/$entry" "$box/project/$entry"
done
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj '/CN=localhost' -addext 'subjectAltName=DNS:localhost,IP:127.0.0.1' -keyout "$box/key.pem" -out "$box/cert.pem" >"$box/cert.log" 2>&1
printf '[network]\ntls/certificate_bundle_override="%s/cert.pem"\n' "$box" >"$box/project/override.cfg"
start_server() {
  "$engine" --headless --path . res://scenes/network_game.tscn -- --server --web-server "--profile-db=$box/profiles.sqlite3" "--pending-rewards-dir=$box/pending" >>"$box/server.log" 2>&1 &
  server=$!
}
start_server
DEADZONE_WEB_INVITE=$room DEADZONE_GATEWAY_PORT=19193 node scripts/web_room_gateway.cjs >"$box/gateway.log" 2>&1 &
gateway=$!
node - "$box" <<'JS' >"$box/tls.log" 2>&1 &
const d = process.argv[2];
const tls = require('node:tls');
const net = require('node:net');
const fs = require('node:fs');
tls.createServer({key: fs.readFileSync(d + '/key.pem'), cert: fs.readFileSync(d + '/cert.pem')}, client => {
  const local = net.connect(19193, '127.0.0.1');
  for (const [source, target] of [[client, local], [local, client]]) {
    source.on('data', data => setTimeout(() => { if (!target.destroyed) target.write(data); }, 100));
    source.on('error', () => target.destroy());
    source.on('close', () => target.destroy());
  }
}).listen(19443, '127.0.0.1');
require('node:dgram').createSocket('udp4').on('message', () => {}).bind(19190, '127.0.0.1');
JS
proxy=$!
sleep 1
for pid in "$server" "$gateway" "$proxy"; do kill -0 "$pid"; done
curl --max-time 5 -fsS --cacert "$box/cert.pem" "https://127.0.0.1:19443/$room/health"
printf '\n'
run_client() {
  "$engine" --headless --path "$box/project" --script res://tests/web_transport_peer_test.gd -- --connect-port=19190 "--secure-room=wss://127.0.0.1:19443/$room/socket" "--profile-scope=wss-$1-$$" >"$box/$1.log" 2>&1 &
}
run_client alpha
alpha=$!
run_client bravo
bravo=$!
for i in $(seq 1 25); do
  if grep -q 'PASS: WSS fallback' "$box/alpha.log" && grep -q 'PASS: WSS fallback' "$box/bravo.log"; then break; fi
  sleep 1
done
kill "$server"
wait "$server" || true
test "$(curl --max-time 5 -sS --cacert "$box/cert.pem" "https://127.0.0.1:19443/$room/health")" = DEADZONE_UNAVAILABLE
start_server
alpha_status=0
bravo_status=0
wait "$alpha" || alpha_status=$?
wait "$bravo" || bravo_status=$?
cat "$box/alpha.log" "$box/bravo.log" "$box/server.log"
test "$alpha_status" -eq 0
test "$bravo_status" -eq 0
! grep -Eq 'SCRIPT ERROR|ERROR:' "$box/alpha.log" "$box/bravo.log" "$box/server.log"
