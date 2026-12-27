#!/usr/bin/env node
/**
 * test_look_grain_emu.mjs - checks for the effects in photos (glow, halation, grain, border), the look settings and their pages (port/docs/look_grain.md). Emulator-only.
 *   node port/scripts/test_look_grain_emu.mjs [case ...]
 * Without arguments it builds once and runs every case in its own process, four at a time. Screenshots: tmp/look_grain/.
 * The emulator has no image hardware: the develop and encode steps, the face detection and the beauty effect are replaced by
 * "do nothing, success" in its memory. Everything between them (the job, the memory block, the choice of route) is stock code.
 */
import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';

const ME = fileURLToPath(import.meta.url), ROOT = path.resolve(path.dirname(ME), '../..');
const TMP = path.join(ROOT, 'tmp/look_grain'), SYMS = path.join(TMP, 'syms.json'), LOOKS = path.join(TMP, 'LOOKS.BIN');
const CARD = path.join(TMP, 'blank.card'), EMU = path.join(ROOT, 'refs_om_emu/emu'), edits = (t) => path.join(ROOT, `build/${t}/edits.json`);
const RAM = 0x61b3cac0, RAM_U = 0xa1b3cac0, SHADOW = 0xa1e92c00, SIZE = 0x20000, BLOCK = 0x1c000, FLAG = 0xa1bf83f4;
const LOADED = 0xa1c18044, IMG_MODE = 0xa1c2b048, IMG_STATE = 0xa1c2b04c, POOL = 0xa1c28708, SEQ = 0x615e4520, CAD = 0xa005ff80;
const EXEC = 0x604f8d3d, ONE_PASS = 0x604f8ea9, DEVELOP = 0x604f32a2, ENCODE = 0x604f3335, FACE = 0x604f0971, BEAUTY = 0x604f0a33, LOG = 0xa0db0000;
const W = { DONE: 0, NO_EFFECT: 1, JOB: 2, MODE: 3, DRIVE: 4, HEAP: 5, BUSY: 6, ROUTE_HEAP: 7, FACE: 8, PICTURE: 9, SLOW: 11 };
const TRI_X = 8, KODACHROME = 5, HALO_RED = 24, GRAIN_OF = { [TRI_X]: 3, [KODACHROME]: 0, 1: 1 };
/* the settings word: 0 Look, then the values in the order of the list */
const word = (grain, halo = 0, color = 0) => { const pair = (v) => ((v ^ 0xff) << 8 | v) >>> 0; return (pair(color << 4 | halo) * 65536 + pair(grain)) >>> 0; };
/* the second word: glow, shadow tint, shadow amount, highlight tint, highlight amount, sharpness, border, noise filter */
const SHIFT = { glow: 0, st: 3, sa: 6, ht: 9, ha: 12, sharp: 15, noise: 18, border: 21 };
const word1 = (set) => { let v = 0; for (const [k, x] of Object.entries(set)) v |= x << SHIFT[k]; return (v | ((v ^ v >>> 7 ^ v >>> 14 ^ v >>> 21) & 0x7f) << 25) >>> 0; };
const LEVELS = ['Look', 'Off', 'Low', 'Med', 'High'], TINTS = ['Look', 'Off', 'Orange', 'Green', 'Blue'];
const ROWS = [['Grain', LEVELS], ['Halation', LEVELS], ['Halo Color', ['Look', 'Red', 'Amber', 'Warm', 'Blue']], ['Glow', ['Look', 'Off', 'Bloom', 'Bloom+', 'Clarity'], 'glow'],
  ['Shadow Tint', TINTS, 'st'], ['Shadow Amount', LEVELS, 'sa'], ['Highlight Tint', TINTS, 'ht'], ['Highlight Amount', LEVELS, 'ha'], ['Sharpness', ['Look', 'Off', 'Low', 'Med', 'Camera'], 'sharp'],
  ['Border', ['Off', ...[1, 2, 3, 4, 5].map((i) => `White +${i}`), ...[1, 2, 3, 4, 5].map((i) => `Black -${i}`)], 'border'], ['Noise Filter', ['Look', 'Off', 'Low', 'Std', 'Camera'], 'noise']];
const h = (x) => '0x' + (x >>> 0).toString(16), run = (cmd, args) => spawnSync(cmd, args, { cwd: ROOT, encoding: 'utf8' });

function prepare() {
  fs.mkdirSync(TMP, { recursive: true });
  for (const t of ['precap_osd', 'caduceus_both_full_ux']) {
    const r = run('python3', ['port/scripts/build_em10ii.py', '--module', t, '--emit-edits', edits(t), '--verify-determinism']); assert.equal(r.status, 0, r.stderr);
  }
  fs.rmSync(CARD, { force: true });
  let r = run('node', [path.join(EMU, 'bin/card.mjs'), 'new', CARD]); assert.equal(r.status, 0, r.stderr);
  r = run('python3', ['-c', `import sys,json;sys.path.insert(0,'port/scripts')
import build_em10ii as b, make_starter_looks as s
open(${JSON.stringify(LOOKS)},'wb').write(s.build_starter())
H={};real=b.load_patch_module
def lm(n):
    mod=real(n);bb=mod.build
    def w(c,d,h):
        r=bb(c,d,h);H.update(r.get('symbols',{}));return r
    mod.build=w;return mod
b.load_patch_module=lm
c=json.loads(b.CFG_PATH.read_text());b.build_modules(c,b.check_stock_and_decode(c)[2][0x100]['dec'],list(b.TARGETS['precap_osd']),film_entry='both')
print(json.dumps(H))`]);
  assert.equal(r.status, 0, r.stderr); fs.writeFileSync(SYMS, r.stdout);
}

async function open(name, { looks = true, target = 'precap_osd', settings = true, card = true, files = [], device } = {}) {
  const { openSession } = await import(path.join(EMU, 'host/session.mjs'));
  const sym = Object.fromEntries(Object.entries(JSON.parse(fs.readFileSync(SYMS))).map(([k, v]) => [k, parseInt(v, 16)])), hits = [];
  const img = path.join(TMP, `${name}_${process.pid}.card`); fs.copyFileSync(CARD, img);
  const s = await openSession({ model: 'E120', ...(device ? { device } : {}), patch: [edits(target)], ...(card ? { card: img, cardPut: [...(looks ? [`EM10MOD/LOOKS.BIN=${LOOKS}`] : []), ...files.map((f) => `${f}=${LOOKS}`)] } : {}), say: () => {}, atStop: (rec) => globalThis.ATSTOP?.(rec) ?? 'resume', onRecord: (r) => { globalThis.ONRECORD?.(r); if (r.hits) hits.push(...r.hits.map((x) => ({ ...x, pc: (parseInt(x.pc, 16) + 0x10021020) >>> 0 }))); } });
  const o = { sym, hits, shots: 0 };
  o.ok = (t) => { const q = s.step(t); assert.ok(q.ok, `${name}: ${t}: ${q.error}`); return q; };
  o.do = (...ts) => { for (const t of ts.flatMap((t) => { const m = /^(\w+)\*(\d+)$/.exec(t); return m ? Array(+m[2]).fill(m[1]) : [t]; })) o.ok(t); };
  o.read = (a, n) => { const p = []; for (let i = 0; i < n; i += 4096) p.push(Buffer.from(o.ok(`read:${h(a + i)}:${Math.min(4096, n - i)}`).hex, 'hex')); return Buffer.concat(p); };
  o.write = (a, b) => { b = Buffer.isBuffer(b) ? b : Buffer.from(b, 'hex'); for (let i = 0; i < b.length; i += 4096) o.ok(`write:${h(a + i)}=${b.subarray(i, i + 4096).toString('hex')}`); };
  o.u32 = (a) => o.read(a, 4).readUInt32LE(0);
  o.shot = (t) => o.ok(`shot:${path.join(TMP, `${name}_${String(++o.shots).padStart(2, '0')}_${t}.png`)}`);
  o.call = (fn, regs, x = {}) => { const q = s.input({ type: 'debug', op: 'call', fn, regs, ...x }); assert.ok(q.debug?.ok, `${name}: call ${h(fn)}: ${JSON.stringify(q).slice(0, 400)}`); return q.debug; };
  o.noSleep = () => o.write(SLEEP, '00df8008');               // clr d0; ret [d2],8: code run by o.call is not in a task, so it cannot sleep
  o.prop = (p) => { o.call(0x60076b84, { d0: p, d1: 0, a0: 0 }); return o.u32(0xa1be81f4 + 8 * (p >> 4) + 4); };
  o.close = () => { const q = s.close(); fs.rmSync(img, { force: true }); assert.ok(q.ok, `${name}: ${JSON.stringify(q.errors)}`); };
  o.word = () => o.u32(RAM + BLOCK + 24);
  o.word1 = () => o.u32(RAM + BLOCK + 28);
  o.setWord = (w, bad, w1 = 0) => {                                 // a stored block with this word, as the camera would load it
    const b = Buffer.alloc(512); b.write('CADLENS1', 0, 'latin1'); b.writeUInt16LE(1, 8); b.writeUInt16LE(512, 10); b.writeUInt16LE(10, 12); b.writeUInt32LE(w >>> 0, 24); b.writeUInt32LE(w1 >>> 0, 28); b.write('Helios 44-2', 32, 'latin1'); b.writeUInt32LE(5800, 64); b.writeUInt16LE(1, 14);
    b.writeUInt32LE(zlib.crc32(b) >>> 0, 20); if (bad) b[0] ^= 1; for (const v of [RAM, RAM_U]) o.write(v + BLOCK, b);
  };
  o.fx = () => { const b = o.read(sym.still_fx_state, 36); return { jobs: b.readUInt32LE(0), job: b.readUInt32LE(4), grain: b.readUInt32LE(8), why: b[14], done: b.readUInt32LE(16), halo: b.readUInt32LE(20), tint: b.readUInt32LE(24), lit: b.readUInt32LE(28) }; };
  const text = (b, at) => b.toString('latin1', at, b.indexOf(0, at));
  /* struct state of look_page.c: title, 11 values, list title, 11 choices with their marks */
  o.lp = () => { const b = o.read(sym.look_page_state, 920); return Array.from({ length: 1 + ROWS.length }, (_, i) => text(b, 36 * i)).filter(Boolean); };
  o.values = () => { const b = o.read(sym.look_page_state, 920); return [text(b, 432), ...Array.from({ length: o.u32(sym.look_page_list_count) }, (_, i) => text(b, 468 + 36 * i) + text(b, 864 + 4 * i))]; };   // title, values, * at the present one
  o.ok('wait:1500'); o.write(LOADED, 'ff');
  if (settings) {
    const i = o.read(RAM, SIZE); i.writeUInt32LE(41, 4); i.writeUInt16LE(0, 2); let t = 0; for (let k = 0; k < SIZE; k += 2) t += i.readUInt16LE(k); i.writeUInt16LE(-t & 0xffff, 2);
    for (const b of [RAM, RAM_U, SHADOW]) o.write(b, i); o.write(FLAG, '0000');
  }
  return o;
}

/* A photo is taken; the camera's finished job is then run again and again with other values. */
async function studio(name, opt) {
  const o = await open(name, opt);
  o.write(o.prop(0x9481), '6b'); o.ok(`trace:${h(EXEC)}`); o.do('s1', 's2', 'wait:600');
  const J = parseInt(o.hits.find((x) => x.pc === EXEC).regs.a0), shot = o.u32(J + 0xbc);
  assert.equal(o.read(IMG_MODE, 2).readUInt16LE(0), 1, 'the camera sets aside the memory for ART modes');
  /* log = log << 4 | tag; d0 = result; ret [regs],frame */
  o.stub = (fn, tag, regs, frame, result = '00') => o.write(fn, `fca40000dba0f8c004f8e40${tag}fc810000dba0${result}df${regs}${frame}`);
  o.noSleep(); o.stub(DEVELOP, 1, '30', '3c'); o.stub(FACE, 2, 'f0', '34'); o.stub(BEAUTY, 3, 'f0', '70'); o.stub(ENCODE, 4, 'f0', '10'); o.stub(ONE_PASS, 5, '30', '3c');
  o.blank = o.read(J, 0x118); o.J = J; o.shot_ = shot;
  o.develop = ({ look = TRI_X, pm = 2, size = 0, seq = 1, kind = 0x1001, file = 1, setup = () => {} } = {}) => {
    o.write(J, o.blank); for (const [a, v] of [[J + 0x44, kind], [J + 0x110, file], [shot + 0x481a, size], [shot + 0x177a, 0], [SEQ, seq]]) { const b = Buffer.alloc(2); b.writeUInt16LE(v); o.write(a, b); }
    o.write(shot + 19175, Buffer.from([look])); o.write(shot + 0x482b, Buffer.from([pm])); setup();
    o.write(LOG, '00000000'); const before = o.fx(), r = o.call(EXEC, { a0: J }, { limit: 200000000 });
    const after = o.fx(), seen = o.u32(LOG).toString(16).split('').map((t) => ['', 'develop', 'face', 'beauty', 'encode', 'one-pass'][t]).join(' ');
    return { ...after, added: after.done - before.done, seen, steps: r.steps, mark: o.read(shot + 0x177a, 2).readUInt16LE(0), fallback: o.read(J + 0xdf, 1)[0], yc: o.u32(J + 0xd8), used: o.u32(POOL + 4) };
  };
  return o;
}

