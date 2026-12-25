// Owner-only admin server. No dependencies. Local prototype: put it behind HTTPS before exposing it.
//   node server/admin.mjs set-password     (asks for a password, stores only a scrypt hash)
//   node server/admin.mjs                  (http://127.0.0.1:8088)
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import crypto from 'node:crypto'; import readline from 'node:readline'; import { fileURLToPath } from 'node:url';
const HERE = path.dirname(fileURLToPath(import.meta.url)), BASE = path.join(HERE, '..', 'data');
const DATA = process.env.BB_DATA_DIR || path.join(HERE, '..', 'server_data'), PORT = +(process.env.BB_ADMIN_PORT || 8088), BIND = process.env.BB_ADMIN_BIND || '127.0.0.1', SECURE = process.env.BB_ADMIN_HTTPS === '1';
const F = n => path.join(DATA, n), LOCAL = ['127.0.0.1', '::1', 'localhost'].includes(BIND);
const readJ = (p, d) => { try { return JSON.parse(fs.readFileSync(p, 'utf8')) } catch { return d } };
const writeJ = (p, o) => { const t = p + '.' + process.pid + '.tmp'; fs.writeFileSync(t, JSON.stringify(o, null, 1), { mode: 0o600 }); fs.renameSync(t, p) };
const scrypt = (pw, salt) => new Promise((ok, no) => crypto.scrypt(pw, salt, 64, { N: 65536, r: 8, p: 1, maxmem: 256 << 20 }, (e, k) => e ? no(e) : ok(k)));
fs.mkdirSync(DATA, { recursive: true, mode: 0o700 });

if (process.argv[2] === 'set-password') {
  const rl = readline.createInterface({ input: process.stdin }); process.stderr.write('New admin password (12 or more characters): ');
  const pw = await new Promise(r => rl.once('line', r)); rl.close();
  if (pw.length < 12) { console.error('Too short. Nothing was saved.'); process.exit(1) }
  const salt = crypto.randomBytes(16); writeJ(F('admin.json'), { salt: salt.toString('hex'), hash: (await scrypt(pw, salt)).toString('hex') }); console.error('Saved. Only the hash is stored.'); process.exit(0);
}
const cred = readJ(F('admin.json'), null);
if (!cred) { console.error('No admin password yet. Run: node server/admin.mjs set-password'); process.exit(1) }
if (!LOCAL && !SECURE) { console.error('Refusing to listen on a public address without HTTPS. Keep 127.0.0.1, or set BB_ADMIN_HTTPS=1 behind a TLS reverse proxy.'); process.exit(1) }

