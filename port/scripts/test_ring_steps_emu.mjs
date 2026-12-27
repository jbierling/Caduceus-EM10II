/* The Panasonic ring feature's F-number steps: as in the stock firmware for every lens, the nearest step only while a
 * ring sets the aperture. emulator-only: the emulator has no lens with a ring, so the ring's state is written.
 *   node port/scripts/test_ring_steps_emu.mjs [edits.json]     (default: builds the release's modules) */
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..'), TMP = path.join(ROOT, 'tmp/ring_steps');
const STEPS = { third: [0x605ad4ed, 3], half: [0x605ad511, 2], full: [0x605ad531, 1] };
const MODE_GET = 0x6029946a;      // the camera's shooting-mode reader
const MODES = { P: [3, 1], A: [4, 2], S: [5, 3], M: [6, 4] };                 // setting 26, and what the reader says
const h = (x) => '0x' + (x >>> 0).toString(16);
fs.mkdirSync(TMP, { recursive: true });
let edits = process.argv[2];
if (!edits) {
  edits = path.join(ROOT, 'build/ring_steps/edits.json');
  const r = spawnSync('python3', ['port/scripts/build_em10ii.py', '--module', 'precap_osd', '--emit-edits', edits, '--verify-determinism'], { cwd: ROOT, encoding: 'utf8' });
  assert.equal(r.status, 0, r.stderr || r.stdout);
}
/* the feature's 20 bytes; their place moves with the parts before them */
const STATE = 0x40000000 + parseInt(JSON.parse(fs.readFileSync(edits)).edits.find((e) => /^Panapring uncached state/.test(e.why)).addr);
const { openSession } = await import(path.join(ROOT, 'refs_om_emu/emu/host/session.mjs'));

/* every edge between two steps, for both ways to round, and values in between */
const VALUES = [...new Set([-32768, -300, -1, 0, 1, 32767, ...Array.from({ length: 330 }, (_, i) => i * 11),
  ...[1, 2, 3].flatMap((k) => Array.from({ length: 40 }, (_, n) => [125, 250].flatMap((t) => [0, 1].map((d) => Math.floor((256 * n + t) / k) + d))).flat())])];
const model = (v, k, t) => { if (v < 0) return 0; let n = 0; while (v * k > 256 * n + t) n++; return n + 1; };

async function run(tag, patch, body) {
  const s = await openSession({ model: 'E120', patch, say: () => {} }), o = {};
  o.ok = (t) => { const q = s.step(t); assert.ok(q.ok, `${tag}: ${t}: ${q.error}`); return q; };
  o.call = (fn, regs = {}, frame = [0, 0]) => { const q = s.input({ type: 'debug', op: 'call', fn, regs, frame }); assert.ok(q.debug?.ok, `${tag}: ${h(fn)}: ${JSON.stringify(q).slice(0, 300)}`); return q.debug.regs; };
  /* all three routines, called as the camera does: call X,[d2,d3],8 */
  o.steps = () => Object.fromEntries(Object.entries(STEPS).map(([name, [fn]]) => [name, VALUES.map((v) => {
    const keep = { d2: 0x11112222, d3: 0x33334444, a1: 0x55556666, a2: 0x77778888, a3: 0x9999aaaa };
    const r = o.call(fn, { d0: v & 0xffff, ...keep }, [0xc0, 8]);
    for (const k of ['a1', 'a2', 'a3']) assert.equal(+r[k] >>> 0, keep[k], `${tag}: ${name}(${v}) changes ${k}`);
    return +r.d0 & 0xffff; })]));
  o.ok('wait:1500'); const out = await body(o); const q = s.close(); assert.ok(q.ok, `${tag}: ${JSON.stringify(q.errors)}`); return out;
}
const want = (t) => Object.fromEntries(Object.entries(STEPS).map(([name, [, k]]) => [name, VALUES.map((v) => model(v, k, t))]));
const DOWN = want(250), NEAREST = want(125);
assert.notDeepEqual(DOWN, NEAREST);

/* the F-number on the screen and in the photo */
const photo = (o, tag) => {
  o.ok('s1:down'); o.ok('wait:800'); o.ok(`shot:${path.join(TMP, `${tag}.png`)}`); o.ok('s2:down'); o.ok('wait:200'); o.ok('s2:up'); o.ok('s1:up'); o.ok('wait:2000');
  const p = JSON.stringify(o.ok('card-ls')).match(/DCIM[^"]*?\.JPG/g).sort().at(-1), f = path.join(TMP, `${tag}.jpg`); o.ok(`card-get:${p}=${f}`);
  const b = fs.readFileSync(f), at = b.indexOf('II*\0'), ifd = (off, tag) => { for (let i = 0, n = b.readUInt16LE(at + off); i < n; i++) { const e = at + off + 2 + 12 * i; if (b.readUInt16LE(e) === tag) return b.readUInt32LE(e + 8); } return null; };
  const v = at + ifd(ifd(b.readUInt32LE(at + 4), 0x8769), 0x829d); return b.readUInt32LE(v) / b.readUInt32LE(v + 4);
};
const stock = await run('stock', [], (o) => { const s = o.steps(); return { steps: s, f: photo(o, 'stock') }; });
assert.deepEqual(stock.steps, DOWN, 'what the test takes for the stock rounding');
await run('build', [edits], (o) => {
  assert.equal(o.ok(`read:${h(STATE)}:20`).hex, '00'.repeat(20)); assert.deepEqual(o.steps(), DOWN, 'no ring: as stock');
  assert.equal(photo(o, 'build'), stock.f, 'the photo\'s F-number'); console.log(`- no ring: PASS (all three step sizes as in the stock firmware; the photo says F${stock.f}, as stock)`);
  const ring = (av, valid) => { o.ok(`write:${h(STATE)}=${Buffer.from(Uint32Array.of(av, valid).buffer).toString('hex')}`); };
  for (const [m, [set, mode]] of Object.entries(MODES)) {
    o.ok(`SET:26=${set}`); assert.equal(+o.call(MODE_GET, {}, [0x80, 8]).d0, mode, `the camera is in ${m}`);
    ring(0x500, 1); assert.deepEqual(o.steps(), m === 'A' || m === 'M' ? NEAREST : DOWN, `ring in use, ${m}`);
    ring(0x8000, 1); assert.deepEqual(o.steps(), DOWN, `ring at A, ${m}`); ring(0x500, 0); assert.deepEqual(o.steps(), DOWN, `lens gone, ${m}`);
  }
  ring(0, 0); console.log('- ring: PASS (nearest step in A and M only; as stock in P and S, with the ring at A and after the lens is gone)');
});
console.log('all ring step checks pass (emulator-only)');
