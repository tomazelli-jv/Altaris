// Extract one official Godot template from the remote TPZ using HTTP ranges.
// Downloads only the selected entry and validates its ZIP CRC-32.
const https = require('https');
const zlib = require('zlib');
const fs = require('fs');
const path = require('path');
const url = 'https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz';
const output = path.resolve(__dirname, '..', 'builds', 'web_nothreads_release.zip');
function request(link, method, range, redirects = 0) {
  return new Promise((resolve, reject) => {
    const headers = {'User-Agent': 'Altaris-Web-Export'};
    if (range) headers.Range = range;
    https.get(link, {method, headers}, res => {
      if (res.statusCode >= 300 && res.statusCode < 400 && res.headers.location && redirects < 8) {
        res.resume(); resolve(request(new URL(res.headers.location, link).href, method, range, redirects + 1)); return;
      }
      const chunks = [];
      res.on('data', x => chunks.push(x));
      res.on('end', () => resolve({status:res.statusCode, headers:res.headers, body:Buffer.concat(chunks)}));
    }).on('error', reject);
  });
}
function crc32(buf) {
  let crc = 0xffffffff;
  for (const byte of buf) {
    crc ^= byte;
    for (let i=0; i<8; i++) crc = (crc >>> 1) ^ ((crc & 1) ? 0xedb88320 : 0);
  }
  return (crc ^ 0xffffffff) >>> 0;
}
(async () => {
  const head = await request(url, 'HEAD');
  if (head.status !== 200) throw Error('HTTP ' + head.status);
  const size = Number(head.headers['content-length']);
  if (!Number.isSafeInteger(size) || size < 65536) throw Error('Tamanho inválido');
  const tail = await request(url, 'GET', `bytes=${size-65536}-${size-1}`);
  if (tail.status !== 206) throw Error('Servidor não aceitou leitura parcial');
  const end = tail.body.lastIndexOf(Buffer.from([0x50,0x4b,0x05,0x06]));
  if (end < 0) throw Error('Diretório ZIP ausente');
  const cdSize = tail.body.readUInt32LE(end+12), cdOffset = tail.body.readUInt32LE(end+16);
  const directory = await request(url, 'GET', `bytes=${cdOffset}-${cdOffset+cdSize-1}`);
  if (directory.status !== 206) throw Error('Diretório não disponível');
  let pos = 0, entry = null;
  while (pos+46 <= directory.body.length && directory.body.readUInt32LE(pos) === 0x02014b50) {
    const nameLen = directory.body.readUInt16LE(pos+28), extra = directory.body.readUInt16LE(pos+30), comment = directory.body.readUInt16LE(pos+32);
    const name = directory.body.subarray(pos+46,pos+46+nameLen).toString('utf8');
    if (name === 'templates/web_nothreads_release.zip') {
      entry = {method:directory.body.readUInt16LE(pos+10), crc:directory.body.readUInt32LE(pos+16), compressed:directory.body.readUInt32LE(pos+20), size:directory.body.readUInt32LE(pos+24), offset:directory.body.readUInt32LE(pos+42)};
      break;
    }
    pos += 46+nameLen+extra+comment;
  }
  if (!entry) throw Error('Template não encontrado');
  const header = await request(url, 'GET', `bytes=${entry.offset}-${entry.offset+29}`);
  if (header.status !== 206 || header.body.readUInt32LE(0) !== 0x04034b50) throw Error('Cabeçalho ZIP inválido');
  const start = entry.offset + 30 + header.body.readUInt16LE(26) + header.body.readUInt16LE(28);
  const data = await request(url, 'GET', `bytes=${start}-${start+entry.compressed-1}`);
  if (data.status !== 206 || data.body.length !== entry.compressed) throw Error('Download incompleto');
  const decoded = entry.method === 0 ? data.body : entry.method === 8 ? zlib.inflateRawSync(data.body) : null;
  if (!decoded || decoded.length !== entry.size || crc32(decoded) !== entry.crc) throw Error('Verificação CRC do template falhou');
  fs.mkdirSync(path.dirname(output), {recursive:true});
  fs.writeFileSync(output, decoded, {flag:'wx'});
  console.log(`Template verificado: ${output} (${decoded.length} bytes)`);
})().catch(err => { console.error(err.message); process.exit(1); });
