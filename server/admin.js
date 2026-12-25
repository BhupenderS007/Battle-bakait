const $ = s => document.querySelector(s), el = (t, p = {}, ...c) => { const e = Object.assign(document.createElement(t), p); e.append(...c); return e };
let S, csrf = '', tab = 'roster', edits, rooms;
const api = async (m, u, b) => { const r = await fetch('/api/' + u, { method: m, headers: { 'Content-Type': 'application/json', 'X-CSRF': csrf }, body: b && JSON.stringify(b) }), j = await r.json().catch(() => ({})); if (r.status === 401 && u !== 'login') { show(false) } if (!r.ok) throw Error(j.error || 'Request failed'); return j };
const show = on => { $('#app').hidden = !on; $('#login').hidden = on; if (!on) $('#pw').focus() };
const say = (t, bad) => { $('#msg').textContent = t; $('#msg').style.color = bad ? '#c81f33' : '' };
const TABS = { roster: 'Characters', powers: 'Powers', dialogue: 'Dialogue', balance: 'Match and audio', rooms: 'Rooms', audit: 'Audit log' };
const get = (o, p) => p.reduce((a, k) => a?.[k], o);
const put = (p, v, b) => { let o = edits; for (const k of p.slice(0, -1)) o = o[k] ??= {}; if (JSON.stringify(v) === JSON.stringify(b)) delete o[p.at(-1)]; else o[p.at(-1)] = v; const prune = x => { for (const k in x) if (x[k] && typeof x[k] === 'object' && !Array.isArray(x[k])) { prune(x[k]); if (!Object.keys(x[k]).length) delete x[k] } }; prune(edits); say('Unsaved changes') };
function field(b, p) {
  const k = p.at(-1), v = get(edits, p) ?? b, list = Array.isArray(b), bool = typeof b === 'boolean', num = typeof b === 'number', long = list || (typeof b === 'string' && b.length > 28);
  const i = long ? el('textarea', { rows: list ? Math.min(8, b.length + 1) : 2, value: list ? v.join('\n') : v }) : el('input', bool ? { type: 'checkbox', checked: v } : { type: num ? 'number' : 'text', step: 'any', value: v });
  const mark = () => i.classList.toggle('ch', get(edits, p) !== undefined); i.oninput = () => { put(p, bool ? i.checked : num ? Number(i.value) : list ? i.value.split('\n').map(x => x.trim()).filter(Boolean).map(x => typeof b[0] === 'number' ? Number(x) : x) : i.value, b); mark() }; mark();
  return el('label', { className: long ? 'w' : '' }, k.replaceAll('_', ' '), i);
}
function group(o, p) { const g = el('div', { className: 'g' }), subs = []; for (const k in o) { if (S.locked.includes(k)) continue; const b = o[k]; b && typeof b === 'object' && !Array.isArray(b) ? subs.push(el('details', {}, el('summary', { textContent: b.name || k }), group(b, [...p, k]))) : g.append(field(b, [...p, k])) } return el('div', {}, g, ...subs) }
async function draw() {
  $('#tabs').replaceChildren(...Object.entries(TABS).map(([k, t]) => { const b = el('button', { textContent: t, onclick: () => { tab = k; draw() } }); b.setAttribute('aria-current', k === tab); return b })); const v = $('#view'); v.replaceChildren();
  if (tab === 'audit') { const { log } = await api('GET', 'audit'); return v.replaceChildren(el('table', {}, el('tr', {}, ...['Time', 'Address', 'Action', 'Detail'].map(t => el('th', { textContent: t }))), ...log.map(l => el('tr', {}, ...[l.at, l.ip, l.what, l.detail].map(t => el('td', { textContent: t })))))) }
  if (tab === 'rooms') { const n = el('input', { type: 'number', min: 1, max: 500, value: rooms.max_rooms, oninput: e => { rooms.max_rooms = +e.target.value; say('Unsaved changes') } }), m = el('input', { type: 'checkbox', checked: rooms.maintenance, oninput: e => { rooms.maintenance = e.target.checked; say('Unsaved changes') } }); return v.append(el('div', { className: 'g' }, el('label', {}, 'Most rooms at once', n), el('label', {}, 'Maintenance: refuse new players', m)), el('p', { textContent: 'Running matches finish normally. The game server picks up changes when the next player connects.' })) }
  const b = S.base[tab]; if (tab === 'balance') return v.append(group(b, ['balance'])); for (const k in b) v.append(el('details', {}, el('summary', { textContent: tab === 'dialogue' ? k : (S.base.roster[k]?.hindi + '  ' + k) }), Array.isArray(b[k]) ? el('div', { className: 'g' }, field(b[k], [tab, k])) : group(b[k], [tab, k])));
}
async function load() { S = await api('GET', 'state'); csrf = S.csrf; edits = structuredClone(S.state.game); rooms = { ...S.state.rooms }; show(true); say(''); draw() }
$('#login').onsubmit = async e => { e.preventDefault(); try { csrf = (await api('POST', 'login', { password: $('#pw').value })).csrf; $('#pw').value = ''; $('#lerr').textContent = ''; load() } catch (x) { $('#lerr').textContent = x.message } };
$('#save').onclick = async () => { try { await api('PUT', 'save', { game: edits, rooms }); await load(); say('Saved') } catch (x) { say(x.message, true) } };
$('#undo').onclick = async () => { try { await api('POST', 'undo', {}); await load(); say('Went back to the previous save') } catch (x) { say(x.message, true) } };
$('#out').onclick = async () => { await api('POST', 'logout', {}).catch(() => { }); show(false) };
load().catch(() => show(false));
