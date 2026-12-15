const crypto = require('node:crypto');
const fs = require('node:fs');
const http = require('node:http');
const net = require('node:net');
const path = require('node:path');
const { pipeline } = require('node:stream');

const root = path.resolve(process.argv[2] || 'build/web-client');
function isPrivateIPv4(address) {
  if (net.isIP(address) !== 4) return false;
  const [first, second] = address.split('.').map(Number);
  return first === 10 || (first === 172 && second >= 16 && second <= 31)
    || (first === 192 && second === 168);
}

const gatewayHost = process.env.DEADZONE_GATEWAY_HOST || '127.0.0.1';
const lanMode = process.env.DEADZONE_BROWSER_LAN === '1';
const invite = process.env.DEADZONE_WEB_INVITE || crypto.randomBytes(24).toString('base64url');
if (!/^[\w-]{32,64}$/.test(invite)) throw new Error('Invalid invite format');
const prefix = lanMode ? '/' : '/' + invite + '/';
if (lanMode ? !isPrivateIPv4(gatewayHost) : !['127.0.0.1', '0.0.0.0'].includes(gatewayHost)) {
  throw new Error('Invalid gateway host');
}
if (gatewayHost === '0.0.0.0' && !process.env.DEADZONE_WEB_INVITE) {
  throw new Error('A stable invitation is required when the gateway is exposed');
}
const gatewayPort = Number(process.env.DEADZONE_GATEWAY_PORT || '19093');
if (!Number.isInteger(gatewayPort) || gatewayPort < 1 || gatewayPort > 65535) {
  throw new Error('Invalid gateway port');
}
const assets = new Map([
  ['LICENSES.md', 'text/plain; charset=utf-8'],
  ['Godot-LICENSE.txt', 'text/plain; charset=utf-8'],
  ['Godot-COPYRIGHT.txt', 'text/plain; charset=utf-8'],
  ['index.html', 'text/html; charset=utf-8'],
  ['index.js', 'text/javascript; charset=utf-8'],
  ['index.wasm', 'application/wasm'],
  ['index.pck', 'application/octet-stream'],
  ['index.png', 'image/png'],
  ['index.apple-touch-icon.png', 'image/png'],
  ['index.icon.png', 'image/png'],
  ['index.audio.worklet.js', 'text/javascript; charset=utf-8'],
  ['index.audio.position.worklet.js', 'text/javascript; charset=utf-8'],
]);
// The single-threaded LAN build runs without browser-only secure APIs.
const lanAdapter = Buffer.from(`
if (!window.isSecureContext) {
  window.AudioContext = undefined;
  window.webkitAudioContext = undefined;
  const missingFeatures = Engine.getMissingFeatures;
  Engine.getMissingFeatures = options => missingFeatures(options)
    .filter(feature => options.threads || !feature.startsWith('Secure Context'));
}
`);
const lanPage = lanMode ? Buffer.from(fs.readFileSync(path.join(root, 'index.html'), 'utf8')
  .replace('<script src="index.js"></script>', '<script src="index.js"></script><script src="lan-adapter.js"></script>')) : null;
if (lanMode && !lanPage.includes('lan-adapter.js')) throw new Error('Unsupported Godot web shell');

const sockets = new Set();

function acceptsLanRequest(request) {
  return request.headers.host === gatewayHost + ':' + gatewayPort
    && isPrivateIPv4(request.socket.remoteAddress);
}

function checkGameServer(response) {
  function finish(ready) {
    if (response.writableEnded || response.destroyed) return;
    response.writeHead(ready ? 200 : 503, {
      'Content-Type': 'text/plain; charset=utf-8',
      'Cache-Control': 'no-store',
      'X-Content-Type-Options': 'nosniff',
    }).end(ready ? 'DEADZONE_READY' : 'DEADZONE_UNAVAILABLE');
  }
  if (process.env.DEADZONE_READY_FILE) {
    fs.access(process.env.DEADZONE_READY_FILE, error => finish(!error));
    return;
  }
  const probe = net.connect(19092, '127.0.0.1');
  function finishProbe(ready) {
    probe.destroy();
    finish(ready);
  }
  response.on('close', () => probe.destroy());
  probe.setTimeout(1500, () => finishProbe(false));
  probe.once('error', () => finishProbe(false));
  probe.once('connect', () => finishProbe(true));
}

