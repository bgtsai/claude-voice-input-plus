// Release signing for Claude Voice Input Plus (CI version of build/Publisher.html).
// The output must stay byte-compatible with Publisher.html, because Update.ahk in every
// released version verifies exactly this layout:
//   1. Publisher.sha256 (SHA-256 of the RSA modulus) appended as a stored ZIP entry
//      to the unsigned Windows ZIP, re-using the original local data and central directory;
//   2. update.json = JSON.stringify({app,version,sha256,exe,key}) in this key order;
//   3. update.json.sig = RSASSA-PKCS1-v1_5 / SHA-256 over update.json (deterministic,
//      so re-signing the same manifest with the same key reproduces the same bytes).
// The private key comes only from the RELEASE_SIGNING_KEY environment variable
// (unencrypted PKCS#8 PEM, stored as a GitHub Actions secret). It is never written to disk.
//
// Usage:
//   node sign.mjs sign <unsigned Windows zip> <out dir>
//   node sign.mjs check-release <released zip> <update.json> <update.json.sig>
//     Re-signs a published release with the secret key and requires byte-identical results.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import zlib from 'node:zlib';
import {fileURLToPath} from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
// Fingerprint of the publishing key shipped since v5.4.0. A different key would make every
// installed copy reject the update, so signing stops instead of producing such a release.
const EXPECTED_PIN = fs.readFileSync(path.join(here, 'publisher.sha256'), 'utf8').trim();
const MODULUS_BYTES = 384; // RSA 3072, same check as Publisher.html

const sha = b => crypto.createHash('sha256').update(b).digest('hex');
const fail = msg => { console.error('ERROR: ' + msg); process.exit(1); };

function loadKey() {
  const pem = process.env.RELEASE_SIGNING_KEY;
  if (!pem || !pem.includes('-----BEGIN PRIVATE KEY-----')) fail('RELEASE_SIGNING_KEY is missing or not an unencrypted PKCS#8 PEM.');
  const key = crypto.createPrivateKey(pem.replace(/^\uFEFF/, ''));
  const jwk = key.export({format: 'jwk'});
  const modulus = Buffer.from(jwk.n, 'base64url');
  if (modulus.length !== MODULUS_BYTES || jwk.e !== 'AQAB') fail('Key is not the project RSA 3072 key.');
  const pin = sha(modulus);
  if (pin !== EXPECTED_PIN) fail(`Key fingerprint ${pin} does not match build/publisher.sha256.`);
  return {key, pin, modulusHex: modulus.toString('hex')};
}

// --- minimal ZIP reading, mirroring Publisher.html ---
const u16 = (b, n) => b.readUInt16LE(n), u32 = (b, n) => b.readUInt32LE(n);
function eocd(b) {
  const e = b.length - 22; // Publisher.html also requires a ZIP without a comment
  if (u32(b, e) !== 0x06054b50) fail('ZIP is incomplete or has a comment.');
  return {e, count: u16(b, e + 10), cdSize: u32(b, e + 12), start: u32(b, e + 16)};
}
function entries(b) {
  const {e, count, start} = eocd(b);
  const list = [];
  let p = start;
  for (let i = 0; i < count; i++) {
    if (u32(b, p) !== 0x02014b50) fail('Bad central directory.');
    const len = u16(b, p + 28), name = b.subarray(p + 46, p + 46 + len).toString('utf8');
    list.push({name, p, method: u16(b, p + 10), csize: u32(b, p + 20), local: u32(b, p + 42)});
    p += 46 + len + u16(b, p + 30) + u16(b, p + 32);
  }
  if (p !== e) fail('Central directory size mismatch.');
  return list;
}
function readEntry(b, x) {
  const pos = x.local + 30 + u16(b, x.local + 26) + u16(b, x.local + 28);
  const data = b.subarray(pos, pos + x.csize);
  if (x.method === 0) return data;
  if (x.method === 8) return zlib.inflateRawSync(data);
  fail('Unsupported compression in ' + x.name);
}

// Same byte layout as append() in Publisher.html (stored entry, time/date 0, version 20).
function crc32(b) { return zlib.crc32 ? zlib.crc32(b) : crcFallback(b); }
function crcFallback(b) { let c = -1; for (const x of b) { c ^= x; for (let k = 0; k < 8; k++) c = (c >>> 1) ^ ((c & 1) ? 0xedb88320 : 0); } return (~c) >>> 0; }
function header(n, fields) { const b = Buffer.alloc(n); for (const [i, x, len] of fields) len === 2 ? b.writeUInt16LE(x, i) : b.writeUInt32LE(x, i); return b; }
function append(files, old = Buffer.alloc(0), cd = Buffer.alloc(0), count = 0) {
  const local = [old], central = [cd]; let off = old.length;
  for (const [name, data] of files) {
    const f = Buffer.from(name, 'utf8'), h = header(26, [[0, 20, 2], [8, 33, 2], [10, crc32(data)], [14, data.length], [18, data.length], [22, f.length, 2]]);
    local.push(header(4, [[0, 0x04034b50]]), h, f, data);
    central.push(header(6, [[0, 0x02014b50], [4, 20, 2]]), h, header(14, [[10, off]]), f);
    off += 30 + f.length + data.length; count++;
  }
  const dir = Buffer.concat(central);
  return Buffer.concat([...local, dir, header(22, [[0, 0x06054b50], [8, count, 2], [10, count, 2], [12, dir.length], [16, off]])]);
}