// ---- editable schema, derived from the shipped data: only existing fields, same type, sane range
const base = Object.fromEntries(['roster', 'powers', 'balance', 'dialogue'].map(n => [n, readJ(path.join(BASE, n + '.json'))]));
const LOCK = new Set(['id', 'type', 'anim', 'prop', 'fx', 'sfx', 'stance', '_doc', 'tick']);
const HARD = { max_team_size: [1, 2], max_rounds: [1, 9], rounds_to_win: [1, 4], round_seconds: [15, 180], health: [30, 500], max_combo: [2, 15], max_juggle: [1, 6] };
const tree = () => ({ roster: Object.fromEntries(base.roster.map(r => [r.id, r])), powers: Object.fromEntries(Object.entries(base.powers).filter(([k]) => k !== '_doc').map(([k, v]) => [k, Object.fromEntries(v.map(p => [p.id, p]))])), balance: base.balance, dialogue: base.dialogue });
function check(b, v, key, at) { // returns an error text or ''
  if (LOCK.has(key)) return at + ' cannot be changed';
  if (typeof b === 'number') {
    if (typeof v !== 'number' || !Number.isFinite(v)) return at + ' must be a number'; if (Number.isInteger(b) && Math.abs(b) >= 2 && !Number.isInteger(v)) return at + ' must be a whole number';
    const [lo, hi] = HARD[key] || (b >= 0 ? [0, Math.max(b * 3, 2)] : [b * 3, 0]); return v < lo || v > hi ? `${at} must be between ${lo} and ${hi}` : '';
  }
  if (typeof b === 'boolean') return typeof v === 'boolean' ? '' : at + ' must be true or false';
  if (typeof b === 'string') { if (typeof v !== 'string' || !v.trim() || v.length > 220 || /[\u0000-\u001f<>]/.test(v)) return at + ' must be 1 to 220 characters without < or >'; return key === 'color' && !/^#?[0-9a-f]{6}$/i.test(v) ? at + ' must be a colour like ff8800' : '' }
  if (Array.isArray(b)) { if (!Array.isArray(v) || !v.length || v.length > 40 || (typeof b[0] === 'number' && v.length !== b.length)) return at + ' must be a list'; for (const x of v) { const e = check(b[0], x, key, at); if (e) return e } return '' }
  if (!v || typeof v !== 'object' || Array.isArray(v)) return at + ' must be an object';
  for (const k of Object.keys(v)) { if (!Object.hasOwn(b, k)) return `${at}.${k} does not exist`; const e = check(b[k], v[k], k, at + '.' + k); if (e) return e } return '';
}
const state = () => readJ(F('overrides.json'), { game: {}, rooms: { max_rooms: 50, maintenance: false } });
const audit = (ip, what, detail = '') => fs.appendFileSync(F('audit.log'), JSON.stringify({ at: new Date().toISOString(), ip, what, detail: String(detail).slice(0, 600) }) + '\n', { mode: 0o600 });

// ---- sessions and rate limits
const sessions = new Map(), hits = new Map(), IDLE = 30 * 60e3, MAX = 8 * 3600e3;
const limited = (k, n, ms) => { const t = Date.now(), a = (hits.get(k) || []).filter(x => t - x < ms); a.push(t); hits.set(k, a); return a.length > n };
setInterval(() => { const t = Date.now(); for (const [k, a] of hits) if (t - a.at(-1) > 9e5) hits.delete(k); for (const [k, s] of sessions) if (t - s.seen > IDLE) sessions.delete(k) }, 6e4).unref();
const sid = q => /(?:^|;\s*)bb_sid=([0-9a-f]{64})/.exec(q.headers.cookie || '')?.[1];
const auth = q => { const s = sessions.get(sid(q)), t = Date.now(); if (!s || t - s.seen > IDLE || t - s.made > MAX) return null; s.seen = t; return s };
const HEAD = { 'Cache-Control': 'no-store', 'X-Content-Type-Options': 'nosniff', 'X-Frame-Options': 'DENY', 'Referrer-Policy': 'no-referrer', 'Content-Security-Policy': "default-src 'none'; script-src 'self'; style-src 'self'; connect-src 'self'; form-action 'none'; frame-ancestors 'none'; base-uri 'none'" };
const body = q => new Promise((ok, no) => { let n = 0; const c = []; q.on('data', d => { n += d.length; if (n > 262144) { no(413); q.destroy() } else c.push(d) }); q.on('end', () => { try { ok(JSON.parse(Buffer.concat(c).toString() || '{}')) } catch { no(400) } }); q.on('error', () => no(400)) });

const srv = http.createServer(async (q, r) => {
  const ip = q.socket.remoteAddress, url = new URL(q.url, 'http://x').pathname;
  const out = (c, o, h = {}) => { r.writeHead(c, { ...HEAD, 'Content-Type': 'application/json; charset=utf-8', ...h }); r.end(JSON.stringify(o)) };
  try {
    if (limited('all' + ip, 300, 6e4)) return out(429, { error: 'Too many requests' });
    const st = { '/': ['admin.html', 'text/html'], '/admin.js': ['admin.js', 'text/javascript'], '/admin.css': ['admin.css', 'text/css'] }[url];
    if (q.method === 'GET' && st) { r.writeHead(200, { ...HEAD, 'Content-Type': st[1] + '; charset=utf-8' }); return r.end(fs.readFileSync(path.join(HERE, st[0]))) }
    if (!url.startsWith('/api/')) return out(404, { error: 'Not found' });
    if (q.method !== 'GET') { // same-origin JSON only
      const o = q.headers.origin; if (o && new URL(o).host !== q.headers.host) return out(403, { error: 'Wrong origin' });
      if (!(q.headers['content-type'] || '').startsWith('application/json')) return out(415, { error: 'JSON only' });
    }
    if (url === '/api/login' && q.method === 'POST') {
      if (limited('login' + ip, 5, 15 * 6e4) || limited('login*', 30, 15 * 6e4)) { audit(ip, 'login blocked'); return out(429, { error: 'Too many tries. Wait 15 minutes.' }) }
      const b = await body(q), pw = typeof b.password === 'string' ? b.password.slice(0, 200) : '';
      if (!crypto.timingSafeEqual(await scrypt(pw, Buffer.from(cred.salt, 'hex')), Buffer.from(cred.hash, 'hex'))) { audit(ip, 'login failed'); return out(401, { error: 'Wrong password' }) }
      const id = crypto.randomBytes(32).toString('hex'), csrf = crypto.randomBytes(24).toString('hex'); sessions.set(id, { csrf, made: Date.now(), seen: Date.now() }); hits.delete('login' + ip); audit(ip, 'login');
      return out(200, { csrf }, { 'Set-Cookie': `bb_sid=${id}; HttpOnly; SameSite=Strict; Path=/; Max-Age=28800${SECURE ? '; Secure' : ''}` });
    }
    const s = auth(q); if (!s) return out(401, { error: 'Please sign in' });
    if (q.method !== 'GET') { const t = Buffer.from(String(q.headers['x-csrf'] || '')), w = Buffer.from(s.csrf); if (t.length !== w.length || !crypto.timingSafeEqual(t, w)) return out(403, { error: 'Bad CSRF token' }) }
    if (url === '/api/state' && q.method === 'GET') return out(200, { csrf: s.csrf, base: tree(), state: state(), locked: [...LOCK] });
    if (url === '/api/audit' && q.method === 'GET') return out(200, { log: (fs.existsSync(F('audit.log')) ? fs.readFileSync(F('audit.log'), 'utf8').trim().split('\n') : []).slice(-200).reverse().map(x => JSON.parse(x)) });
    if (url === '/api/save' && q.method === 'PUT') {
      const b = await body(q), g = b.game, m = b.rooms || {}; if (!g || typeof g !== 'object') return out(400, { error: 'Missing game settings' });
      const e = check(tree(), g, '', 'game'); if (e) return out(400, { error: e });
      if (!Number.isInteger(m.max_rooms) || m.max_rooms < 1 || m.max_rooms > 500 || typeof m.maintenance !== 'boolean') return out(400, { error: 'Rooms must be 1 to 500 and maintenance on or off' });
      if (fs.existsSync(F('overrides.json'))) fs.copyFileSync(F('overrides.json'), F('overrides.previous.json')); writeJ(F('overrides.json'), { game: g, rooms: { max_rooms: m.max_rooms, maintenance: m.maintenance } }); audit(ip, 'save', JSON.stringify({ game: g, rooms: m })); return out(200, { ok: true });
    }
    if (url === '/api/undo' && q.method === 'POST') { const p = readJ(F('overrides.previous.json'), null); if (!p) return out(400, { error: 'Nothing to undo' }); writeJ(F('overrides.previous.json'), state()); writeJ(F('overrides.json'), p); audit(ip, 'undo'); return out(200, { ok: true }) }
    if (url === '/api/logout' && q.method === 'POST') { sessions.delete(sid(q)); audit(ip, 'logout'); return out(200, { ok: true }) }
    out(404, { error: 'Not found' });
  } catch (e) { if (!r.headersSent) out(typeof e === 'number' ? e : 500, { error: 'Request could not be handled' }) }
});
srv.headersTimeout = 10e3; srv.requestTimeout = 15e3; srv.listen(PORT, BIND, () => console.log(`Admin at http://${BIND}:${PORT}  (settings in ${DATA})`));
