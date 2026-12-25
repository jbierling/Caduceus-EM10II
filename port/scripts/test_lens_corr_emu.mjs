#!/usr/bin/env node
/**
 * test_lens_corr_emu.mjs - checks for the button function "Lens Correction" (feature_lens_corr, port/docs/lens_correction.md).
 *   node port/scripts/test_lens_corr_emu.mjs [case ...]
 * Emulator-only. Without arguments it builds once and runs every case in its own process. Screenshots: tmp/lens_corr/.
 * The emulator does not develop pictures: the camera's own routines are called directly with made-up shot records, and what they
 * hand to the picture hardware is compared. How live view and photos look can only be seen on a camera.
 */
import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ME = fileURLToPath(import.meta.url), ROOT = path.resolve(path.dirname(ME), '../..');
const TMP = path.join(ROOT, 'tmp/lens_corr'), EDITS = path.join(ROOT, 'build/lens_corr/edits.json');
const OFF = 0xa01c8f40, LABEL = 0x60db6801, IR = 0x6005ff97, LENS = 2395, IR_SWAP = 2357, SIDS = [47, 48, 49, 571, 56, 51, 53, 572];
const LENS_PTR = 0xa1c0004c, MOUNTED = 0xa1bffdb4, REC_LEN = 20004, ROUTINES = [[0x6015be22, 0x6015c1ee], [0x6015bde4, 0x6015c1ee], [0x6015be6d, 0x6015c846], [0x6015becd, 0x6015c846]];
const h = (x) => '0x' + (x >>> 0).toString(16);

async function open(name, patch = [EDITS], opts = {}) {
  const { openSession } = await import(path.join(ROOT, 'refs_om_emu/emu/host/session.mjs'));
  const s = await openSession({ model: 'E120', patch, say: () => {}, ...opts });
  const o = { shots: 0 };
  o.ok = (t) => { const q = s.step(t); assert.ok(q.ok, `${name}: ${t}: ${q.error}`); return q; };
  o.do = (...ts) => { for (const t of ts.flatMap((t) => { const m = /^(\w+)\*(\d+)$/.exec(t); return m ? Array(+m[2]).fill(m[1]) : [t]; })) o.ok(t); };
  o.read = (a, n) => Buffer.from(o.ok(`read:${h(a)}:${n}`).hex, 'hex');
  o.write = (a, hex) => o.ok(`write:${h(a)}=${hex}`);
  o.shot = (t) => o.ok(`shot:${path.join(TMP, `${name}_${String(++o.shots).padStart(2, '0')}_${t}.png`)}`);
  o.call = (fn, regs, x = {}) => { const q = s.input({ type: 'debug', op: 'call', fn, regs, ...x }); assert.ok(q.debug?.ok, `${name}: call ${h(fn)}: ${JSON.stringify(q).slice(0, 400)}`); return q.debug; };
  o.off = (v) => o.write(OFF, v ? '01' : '00');
  o.isOff = () => o.read(OFF, 1)[0];
  o.close = () => { const q = s.close(); assert.ok(q.ok, `${name}: ${JSON.stringify(q.errors)}`); };
  o.do('wait:1500'); o.write(0xa1c18044, 'ff');               // the emulator never sets "section loaded"
  return o;
}