function checkUnsigned(b, version) {
  const names = new Set();
  let exe = '', sums = '';
  for (const x of entries(b)) {
    const lower = x.name.toLowerCase();
    if (names.has(lower) || x.name.includes('..') || /publisher\.sha256|\.private/i.test(x.name) ||
        !/^([a-zA-Z0-9_.\u4e00-\u9fff-]+\/)?[a-zA-Z0-9_.\u4e00-\u9fff-]+$/.test(x.name)) fail('Not an unsigned original ZIP: ' + x.name);
    names.add(lower);
    if (x.name === 'ClaudeVoiceInputPlus.exe') exe = sha(readEntry(b, x));
    if (x.name === 'SHA256SUMS.txt') sums = readEntry(b, x).toString('utf8').split(/\s+/)[0];
  }
  if (!exe || sums !== exe || !names.has(`claudevoiceinputplus-v${version}-readme.html`)) fail('EXE hash or README name mismatch.');
  return exe;
}

function signZip(unsigned, version, k) {
  const exe = checkUnsigned(unsigned, version);
  const {start, e} = eocd(unsigned);
  const count = entries(unsigned).length;
  const zip = append([['Publisher.sha256', Buffer.from(k.pin)]], unsigned.subarray(0, start), unsigned.subarray(start, e), count);
  const manifest = Buffer.from(JSON.stringify({app: 'ClaudeVoiceInputPlus', version, sha256: sha(zip), exe, key: k.modulusHex}));
  const sig = crypto.sign('sha256', manifest, {key: k.key, padding: crypto.constants.RSA_PKCS1_PADDING});
  const pub = crypto.createPublicKey({key: {kty: 'RSA', n: Buffer.from(k.modulusHex, 'hex').toString('base64url'), e: 'AQAB'}, format: 'jwk'});
  if (!crypto.verify('sha256', manifest, {key: pub, padding: crypto.constants.RSA_PKCS1_PADDING}, sig)) fail('Self-verification failed.');
  return {zip, manifest, sig};
}

// Undo Publisher.html's append(): drop the trailing Publisher.sha256 entry.
function unsign(signed) {
  const list = entries(signed);
  const last = list[list.length - 1];
  if (!last || last.name !== 'Publisher.sha256') fail('Released ZIP does not end with Publisher.sha256.');
  const {start: cdStart, e} = eocd(signed);
  const oldCd = signed.subarray(cdStart, last.p);
  return Buffer.concat([signed.subarray(0, last.local), oldCd,
    header(22, [[0, 0x06054b50], [8, list.length - 1, 2], [10, list.length - 1, 2], [12, oldCd.length], [16, last.local]])]);
}

const [cmd, ...args] = process.argv.slice(2);
if (cmd === 'sign') {
  const [zipPath, outDir] = args;
  const m = path.basename(zipPath || '').match(/^ClaudeVoiceInputPlus-v(\d+\.\d+\.\d+)-Windows-x64\.zip$/);
  if (!m || !outDir) fail('usage: sign <ClaudeVoiceInputPlus-vX.Y.Z-Windows-x64.zip> <out dir>');
  const r = signZip(fs.readFileSync(zipPath), m[1], loadKey());
  fs.mkdirSync(outDir, {recursive: true});
  fs.writeFileSync(path.join(outDir, path.basename(zipPath)), r.zip);
  fs.writeFileSync(path.join(outDir, 'update.json'), r.manifest);
  fs.writeFileSync(path.join(outDir, 'update.json.sig'), r.sig);
  console.log(`signed v${m[1]}  zip ${sha(r.zip)}  pin ${EXPECTED_PIN}`);
} else if (cmd === 'check-release') {
  const [zipPath, jsonPath, sigPath] = args;
  const released = fs.readFileSync(zipPath), json = fs.readFileSync(jsonPath), sig = fs.readFileSync(sigPath);
  const version = JSON.parse(json).version;
  const unsigned = unsign(released);
  const r = signZip(unsigned, version, loadKey());
  const same = (a, b) => Buffer.compare(a, b) === 0;
  const results = [['signed ZIP', same(r.zip, released)], ['update.json', same(r.manifest, json)], ['update.json.sig', same(r.sig, sig)]];
  for (const [n, ok] of results) console.log(`${ok ? 'MATCH' : 'DIFF '}  ${n}`);
  if (!results.every(x => x[1])) fail(`Re-signing v${version} did not reproduce the published files.`);
  console.log(`OK: secret key reproduces the published v${version} signature byte-for-byte.`);
} else {
  fail('usage: sign.mjs sign|check-release ...');
}