const server = http.createServer((request, response) => {
  if (lanMode && !acceptsLanRequest(request)) {
    response.writeHead(403).end();
    return;
  }
  const target = request.url.split('?')[0];
  if (request.method === 'GET' && (target === prefix + 'health' || (gatewayHost === '0.0.0.0' && target === '/healthz'))) {
    checkGameServer(response);
    return;
  }
  if (lanMode && ['GET', 'HEAD'].includes(request.method)
    && ['/', '/index.html', '/lan-adapter.js'].includes(target)) {
    const script = target === '/lan-adapter.js';
    const body = script ? lanAdapter : lanPage;
    response.writeHead(200, {
      'Content-Type': script ? 'text/javascript; charset=utf-8' : 'text/html; charset=utf-8',
      'Content-Length': body.length,
      'Cache-Control': 'no-store',
      'X-Content-Type-Options': 'nosniff',
    }).end(request.method === 'HEAD' ? undefined : body);
    return;
  }
  const file = target.startsWith(prefix) ? target.slice(prefix.length) || 'index.html' : null;
  if (!['GET', 'HEAD'].includes(request.method) || !assets.has(file)) {
    response.writeHead(404).end();
    return;
  }
  const filename = path.join(root, file);
  fs.stat(filename, (error, info) => {
    if (error || !info.isFile()) {
      response.writeHead(404).end();
      return;
    }
    response.writeHead(200, {
      'Content-Type': assets.get(file),
      'Content-Length': info.size,
      'Cache-Control': 'private, no-store',
      'Referrer-Policy': 'no-referrer',
      'X-Content-Type-Options': 'nosniff',
    });
    if (request.method === 'HEAD') response.end();
    else pipeline(fs.createReadStream(filename), response, () => {});
  });
});

server.on('upgrade', (request, browser, head) => {
  const origin = request.headers.origin;
  let sameOrigin = false;
  try {
    sameOrigin = new URL(origin).host === request.headers.host;
  } catch {
    // Reject clients with absent or malformed Origin.
  }
  const validUpgrade = request.headers.upgrade?.toLowerCase() === 'websocket'
    && request.headers['sec-websocket-version'] === '13'
    && /^[A-Za-z0-9+/]{22}==$/.test(request.headers['sec-websocket-key'] || '');
  if ((lanMode && !acceptsLanRequest(request))
    || request.url !== prefix + 'socket' || !sameOrigin || !validUpgrade) {
    browser.end('HTTP/1.1 403 Forbidden\r\nConnection: close\r\n\r\n');
    return;
  }
  if (sockets.size >= 16) {
    browser.end('HTTP/1.1 503 Service Unavailable\r\nConnection: close\r\n\r\n');
    return;
  }
  sockets.add(browser);
  const requestHeaders = {
    host: '127.0.0.1:19092',
    connection: 'Upgrade',
    upgrade: 'websocket',
    'sec-websocket-key': request.headers['sec-websocket-key'],
    'sec-websocket-version': request.headers['sec-websocket-version'],
  };
  if (request.headers['sec-websocket-protocol']) {
    requestHeaders['sec-websocket-protocol'] = request.headers['sec-websocket-protocol'];
  }
  const upstream = http.request({
    hostname: '127.0.0.1', port: 19092, path: '/', headers: requestHeaders,
  });
  upstream.on('upgrade', (response, game, pending) => {
    browser.setNoDelay(true);
    game.setNoDelay(true);
    browser.write('HTTP/1.1 101 Switching Protocols\r\n');
    for (let index = 0; index < response.rawHeaders.length; index += 2) {
      browser.write(response.rawHeaders[index] + ': ' + response.rawHeaders[index + 1] + '\r\n');
    }
    browser.write('\r\n');
    if (pending.length) browser.write(pending);
    if (head.length) game.write(head);
    browser.pipe(game).pipe(browser);
    game.on('error', () => browser.destroy());
    game.on('close', () => browser.destroy());
    browser.on('close', () => game.destroy());
  });
  const unavailable = () => {
    if (!browser.destroyed) {
      browser.end('HTTP/1.1 502 Bad Gateway\r\nConnection: close\r\n\r\n');
    }
  };
  upstream.on('error', unavailable);
  upstream.on('response', response => {
    response.resume();
    unavailable();
  });
  upstream.setTimeout(5000, () => upstream.destroy());
  browser.on('error', () => upstream.destroy());
  browser.on('close', () => {
    sockets.delete(browser);
    upstream.destroy();
  });
  upstream.end();
});

server.listen(gatewayPort, gatewayHost, () => {
  if (lanMode) console.log('LAN_URL=http://' + gatewayHost + ':' + gatewayPort + '/');
  else if (gatewayHost === '127.0.0.1') console.log('WEB_ROOM_PATH=' + prefix);
  else console.log('DEADZONE gateway listening');
});
