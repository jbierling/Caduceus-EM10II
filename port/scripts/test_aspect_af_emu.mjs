#!/usr/bin/env node
/**
 * test_aspect_af_emu.mjs - moving the AF point in 65:24 (id 6) and 21:9 (id 7), GitHub issue 1.
 *   node port/scripts/test_aspect_af_emu.mjs [case ...]
 * Emulator-only. Uses build/precap_osd/edits.json as it is; without arguments every case runs in its own process. Screenshots:
 * tmp/aspect_af/. The emulator shows the point picker, not the camera's focusing.
 */
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';

const ME = fileURLToPath(import.meta.url), ROOT = path.resolve(path.dirname(ME), '../..'), TMP = path.join(ROOT, 'tmp/aspect_af');
const EDITS = path.join(ROOT, 'build/precap_osd/edits.json');
const LOOKED_UP = '0x609e4f53';                  // end of the shape's lookup; a3 = the picker: +54 its point (0..80), +76 1 = all points
const KEYS = ['left', 'right', 'up', 'down'], ALL = -1;

async function open(name, aspect, patch = [EDITS]) {
  const { openSession } = await import(path.join(ROOT, 'refs_om_emu/emu/host/session.mjs'));
  const s = await openSession({ model: 'E120', patch, say: () => {} });
  let picker = null;
  const o = {};
  o.do = (...ts) => { for (const t of ts) { const q = s.step(t); assert.ok(q.ok, `${name}: ${t}: ${(q.error ?? '').slice(0, 160)}`); for (const h of q.hits ?? []) picker = h.regs.a3; } };
  const read = (at, n) => { const q = s.step(`read:0x${(parseInt(picker, 16) + at).toString(16)}:${n}`); assert.ok(q.ok); return Buffer.from(q.hex, 'hex'); };
  o.raw = (at, n) => { const q = s.step(`read:0x${(at >>> 0).toString(16)}:${n}`); assert.ok(q.ok, q.error); return Buffer.from(q.hex, 'hex'); };
  o.call = (t) => { const q = s.step(t); assert.ok(q.ok, `${t}: ${q.error}`); return q; };
  o.point = () => (read(76, 4).readUInt32LE(0) === 1 ? ALL : read(54, 2).readUInt16LE(0));
  o.shot = (t) => { const f = path.join(TMP, `${name}_${t}.png`); o.do(`shot:${f}`); return f; };
  o.close = () => { const q = s.close(); assert.ok(q.ok, `${name}: ${JSON.stringify(q.errors).slice(0, 200)}`); };
  o.do('wait:1500', `SET:270=${aspect}`, 'wait:300', `trace:${LOOKED_UP}`);
  return o;
}
const row = (p) => Math.floor(p / 9), inside = (p, what) => assert.ok(p === ALL || row(p) >= 2 && row(p) <= 6, `${what}: point ${p}, row ${row(p)}`);

/* in live view only the left key opens the picker */
async function walk(name, aspect, then, patch) {
  const o = await open(`${name}_${then}`, aspect, patch), seen = [];
  for (const k of ['left', then, then, then, then, then, then, ...KEYS.flatMap((d) => [d, d, d])]) { o.do(k, 'wait:100'); seen.push(o.point()); }
  o.close(); return seen;
}
const wide = (aspect, then) => async (n) => {
  const p = await walk(n, aspect, then); p.forEach((x, i) => inside(x, `step ${i}`)); assert.ok(new Set(p).size > 5, 'the point moves');
  return `19 arrow keys: no fault, the point stays in the middle five rows: ${p.join(' ')}`;
};
const same = (aspect) => async (n) => {
  for (const k of ['left', 'up']) assert.deepEqual(await walk(n, aspect, k), await walk(`${n}_stock`, aspect, k, []), k);
  return 'the same points as the stock firmware';
};
/* a point chosen in the top row in 4:3, then the wide shape */
const kept = (aspect) => async (n) => {
  const o = await open(n, 1);
  o.do('left', 'wait:200', 'left', 'left'); for (let i = 0; i < 9 && row(o.point()) !== 0; i++) o.do('up', 'wait:100');
  assert.equal(row(o.point()), 0, 'top row in 4:3');
  o.do('ok', 'wait:800', `SET:270=${aspect}`, 'wait:500', 'left', 'wait:300'); inside(o.point(), 'after the change');
  for (const k of ['up', 'up', 'left']) { o.do(k, 'wait:200'); assert.notEqual(o.point(), ALL); inside(o.point(), k); }
  o.shot('box'); o.close(); return 'after a point outside the picture the next ones are inside it';
};
/* a screenshot's pixels (8 bits, RGB or RGBA) */
function png(file) {
  const d = fs.readFileSync(file), idat = []; let w = 0, h = 0, ch = 0;
  for (let at = 8; at < d.length;) {
    const len = d.readUInt32BE(at), type = d.toString('latin1', at + 4, at + 8), b = d.subarray(at + 8, at + 8 + len);
    if (type === 'IHDR') { w = b.readUInt32BE(0); h = b.readUInt32BE(4); ch = { 2: 3, 6: 4 }[b[9]]; }
    if (type === 'IDAT') idat.push(b);
    at += 12 + len;
  }
  const z = zlib.inflateSync(Buffer.concat(idat)), st = w * ch, rows = [];
  for (let y = 0, prev = Buffer.alloc(st); y < h; y++) {
    const f = z[y * (st + 1)], cur = Buffer.from(z.subarray(y * (st + 1) + 1, (y + 1) * (st + 1)));
    for (let i = 0; i < st; i++) {
      const a = i < ch ? 0 : cur[i - ch], b = prev[i], c = i < ch ? 0 : prev[i - ch], q = a + b - c;
      const pa = Math.abs(q - a), pb = Math.abs(q - b), pc = Math.abs(q - c);
      cur[i] += [0, a, b, (a + b) >> 1, pa <= pb && pa <= pc ? a : pb <= pc ? b : c][f];
    }
    rows.push(prev = cur);
  }
  return { w, h, ch, rows };
}
/* The wide grid is the 16:9 one of the stock firmware without what is above line 133 and below line 346; nothing else changes.
   Shapes one after the other in one session, the wide one first and after others; both kinds of grid. */
