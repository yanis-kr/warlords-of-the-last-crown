const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve('build/web');
let legacy = true;
http.createServer((req, res) => {
  const url = new URL(req.url, 'http://localhost');
  if (url.pathname === '/deploy') { legacy = false; res.end('ok'); return; }
  if (url.pathname === '/reset') { legacy = true; res.end('ok'); return; }
  if (legacy && url.pathname === '/game/index.service.worker.js') {
    res.setHeader('Content-Type', 'text/javascript');
    res.end(`self.addEventListener('install', e => e.waitUntil(caches.open('Turn-Based Strat-sw-cache-old').then(c => c.put('/game/', new Response('<html>old game</html>', {headers:{'Content-Type':'text/html'}}))))); self.addEventListener('fetch', e => {if(e.request.mode === 'navigate') e.respondWith(caches.match('/game/').then(r => r || fetch(e.request)));});`);
    return;
  }
  if (legacy && url.pathname === '/game/') { res.setHeader('Content-Type', 'text/html'); res.end('<html>old game</html>'); return; }
  let name = decodeURIComponent(url.pathname.replace(/^\/game\/?/, '')) || 'index.html';
  const file = path.resolve(root, name);
  if (!file.startsWith(root + path.sep)) { res.writeHead(404).end(); return; }
  const types = {'.html':'text/html','.js':'text/javascript','.json':'application/json','.wasm':'application/wasm','.pck':'application/octet-stream'};
  fs.readFile(file, (error, data) => {
    if (error) { res.writeHead(404).end(); return; }
    res.setHeader('Content-Type', types[path.extname(file)] || 'application/octet-stream');
    res.end(data);
  });
}).listen(Number(process.env.WARLORDS_TEST_PORT || 4179), '127.0.0.1');