/* A PNG as this module and the emulator write it (8 bits, RGB or RGBA, filter 0 in ours), with every checksum checked. */
function png(file) {
  const d = fs.readFileSync(file), idat = []; let at = 8, w = 0, hh = 0, ch = 0, end = false; assert.equal(d.toString('hex', 0, 8), '89504e470d0a1a0a');
  while (at < d.length) { const len = d.readUInt32BE(at), type = d.toString('latin1', at + 4, at + 8), b = d.subarray(at + 8, at + 8 + len); assert.equal(d.readUInt32BE(at + 8 + len), zlib.crc32(d.subarray(at + 4, at + 8 + len)) >>> 0, `${type} checksum`);
    if (type === 'IHDR') { w = b.readUInt32BE(0); hh = b.readUInt32BE(4); ch = { 2: 3, 6: 4 }[b[9]]; } if (type === 'IDAT') idat.push(b); if (type === 'IEND') end = true; at += 12 + len; }
  assert.ok(end && at === d.length); const z = zlib.inflateSync(Buffer.concat(idat)), st = w * ch, px = Buffer.alloc(w * hh * 3), cur = Buffer.alloc(st), prev = Buffer.alloc(st); assert.equal(z.length, (st + 1) * hh);
  for (let y = 0; y < hh; y++) { const f = z[y * (st + 1)]; for (let i = 0; i < st; i++) { const a = i < ch ? 0 : cur[i - ch], b = prev[i], c = i < ch ? 0 : prev[i - ch], q = a + b - c, pa = Math.abs(q - a), pb = Math.abs(q - b), pc = Math.abs(q - c);
    cur[i] = z[y * (st + 1) + 1 + i] + [0, a, b, (a + b) >> 1, pa <= pb && pa <= pc ? a : pb <= pc ? b : c][f]; } for (let x = 0; x < w; x++) cur.copy(px, 3 * (y * w + x), ch * x, ch * x + 3); cur.copy(prev); }
  return { w, h: hh, px };
}
/* the module's own record: files written, last result (0 = written), made from a copy */
const shotState = (o) => { const b = o.read(o.sym.shot_state, 32); return { busy: b.readUInt32LE(4), usb: b.readUInt32LE(8), written: b.readUInt32LE(24), result: b.readUInt32LE(28), lent: o.u32(o.sym.shot_state + 32) }; };

/* SAVING on the display while a screenshot is written: the sign is read from the menu layer's memory, the emulator's own picture leaves it out */
async function signStudio(n, opt) {
  const o = await open(n, opt), at = o.sym.shot_state, vram = () => [2, 3].map((i) => (o.u32(0x618c8484 + 4 * i) & 0x1fffffff | 0xa0000000) >>> 0), SIGN = at + 4500;
  const signs = () => [0, 1].map((k) => { const b = o.read(SIGN + 16 * k, 16); return { x: b.readUInt32LE(0), y: b.readUInt32LE(4), was: b.readUInt32LE(8) & 255, ink: b.readUInt32LE(12) }; });
  /* the sign as text: # where the white is, null if anything else is there */
  const text = (buf, g) => { const rows = []; for (let y = 0; y < 22; y++) { let r = ''; for (let x = 0; x < 84; x++) { const v = buf[(g.y + y) * 896 + g.x + x]; if (v !== g.ink >> 8 && v !== (g.ink & 255)) return null; r += v === g.ink >> 8 ? '#' : '.'; } rows.push(r); } return rows.join('\n'); };
  const shown = () => { const a = (o.u32(0xa1c1a070) & 0x1fffffff | 0xa0000000) >>> 0, buf = o.read(a, 896 * 480); for (const g of signs()) if (g.ink) { const t = text(buf, g); if (t) return { ...g, t }; } return null; };
  const layers = () => vram().map((a) => o.read(a, 896 * 480));
  let seq = 0, picture = null;
  const take = (why, lent, size = [720, 480], key = 'rec', during = () => {}) => {
    const before = layers(); let seen = 0, blank = 0, gaps = 0, first = null, turns = 0; o.do(`${key}:down`);
    while (shotState(o).busy && turns++ < 600) { const g = shown(), st = shotState(o); if (g) { if (!first) { first = { ...g, turns }; o.shot(`${why}_saving`); } seen++; gaps += blank; blank = 0; } else if (st.busy) blank++; during(turns); o.do('wait:5'); }
    o.do(`${key}:up`, 'wait:600');
    const st = shotState(o); assert.deepEqual([st.busy, st.written, st.result, st.lent], [0, ++seq, 0, lent], why); assert.ok(first, `${why}: the sign shows`); if (process.env.DBG) console.log(why, 'seen', seen, 'missing in between', gaps, 'after it went', blank, 'at', first.x, first.y, 'after', first.turns);
    picture ??= first.t; assert.equal(first.t, picture); assert.deepEqual(signs().map((g) => g.ink), [0, 0]); const file = path.join(TMP, `${n}_${why}.png`); o.ok(`card-get:SHOT${String(seq - 1).padStart(4, '0')}.PNG=${file}`); const p = png(file); assert.deepEqual([p.w, p.h], size);
    return { before, after: layers(), first, seen, blank, gaps, p };
  };
  const same = (r, why) => r.after.forEach((b, i) => { let bad = 0; for (let y = r.first.y; y < r.first.y + 22; y++) for (let x = r.first.x; x < r.first.x + 84; x++) if (b[y * 896 + x] !== r.before[i][y * 896 + x]) bad++; assert.equal(bad, 0, `${why}: buffer ${i} is as before where the sign was`); });
  /* in the file: one color where the sign stood on the monitor */
  const clean = (r, why) => { let bad = 0; const at0 = 3 * (r.first.y * 720 + r.first.x); for (let y = 0; y < 22; y++) for (let x = 0; x < 84; x++) for (let c = 0; c < 3; c++) if (Math.abs(r.p.px[at0 + 3 * (y * 720 + x) + c] - r.p.px[at0 + c]) > 2) bad++; assert.equal(bad, 0, `${why}: the sign is not in the file`); };
  return { o, take, same, clean, shown, layers, signs, vram };
}