const grid = (aspect) => async (n) => {
  const shots = async (name, list, patch) => {
    const o = await open(name, list[0], patch), out = [];
    for (const [i, a] of list.entries()) {
      o.do(`SET:270=${a}`, 'wait:500', 'left', 'wait:300'); while (o.point() === ALL) o.do('right', 'wait:200');
      const p = o.point(), one = o.shot(`${i}_${a}_one`); let k = 0;
      while (o.point() !== ALL) { assert.ok(k++ < 10, 'reaches all points'); o.do('up', 'wait:200'); }
      out.push({ a, p, one, all: o.shot(`${i}_${a}_all`) }); o.do('down', 'wait:200', 'ok', 'wait:800');
    }
    o.close(); return out;
  };
  const other = 13 - aspect, X = [100, 654];
  const mine = await shots(n, [aspect, 3, aspect, 4, other, 1]), stock = await shots(`${n}_stock`, [3, 4, 1], []);
  const lit = (f, y) => { const { ch, rows } = png(f); return rows[y].subarray(X[0] * ch, X[1] * ch); };
  const bg = lit(stock[0].one, 20);                             // a line above every grid
  const cut = (f) => { const { ch, rows } = png(f); const at = rows.map((r) => r.subarray(X[0] * ch, X[1] * ch)); return at.map((r) => !r.equals(bg)).reduce((a, on, y) => on ? [Math.min(a[0], y), Math.max(a[1], y)] : a, [999, 0]); };
  const spans = {};
  for (const m of mine) for (const kind of ['one', 'all']) {
    const [y0, y1] = cut(m[kind]), wide = m.a > 5 && m.a < 8;
    spans[`${m.a} ${kind}`] = `${y0}-${y1}`;
    if (wide) {
      assert.ok(y0 >= 130 && y0 <= 136 && y1 >= 343 && y1 <= 349, `${m.a} ${kind}: lines ${y0}..${y1}`);
      const s16 = png(stock[0].all), me = png(m.all);
      if (kind === 'all') for (let y = y0; y <= y1; y++) assert.ok(me.rows[y].equals(s16.rows[y]), `all points, line ${y}: as in 16:9`);
    } else assert.ok(y0 < 80 && y1 > 400, `${m.a} ${kind}: the whole grid, ${y0}..${y1}`);
  }
  return `the grid has five rows in 65:24 and 21:9 and all of them in the others, also in turn: ${JSON.stringify(spans)}`;
};
/* Every cut picture, made by the firmware and decoded: whole lines of the stock picture, as much gone above as below. */
async function pictures(n) {
  const { decode_bitmap } = await import(path.join(ROOT, 'refs_om_emu/emu/refs/osdfmt.mjs'));
  const LOOKUP = 0x6094650c, DASHED = [0xe21, 0xe14, 0xe1b, 0xe17, 0xc7a, 0xc7c, 0xc72, 0xc75, 0xfa8, 0xf9d], GREEN = [0xc31, 0xc51, 0xc44, 0xc62, 0xf86];
  const o = await open(n, 3); o.do('left', 'wait:300');
  const get = (id) => {
    const q = o.call(`call:0x${LOOKUP.toString(16)}:d0=${id},frame=0/0`), cell = Number((q.result ?? q.call ?? q).regs?.a0 ?? q.a0);
    const at = o.raw(cell, 4).readUInt32LE(0), hd = o.raw(at, 24), size = hd.readUInt32LE(12), from = hd.readUInt32LE(16), parts = [];
    for (let i = 0; i < size; i += 4096) parts.push(o.raw(from + i, Math.min(4096, size - i)));
    const [w, h, , px] = decode_bitmap(Buffer.concat(parts));
    assert.deepEqual([hd.readUInt16LE(2), hd.readUInt16LE(4)], [w, h], `${id.toString(16)}: header`);
    return { cell, w, h, rows: Array.from({ length: h }, (_, y) => Buffer.from(px.subarray(y * w, (y + 1) * w))) };
  };
  const ids = [...DASHED, ...GREEN, 0xe1f], before = ids.map(get);
  o.do('ok', 'wait:500', 'SET:270=6', 'wait:500', 'left', 'wait:300');
  ids.forEach((id, i) => {
    const a = before[i], b = get(id), name = id.toString(16);
    if (id === 0xe1f) return assert.equal(b.cell, a.cell, 'the 1:1 picture is left alone');
    assert.notEqual(a.cell, b.cell); assert.equal(b.w, a.w); const top = (a.h - b.h) / 2; assert.ok(Number.isInteger(top) && top > 30, `${name}: ${top}`);
    let empty = 0;
    b.rows.forEach((r, y) => { if (!r.equals(a.rows[y + top])) { assert.ok((y === 0 || y === b.h - 1) && r.every((v) => v === 0), `${name}: line ${y}`); empty++; } });
    assert.ok(empty <= 1);
    const again = get(id); assert.equal(again.cell, b.cell); assert.ok(again.rows.every((r, y) => r.equals(b.rows[y])));
  });
  o.do('ok', 'wait:500', 'SET:270=3', 'wait:500', 'left', 'wait:300'); ids.forEach((id, i) => assert.equal(get(id).cell, before[i].cell, 'back to the stock pictures'));
  o.close(); return `${ids.length - 1} pictures are whole lines of the camera's own ones, centred`;
}
/* in Video the grid is the movie's, whatever the photo shape was before */
async function video(n) {
  const shots = async (name, a, patch) => {
    const o = await open(name, a, patch); o.do('left', 'wait:200', 'ok', 'wait:500', 'switch:mode_dial=4', 'wait:3000', 'left', 'wait:300');
    const f = [o.shot('one')], p = [o.point()]; for (let i = 0; i < 6; i++) { o.do('up', 'wait:200'); p.push(o.point()); f.push(o.shot(i)); }
    o.close(); return { p, f };
  };
  const [a, b] = [await shots(n, 7), await shots(`${n}_stock`, 1, [])];
  assert.deepEqual(a.p, b.p); a.f.forEach((f, i) => assert.ok(fs.readFileSync(f).equals(fs.readFileSync(b.f[i])), `picture ${i}`));
  return 'Video after 21:9 looks and moves as in the stock firmware';
}
/* the crash log keeps the mdr of the code that was stopped */
async function crash_log(n) {
  const at = JSON.parse(fs.readFileSync(EDITS)).edits.find((x) => /^NMI crash dump/.test(x.why)).addr;
  const { openSession } = await import(path.join(ROOT, 'refs_om_emu/emu/host/session.mjs'));
  const s = await openSession({ model: 'E120', patch: [EDITS], say: () => {} });
  const ok = (t) => { const q = s.step(t); assert.ok(q.ok, `${n}: ${t}: ${q.error}`); return q; };
  ok('wait:300'); ok(`call:${at}:d0=0x11,d1=0x22,a1=0x33,mdr=0x609e546e,frame=0x0/0,stop=0x6006d990`);
  const b = Buffer.from(ok('read:0xa0000100:20').hex, 'hex');
  assert.equal(b.toString('latin1', 0, 4), 'CRSH'); assert.equal(b.readUInt32LE(16), 0x609e546e, 'mdr');
  s.close(); return 'mdr of the stopped code is kept';
}
const CASES = { ...Object.fromEntries([6, 7].flatMap((a) => KEYS.map((k) => [`wide_${a}_${k}`, wide(a, k)]))), same_1: same(1), same_3: same(3), same_4: same(4), same_9: same(9), kept_6: kept(6), kept_7: kept(7), grid_6: grid(6), grid_7: grid(7), pictures, video, crash_log };

fs.mkdirSync(TMP, { recursive: true });
const only = process.argv.slice(2);
if (only.length) for (const n of only) console.log(`- ${n}: PASS (emulator-only; ${await CASES[n](n)})`);
else {
  const run = (n) => new Promise((done) => { const p = spawn(process.execPath, [ME, n], { stdio: 'inherit' }); p.on('close', (c) => done(c === 0)); });
  const left = Object.keys(CASES); let bad = 0;
  await Promise.all([0, 1, 2, 3].map(async () => { while (left.length) if (!await run(left.shift())) bad++; }));
  if (bad) { console.log(`${bad} CASES FAILED`); process.exit(1); }
  console.log('ASPECT AF TESTS PASSED (emulator-only)');
}