/* a shot record with distortion (bits 0-2 = 3) and color fringe (bit 5) data */
const FLAGS = 0x23, DIST = [1.5, 0.25, -0.125, 1.0], FRINGE = [2, 3, 4, 5, 6, 7];
const floats = (v) => { const b = Buffer.alloc(4 * v.length); v.forEach((x, i) => b.writeFloatLE(x, 4 * i)); return b.toString('hex'); };
const record = (at) => [[`scratch+${at + 6162}`, FLAGS.toString(16)], [`scratch+${at + 6236}`, floats(DIST)], [`scratch+${at + 6256}`, floats(FRINGE)], [`scratch+${at + 6308}`, '0100'], [`scratch+${at + 6310}`, '02']];
/* what the developer is told: distortion on, fringe on, sharpness on, and the numbers */
const out = (hex) => { const b = Buffer.from(hex, 'hex'); return { dist: b[108], fringe: b[109], sharp: b[110], d: b.toString('hex', 0, 16), f: b.toString('hex', 32, 56) }; };
const ON = { dist: 1, fringe: 1, sharp: 1, d: floats(DIST), f: floats(FRINGE) }, GONE = { dist: 0, fringe: 0, sharp: 1, d: '00'.repeat(16), f: '00'.repeat(24) };
const photo = (o) => {
  const q = o.call(0x604f8077, { a0: 'scratch', a1: 'scratch+0x200' }, { scratch: 0x400 + REC_LEN, mem: [['scratch+188', '=scratch+0x400'], ...record(0x400)], read: [['scratch+0x200', 128], [`scratch+${0x400 + 6162}`, 1], [`scratch+${0x400 + 6236}`, 16], [`scratch+${0x400 + 6256}`, 24]] });
  assert.deepEqual(q.reads.slice(1).map((r) => r.hex), [FLAGS.toString(16), floats(DIST), floats(FRINGE)], 'the shot record stays as it was');
  return out(q.reads[0].hex);
};
const raw = (o) => {
  const q = o.call(0x604e374e, { a2: 'scratch', a3: 'scratch+0x200' }, { entry: 0x604e38d5, stops: [0x604e395f, 0x604e39dc], scratch: 0x200 + REC_LEN, mem: record(0x200), read: [['scratch', 128]] });
  assert.equal(q.end, 'stop'); return out(q.reads[0].hex);
};

/* The sign. device: tft = monitor, evf = viewfinder, whose picture has more pixels. The emulator runs one camera at a time */
async function sign(n, device, scale) {
  const seen = [];
  /* the same steps with the stock firmware and with the build, switch on and off: what differs on the screen */
  const run = async (tag, patch, press) => {
    const o = await open(`${n}_${tag}`, patch, { device }), f = [];
    const label = () => patch.length && o.read(LABEL, 16).toString('latin1').replace(/\0.*$/, '');
    o.do('SET:47=568'); if (patch.length) o.do(`SET:48=${LENS}`);
    if (press) { o.do('rec', 'wait:300'); assert.equal(o.isOff(), 1); assert.equal(label(), 'Lens Corr. (Off)'); }
    for (let i = 0; i < 4; i++) { o.do('info', 'wait:300'); f.push(o.shot(`info${i}`)); }
    for (let i = 0; i < 6; i++) o.do('menu', 'wait:300', 'menu', 'wait:500');
    f.push(o.shot('after_menu'));
    o.do('play', 'wait:500'); f.push(o.shot('play')); o.do('play', 'wait:500'); f.push(o.shot('after_play'));
    if (press) { o.do('rec', 'wait:300'); assert.equal(o.isOff(), 0); assert.equal(label(), 'Lens Corr. (On)'); f.push(o.shot('on_again')); }
    o.close(); return fs.readdirSync(TMP).filter((x) => x.startsWith(`${n}_${tag}_`)).sort().map((x) => path.join(TMP, x));
  };
  for (const x of fs.readdirSync(TMP)) if (x.startsWith(`${n}_`)) fs.rmSync(path.join(TMP, x));
  const stock = await run('stock', [], 0), on = await run('on', [EDITS], 0), off = await run('off', [EDITS], 1);
  /* without the ISO value, which blinks in the stock firmware too */
  const box = (a, b) => JSON.parse(spawnSync('python3', ['-c', 'import sys,json;from PIL import Image,ImageChops as C;d=C.difference(*[Image.open(p).convert("RGB") for p in sys.argv[1:]]);w,h=d.size;d.paste(0,(w//100,h*42//100,w*13//100,h*53//100));print(json.dumps(d.getbbox()))', a, b], { encoding: 'utf8' }).stdout);
  for (let i = 0; i < stock.length; i++) {
    const name = path.basename(stock[i]), d = box(on[i], off[i]);
    assert.equal(box(stock[i], on[i]), null, `${name}: the same as stock while on`);
    seen.push(`${name}: ${d}`);
    if (/play\.png/.test(name) && !/after/.test(name)) assert.equal(d, null, `${name}: no sign in playback`);
    else assert.ok(d && d[2] - d[0] <= 192 * scale && d[3] - d[1] <= 28 * scale, `${name}: only the sign differs: ${d}`);
  }
  assert.equal(box(on.at(-1), off.at(-1)), null, `${device}: gone when on again`);
  fs.writeFileSync(path.join(TMP, `${n}.txt`), seen.join('\n'));
  return 'while off the sign is on every information screen, also after menu and playback; nothing else differs; on = stock screens; the menu text follows';
}