const SLEEP = 0x6006992f, COUNT = 0xa0db1000, GRAINED = 'develop face encode', STOCK = 'one-pass';
const cases = {
  photo: async (n) => {                                     // full size, the camera's own route code
    const o = await studio(n), r = o.develop();
    assert.equal(r.seen, GRAINED); assert.deepEqual([r.added, r.why, r.grain, r.mark, r.fallback], [1, W.DONE, 3, 1, 0]); assert.equal(r.used, 0, 'the block is given back');
    o.close(); return `a full-size Tri-X photo takes two passes, gets strong grain, skips the beauty effect and frees its memory (${(r.steps / 1e6).toFixed(0)} million instructions)`;
  },
  live_view: async (n) => {                                 // the block live view chooses its effect from, filled by the stock routine
    const SLOTS = [...Array(10).keys()].map((i) => 100 + i).concat(119, 120, 121, 122), FILL = 0x6051f3ac, FX = [0x6201, 0x61c1, 0x61d1, 0x61e1, 0x6a01, 0x6b11, 0xe891, 0xe881, 0xee41, 0xee31];
    const AT = [...Array(9).keys()].map((i) => 24 + i).concat(34);
    for (const looks of [true, false]) {
      const o = await open(`${n}_${looks}`, { looks }), pm = o.prop(0x9481), fx = FX.map((p) => o.prop(p));
      o.call(0x6051c826, {});                               // the camera's own table setup, done when live view starts
      const block = () => 0xa1c2bee0 + 608 * o.read(0xa1c2be8c, 2).readUInt16LE(0) + 328;
      const look = (m) => { o.write(pm, Buffer.from([m])); for (const a of fx) o.write(a, '01'); o.call(FILL, {}); const b = o.read(block(), 64); return [b[63], ...AT.map((i) => b[i])]; };
      for (const m of SLOTS) assert.deepEqual(look(m), looks ? [2, ...AT.map(() => 0)] : [m, ...AT.map(() => 1)], `mode ${m}, looks ${looks}`);
      for (const m of [1, 2, 5, 9]) assert.deepEqual(look(m), [m, ...AT.map(() => 1)], `mode ${m} is not a look`);
      if (looks) { o.write(o.prop(0xd191), '01'); assert.equal(look(104)[0], 104, 'ART bracketing stays stock'); }
      o.close();
    }
    return 'all 14 ART positions reach live view as Natural when a look owns them (Kodachrome 64 no longer as Grainy Film), and unchanged without LOOKS.BIN';
  },
  grain: async (n) => {                                     // the pixels, on a made-up picture
    const o = await open(n), w = 646, height = 200, pitch = 1344, at = 0x70000000, work = 0x71000000, out = []; o.noSleep();
    const img = Buffer.alloc(pitch * (height + 1)); for (let i = 0; i < img.length; i++) img[i] = i & 1 ? (i * 7) & 255 : Math.floor((i % pitch) / 2 / w * 256) & 255;
    for (const g of [1, 2, 3]) {
      o.write(at, img); o.call(o.sym.still_fx_grain, { d0: at, d1: pitch }, { frame: [0, 0], stack: [0, 0, w | height << 16, work, g, 12345, 0, 0], limit: 200000000 });
      const b = o.read(at, img.length), st = Array.from({ length: 256 }, () => [0, 0, 0, 0]);
      for (let y = 0; y <= height; y++) for (let x = 0; x < pitch / 2; x++) {
        const i = y * pitch + 2 * x, d = b[i] - img[i]; assert.equal(b[i + 1], img[i + 1], 'colour changed');
        if (x >= w || y >= height) { assert.equal(d, 0, 'outside the picture changed'); continue; }
        const q = st[img[i]]; q[0]++; q[1] += d; q[2] += d * d; q[3] = Math.max(q[3], Math.abs(d));
      }
      const zone = (a, z) => { const t = st.slice(a, z).reduce((p, q) => p.map((v, i) => (i === 3 ? Math.max(v, q[3]) : v + q[i])), [0, 0, 0, 0]); return { mean: t[1] / t[0], sd: Math.sqrt(t[2] / t[0]), max: t[3] }; };
      const mid = zone(64, 145), light = zone(225, 250), top = [10, 18, 30][g - 1];
      assert.ok(Math.abs(mid.mean) < 0.5 && Math.abs(mid.sd - top / 3) < top / 12 && mid.max <= top, JSON.stringify(mid)); assert.ok(light.sd < mid.sd / 2, 'less grain in the lights');
      for (const e of [0, 255]) assert.equal(st[e][3], 0, 'black and white stay');
      st.forEach((q, y) => assert.ok(q[3] <= Math.min(y, 255 - y), `brightness ${y} could wrap`)); out.push(mid.sd.toFixed(1));
    }
    o.close(); return `three strengths (${out.join(', ')} of 255 in the middle tones), only brightness changes, nothing outside the picture, no overflow`;
  },
  stock_photos: async (n) => {                              // every reason to leave a photo alone
    const o = await studio(n), set = (p, v) => { const a = o.prop(p); return [() => o.write(a, Buffer.from([v])), () => o.write(a, '00')]; };
    const check = (what, why, opt = {}, undo = () => {}) => {
      const r = o.develop({ size: 7, ...opt }); undo();
      assert.equal(r.seen, STOCK, `${what}: ${r.seen}`); assert.deepEqual([r.added, r.why, r.job, r.mark], [0, why, 0, 0], what);
    };
    const base = o.develop({ size: 7 }); assert.equal(base.seen, GRAINED); assert.equal(base.added, 1);
    check('no look', W.NO_EFFECT, { look: 0 }); check('a look without grain', W.NO_EFFECT, { look: KODACHROME }); check('no such look', W.NO_EFFECT, { look: 33 });
    check('raw file', W.JOB, { file: 3 }); check('Color Creator', W.MODE, { pm: 9 }); check('its own sequence', W.DRIVE, { seq: 3 });
    for (const [p, v, what] of [[0x8391, 1, 'burst'], [0x85f1, 1, 'AE bracket'], [0x96c1, 1, 'flash bracket'], [0x96e2, 3, 'focus bracket']]) { const [on, off] = set(p, v); check(what, W.DRIVE, { setup: on }, off); }
    check('no memory set aside', W.HEAP, { setup: () => o.write(IMG_MODE, '0000') }, () => o.write(IMG_MODE, '0100'));
    check('the small memory of Natural set aside', W.HEAP, { setup: () => o.write(IMG_MODE, '0200') }, () => o.write(IMG_MODE, '0100'));
    check('memory unusable', W.HEAP, { setup: () => o.write(IMG_STATE, '0200') }, () => o.write(IMG_STATE, '0000'));
    for (const m of ['03000000', '00010000', '10000000']) check(`blocks ${m} in use`, W.BUSY, { setup: () => o.write(POOL + 4, m) }, () => o.write(POOL + 4, '00000000'));
    const one = o.develop({ size: 7, setup: () => o.write(POOL + 4, '01000000') }); assert.equal(one.seen, GRAINED, 'the photo\'s own raw block is fine'); o.write(POOL + 4, '00000000');
    check('LOOKS.BIN not loaded', W.NO_EFFECT, { setup: () => o.write(CAD + 4, '00') }, () => o.write(CAD + 4, '01'));
    const jobs = o.fx().jobs, other = o.develop({ size: 7, kind: 0x1002 }); assert.deepEqual([other.added, other.jobs, other.seen], [0, jobs, STOCK], 'other kinds of job');
    for (const [what, a, off, on] of [['section 4 not loaded', LOADED, '07', 'ff'], ['our code not there', 0x60dadffc, '00000000', '4c454e53']]) {
      const j = o.fx().jobs, r = o.develop({ size: 7, setup: () => o.write(a, off) }); o.write(a, on); assert.equal(r.seen, STOCK, what); assert.equal(r.jobs, j, what);
    }
    assert.equal(o.develop({ size: 7 }).seen, GRAINED); o.close();
    return 'bursts, brackets, raw files, Color Creator, looks without grain, missing memory or code: each photo is developed in one stock pass';
  },
  fallback: async (n) => {                                  // trouble after the first pass: one stock pass from the untouched raw
    const o = await studio(n); let r;
    o.stub(FACE, 2, 'f0', '34', '2c0100'); r = o.develop({ size: 7 });   // face detection reports an error
    assert.equal(r.seen, 'develop face one-pass'); assert.deepEqual([r.why, r.fallback, r.added], [W.FACE, 1, 0]);
    o.stub(FACE, 2, 'f0', '34'); r = o.develop({ size: 7 }); assert.equal(r.seen, GRAINED, 'the next photo is fine again');
    const src = o.read(0x604f8d34, 1); o.write(0x604f8d35, '04'); r = o.develop({ size: 7 }); o.write(0x604f8d35, '02');   // the picture is in another format
    assert.equal(src[0], 0x2c); assert.equal(r.seen, 'develop face one-pass'); assert.deepEqual([r.why, r.fallback, r.added], [W.PICTURE, 1, 0]);
    const e = o.develop({ size: 7, look: 0, pm: 8 }); assert.equal(e.seen, 'develop face one-pass'); assert.equal(e.added, 0);   // e-Portrait itself: our stand-in finds no face
    o.close();
    return 'a failed step falls back to the stock pass; the camera\'s own e-Portrait still takes its own route';
  },
  halo: async (n) => {                                      // the pixels, against the E-M10 Mark IV's rule written down once more
    const o = await open(n), w = 1286, height = 710, pitch = 2624, at = 0x70000000, work = 0x71000000; o.noSleep();
    const GAIN = [112, 176, 240], COLOR = [[48, 0, 0], [48, -24, 72], [56, -48, 48], [56, -36, 30], [48, 48, -20]], gw = Math.ceil(w / 64), gh = Math.ceil(height / 64);
    const scene = (paint) => { const b = Buffer.alloc(pitch * (height + 1)); for (let y = 0; y <= height; y++) for (let x = 0; x < pitch / 2; x++) { b[y * pitch + 2 * x] = paint(x, y); b[y * pitch + 2 * x + 1] = x & 1 ? 40 + (y & 127) : 240 - (y & 63); } return b; };
    const reference = (img, level, tint) => {
      const c = Array.from({ length: gh }, () => Array(gw).fill(0)), out = Buffer.from(img);
      for (let y = 2; y < height; y += 4) for (let x = 0; x < w; x += 2) { const v = img[y * pitch + 2 * x] - 224; if (v > 0) c[y >> 6][x >> 6] = Math.min(248, c[y >> 6][x >> 6] + (v >> 2)); }
      const blur = (l) => { for (let k = 0; k < 2; k++) l = l.map((v, i) => ((l[i - 1] ?? 0) + 2 * v + (l[i + 1] ?? 0) + 2) >> 2); return l; };
      for (let y = 0; y < gh; y++) c[y] = blur(c[y]); for (let x = 0; x < gw; x++) blur(c.map((q) => q[x])).forEach((v, y) => { c[y][x] = v; });
      const g = c.map((q) => q.map((v) => { const u = Math.min(255, v * 21 >> 3); return ((511 - u) * u >> 8) * GAIN[level - 1] >> 8; })), lit = g.flat().filter((v) => v >= 16).length;
      if (!lit || lit * 3 > gw * gh) return { out, lit: 0 };
      for (let y = 0; y < height; y++) for (let p = 0; p < w / 2; p++) {
        const top = y < 32 ? 0 : (y - 32) >> 6, t = y < 32 ? 0 : (y - 32) & 63, bot = Math.min(top + 1, gh - 1), li = (k) => { const q = Math.max(0, Math.min(gw - 1, k)); return (g[top][q] * (64 - t) + g[bot][q] * t) >> 6; };
        const k = (p + 16) >> 5, j = (p + 16) & 31, m = ((li(k - 1) << 6) + 2 * (li(k) - li(k - 1)) * j) >> 6, i = y * pitch + 4 * p, [dy, cb, cr] = COLOR[tint], y0 = img[i], y1 = img[i + 2], share = (255 - y0) * m, cl = (v) => Math.max(0, Math.min(255, v));
        out[i] = y0 + ((255 - y0) * m * dy >> 16); out[i + 2] = y1 + ((255 - y1) * m * dy >> 16); out[i + 1] = cl(img[i + 1] + (share * cb >> 16)); out[i + 3] = cl(img[i + 3] + (share * cr >> 16));
      }
      return { out, lit };
    };
    const run = (img, level, tint) => { o.write(at, img); const q = o.call(o.sym.still_fx_halo, { d0: at, d1: pitch }, { frame: [0, 0], stack: [0, 0, w | height << 16, work, level, tint, 0, 0], limit: 200000000 }); return { out: o.read(at, img.length), lit: parseInt(q.regs.d0) }; };
    const lamp = scene((x, y) => (x > 300 && x < 340 && y > 100 && y < 125 ? 255 : x > 1270 && y > 700 ? 240 : 20 + (x & 63)));
    for (const [level, tint] of [[1, 1], [2, 1], [3, 1], [3, 2], [3, 3], [3, 4], [2, 0]]) {
      const a = run(lamp, level, tint), b = reference(lamp, level, tint); assert.ok(b.lit > 0); assert.equal(a.lit, b.lit); const i = a.out.findIndex((v, k) => v !== b.out[k]); assert.equal(i, -1, `level ${level}, color ${tint}: byte ${i} is ${a.out[i]}, not ${b.out[i]}`);
    }
    const near = (110 * pitch) + 2 * 346, red = run(lamp, 3, 1).out; assert.ok(red[near + 3] > lamp[near + 3] + 8 && red[near] > lamp[near], 'red light next to the lamp'); assert.equal(red[110 * pitch + 2 * 320], 255);
    for (const [what, img] of [['nothing bright', scene((x) => x & 127)], ['a white sky', scene((x, y) => (y < 420 ? 250 : 90))]]) { const a = run(img, 3, 1); assert.equal(a.lit, 0, what); assert.ok(a.out.equals(img), what); }
    o.close(); return 'three strengths, four colors and black and white match the E-M10 Mark IV\'s rule in every byte; nothing bright or a white sky changes nothing';
  },
  setting: async (n) => {                                   // the stored word against the look's own levels
    const o = await studio(n), run = (look) => { const r = o.develop({ look, size: 7 }); assert.ok([W.NO_EFFECT, W.DONE].includes(r.why)); assert.equal(r.why === W.DONE, r.grain + r.halo > 0); return [r.grain, r.halo, r.tint]; };
    for (const [look, g] of Object.entries(GRAIN_OF).map(([l, v]) => [+l, v])) {
      const tint = look === TRI_X ? 0 : 1;                  // black and white: no color
      for (const [w, want] of [[word(0), g], [word(1), 0], [word(2), 1], [word(3), 2], [word(4), 3], [0, g], [3, g], [word(5), g], [0xffffffff, g], [word(4) & 0xffff, 3]]) { o.setWord(w); assert.deepEqual(run(look), [want, 0, tint], `look ${look}, word ${h(w)}`); }
      o.setWord(word(4, 4), true); assert.deepEqual(run(look), [g, 0, tint], 'a block that is not ours');
    }
    for (const [halo, color, want] of [[0, 0, [0, 0, 1]], [1, 0, [0, 0, 1]], [2, 0, [0, 1, 1]], [3, 2, [0, 2, 2]], [4, 3, [0, 3, 3]], [4, 4, [0, 3, 4]], [5, 0, [0, 0, 1]], [2, 9, [0, 1, 1]]]) { o.setWord(word(1, halo, color)); assert.deepEqual(run(KODACHROME), want, `halation ${halo}, color ${color}`); }
    o.setWord(word(0, 0, 0)); assert.deepEqual(run(HALO_RED).slice(1), [2, 1], 'the look\'s own halation'); o.setWord(word(1, 1)); assert.deepEqual(run(HALO_RED), [0, 0, 1], 'Off'); o.setWord(word(1, 0, 4)); assert.deepEqual(run(HALO_RED), [0, 2, 4], 'the look\'s halation in blue');
    o.setWord(word(0, 4, 3)); assert.deepEqual(run(TRI_X), [3, 3, 0], 'black and white stays without color');
    o.close(); return 'grain, halation and halo color each follow the setting, or the look where it says Look or is not valid; black-and-white looks get no color';
  },
  glow: async (n) => {                                      // the pixels, against the rule written down once more
    const o = await open(n), at = 0x70000000, work = 0x71000000, pitchOf = (w) => 2 * w + 64; o.noSleep();
    const reference = (img, w, height, share) => {
      const pitch = pitchOf(w), k = w > 2400 ? 5 : w > 1200 ? 4 : 3, size = 1 << k, half = size / 2, pairs = w / 2, blurShare = 1024 - share, gw = Math.ceil(w / size), gh = Math.ceil(height / size), out = Buffer.from(img);
      let c = Array.from({ length: gh }, (_, cy) => Array.from({ length: gw }, (_, cx) => { let sum = 0, m = 0; for (let y = cy * size; y < Math.min(height, (cy + 1) * size); y += size / 4) for (let x = cx * size; x < Math.min(w, (cx + 1) * size); x += 2) { sum += img[y * pitch + 2 * x]; m++; } return Math.floor(sum * 64 / m); }));
      const blur = (l) => { for (let j = 0; j < 2; j++) l = l.map((v, i) => ((l[i - 1] ?? v) + 2 * v + (l[i + 1] ?? v) + 2) >> 2); return l; };
      const box = (l) => { for (let j = 0; j < 3; j++) l = l.map((_, i) => { let s = 0; for (let d = -4; d <= 4; d++) s += l[Math.max(0, Math.min(l.length - 1, i + d))]; return Math.floor(s / 9); }); return l; };
      const cols = (f) => { for (let x = 0; x < gw; x++) f(c.map((q) => q[x])).forEach((v, y) => { c[y][x] = v; }); };
      if (share > 1024) { c = c.map(blur); cols(blur); } else { c = c.map((l) => box(l.map((v) => v * v))); cols((l) => box(l).map((v) => Math.floor(Math.sqrt(v)))); }
      const whole = half / 2 + Math.floor((pairs - half / 2) / half) * half;
      for (let y = 0; y < height; y++) for (let p = 0; p < pairs; p++) {
        const top = y < half ? 0 : (y - half) >> k, t = y < half ? 0 : (y - half) & (size - 1), bot = y < half ? 0 : Math.min(top + 1, gh - 1), li = (i) => { const q = Math.max(0, Math.min(gw - 1, i)); return c[top][q] * blurShare + 32767 + t * (((c[bot][q] - c[top][q]) * blurShare) >> k); };
        const i = (p + half / 2) >> (k - 1), j = (p + half / 2) & (half - 1), left = li(i - 1), rise = li(i) - left;
        for (const b of [0, 2]) { const a = y * pitch + 4 * p + b;
          out[a] = Math.max(0, Math.min(255, ((img[a] * share + 512) >> 10) + ((left + (p < half / 2 || p >= whole ? 0 : (rise >> (k - 2)) * (j >> 1))) >> 16))); if (share < 1024) out[a] = Math.max(out[a], img[a]); }
      }
      return out;
    };
    const run = (img, w, height, share) => { o.write(at, img); o.call(o.sym.still_fx_soft, { d0: at, d1: pitchOf(w) }, { frame: [0, 0], stack: [0, 0, w | height << 16, work, share, 0, 0, 0], limit: 200000000 }); return o.read(at, img.length); };
    const scene = (w, height, paint) => { const p = pitchOf(w), b = Buffer.alloc(p * (height + 1)); for (let y = 0; y <= height; y++) for (let x = 0; x < p / 2; x++) { b[y * p + 2 * x] = paint(x, y); b[y * p + 2 * x + 1] = (x * 5 + y) & 255; } return b; };
    const paint = (x, y) => (x > 200 && x < 420 && y > 60 && y < 130 ? 255 : x > 500 && y > 90 ? 0 : (x * 7 + y * 3) & 127) & 255;
    for (const [w, height] of [[2562, 150], [2594, 100], [1282, 170], [642, 210], [646, 90]]) { const img = scene(w, height, paint);
      for (const share of [870, 461, 1100, 1420]) { const a = run(img, w, height, share), b = reference(img, w, height, share), i = a.findIndex((v, k) => v !== b[k]); assert.equal(i, -1, `${w} x ${height}, ${share}: byte ${i} is ${a[i]}, not ${b[i]}`); assert.ok(!a.equals(img)); } }
    for (const v of [0, 1, 77, 128, 200, 254, 255]) { const flat = scene(642, 210, () => v); for (const share of [461, 563, 666, 768, 870, 1420]) assert.ok(run(flat, 642, 210, share).equals(flat), `an even area of ${v} stays`); }
    o.close(); return 'softening and clarity match the rule in every byte for five picture sizes, also cut-off cells at the edges; colors and even areas stay, nothing outside the picture changes';
  },
  helpers: async (n) => {                                   // glow shared with processors 1 and 2, which the emulator does not run: stand-ins for the camera's "run this there"
    const o = await open(n), POST = 0x60071b71, AT = 0x60e0f000, HEAD = 0xa0e0f800, at = 0x70000000, work = 0x71000000, out = []; o.noSleep();
    /* now: runs it at once under the other number. queue: keeps it; sleep, in place of the pause, runs the oldest one, twice. leave: answers that it left the part.
     * no: cannot. Source of each: assembler in port/docs/look_grain.md, section 9 */
    const CODE = {
      now: '015080f1d194f1e5f0f100015080dff028',
      queue: 'f1d5fca104f8e0a0f011f81504f81108210cfc8404f8e0a000dff028',
      sleep: '305080a000c93dfca400f8e0a0fca504f8e0a0a1c82ef1e0280cfc8100f8e0a0f80008015080f8fef0430cf004f82004f0f15c0cf004f82004f0f1f8fe100001508000df0000',
      leave: '71f81110f81114f8111800dff028',
      no: '80ffdff028',
    };
    const jump = (from, to) => { const b = Buffer.from([0xdc, 0, 0, 0, 0]); b.writeInt32LE(to - from, 1); o.write(from, b); };
    Object.values(CODE).forEach((c, i) => o.write(AT + 128 * i, c)); const place = (k) => AT + 128 * Object.keys(CODE).indexOf(k);
    const way = (k) => { jump(POST, place(k)); o.write(o.sym.still_fw_flush, 'df0000'); if (k === 'queue') jump(o.sym.still_fw_sleep, place('sleep')); else o.write(o.sym.still_fw_sleep, 'df0000'); const q = Buffer.alloc(8); q.writeUInt32LE(HEAD + 16, 0); q.writeUInt32LE(HEAD + 16, 4); o.write(HEAD, q); };
    const counts = () => { const b = o.read(o.sym.still_fx_state + 60, 8); return [b.readUInt32LE(0), b.readUInt32LE(4)]; };
    for (const [w, height, pitch] of [[2592, 700, 5248], [2562, 385, 5184], [1282, 170, 2624], [646, 90, 1344]]) {
      const img = Buffer.alloc(pitch * (height + 1)); for (let i = 0, r = 7; i < img.length; i++) { r = (r * 1103515245 + 12345) & 0x7fffffff; const x = (i % pitch) >> 1, y = Math.floor(i / pitch); img[i] = i & 1 ? r >> 16 : x > 300 && x < 420 && y > 60 && y < 130 ? 255 : (x * 7 + y * 3 + (r >> 20)) & 127; }
      for (const share of [563, 1260]) {
        const run = (k) => { way(k); o.write(at, img); o.call(o.sym.still_fx_soft, { d0: at, d1: pitch }, { frame: [0, 0], stack: [0, 0, w | height << 16, work, share, 0, 0, 0], limit: 200000000 }); return [o.read(at, img.length), ...counts()]; };
        const [want, none, all] = run('no'); assert.equal(none, 0); assert.ok(!want.equals(img));
        for (const k of ['now', 'queue', 'leave']) {
          const [got, helped, alone] = run(k), i = got.findIndex((v, j) => v !== want[j]); assert.equal(i, -1, `${k}, ${w} x ${height}, ${share}: byte ${i} is ${got[i]}, not ${want[i]}`);
          assert.equal(helped + alone, all, `${k}: every part once`); assert.ok(k === 'leave' ? helped === 0 : helped > 0, k); if (w === 2592 && share === 563) out.push(`${k} ${helped} of ${all}`);
        }
      }
    }
    way('now'); const w = 2592, h0 = 300, pitch = 5200; o.write(at, Buffer.alloc(pitch * h0, 90)); o.call(o.sym.still_fx_soft, { d0: at, d1: pitch }, { frame: [0, 0], stack: [0, 0, w | h0 << 16, work, 563, 0, 0, 0], limit: 200000000 }); assert.equal(counts()[0], 0, 'rows that share a cache line are not shared out');
    o.close(); return `the same picture in every byte whether the helpers do their part at once, late and twice, or not at all (parts done by them: ${out.join(', ')})`;
  },
  pauses: async (n) => {                                    // the effects let other tasks run, and give up in time
    const o = await studio(n), out = [], set = (v, base = word(1, 1)) => o.setWord(base, false, word1(v));
    const code = o.read(0x60da9000, 0x3000), limit = code.indexOf('00127a00', 0, 'hex'); assert.ok(limit > 0 && code.indexOf('00127a00', limit + 1, 'hex') < 0, 'the time limit in the code');
    const stub = COUNT + 16, jump = Buffer.from([0xdc, 0, 0, 0, 0]); jump.writeInt32LE(((stub & 0x1fffffff) | 0x60000000) - o.sym.still_fw_sleep, 1);
    o.write(stub, 'fca40010dba040fc81' + '0010dba0' + 'df0000'); o.write(o.sym.still_fw_sleep, jump);   // counts instead of sleeping
    const go = (opt = {}) => { o.write(COUNT, '00000000'); const r = o.develop({ look: KODACHROME, ...opt }); return { ...r, naps: o.u32(COUNT) }; };
    for (const [what, v, base] of [['glow', { glow: 3 }], ['clarity', { glow: 4 }], ['grain', {}, word(4, 1)], ['halation', {}, word(1, 4)], ['border', { border: 5 }]]) {
      set(v, base); const r = go(); assert.equal(r.seen, GRAINED, what); assert.ok(r.naps >= (what === 'border' ? 1 : what === 'halation' ? 14 : 30), `${what}: ${r.naps} pauses`); out.push(`${what} ${(r.steps / 1e6).toFixed(0)} million, ${r.naps} pauses`);
    }
    const LOCK = 0x60088483, FLUSH = 0x6007f577, UNLOCK = 0x600884cc, at = o.hits.length; o.ok(`trace:${[LOCK, FLUSH, UNLOCK].map(h).join(',')}`); o.call(o.sym.still_fw_flush, {}); o.ok('trace:off');
    assert.deepEqual(o.hits.slice(at).map((x) => x.pc), [LOCK, FLUSH, UNLOCK], 'interrupts are off while the cache is emptied');
    set({ glow: 3 }); o.write(0x60da9000 + limit, '00000000'); const slow = go({ size: 7 }); assert.deepEqual([slow.seen, slow.why, slow.added, slow.fallback, slow.mark], ['develop face one-pass', W.SLOW, 0, 1, 0]);
    o.write(0x60da9000 + limit, '00127a00'); assert.equal(go({ size: 7 }).seen, GRAINED, 'the next photo is fine again');
    const post = o.read(0x60071b71, 8), run = () => o.u32(o.sym.still_fx_state + 52), before = run();   // a helper that takes a part and never answers: cpucall_post writes "taken" only
    o.write(0x60071b71, '71f8111000dff028'); o.write(0x60da9000 + limit, '40420f00'); const hung = go({ size: 7 }); assert.deepEqual([hung.seen, hung.why, hung.fallback], ['develop face one-pass', W.SLOW, 1], 'a helper that hangs'); assert.ok(run() > before, 'helpers are told to stop');
    o.write(0x60071b71, post); o.write(0x60da9000 + limit, '00127a00'); assert.equal(go({ size: 7 }).seen, GRAINED, 'and the photo after that');
    o.write(o.J + 0x44, '0220'); o.write(o.J + 0xdf, '00'); o.write(o.sym.still_fx_state + 4, Buffer.from(new Uint32Array([o.J]).buffer)); o.write(o.sym.still_fx_state + 12, '01');
    for (const [kind, want] of [['0110', 1], ['0220', 0]]) { o.write(o.J + 0x44, kind); assert.equal(parseInt(o.call(o.sym.still_fx_route, { d0: o.J }, { frame: [0, 0] }).regs.d0), want, `job kind ${kind}`); }
    o.close(); return `full-size photos: ${out.join('; ')}; past the time limit, also because a helper hangs, the photo is developed without effects, and a later job of another kind at the same address stays stock`;
  },
  border: async (n) => {                                    // the pixels: a frame of even width, the rest untouched
    const o = await open(n), at = 0x70000000, PART = [983, 1966, 2949, 3932, 4915]; o.noSleep();
    for (const [w, height] of [[640, 480], [646, 210], [270, 480], [16, 12]]) for (let v = 1; v <= 10; v++) {
      const pitch = 2 * w + 64, img = Buffer.alloc(pitch * (height + 1)); for (let i = 0; i < img.length; i++) img[i] = (i * 13 + (i >> 9)) & 127 | 1;
      o.write(at, img); o.call(o.sym.still_fx_border, { d0: at, d1: pitch }, { frame: [0, 0], stack: [0, 0, w | height << 16, v, 0, 0], limit: 200000000 });
      const a = o.read(at, img.length), b = Math.max(1, Math.min(w, height) * PART[(v - 1) % 5] >> 16), side = 2 * ((b + 1) >> 1), Y = v < 6 ? 255 : 0, want = Buffer.from(img);
      for (let y = 0; y < height; y++) for (let x = 0; x < w; x++) if (y < b || y >= height - b || x < side || x >= w - side) { want[y * pitch + 2 * x] = Y; want[y * pitch + 2 * x + 1] = 128; }
      const i = a.findIndex((q, k) => q !== want[k]); assert.equal(i, -1, `${w} x ${height}, border ${v}: byte ${i} is ${a[i]}, not ${want[i]}`);
    }
    o.close(); return 'five widths in white and black on wide, tall and tiny pictures: exactly the frame is painted';
  },
  new_effects: async (n) => {                               // glow and border by the settings, on the camera's own route
    const o = await studio(n), at = () => { const b = o.read(o.sym.still_fx_state + 32, 8); return [b.readUInt32LE(0), b.readUInt32LE(4)]; };
    const rec = (look, a, v) => o.write(o.u32(CAD) + 64 * look + a, Buffer.from(v)), go = (set, look = KODACHROME, base = word(1, 1)) => { o.setWord(base, false, word1(set)); const r = o.develop({ look, size: 7 }); const [soft, border] = at(); assert.equal(r.seen, soft || border || r.grain || r.halo ? GRAINED : STOCK); return [soft, border]; };
    assert.deepEqual(go({}), [0, 0]); for (const [v, soft] of [[1, 0], [2, 768], [3, 563], [4, 1260], [5, 0], [7, 0]]) assert.deepEqual(go({ glow: v }), [soft, 0], `glow ${v}`);
    for (let b = 1; b <= 10; b++) assert.deepEqual(go({ border: b }), [0, b]); assert.deepEqual(go({ border: 11 }), [0, 0], 'no such border'); assert.deepEqual(go({ glow: 2, border: 7 }, TRI_X, word(0)), [768, 7], 'with grain');
    for (const [fx, level, soft] of [[1, 1, 870], [1, 5, 461], [3, 1, 1100], [3, 5, 1420], [2, 3, 0], [1, 0, 0], [1, 6, 0], [4, 3, 0]]) { rec(KODACHROME, 28, [fx, level]); assert.deepEqual(go({}), [soft, 0], `the look's effect ${fx}, ${level}`); assert.deepEqual(go({ glow: 1 }), [0, 0], 'Off'); }
    o.setWord(word(1, 1), false, word1({ glow: 3, border: 2 }) ^ 0x10); assert.equal(o.develop({ look: KODACHROME, size: 7 }).seen, STOCK, 'a word with a wrong bit');
    o.setWord(word(1, 1), false, word1({ glow: 3, border: 2 })); for (const [what, opt] of [['no look', { look: 0 }], ['Color Creator', { pm: 9 }], ['burst', { seq: 3 }], ['raw file', { file: 3 }]]) assert.equal(o.develop({ look: KODACHROME, size: 7, ...opt }).seen, STOCK, what);
    o.setWord(word(1, 1), false, word1({ glow: 3 })); const r = o.develop({ look: KODACHROME }); assert.equal(r.why, W.DONE); assert.equal(r.used, 0);
    o.close(); return `each Glow and Border value, a look's own glow, and nothing for stock modes, Color Creator, bursts and raw files; glow of a full-size photo: ${(r.steps / 1e6).toFixed(0)} million instructions`;
  },
  tone_settings: async (n) => {                             // shadow and highlight settings and sharpness, in the camera's own development routine
    const o = await open(n), pm = o.prop(0x9481), hue = o.prop(0xddd1), alloc = (size) => { const p = parseInt(o.call(0x600233df, { d0: size }).regs.a0); o.write(p, Buffer.alloc(size)); return p; };
    const ctx = alloc(256), inp = alloc(4096), out = alloc(16384), per = alloc(16384), ce = alloc(16384), put = (a, v) => { const b = Buffer.alloc(4); b.writeUInt32LE(v >>> 0, 0); o.write(a, b); };
    for (const [at, v] of [[4, inp], [8, ce], [12, out], [16, out + 5212], [52, per]]) put(ctx + at, v);
    const develop = (mode, dirty, key = 2) => { o.write(pm, Buffer.from([mode])); put(ctx + 48, key); put(ctx + 56, dirty); o.call(0x604ba774, { a0: ctx }); };
    const LOOK = 104, ext = o.u32(CAD) + 64 + 64 * o.read(CAD + 7, 1)[0] + 16 * 4, split = (sh, hl, flags = 0) => o.write(ext + 7, Buffer.from([sh, hl, flags])), b = (c, s) => c | (s & 15) << 4;
    const used = () => o.u32(o.sym.split_state + 8 + 1544 * o.u32(o.sym.split_state) + 4), built = () => o.u32(o.sym.split_state + 4), curves = () => { const at = o.u32(out + 1052) || o.u32(out + 1056); return o.read(at, 1024).toString('hex'); };
    /* the settings change, the page asks for rebuilds, live view develops with nothing else changed */
    const set = (w1) => { o.setWord(0, false, word1(w1)); o.write(CAD + 0x17, '02'); };
    develop(2, 0xffffffff); const natural = curves(); split(0, 0); develop(LOOK, 0xffffffff); const plain = curves();
    const AMOUNT = [0, 0, 1, 3, 5], HUE = [0, 0, 1, 10, 6]; let count = 0;
    for (const [sh, hl] of [[0, 0], [b(3, 2), b(8, -4)]]) { split(sh, hl);
      for (let t = 0; t < 5; t++) for (let a = 0; a < 5; a++) {
        const want = (own) => { const s = (own << 24) >> 28; if (t === 1 || a === 1 || (!own && t < 2)) return 0; const col = t > 1 ? HUE[t] : own & 15, mag = a > 1 ? AMOUNT[a] : Math.abs(s) || 3; return b(col, t > 1 || s > 0 ? mag : -mag); };
        for (const [side, own] of [['s', sh], ['h', hl]]) { const other = side === 's' ? hl : sh, w = side === 's' ? want(own) | other << 8 : other | want(own) << 8; set({ [`${side}t`]: t, [`${side}a`]: a }); develop(LOOK, 0); count++;
          if (w) assert.equal(used(), w, `${side} tint ${t}, amount ${a} on ${h(own)}: ${h(used())}`); else assert.equal(curves(), plain, `${side} tint ${t}, amount ${a}: no tint`); }
      } }
    split(0, 0); set({ st: 2, ha: 4 }); develop(LOOK, 0); assert.equal(used(), b(1, 3)); assert.notEqual(curves(), plain); develop(LOOK, 0); assert.equal(o.read(CAD + 0x17, 1)[0], 0); const q = built(); for (let i = 0; i < 5; i++) develop(LOOK, 0); assert.equal(built(), q, 'made once');
    develop(2, 0); assert.equal(curves(), natural, 'Natural stays stock'); set({ st: 2 }); develop(2, 0); assert.equal(curves(), natural);
    /* Color Creator: only what the look says */
    split(0, 0); o.write(hue, '04'); set({ st: 4, sa: 4 }); develop(9, 0xffffffff, 9); const cc = curves(); set({}); develop(9, 0xffffffff, 9); assert.equal(curves(), cc, 'Color Creator ignores the settings');

    /* sharpness: the stock stage's choice of gains by +1061, and nothing left behind */
    const S = inp + 1061, gain = () => o.u32(out + 132), s8 = (v) => Buffer.from([v & 255]), GAINS = Array.from({ length: 11 }, (_, i) => o.u32(0x615dff78 + 4 * i)), stock = {};
    set({}); for (const v of [-3, -2, -1, 0, 1, 2]) { o.write(S, s8(v)); develop(2, 0xffffffff); stock[v] = gain(); } assert.equal(new Set(Object.values(stock)).size, 6, JSON.stringify(stock)); assert.ok(stock[0]);
    for (const own of [0, 2]) for (const cam of [-2, 0, 2]) { split(0, 0, own); o.write(S, s8(cam));
      for (const [v, want] of [[0, own ? 0 : stock[cam]], [1, 0], [2, stock[-3]], [3, stock[-1]], [4, stock[cam]], [5, own ? 0 : stock[cam]]]) { set({ sharp: v }); develop(LOOK, 0); assert.equal(gain(), want, `sharpness ${v}, camera ${cam}, look ${own}`); assert.deepEqual(o.read(S, 1), s8(cam), 'the camera\'s value is put back'); develop(LOOK, 0); assert.equal(gain(), want, 'and stays'); } }
    set({ sharp: 1 }); develop(2, 0); assert.equal(gain(), stock[2], 'Natural'); split(0, 0, 0); develop(9, 0xffffffff, 9); assert.equal(gain(), stock[2], 'Color Creator');
    o.close(); return `${count} pairs of tint and amount for shadows and highlights, each at once in live view; Sharpness Off, Low, Med and Camera; stock modes and Color Creator are left alone`;
  },
  ir_swap: async (n) => {                                   // the button's switch must last: the look page's rebuild counter once shared its byte
    const o = await open(n), pm = o.prop(0x9481), alloc = (size) => { const p = parseInt(o.call(0x600233df, { d0: size }).regs.a0); o.write(p, Buffer.alloc(size)); return p; };
    const ctx = alloc(256), inp = alloc(4096), out = alloc(16384), per = alloc(16384), ce = alloc(16384), put = (a, v) => { const b = Buffer.alloc(4); b.writeUInt32LE(v >>> 0, 0); o.write(a, b); };
    for (const [at, v] of [[4, inp], [8, ce], [12, out], [16, out + 5212], [52, per]]) put(ctx + at, v);
    const frame = (mode) => { o.write(pm, Buffer.from([mode])); put(ctx + 48, 2); put(ctx + 56, 0); o.call(0x604ba774, { a0: ctx }); const b = o.read(out + 88, 18); return Array.from({ length: 9 }, (_, i) => b.readInt16LE(2 * i)); };
    let on = 0; const label = () => o.read(CAD + 0x32, 14).toString('latin1').replace(/\0.*$/, '');
    assert.equal(label(), 'IR Swap (Off)', 'off at the start');
    const press = () => { o.do('rec', 'wait:200'); on ^= 1; assert.equal(label(), `IR Swap (${on ? 'On' : 'Off'})`, 'the menu text follows'); }, refresh = (v) => o.write(CAD + 0x17, Buffer.from([v])), left = () => o.read(CAD + 0x17, 1)[0];
    o.do('SET:48=2357');
    for (const mode of [2, 104]) {                          // Natural, and a look
      refresh(0); for (let i = 0; i < 3; i++) frame(mode);
      const plain = frame(mode); let swapped;
      for (let round = 0; round < 2; round++) {
        press(); swapped = frame(mode); assert.notDeepEqual(swapped, plain, `mode ${mode}: the press changes live view`);
        for (let i = 2; i <= 12; i++) assert.deepEqual(frame(mode), swapped, `mode ${mode}: frame ${i} after the press`);
        refresh(8); for (let i = 1; i <= 12; i++) assert.deepEqual(frame(mode), swapped, `mode ${mode}: frame ${i} after a change on the settings page`); assert.equal(left(), 0, 'the counter still runs out');
        press(); for (let i = 1; i <= 12; i++) assert.deepEqual(frame(mode), plain, `mode ${mode}: frame ${i} after the second press`);
        refresh(7); for (let i = 1; i <= 12; i++) assert.deepEqual(frame(mode), plain, `mode ${mode}: a change on the settings page does not swap, frame ${i}`);
      }
      if (mode === 2) assert.deepEqual(swapped, plain.map((_, i) => plain[[2, 1, 0, 5, 4, 3, 8, 7, 6][i]]), 'red and blue change places');
    }
    /* the menu shows it: Custom Menu B, Button Function, first button and its list */
    o.do('SET:47=2357', 'menu', 'left', 'down*3', 'right', 'down', 'right'); o.do('right'); o.shot('row_off'); o.do('right'); o.shot('list_off');
    o.do('s1', 'wait:300'); press(); o.do('menu', 'wait:300', 'right'); o.shot('row_on'); o.do('right'); o.shot('list_on');
    o.close(); return 'one press swaps red and blue in every following frame, the next press swaps back; changes on the settings page leave it alone (Natural and a look)';
  },
  noise: async (n) => {                                     // the photo's own record, filled by the camera at the shutter
    const o = await open(n), pm = o.prop(0x9481), nf = o.prop(0x9719), rec = (look, v) => o.write(o.u32(CAD) + 64 * look + 24, Buffer.from([v])), CALL = 0x602371f9, s8 = (v) => Buffer.from([v & 255]);
    const site = o.read(CALL, 7); assert.equal(site[0], 0xdd); assert.equal((CALL + site.readInt32LE(1)) >>> 0, o.sym.nf_get);
    const ask = () => { const r = parseInt(o.call(o.sym.nf_get, { d0: 0x9719, d1: 0, a0: 0, d2: 0x1234 }).regs.d0); return (r << 24) >> 24; };
    for (const cam of [-2, -1, 0, 1]) { o.write(nf, s8(cam));
      o.write(pm, '68'); for (const [v, want] of [[1, -2], [2, -1], [3, 0], [4, cam], [5, cam], [7, cam]]) { o.setWord(0, false, word1({ noise: v })); assert.equal(ask(), want, `setting ${v}, camera ${cam}`); }
      o.setWord(0); for (const [v, want] of [[0, cam], [1, -1], [2, -2], [3, -2], [5, -2], [6, 0], [7, cam], [255, cam]]) { rec(5, v); assert.equal(ask(), want, `look ${v}, camera ${cam}`); } rec(5, 0);
      o.setWord(0, false, word1({ noise: 1 })); for (const m of ['02', '09', '01', '7b']) { o.write(pm, m); assert.equal(ask(), cam, `picture mode ${m} is not a look`); }
      o.write(pm, '68'); o.setWord(0, true, word1({ noise: 1 })); assert.equal(ask(), cam, 'a block that is not ours'); o.write(CAD + 4, '00'); o.setWord(0, false, word1({ noise: 1 })); assert.equal(ask(), cam, 'no LOOKS.BIN'); o.write(CAD + 4, '01'); }
    /* the whole routine that fills a photo's record; the emulator's own photos use a ready-made one */
    const R = parseInt(o.call(0x6022e4a7, { d0: 0 }, { frame: [0, 20] }).regs.a0), fill = (m, v) => { o.write(pm, m); o.setWord(0, false, word1({ noise: v })); o.write(R + 18462, '55'); o.call(0x602370a5, { d0: 0 }, { frame: [0xb0, 16], limit: 200000000 }); return o.read(R + 18462, 1).readInt8(0); };
    o.write(nf, '01'); const got = [fill('68', 1), fill('68', 2), fill('68', 3), fill('68', 4), fill('02', 1)]; assert.deepEqual(got, [-2, -1, 0, 1, 1]); o.close();
    return 'Off, Low, Std and Camera, and what each look asks for, reach the photo\'s record; stock modes, Color Creator and a camera without LOOKS.BIN keep the camera\'s setting';
  },
  photo_name: async (n) => {                                // the look's name in a photo's own record, made by the camera's routines
    /* the emulator's own photo files come from the power-on template and never run this per-photo routine: they cannot show it */
    const o = await open(n), pm = o.prop(0x9481), out = [], rec = 0x60dc0000; /* free memory: the camera's malloc gives 16384 bytes at the most */ o.write(rec, Buffer.alloc(20480)); o.call(0x6050e74b, {}, { frame: [0, 4] });
    const text = (a, len) => o.read(rec + a, len).toString('latin1').replace(/\0/g, '').trim();
    const take = (look, selected = '02') => { o.write(pm, selected); o.call(0x6050e774, { a0: rec }, { frame: [0, 0] }); o.write(rec + 19175, Buffer.from([look])); o.call(0x6051000e, { a0: rec }, { limit: 200000000 }); const r = [text(1448, 32), text(2196, 117)]; assert.equal(o.read(rec + 2188, 8).toString('hex'), '0'.repeat(16)); out.push(r[1] || '-'); return r; };
    const none = ['OLYMPUS DIGITAL CAMERA', ''];
    assert.deepEqual(take(0), none, 'no look'); assert.deepEqual(take(KODACHROME), ['Kodachrome 64', 'Caduceus Kodachrome 64']);
    assert.deepEqual(take(TRI_X, '68'), ['Tri-X 400', 'Caduceus Tri-X 400'], 'the look of the photo, not the one selected now');
    assert.deepEqual(take(0, '68'), none, 'an in-camera edit'); assert.deepEqual(take(33), none, 'more than there are'); assert.deepEqual(take(255), none);
    o.write(CAD + 4, '00'); assert.deepEqual(take(KODACHROME), none, 'LOOKS.BIN not loaded'); o.close(); return out.join(', ');
  },
  play_name: async (n) => {                                 // the look's name on the playback information screen
    const o = await open(n), PN = o.sym.play_name_state, TEXT = 0x60dc0000, F0 = { frame: [0, 0] };
    o.do('s1', 's2', 'wait:1500', 'play', 'wait:1500'); const pn = () => [o.u32(PN), o.u32(PN + 4)], slot = (i) => o.read(PN + 16 + 32 * i, 32).toString('utf16le').replace(/\0.*$/, '');
    /* the camera's tag reader is replaced by one that reads the test's text; the emulator's playback has no EXIF data */
    const reader = o.read(0x602d2911, 32); o.write(0x602d2911, 'fcd10000dc60' + 'f041' + '60' + '00' + 'dff038');
    const photo = (t) => { o.write(TEXT, Buffer.concat([Buffer.from('ASCII\0\0\0' + t, 'latin1'), Buffer.alloc(140)]).subarray(0, 140)); o.call(o.sym.play_name_read, {}, F0); return o.u32(PN); };
    assert.equal(photo('Caduceus Kodachrome 64'.padEnd(117)), 0xca01); assert.equal(slot(0), 'Kodachrome 64');
    assert.equal(photo(' '.repeat(117)), 0, 'a photo without a look'); assert.equal(photo(''), 0); assert.equal(photo('Caduceus '.padEnd(117)), 0); assert.equal(photo('Caducous Velvia 50'), 0);
    assert.equal(photo('Caduceus Velvia 50'.padEnd(117)), 0xca02); assert.equal(photo('Caduceus Kodachrome 64'.padEnd(117)), 0xca01, 'the same name keeps its slot');
    assert.equal(photo('Caduceus ' + 'ABCDEFGHIJKLMNOPQRS'), 0xca03); assert.equal(slot(2), 'ABCDEFGHIJKLMNO', '15 characters at most');
    for (let i = 0; i < 6; i++) assert.equal(photo(`Caduceus Look ${i}`), 0xca01 + (3 + i) % 8); assert.equal(photo('Caduceus Kodachrome 64'), 0xca02, 'the oldest slot is used again');
    o.write(0x602d2911, reader);
    /* the mark on its way: into the answer next to the picture mode, out of it on the screen's side */
    const back = o.read(0x608a3dda, 6); o.write(0x608a3dda, 'f8bccaf0fccb'); for (const m of [0xca02, 0]) { o.write(PN, m ? '02ca0000' : '00000000'); assert.equal(parseInt(o.call(0x608a3dd4, {}, F0).regs.d0) & 0xffff, m); assert.equal(o.u32(PN), 0, 'used once'); } o.write(0x608a3dda, back);
    const res = o.read(0x6068695c, 2); o.write(0x6068695c, 'f0fc');
    for (const [m, want] of [[0xca01, 0x7c01], [0xca08, 0x7c08], [0xca09, 0], [0xca00, 0], [0, 0], [0xffff, 0]]) { const a = Buffer.alloc(128); a.writeUInt16LE(m, 122); a.writeUInt32LE(6, 124); o.write(TEXT, a); const r = o.call(0x60686957, { a3: TEXT, d3: 0x1000 }, F0).regs; assert.deepEqual([parseInt(r.d0), parseInt(r.a0), pn()[1]], [6, 100, want]); }
    o.write(0x6068695c, res);
    /* the screen: stock text without a mark, the look's name with it */
    /* (252,sp) = "taken with a camera of this maker", empty in the emulator: without it the screen leaves the field blank */
    const asked = async (word) => { o.write(PN + 4, word); globalThis.ATSTOP = (r) => { o.write(parseInt(r.stopped.regs.sp) + 252, '01000000'); o.write(PN + 4, word); return 'resume'; };
      const at = hits.length; o.ok('break:0x60958e0a'); o.ok(`trace:0x60946549,${h(o.sym.osd_str_resolve)},0x60958e0f`); o.do('info', 'wait:800'); o.shot(word); o.ok('break:off'); o.ok('trace:off'); o.do('info*5', 'wait:800'); if (process.env.DBG) console.log(word, o.hits.slice(at).map((x) => h(x.pc) + ':' + x.regs.d0).join(' ')); return o.hits.slice(at).map((x) => parseInt(x.regs.d0) & 0xffff); };
    const hits = o.hits, look = await asked('027c0000'), stock = await asked('b1060000'); globalThis.ATSTOP = undefined;
    assert.ok(look.includes(0x7c02) && !look.includes(0x6b1), `texts asked for: ${look.map(h)}`); assert.ok(stock.includes(0x6b1) && !stock.includes(0x7c02), `texts asked for: ${stock.map(h)}`); o.close();
    return 'the name is read from the photo, kept in one of 8 slots, carried with the picture mode and shown on the information screen';
  },
  split: async (n) => {                                     // split toning in the camera's own curves for red, green and blue
    const names = JSON.parse(run('python3', ['-c', `import sys,json;sys.path.insert(0,'port/scripts')
import make_starter_looks as s
print(json.dumps([[l['name'],l.get('split')] for l in s.STARTER_LOOKS]))`]).stdout);
    const WHEEL = [[7, 7, -57], [26, -4, -47], [37, -12, -33], [43, -18, -18], [39, -26, 29], [17, -19, 53], [-11, -5, 56], [-33, 9, 39], [-43, 18, 18], [-45, 24, -5], [-36, 25, -36], [-13, 17, -55]];
    const bend = (src, q) => [0, 1, 2].map((c) => { let max = 0; return src.map((t) => { const r = 1023 - t, ws = ((t * r >> 10) * r) >> 10, wh = ((t * t >> 10) * r) >> 10;
      const v = t + ((WHEEL[q.sh_color][c] * q.sh * ws + WHEEL[q.hl_color][c] * q.hl * wh) >> 8); return max = Math.min(1023, Math.max(max, v)); }); });
    for (const looks of [true, false]) {
      const o = await open(`${n}_${looks}`, { looks }), pm = o.prop(0x9481), alloc = (size) => { const p = parseInt(o.call(0x600233df, { d0: size }).regs.a0); o.write(p, Buffer.alloc(size)); return p; };
      const ctx = alloc(256), inp = alloc(4096), out = alloc(16384), per = alloc(16384), ce = alloc(16384), put = (a, v) => { const b = Buffer.alloc(4); b.writeUInt32LE(v >>> 0, 0); o.write(a, b); };
      for (const [at, v] of [[4, inp], [8, ce], [12, out], [16, out + 5212], [52, per]]) put(ctx + at, v);
      /* one development with the stock routine: the three curves as they go to the hardware, 10 bits each in a word, and whether they are sent */
      const develop = (mode, dirty, key = 2) => { o.write(pm, Buffer.from([mode])); put(ctx + 48, key); put(ctx + 56, dirty); put(ctx + 100, 0xffffffff); o.call(0x604ba774, { a0: ctx });
        const at = o.u32(out + 1052) || o.u32(out + 1056), w = o.read(at, 1024); return { rgb: [0, 10, 20].map((sh) => Array.from({ length: 256 }, (_, i) => w.readUInt32LE(4 * i) >>> sh & 1023)), sent: o.u32(ctx + 100) }; };
      const stock = develop(2, 0xffffffff); assert.deepEqual(stock.rgb[0], stock.rgb[1]); assert.deepEqual(stock.rgb[0], stock.rgb[2]); assert.ok(stock.rgb[0][255] > 900, 'a real curve');
      const base = stock.rgb[0], SLOT = [...Array(10).keys()].map((i) => 100 + i).concat(119, 120, 121, 122), sent = [], first = {};
      for (const pass of [0, 1]) for (const [i, m] of SLOT.entries()) {                    // the change of look alone must be enough, as in live view
        const want = looks && names[i][1] ? bend(base, names[i][1]) : [base, base, base], a = develop(m, 0); sent.push(a.sent);
        if (looks && names[i][1]) {                                                      // our curves exactly; the camera's adaptive step comes after them and moves them by a little
          const set = o.sym.split_state + 8 + 1544 * o.u32(o.sym.split_state), u16s = (at) => { const q = o.read(at, 512); return Array.from({ length: 256 }, (_, k) => q.readUInt16LE(2 * k)); };
          assert.deepEqual([0, 1, 2].map((c) => u16s(set + 8 + 512 * c)), bend(u16s(o.u32(set)), names[i][1]), names[i][0]); }
        const near = (rgb) => assert.ok(rgb.every((c, q) => c.every((v, k) => Math.abs(v - want[q][k]) <= (want[q] === base ? 0 : 16))), `${names[i][0]}, pass ${pass}: ${rgb.map((c, q) => Math.max(...c.map((v, k) => Math.abs(v - want[q][k]))))}`);
        near(a.rgb); assert.deepEqual(develop(m, 0).rgb, a.rgb, 'and stay'); assert.deepEqual(develop(m, 0xffffffff).rgb, a.rgb, 'half press'); (first[m] ??= a.rgb) && assert.deepEqual(a.rgb, first[m], 'the same on return');
        for (const c of a.rgb) c.forEach((v, k) => assert.ok(!k || v >= c[k - 1], 'never falling')); }
      if (looks) { assert.equal(develop(105, 0, 0x01010065).rgb[0].join(), develop(105, 0, 0x01010065).rgb[2].join(), 'a stock ART effect'); const b = o.u32(o.sym.split_state + 4); for (let i = 0; i < 5; i++) develop(105, 0); assert.ok(o.u32(o.sym.split_state + 4) - b <= 1, 'curves are made once, not in each picture'); }
      if (process.env.DBG) console.log(looks, sent.map(h).join(' ')); assert.deepEqual(develop(2, 0).rgb, stock.rgb, 'Natural is as before'); o.close();
    }
    return 'for all 14 looks red, green and blue get exactly the wanted curves, at once after a change of look; stock curves without split toning, for stock effects and without LOOKS.BIN';
  },
  screenshot: async (n) => {                                // the button function, chosen in the menu, on every kind of screen
    const o = await open(n), files = () => (o.ok('card-ls').card ?? []).map((f) => f.path).filter((f) => /^SHOT/.test(f)); let seq = 0;
    const same = (t, lent) => { const i = seq++; o.shot(t); const mine = path.join(TMP, `${n}_file${i}.png`); o.ok(`card-get:SHOT${String(i).padStart(4, '0')}.PNG=${mine}`); const a = png(mine), b = png(path.join(TMP, `${n}_${String(o.shots).padStart(2, '0')}_${t}.png`));
      /* where nothing is drawn the emulator shows its stand-in for the live picture, 11 of 255 */
      assert.deepEqual([a.w, a.h, b.w, b.h], [720, 480, 720, 480]); let worst = 0, bright = 0, lit = 0; for (let k = 0; k < a.px.length; k++) { const x = (k / 3 | 0) % 720, y = k / 2160 | 0; if (t !== 'button_menu' && x < 90 && y > 190 && y < 270) continue; /* ISO LOW blinks */
        if (t === 'information' && b.px[k - k % 3] === 0 && b.px[k - k % 3 + 1] === 0 && b.px[k - k % 3 + 2] === 254 && a.px[k] <= 11) continue; /* the display's own blue warning on the black photo is in no layer */ const d = Math.abs(a.px[k] - b.px[k]); worst = Math.max(worst, d); if (a.px[k] > 128) { lit++; bright = Math.max(bright, d); } }
      assert.ok(worst <= 11 && bright <= 6 && lit > 3000, `${t}: differs by ${worst}, bright values by ${bright}, ${lit} of them`); const st = shotState(o); assert.deepEqual([st.busy, st.written, st.result, st.lent], [0, i + 1, 0, lent], t); assert.equal(o.u32(POOL + 4), 0, 'the borrowed block is given back'); };
    const get = (sid) => o.ok(`setting:${sid}`).setting.value;
    o.do('s1', 'rec', 'wait:1500'); assert.deepEqual(files(), [], 'nothing before it is chosen'); o.do('rec', 'wait:1000', 's1', 'wait:500');
    o.do('menu', 'down*3', 'right', 'down', 'right*2', 'wait:300'); o.shot('rows'); o.do('down*3', 'right', 'wait:300'); const was = get(48);
    assert.equal(was, 44); o.do('up*3', 'wait:200'); o.shot('chosen'); o.do('ok', 'wait:300'); assert.equal(get(48), 0x3bf);
    o.do('rec', 'wait:3000'); same('button_menu', 1);
    o.do('menu', 'wait:200', 'menu', 'wait:200', 'menu', 'wait:200', 's1', 'wait:9000'); const gui = o.ok('wait:10').gui; o.do('rec', 'wait:3000'); same('live_view', 1); assert.equal(o.ok('wait:10').gui, gui, 'the button does nothing else');
    o.do('s1', 's2', 'wait:1500', 'play', 'wait:1500', 'rec', 'wait:3000');
    /* only in the emulator: a 4:3 photo's window is 640 of 720 wide, which our code takes for another display (12). On the camera it is saved (user, 2026-12-27) */
    { const q = shotState(o); assert.deepEqual([q.busy, q.written, q.result, files().length], [0, seq, 12, seq], 'playback: nothing is saved'); }
    o.do('info', 'wait:800', 'rec', 'wait:3000'); same('information', 0);
    /* every other button that can be chosen takes the event out as well; the arrow buttons cannot be chosen */
    o.do('s1', 'wait:800'); const KEYS = [[47, 0x0b], [49, 0x1209], [571, 0x1224], [572, 0x1225], [56, 0x2202]], key = (e) => parseInt(o.call(o.sym.shot_key, { d0: e }, { frame: [0, 0] }).regs.d0);
    for (const [sid, code] of KEYS) { const old = get(sid); assert.equal(key(0x02010000 + code), 0, `${sid} as it was`); o.do(`SET:${sid}=959`); assert.equal(get(sid), 0x3bf); assert.equal(key(0x02010000 + code), 1, `${sid}`); o.do(`SET:${sid}=${old}`); }
    const choices = (rec) => { const at = 0x6038ff24 + 20 * rec, b = o.read(o.u32(at + 4), o.u32(at + 12) & 0xffff); return Array.from({ length: b.length / 2 }, (_, k) => b.readUInt16LE(2 * k)); };
    assert.ok(choices(158).includes(0x3bf)); for (const rec of [161, 162]) assert.ok(!choices(rec).includes(0x3bf), 'arrow buttons');
    assert.equal(files().length, 3); o.do('SET:572=959', 'wait:9000', 'delete', 'wait:3000'); same('delete', 1); o.close();
    return 'chosen in the menu for the movie button; live view, menu and the information screen of playback are saved as shown, playback without information is not (only in the emulator); Fn1-3, Delete and L-Fn too, not the arrow buttons';
  },
  shot_rules: async (n) => {                                // a live picture, the viewfinder, and when nothing may be written
    const o = await open(n, { files: [0, 1, 2, 3, 4, 5, 6].map((i) => `SHOT000${i}.PNG`) }), F0 = { frame: [0, 0] }, st = () => shotState(o), REG = 0x60dc0000, IMG = 0xbe47d3c0, LINE = 3840, put = (a, v, size = 4) => { const b = Buffer.alloc(size); b.writeUIntLE(v >>> 0, 0, size); o.write(a, b); };
    /* The emulator has no picture layers and its display registers cannot be written: our code is pointed at a copy of them in memory */
    const from = 0x60db3840, code = o.read(from, 0x1f00); let moved = 0; for (let k = 0; k + 4 <= code.length; k++) { const v = code.readUInt32LE(k); if (v >= 0x9c000030 && v < 0x9c002000) { code.writeUInt32LE(v - 0x9c000000 + REG, k); moved++; } } assert.ok(moved >= 5, `${moved} registers`);
    o.write(REG, Buffer.alloc(0x2000)); for (const at of [0x30, 0x50, 0x54, 0xa4, 0xa8, 0xac, 0xb0, 0xb4, 0xb8, 0x114, 0x118, 0x194, 0x198, 0x2e0, 0x2e4, 0x2e8]) put(REG + at, o.u32(0x9c000000 + at)); o.write(from, code);
    const clamp = (v) => Math.max(0, Math.min(255, v)), yuv = (x, y) => [(x * 3 + y) & 255, 64 + (x >> 4) % 128, 64 + (y >> 2) % 128], rgb = (x, y) => { const Y = yuv(x, y)[0], [, u, v] = yuv(x & ~1, y); return [Y + 1.402 * (v - 128), Y - 0.344136 * (u - 128) - 0.714136 * (v - 128), Y + 1.772 * (u - 128)].map((q) => clamp(q)); };
    const picture = (at, w, hh) => { for (let y = 0; y < hh; y++) { const b = Buffer.alloc(2 * w); for (let x = 0; x < w; x += 2) { const [y0, u, v] = yuv(x, y); b.set([y0, u, yuv(x + 1, y)[0], v], 2 * x); } o.write(at + LINE * y, b); } };
    let seq = 0; const take = (why, lent) => { o.do('rec', 'wait:4000'); const q = st(); assert.deepEqual([q.busy, q.written, q.result, q.lent], [0, ++seq, 0, lent], why); const f = path.join(TMP, `${n}_file${seq}.png`); o.ok(`card-get:SHOT${String(seq + 6).padStart(4, '0')}.PNG=${f}`); return png(f); };
    const none = (why, result) => { o.do('rec', 'wait:3000'); const q = st(); assert.deepEqual([q.busy, q.written], [0, seq], why); if (result !== undefined) assert.equal(q.result, result, why); assert.equal(o.ok('card-ls').card.filter((f) => /^SHOT/.test(f.path)).length, seq + 7, `${why}: no file left`); assert.equal(o.u32(POOL + 4), 0); };
    o.do('SET:48=959', 's1', 'wait:300'); picture(IMG, 1024, 768); put(REG + 0x1c38, IMG & 0x3fffffff); put(REG + 0x30, 0x27);
    const HIDE = 0x615e6ddc, check = (p, w, hh, x0 = 0, y0 = 0, x1 = w, y1 = hh) => { let worst = 0; for (let y = y0; y < y1; y += 3) for (let x = x0; x < x1; x++) { const want = rgb(x - x0, y - y0); for (let c = 0; c < 3; c++) worst = Math.max(worst, Math.abs(p.px[3 * (y * w + x) + c] - want[c])); } assert.ok(worst <= 1.6, `colors differ by ${worst}`); };
    /* SHOT0000 to SHOT0006 are on the card already */
    const icons = (p) => { let c = 0; for (let y = 0; y < p.h; y += 3) for (let x = 0; x < p.w; x++) c += Math.abs(p.px[3 * (y * p.w + x)] - rgb(x, y)[0]) > 8; return c; }, finder = () => { put(0xa1c19fb8, 6); put(REG + 0xa4, 1024); put(REG + 0xa8, 768); put(REG + 0xac, 768); }, lcd = () => { put(0xa1c19fb8, 1); put(REG + 0xa4, 0x1e02d0); put(REG + 0xa8, 0x80008); put(REG + 0xac, 0x1e0); };
    const one = take('icons over the picture', 1); assert.deepEqual([one.w, one.h], [720, 480]); assert.ok(icons(one) > 2000); finder(); const two = take('viewfinder with icons', 1); assert.deepEqual([two.w, two.h], [1024, 768]); assert.ok(icons(two) > 2000); lcd(); put(HIDE, 0x111, 2);
    check(take('picture', 1), 720, 480);
    put(POOL + 4, 1); check(take('a photo holds the block: straight from the display', 0), 720, 480); put(POOL + 4, 0);
    /* the second picture layer has a window of its own (color wheel) */
    put(REG + 0x30, 0x37); put(REG + 0x1c3c, IMG & 0x3fffffff); put(REG + 0xb0, (30 + 100) << 16 | 320); put(REG + 0xb4, (8 + 60) << 16 | 308); put(REG + 0xb8, 240); { const p = take('second layer', 1); check(p, 720, 480, 100, 60, 420, 300); assert.deepEqual([...p.px.subarray(0, 3)].map((v, c) => Math.abs(v - rgb(0, 0)[c]) <= 1.6), [true, true, true]); } put(REG + 0x30, 0x27);
    finder(); { const p = take('viewfinder', 1); assert.deepEqual([p.w, p.h], [1024, 768]); check(p, 1024, 768); }
    put(0xa1c19fb8, 4); none('HDMI', 12); lcd();
    /* movie mode: the button stays the camera's */
    const TF = 0x60dc2000, key = (e) => parseInt(o.call(o.sym.shot_key, { d0: e }, F0).regs.d0); o.write(TF, Buffer.alloc(64)); put(TF + 8, 1); put(0xa1c1c3ec, TF); assert.equal(key(0x0200120a), 0, 'movie mode'); put(0xa1c1c3ec, 0); assert.equal(key(0x0201120a), 1); assert.equal(st().written, seq);
    o.do('card:out', 'wait:1500'); { const q = st().written; o.do('rec', 'wait:2000'); assert.deepEqual([st().written, st().result, st().busy], [q, 10, 0], 'no card'); } o.do('card:in', 'wait:3000', 's1', 'wait:500'); take('the card is back', 1);
    put(o.sym.shot_state + 8, 1); none('a USB cable was seen'); o.close();
    return 'picture colors, second layer, viewfinder size, numbering after files already there; nothing with HDMI, without a card, in movie mode or after a USB cable';
  },
  shot_sign: async (n) => {
    const { o, take, same, clean } = await signStudio(n);
    o.do('SET:48=959', 's1', 'wait:9000');
    for (const [why, lent, keys] of [['live', 1, []], ['info', 1, ['info']], ['info2', 1, ['info']], ['info3', 1, ['info']], ['info4', 1, ['info']], ['panel', 1, ['s1', 'ok']], ['menu', 1, ['ok', 'menu']], ['list', 1, ['right', 'down', 'right']], /* playback without information: nothing is saved there in the emulator, see screenshot */ ['play_info', 0, ['menu', 'menu', 'menu', 's1', 's2', 'wait:1500', 'play', 'wait:800', 'info']]]) {
      o.do(...keys, 'wait:800'); const r = take(why, lent); same(r, why); clean(r, why); assert.equal(r.gaps, 0, `${why}: missing in between`); assert.ok(r.blank <= 14, `${why}: gone ${r.blank * 5} ms too early`);
    }
    o.close(); return 'shows in live view, control panel, menus and playback, is not in the files, and leaves the screen as it was';
  },
  shot_sign_finder: async (n) => {
    const { o, take, same } = await signStudio(n, { device: 'evf' }); o.do('SET:48=959', 's1', 'wait:9000');
    /* the camera shows its menu on the monitor, also with the viewfinder on */
    for (const [why, keys, W, H] of [['live', [], 1024, 768], ['menu', ['menu'], 720, 480]]) { o.do(...keys, 'wait:800'); const r = take(why, 1, [W, H]), k = W === 720 ? 1 : 1.6; same(r, why); assert.equal(r.gaps, 0); assert.ok(r.first.x + 84 <= (W === 720 ? 720 : 640), 'inside the 640 columns the viewfinder shows');
      const x0 = Math.ceil(r.first.x * k) + 1, y0 = Math.ceil(r.first.y * k) + 1; let bad = 0; for (let y = y0; y < y0 + 20 * k; y++) for (let x = x0; x < x0 + 82 * k; x++) for (let c = 0; c < 3; c++) if (Math.abs(r.p.px[3 * (y * W + x) + c] - r.p.px[3 * (y0 * W + x0) + c]) > 2) bad++; assert.equal(bad, 0, `${why}: the sign is not in the file`); }
    o.close(); return 'shows in the viewfinder, inside its picture, and is not in the files';
  },
  shot_sign_moves: async (n) => {                           // other screens are opened while the file is written
    const { o, take, shown, layers, signs, vram } = await signStudio(n); o.do('SET:48=959', 's1', 'wait:9000');
    /* what the same screens leave in the two buffers without a screenshot */
    const walk = [['menu', 12], ['down', 20], ['menu', 28], ['info', 36]], seenOn = new Set();
    const r = take('moves', 1, [720, 480], 'rec', (turn) => { for (const [k, at] of walk) if (turn === at) { o.do(`${k}:down`, 'wait:5', `${k}:up`); } if (shown()) seenOn.add(o.u32(0xa1c1a070)); });
    if (process.env.DBG) console.log('gaps', r.gaps, 'seen', r.seen, 'buffers', seenOn.size);
    assert.equal(seenOn.size, 2, 'seen in both buffers'); assert.ok(r.gaps <= 6, `missing for ${r.gaps * 5} ms in all`);
    /* nothing of it stays: no two rows of the sign's colors where it was */
    o.do('wait:300'); layers().forEach((b, i) => { const a = b.subarray(r.first.y * 896); let ink = 0; for (let y = 0; y < 22; y++) for (let x = r.first.x; x < r.first.x + 84; x++) if (a[y * 896 + x] === (r.first.ink & 255)) ink++; assert.ok(ink < 40, `buffer ${i}: ${ink} points of the sign's ground left`); });
    o.shot('after'); o.close(); return 'comes back at once on every screen opened meanwhile, in both buffers, and nothing of it stays';
  },
  shot_sign_card: async (n) => {                            // when it goes, the card has the whole file
    const { o, take, vram } = await signStudio(n); o.do('SET:48=959', 's1', 'wait:9000'); const r = take('first', 1), a = (o.u32(0xa1c1a070) & 0x1fffffff | 0xa0000000) >>> 0;
    const word = a + (r.first.y + 0) * 896 + r.first.x, stops = []; let step = 0;
    globalThis.ATSTOP = () => step++ % 2 ? 'resume' : 'card-ls'; globalThis.ONRECORD = (rec) => { if (rec.token === 'card-ls') stops.push(rec.card.find((f) => /^SHOT0001/.test(f.path))?.size ?? null); };
    o.ok(`break:mem:${h(word)}:4:w`); o.do('rec:down'); for (let i = 0; i < 600 && shotState(o).written < 2; i++) o.do('wait:5'); o.do('rec:up', 'wait:600'); o.ok('break:off'); globalThis.ATSTOP = globalThis.ONRECORD = undefined;
    if (process.env.DBG) console.log('file size at each write of the sign', stops);
    const whole = o.ok('card-ls').card.find((f) => /^SHOT0001/.test(f.path)).size; assert.ok(whole > 1036800); assert.equal(stops.length, 2, 'drawn once, taken away once'); assert.deepEqual(stops, [null, whole]);
    o.close(); return 'no file yet when the sign appears; the whole file when it goes';
  },
  page: async (n) => {                                      // by key presses
    const o = await open(n); o.setWord(0);
    o.do('s1', 'menu', 'right', 'down*2', 'right', 'down*11'); o.shot('list'); o.do('right', 'wait:200'); o.shot('look');
    const L = (t) => `Look (${t})`, PLAIN = [L('Off'), L('Off'), L('Red'), L('Off'), L('Off'), L('Off'), L('Off'), L('Off'), L('Camera'), 'Off', L('Camera')];
    const first = o.lp(); assert.deepEqual([first[0], ...first.slice(1, 5), ...first.slice(9)], ['Kodachrome 64', ...PLAIN.slice(0, 4), ...PLAIN.slice(8)]); assert.equal(o.word(), 0); assert.equal(o.word1(), 0);
    const now = ROWS.map(() => 0), refresh = () => o.read(CAD + 0x17, 1)[0], stored = () => { const b = {}; ROWS.forEach(([, , k], i) => { if (k) b[k] = now[i]; }); return [now.slice(0, 3).some(Boolean) ? word(...now.slice(0, 3)) : 0, word1(b)]; };
    for (const [i, [name, values]] of ROWS.entries()) {
      o.do(i & 1 ? 'ok' : 'right', 'wait:200'); assert.deepEqual(o.values(), [name, `${values[0]}*`, ...values.slice(1)], 'the list, the present value marked'); o.shot(name.replace(' ', '_'));
      for (let v = 1; v < values.length; v++) {
        o.write(CAD + 0x17, '00'); o.do('down', v & 1 ? 'ok' : 'right', 'wait:200'); now[i] = v; assert.deepEqual(o.values(), [name, ...values.map((t, k) => t + (k === v ? '*' : ''))]);
        assert.deepEqual([o.word(), o.word1()], stored()); assert.deepEqual([o.u32(RAM_U + BLOCK + 24), o.u32(RAM_U + BLOCK + 28)], stored()); assert.equal(refresh(), 8, 'live view is asked to follow');
      }
      if (name === 'Border') o.shot('Border_end');
      o.do('up', 'ok', 'wait:200'); now[i] = values.length - 2; assert.deepEqual([o.word(), o.word1()], stored());
      o.do('menu', 'wait:200'); assert.equal(o.lp()[1 + i], values.at(-2), 'back on the page'); if (i === 5) o.shot('halfway'); if (i < ROWS.length - 1) o.do('down');
    }
    o.shot('page'); const SET = ROWS.map(([, v]) => v.at(-2)); assert.deepEqual(o.lp(), ['Kodachrome 64', ...SET]);
    o.do('menu', 'wait:200', 'down', 'right', 'wait:200'); o.shot('next'); assert.deepEqual(o.lp(), ['CineStill 800T', ...SET], 'one setting for all looks');
    o.do('right', 'wait:200', 'ok', 'wait:200'); now[0] = 0; assert.deepEqual([o.word(), o.word1()], stored(), 'back to Look'); o.do('menu', 'wait:200'); assert.deepEqual(o.lp(), ['CineStill 800T', 'Look (Low)', ...SET.slice(1)]);
    const b = o.read(RAM + BLOCK, 512), z = Buffer.from(b); z.writeUInt32LE(0, 20); assert.equal(b.readUInt32LE(20), zlib.crc32(z) >>> 0, 'block checksum'); assert.equal(b.toString('latin1', 32, 43), 'Helios 44-2'); assert.equal(b.readUInt32LE(64), 5800);
    /* a word of an earlier build stays; a second word with one wrong bit counts as never set */
    o.setWord(word(4, 2, 1), false, word1({ glow: 4 }) ^ 1); o.do('menu', 'wait:200', 'right', 'wait:200'); assert.deepEqual(o.lp().slice(1, 5), ['High', 'Low', 'Red', 'Look (Off)']); o.close();
    return 'RIGHT on a look opens its page of eleven rows; each opens the list of its values, OK takes one; each is stored next to the lens list and survives the others';
  },
  letters: async (n) => {                                   // V5 instead of ART 4
    const o = await open(n), TABLE = o.u32(0x615f3d14), BLIT = 0x60940748, buf = 0x60dc0000;
    const sets = [[44, 32, [0x5e3, 0x5e4, 0x5e5, 0x5e6, 0x5e7, 0x5e8, 0x5e9, 0x5ea, 0x5eb, 0x5ec, 0xa41, 0x63e, 0x9f, 0xa0]], [50, 38, [0x238, 0x239, 0x23a, 0x23b, 0x23c, 0x23d, 0x23e, 0x23f, 0x240, 0x241, 0x971, 0x2b0, 0x254, 0x255]],
      [64, 48, [0x227, 0x228, 0x229, 0x22a, 0x22b, 0x22c, 0x22d, 0x22e, 0x22f, 0x230, 0x96e, 0x2b1, 0x7b, 0x7c]], [54, 54, [0x4a4, 0x4a5, 0x4a6, 0x4a7, 0x4a8, 0x4a9, 0x4aa, 0x4ab, 0x4a3, 0x515, 0x93b, 0x6c4, 0x259, 0x25a]]];
    const WANT = ['P4', 'E1', 'G2', 'V5', 'K6', 'C8', 'SG', 'T4', 'HP', 'SO', 'GH', 'TO', 'NN', 'NC'];
    o.write(BLIT, 'dff05c');                                // no drawing: only what would be drawn. ret [d2,d3,a2,a3],92
    const draw = (id) => { const d0 = o.u32(o.sym.look_icon_state + 24); o.call(0x609406a5 - 0, { a0: buf, a1: TABLE + 4 * id, d0: 0, d1: 0 }, { frame: [0xf0, 40], stack: Array(24).fill(0) }); return o.u32(o.sym.look_icon_state + 24) - d0; };
    const picture = () => { const p = o.read(o.sym.look_icon_state, 28 + 5120), w = p.readUInt16LE(2), hh = p.readUInt16LE(4), d = p.subarray(28), rows = []; assert.deepEqual([p.readUInt16LE(0), p.readUInt16LE(6), p.readUInt16LE(8)], [10, 8, 1]);
      for (let y = 0; y < hh; y++) { let q = d.readUInt16LE(2 * y); const l = []; for (; d[q]; q += 2) { assert.ok(d[q] & 0x80); l.push(...Array(d[q] & 0x7f).fill(d[q + 1])); } assert.equal(l.length, w, 'row length'); rows.push(l); } return { w, h: hh, rows }; };
    const seen = new Map();
    for (const [w, hh, ids] of sets) for (const [i, id] of ids.entries()) {
      const e = o.u32(TABLE + 4 * id), q = o.read(e, 6); assert.deepEqual([q.readUInt16LE(2), q.readUInt16LE(4)], [w, hh], `symbol ${h(id)}`);
      assert.equal(draw(id), 1, `symbol ${h(id)}`); const p = picture(); assert.deepEqual([p.w, p.h], [w, hh]);
      const ink = p.rows.map((r) => r.map((v) => (v === (w === 54 ? 16 : 4) ? '#' : '.')).join('')).join('\n'), key = `${w} ${WANT[i]}`; for (const [k, v] of seen) if (k !== key) assert.notEqual(v, ink, `${k} and ${key} look the same`); seen.set(key, ink);
    }
    fs.writeFileSync(path.join(TMP, 'letters.txt'), [...seen].map(([k, v]) => `${k}\n${v}`).join('\n\n'));
    /* the rule for the letters, seen through the picture: names with the same letters give the same picture */
    const name = (t) => { const b = Buffer.alloc(16); b.write(t, 'latin1'); o.write(o.u32(CAD) + 64 + 48, b); return draw(0x5e3) ? picture().rows.flat().join() : null; };
    for (const [a, b] of [['Velvia 50', 'V5'], ['velvia  50', 'V5'], ['HP5 Plus', 'HP'], ['Acros', 'AC'], ['Tri-X 400', 'T4'], ['Teal & Orange', 'TE'], ['X', 'X '], ['A Look', 'AL'], ['No Name At All', 'NN'], ['Fifteen letterz', 'FL']]) assert.equal(name(a), name(b), `${a} = ${b}`);
    assert.equal(name('-bad'), null, 'a name that starts with a sign keeps the stock symbol');
    o.write(CAD + 7, '03'); assert.deepEqual([0x5e5, 0x5e6].map(draw), [1, 0], 'a place without a look'); o.write(CAD + 4, '00'); assert.equal(draw(0x5e3), 0, 'no looks'); o.write(CAD + 4, '01'); assert.equal(draw(0x237), 0, 'other symbols');
    const SIGN = 0x60db1ffc, sign = o.read(SIGN, 4); assert.equal(draw(0x5e4), 1); o.write(SIGN, 'ffffffff'); assert.equal(draw(0x5e4), 0, 'section 4 not loaded that far'); o.write(SIGN, sign); assert.equal(draw(0x5e4), 1); o.close();
    return 'all 56 ART symbols (menu, live view, large, dial badge) become the look\'s letters; empty places, other symbols, no LOOKS.BIN and missing code keep the stock symbol';
  },
  slots: async (n) => {                                     // every ART slot, on the page's own entry points
    const o = await open(n), at = 0x60dc0000;
    const choose = (i) => { o.write(at, '00000000'); o.call(o.sym.look_page_choose_cb + 4 * i, { a0: 0, a1: at, d0: at + 2 }, { frame: [0, 0] }); const b = o.read(at, 4); return [b.readUInt16LE(0), b.readUInt16LE(2)]; };
    const names = []; for (let i = 0; i < 14; i++) { assert.deepEqual(choose(i), [14, 0x2a]); names.push(o.lp()[0]); } assert.equal(names[4], 'Kodachrome 64'); assert.equal(new Set(names).size, 14);
    o.write(CAD + 7, '05'); for (let i = 0; i < 14; i++) assert.deepEqual(choose(i), [14, i < 5 ? 0x2a : 9 + i], `slot ${i + 1} of five looks`);
    o.write(CAD + 4, '00'); for (let i = 0; i < 14; i++) assert.deepEqual(choose(i), [14, 9 + i]);
    o.close(); return 'the page shows the right look for all 14 places; places without a look open the stock ART page';
  },
  refused: async (n) => {                                   // settings memory not as expected
    const o = await open(n, { settings: false }), before = o.read(RAM + BLOCK, 512);
    o.do('s1', 'menu', 'right', 'down*2', 'right', 'down*11', 'right', 'right', 'down', 'ok', 'wait:200'); o.shot('page');
    assert.deepEqual(o.values(), ['Grain - NOT SAVED', 'Look*', 'Off', 'Low', 'Med', 'High']); assert.equal(o.word1(), before.readUInt32LE(28)); assert.ok(o.read(RAM + BLOCK, 512).equals(before)); o.close();
    return 'nothing is written and the title says NOT SAVED';
  },
  no_file: async (n) => {                                   // without LOOKS.BIN: stock
    const o = await open(n, { looks: false }); o.do('s1', 'menu', 'right', 'down*2', 'right', 'down*11', 'right', 'wait:200'); o.shot('art');
    assert.deepEqual(o.lp(), [], 'our page was opened'); o.close(); return 'without LOOKS.BIN, RIGHT opens the stock ART filter page';
  },
  default_build: async (n) => {                             // the release target has grain but no page
    const o = await studio(n, { target: 'caduceus_both_full_ux' }), r = o.develop({ size: 7 }); assert.equal(r.seen, GRAINED); assert.equal(r.grain, 3);
    assert.equal(o.develop({ size: 7, look: KODACHROME }).seen, STOCK); o.close(); return 'the build without the lens list uses each look\'s own grain';
  },
};

const args = process.argv.slice(2);
if (args[0] === '--prepare') prepare();                     // build only; then --one CASE
else if (args[0] === '--one') console.log(`PASS ${args[1]}: ${await cases[args[1]](args[1])} (emulator-only)`);
else {
  prepare();
  const todo = args.length ? [...args] : Object.keys(cases); let bad = 0;
  await Promise.all(Array.from({ length: 4 }, async () => { while (todo.length) { const n = todo.shift();
    await new Promise((done) => { const p = spawn('node', [ME, '--one', n], { cwd: ROOT }); let o = ''; p.stdout.on('data', (d) => o += d); p.stderr.on('data', (d) => o += d);
      p.on('close', (rc) => { if (rc) { bad++; console.log(`FAIL ${n}\n${o.split('\n').filter((l) => /Error|test_look/.test(l)).slice(0, 5).join('\n').slice(0, 900)}`); } else process.stdout.write(o); done(); }); }); } }));
  console.log(bad ? `${bad} FAILED` : 'all look grain checks pass (emulator-only)'); process.exitCode = bad ? 1 : 0;
}
