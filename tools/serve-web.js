// Localhost-only static server for testing a generated build. No dependencies.
const http = require('http');
const fs = require('fs');
const path = require('path');
const root = path.resolve(__dirname, '..', 'builds', 'web');
const types = {'.html':'text/html; charset=utf-8', '.js':'application/javascript', '.wasm':'application/wasm', '.json':'application/json', '.pck':'application/octet-stream', '.png':'image/png', '.svg':'image/svg+xml'};
http.createServer((req, res) => {
  let pathname;
  try { pathname = decodeURIComponent(new URL(req.url, 'http://localhost').pathname); }
  catch { res.writeHead(400).end(); return; }
  const file = path.resolve(root, '.' + (pathname === '/' ? '/index.html' : pathname));
  if (file !== root && !file.startsWith(root + path.sep)) { res.writeHead(403).end(); return; }
  fs.readFile(file, (err, data) => {
    if (err) { res.writeHead(404).end('Não encontrado'); return; }
    res.writeHead(200, {'Content-Type': types[path.extname(file)] || 'application/octet-stream', 'Cache-Control':'no-store'});
    res.end(data);
  });
}).listen(8080, '127.0.0.1', () => console.log('http://127.0.0.1:8080/'));
