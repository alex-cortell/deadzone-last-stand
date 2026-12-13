const crypto = require('node:crypto');
const fs = require('node:fs');
const http = require('node:http');
const path = require('node:path');
const { pipeline } = require('node:stream');

const root = path.resolve(process.argv[2] || 'build/web-client');
const invite = process.env.DEADZONE_WEB_INVITE || crypto.randomBytes(24).toString('base64url');
if (!/^[\w-]{32,64}$/.test(invite)) throw new Error('Invalid invite format');
const prefix = '/' + invite + '/';
const assets = new Map([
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
const sockets = new Set();

const server = http.createServer((request, response) => {
  const target = request.url.split('?')[0];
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
  if (request.url !== prefix + 'socket' || !sameOrigin || !validUpgrade || sockets.size >= 16) {
    browser.end('HTTP/1.1 403 Forbidden\r\nConnection: close\r\n\r\n');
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
  upstream.on('error', () => browser.destroy());
  upstream.on('response', () => browser.destroy());
  upstream.setTimeout(5000, () => upstream.destroy());
  browser.on('error', () => upstream.destroy());
  browser.on('close', () => {
    sockets.delete(browser);
    upstream.destroy();
  });
  upstream.end();
});

server.listen(19093, '127.0.0.1', () => console.log('WEB_ROOM_PATH=' + prefix));