const CASES = {
  async buttons(n) {
    const o = await open(n); o.do('SET:158=2');                 // arrow buttons: direct functions
    assert.equal(o.isOff(), 0, 'corrections are on at the start');
    for (const sid of SIDS) {
      assert.equal(parseInt(o.call(0x6029e799, { d0: sid, d1: 0, a0: LENS }).regs.d0, 16), 0, `setting ${sid} offers it`);
      o.do(`SET:${sid}=${LENS}`); assert.equal(o.ok(`setting:${sid}`).setting?.value, LENS);
    }
    let want = 0;
    for (const key of ['rec', 'right', 'down', 'delete', 'rec']) {
      const q = (o.ok(key), o.ok('wait:200')); want ^= 1;
      assert.equal(q.gui, 'SS_COMMON/ID_ST_CA_REQ_DISP', `${key}: stays in live view`);
      assert.equal(o.isOff(), want, `${key} flips it`); assert.equal(o.read(IR, 1)[0], 0, `${key} leaves IR Swap alone`);
    }
    o.do(`SET:48=${IR_SWAP}`, 'rec', 'wait:200'); assert.equal(o.isOff(), want); assert.equal(o.read(IR, 1)[0], 1, 'IR Swap still works');
    o.do('SET:48=2000', 'rec', 'wait:200'); assert.equal(o.isOff(), want, 'Off does nothing');
    o.do('s1', 's2', 'wait:1000'); assert.equal(o.isOff(), want, 'a photo leaves it alone'); o.close();
    return 'accepted by all 8 buttons; movie, right, down and Delete flip it; IR Swap and Off as before';
  },
  async live(n) {
    const o = await open(n), lens = o.read(LENS_PTR, 4).readUInt32LE(0); assert.ok(lens, 'the lens record is there');
    o.write(MOUNTED, '0100'); o.write(0xa1c08ee0, '0200');                                // the emulator's lens does not go through the lens driver
    const keep = '00'.repeat(24) + '0000803f', seen = [];
    /* a lens with Micro Four Thirds distortion data (LensProperties 0x4180, as the DJI 15mm) */
    o.write(lens + 2824 + 20, floats(Array.from({ length: 1200 }, (_, i) => 1.25 + i / 1024)));
    const get = (fn) => { const q = o.call(fn, { d0: 3, d1: 3, a0: 'scratch', a1: 0 }, { scratch: 64, mem: [['scratch', 'aa'.repeat(30)]], read: [['scratch', 30]], stack: [0, 1, 0] }); return q.reads[0].hex; };
    for (const [valid, conn] of [[1, '00800000'], [0, '00000000']]) for (const [fn] of ROUTINES) {
      o.write(lens + 4, conn); o.write(lens + 560, '80410000'); o.write(lens + 607, '00');
      o.off(0); const on = get(fn); o.off(1); const off = get(fn); o.off(0); assert.equal(get(fn), on, `${h(fn)}: on again`);
      seen.push([h(fn), valid, on]);
      assert.equal(on.slice(56, 58) !== '00', !!valid, `${h(fn)}: valid as set up (${on})`);
      if (valid) { assert.notEqual(on.slice(0, 56), keep); assert.equal(off, keep + on.slice(56), `${h(fn)}: valid as before, changes nothing`); } else assert.equal(off, on, `${h(fn)}: a lens without data`);
    }
    fs.writeFileSync(path.join(TMP, 'live.json'), JSON.stringify(seen, null, 1));
    /* the camera's own decision to blank live view, for a lens that wants its correction (frame +172, valid at +500) */
    const frame = 0xa1c2bee0; assert.equal(o.read(0xa1c2be8c, 2).readUInt16LE(0), 0);
    for (const [v, blank] of [['00', 1], ['03', 0]]) { o.write(frame + 172, '01'); o.write(frame + 500, v); assert.equal(Buffer.from(o.call(0x6051ef23, { a0: 'scratch' }, { scratch: 4, read: [['scratch', 2]] }).reads[0].hex, 'hex').readUInt16LE(0), blank, `valid ${v}: blank ${blank}`); }
    o.close(); return 'valid distortion data becomes "no change" and stays valid; none stays none; the camera blanks live view only without valid data';
  },
  async photos(n) {
    const o = await open(n);
    for (const [name, f] of [['photo', photo], ['raw development', raw]]) {
      o.off(0); assert.deepEqual(f(o), ON, `${name}, on`); o.off(1); assert.deepEqual(f(o), GONE, `${name}, off`); o.off(0); assert.deepEqual(f(o), ON, `${name}, on again`);
    }
    o.close();
    const s = await open(`${n}_stock`, []); assert.deepEqual(photo(s), ON, 'stock photo'); assert.deepEqual(raw(s), ON, 'stock raw'); s.close();
    return 'on = the same as the stock firmware; off = no distortion or fringe data, sharpness data and the shot record untouched';
  },
  sign_monitor: (n) => sign(n, 'tft', 1.1),
  sign_viewfinder: (n) => sign(n, 'evf', 1.7),
  async menu(n) {
    const o = await open(n); o.do(`SET:47=${IR_SWAP}`, 'menu', 'left', 'down*3', 'right', 'down', 'right', 'right', 'right'); o.shot('before');
    o.do('down'); o.shot('lens_correction'); o.do('ok'); o.shot('list'); assert.equal(o.ok('setting:47').setting?.value, LENS, 'the place after IR Swap');
    o.do('right', 'down*3'); o.shot('next'); o.do('ok'); assert.equal(o.ok('setting:47').setting?.value, 0x3bf, 'then Screenshot'); o.close();
    return 'the row after IR Swap chooses it; Screenshot follows';
  },
};

const names = process.argv.slice(2);
if (process.env.LENS_CORR_CHILD) {
  console.log(`- ${names[0]}: PASS (${await CASES[names[0]](names[0])})`);
} else {
  fs.mkdirSync(TMP, { recursive: true });
  const r = spawnSync('python3', ['port/scripts/build_em10ii.py', '--module', 'precap_osd', '--emit-edits', EDITS, '--verify-determinism'], { cwd: ROOT, encoding: 'utf8' });
  assert.equal(r.status, 0, r.stderr);
  const runs = (names.length ? names : Object.keys(CASES)).map((c) => new Promise((done) => {
    const p = spawn(process.execPath, [ME, c], { env: { ...process.env, LENS_CORR_CHILD: '1' }, stdio: ['ignore', 'pipe', 'pipe'] }); let t = '';
    for (const x of [p.stdout, p.stderr]) x.on('data', (d) => { t += d; });
    p.on('close', (code) => { console.log(code ? `- ${c}: FAIL\n${t.slice(0, 1500)}` : t.trim()); done(code); });
  }));
  process.exitCode = (await Promise.all(runs)).some(Boolean) ? 1 : 0;
}
