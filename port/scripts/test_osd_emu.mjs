#!/usr/bin/env node
/**
 * test_osd_emu.mjs - checks for the live view displays (feature_osd, port/docs/osd.md).
 *   node port/scripts/test_osd_emu.mjs [case ...]
 * Emulator-only. Without arguments it builds once and runs every case in its own process. Screenshots: tmp/osd/.
 * The emulator has no lens, battery or focusing: their numbers are written into the camera's memory, and the displays are read
 * back as text and seen on the screen. The battery sign itself is the camera's: it follows the charge level written here. The camera's own focusing hardware never answers here, so what the meter shows on a real
 * subject, and whether manual focus delivers numbers, can only be seen on a camera.
 */
import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ME = fileURLToPath(import.meta.url), ROOT = path.resolve(path.dirname(ME), '../..');
const TMP = path.join(ROOT, 'tmp/osd'), EDITS = path.join(ROOT, 'build/osd/edits.json');
const FUNC = 2396, LABEL = 0x60e08002, SIDS = [47, 48, 49, 571, 56, 51, 53, 572];
const PROPS = 0xa1be81f4, PROP_AV = 0xa03a, DISTANCE = 0xa1c0008c, MOUNTED = 0xa1bffdb4, SOURCE = 0xa1bf8408, CHECK = 0xa1bf840a, LEVEL = 0xa1bf8406, VBAT = 0xa1bf8414;
const FCS = { pattern: 0x61879925, cols: 0x61879926, rows: 0x61879927, words: 0x61879a50, buf: 0x6187d7dc }, HALF = 0xa1c1801c, ROWS = 12;
const ITEM = { battery: 0, meter: 1, distance: 2, depth: 3 }, ITEM_AT = 28, ITEM_LEN = 108, EMPTY = 2;
const EMU = path.join(ROOT, 'refs_om_emu/emu'), CARD = path.join(TMP, 'blank.card'), LOOKS = path.join(TMP, 'LOOKS.BIN'), SIGN_ITEM = 888;
const h = (x) => '0x' + (x >>> 0).toString(16);
const le = (v, n) => { const b = Buffer.alloc(4); b.writeUInt32LE(v >>> 0); return b.toString('hex', 0, n); };

/* looks: with a card that has LOOKS.BIN */
async function open(name, patch = [EDITS], { looks = false, ...opts } = {}) {
  const img = path.join(TMP, `${name}.card`);
  if (looks) { fs.copyFileSync(CARD, img); opts = { ...opts, card: img, cardPut: [`EM10MOD/LOOKS.BIN=${LOOKS}`] }; }
  const { openSession } = await import(path.join(ROOT, 'refs_om_emu/emu/host/session.mjs'));
  const s = await openSession({ model: 'E120', patch, say: () => {}, ...opts });
  const o = { shots: 0 };
  o.ok = (t) => { const q = s.step(t); assert.ok(q.ok, `${name}: ${t}: ${q.error}`); return q; };
  o.do = (...ts) => { for (const t of ts) o.ok(t); };
  o.read = (a, n) => Buffer.from(o.ok(`read:${h(a)}:${n}`).hex, 'hex');
  o.u32 = (a) => o.read(a, 4).readUInt32LE(0);
  o.write = (a, hex) => o.ok(`write:${h(a)}=${hex}`);
  o.shot = (t) => { const f = path.join(TMP, `${name}_${String(++o.shots).padStart(2, '0')}_${t}.png`); o.ok(`shot:${f}`); return f; };
  o.call = (fn, regs, x = {}) => { const q = s.input({ type: 'debug', op: 'call', fn, regs, ...x }); assert.ok(q.debug?.ok, `${name}: call ${h(fn)}: ${JSON.stringify(q).slice(0, 400)}`); return q.debug; };
  o.close = () => { const q = s.close(); fs.rmSync(img, { force: true }); assert.ok(q.ok, `${name}: ${JSON.stringify(q.errors)}`); };
  if (patch.length) {
    const why = fs.readFileSync(EDITS, 'utf8').match(/state (0x[0-9a-f]+), meter (0x[0-9a-f]+), meter data (0x[0-9a-f]+), stack (0x[0-9a-f]+)/);
    [o.O, o.C, o.DMA, o.STACK] = why.slice(1).map(Number);
    o.on = () => o.read(o.O, 1)[0];
    o.task = () => o.u32(o.O + 4);
    o.label = () => o.read(LABEL, 16).toString('latin1').replace(/\0.*$/, '');
    /* what an item shows now: its text, true for the meter, null while it is empty or not there */
    o.item = (n) => {
      const b = o.read(o.O + ITEM_AT + ITEM_LEN * ITEM[n], ITEM_LEN);
      if (!b.readUInt32LE(84) || b[90] === EMPTY) return null;
      return n === 'meter' ? true : b.toString('latin1', 92, 104).replace(/\0.*$/, '');
    };
    o.items = () => Object.keys(ITEM).map(o.item);
  }
  /* on battery: the camera's level (100, 75, 50: its own steps) and the voltage */
  o.battery = (level, counts) => { o.write(LEVEL, le(level, 2)); o.write(VBAT, le(counts, 2)); o.write(CHECK, '01'); o.write(SOURCE, '0002'); };
  o.do('wait:1500'); o.write(0xa1c18044, 'ff');               // the emulator never sets "section loaded"
  return o;
}

const prop = (o, id) => o.u32(PROPS + 8 * (id >> 4) + 4);
const box = (a, b) => JSON.parse(spawnSync('python3', ['-c', 'import sys,json;from PIL import Image,ImageChops as C;d=C.difference(*[Image.open(p).convert("RGB") for p in sys.argv[1:]]);w,h=d.size;d.paste(0,(w//100,h*42//100,w*13//100,h*53//100));print(json.dumps(d.getbbox()))', a, b], { encoding: 'utf8' }).stdout);   // without the ISO value, which blinks

/* the same steps with the stock firmware and with the build, off and on */
async function screens(n, device, scale) {
  for (const x of fs.readdirSync(TMP)) if (x.startsWith(`${n}_`)) fs.rmSync(path.join(TMP, x));
  const run = async (tag, patch, press) => {
    const o = await open(`${n}_${tag}`, patch, { device }), f = [];
    if (patch.length) o.do(`SET:48=${FUNC}`);
    o.do('wait:1500');                                       // until the camera's own start screen is gone
    o.battery(100, 802); o.do('wait:1200');                  // the sign shows for 10 s; here without LOOKS.BIN, so without a percentage
    if (press) {
      o.write(MOUNTED, '0100'); o.write(DISTANCE, le(1234, 4)); o.do('rec', 'wait:700'); assert.equal(o.on(), 1); assert.equal(o.label(), 'Live Info (On)');
      assert.ok(o.item('distance') && o.item('depth'), `${o.items()}`);
    }
    for (let i = 0; i < 4; i++) { f.push(o.shot(`info${i}`)); o.do('info', 'wait:400'); }
    for (let i = 0; i < 6; i++) o.do('menu', 'wait:300', 'menu', 'wait:500');
    f.push(o.shot('after_menu'));
    o.do('play', 'wait:500'); f.push(o.shot('play')); o.do('play', 'wait:700'); f.push(o.shot('after_play'));
    if (press) {
      o.do('rec', 'wait:600'); assert.equal(o.on(), 0); assert.equal(o.label(), 'Live Info (Off)');
      assert.deepEqual(o.items(), [null, null, null, null]); f.push(o.shot('off_again'));
    } else f.push(o.shot('end'));
    if (patch.length) assert.equal(o.item('battery'), null, 'no percentage without LOOKS.BIN');
    if (patch.length && !press) assert.equal(o.task(), 0, 'nothing runs before the first press');
    o.close(); return f;
  };
  const [stock, off, on] = [await run('stock', [], 0), await run('off', [EDITS], 0), await run('on', [EDITS], 1)];
  const seen = [];
  stock.forEach((f, i) => {
    const name = path.basename(f), d = box(f, on[i]);
    assert.equal(box(f, off[i]), null, `${name}: the same as stock while off`);
    seen.push(`${name}: ${d}`);
    if (/play\.png|end|info1/.test(name) && !/after/.test(name)) assert.equal(d, null, `${name}: nothing on the picture-only screen, in playback and when off again: ${d}`);
    else assert.ok(d && d[0] >= 99 * scale && d[1] >= 232 * scale && d[2] <= 214 * scale && d[3] <= 292 * scale, `${name}: only the block differs: ${d}`);
  });
  fs.writeFileSync(path.join(TMP, `${n}.txt`), seen.join('\n'));
  return 'off = stock screens; on = only the block, on every information screen but the picture-only one, also after menu and playback; off again = stock';
}

/* With LOOKS.BIN: the percentage shows below the camera's sign, together with it, and nothing else differs from stock */
async function sign(n, device, scale) {
  const run = async (tag, patch) => {
    const o = await open(`${n}_${tag}`, patch, { device, looks: true }), f = [], see = (t, want) => {
      f.push([o.shot(t), want]); if (!patch.length) return;
      const over = o.u32(o.O + 8), item = o.u32(over + SIGN_ITEM), shows = o.call(o.u32(o.u32(item) + 80), { a0: item }, { frame: [0, 0] }).regs.d0 & 0xffff;
      assert.equal(shows, +want, `${t}: the camera's sign`); assert.equal(o.item('battery'), want ? '75%' : null, `${t}: the percentage`);
    };
    o.do('wait:1500'); see('external', false);
    o.battery(100, 802); o.do('wait:1500'); see('full', true);
    o.do('wait:10500'); see('full_10s_later', false);        // the camera takes its sign away
    o.battery(75, 802); o.do('wait:1500'); see('half', true);
    o.do('info', 'wait:400'); see('info1', true); o.do('info', 'info', 'info', 'wait:300', 'ok', 'wait:700'); see('control_panel', true);
    o.do('ok', 'wait:300', 'menu', 'wait:700'); see('menu', true); o.do('menu', 'wait:300', 'play', 'wait:900'); see('play', true);
    o.do('play', 'wait:500'); o.write(SOURCE, '0000'); o.do('wait:1500'); see('external_again', false);
    o.close(); return f;
  };
  const stock = await run('stock', []), ours = await run('ours', [EDITS]), seen = [];
  stock.forEach(([f, want], i) => {
    const name = path.basename(f), d = box(f, ours[i][0]); seen.push(`${name}: ${d}`);
    if (!want) assert.equal(d, null, `${name}: like stock`);
    else assert.ok(d && d[0] >= 8 * scale - 1 && d[1] >= 33 * scale - 1 && d[2] <= 68 * scale + 1 && d[3] <= 53 * scale + 1, `${name}: only the place below the sign: ${d}`);
  });
  fs.writeFileSync(path.join(TMP, `${n}.txt`), seen.join('\n'));
  return 'shows and goes with the camera\'s sign in live view, control panel, menu and playback; nothing else on the screen differs from stock';
}

const CASES = {
  async button(n) {
    const o = await open(n); o.do('SET:158=2');
    assert.equal(o.on(), 0); assert.equal(o.task(), 0); assert.equal(o.label(), 'Live Info (Off)');
    for (const sid of SIDS) {
      assert.equal(parseInt(o.call(0x6029e799, { d0: sid, d1: 0, a0: FUNC }).regs.d0, 16), 0, `setting ${sid} offers it`);
      o.do(`SET:${sid}=${FUNC}`); assert.equal(o.ok(`setting:${sid}`).setting?.value, FUNC);
    }
    let want = 0, task = 0;
    for (const key of ['rec', 'right', 'down', 'delete', 'rec', 'rec', 'rec']) {
      o.do(key, 'wait:300'); want ^= 1; assert.equal(o.on(), want, `${key} flips it`);
      task ||= o.task(); assert.equal(o.task(), task, 'one task for good'); assert.ok(task > 0 && task < 0x8000);
    }
    o.do('SET:48=2357', 'rec', 'wait:200'); assert.equal(o.on(), want, 'IR Swap leaves it alone');
    o.do('SET:48=2395', 'rec', 'wait:200'); assert.equal(o.on(), want, 'Lens Correction leaves it alone'); o.close();
    return 'accepted by all 8 buttons; movie, right, down and Delete flip it; one task; the functions next to it do not';
  },
  async numbers(n) {
    const o = await open(n); o.do(`SET:48=${FUNC}`); o.write(MOUNTED, '0100'); o.write(DISTANCE, le(8000, 4)); o.do('rec', 'wait:500');
    const focal = parseInt(o.call(0x60171ae1, {}).regs.d0, 16) & 0xffff, av = o.read(prop(o, PROP_AV), 2).readUInt16LE(0), seen = [`${focal} mm, Av ${av / 256}`];
    assert.ok(focal && av, `focal length ${focal}, aperture ${av}`);
    const N = 2 ** (av / 512), H = focal * focal / (N * 0.015);
    for (const mm of [8000, 95, 250, 1234, 1500, 12345, 654321, 0xffffffff, 700]) {
      o.write(DISTANCE, le(mm, 4)); o.do('wait:700');
      const read = (t) => { const m = /^(?:FD|DoF) (?:([\d.]+)(mm|cm|m|km)|~)$/.exec(t); assert.ok(m, `text ${t}`); return m[1] ? m[1] * { mm: 1, cm: 10, m: 1e3, km: 1e6 }[m[2]] : Infinity; };
      const fd = read(o.item('distance')), dof = read(o.item('depth')), s = mm === 0xffffffff ? Infinity : mm;
      const far = s - focal >= H ? Infinity : s * H / (H - s + focal), near = s * H / (H + s - focal), close = (a, b) => (a === b || Math.abs(a - b) <= b * 0.006 + 1);
      assert.ok(close(fd, s), `${mm} mm shows ${fd}`); assert.ok(close(dof, far === Infinity ? Infinity : far - near), `${mm} mm: depth ${dof}, not ${far - near}`);
      seen.push(`${mm} mm: ${o.item('distance')}, ${o.item('depth')}`);
    }
    o.shot('distance'); o.write(MOUNTED, '0000'); o.do('wait:700'); assert.equal(o.item('distance'), null, 'no lens, no distance'); assert.equal(o.item('depth'), null); o.write(MOUNTED, '0100');
    o.close();
    fs.writeFileSync(path.join(TMP, `${n}.txt`), seen.join('\n'));
    return `focus distance and depth of field follow the lens (${seen[4]})`;
  },
  async battery(n) {
    const o = await open(n, [EDITS], { looks: true }), seen = [];
    assert.equal(o.on(), 0, 'Live Info is off'); assert.ok(o.task(), 'the percentage needs no button'); assert.equal(o.item('battery'), null, 'none on external power');
    for (const [level, counts, lo, hi] of [[100, 840, 95, 100], [75, 802, 60, 90], [50, 775, 25, 60], [50, 690, 1, 8]]) {
      o.write(SOURCE, '0000'); o.do('wait:1500'); assert.equal(o.item('battery'), null, 'gone on external power');
      o.battery(level, counts); o.do('wait:2500'); const p = parseInt(o.item('battery')); seen.push(`${counts} counts: ${o.item('battery')}`); assert.ok(p >= lo && p <= hi, `${counts}: ${p}%`); o.shot(`battery_${p}`);
    }
    for (const x of ['distance', 'depth', 'meter']) assert.equal(o.item(x), null, 'the others stay off');
    o.close(); fs.writeFileSync(path.join(TMP, `${n}.txt`), seen.join('\n'));
    return `without a button: ${seen.join('; ')}; none on external power`;
  },
  sign_monitor: (n) => sign(n, 'tft', 1),
  sign_viewfinder: (n) => sign(n, 'evf', 1.6),
  /* Custom Menu A, the row above Lens Info. Settings */
  async row(n) {
    const nvram = path.join(TMP, `${n}.nvram`); fs.rmSync(nvram, { force: true });
    const o = await open(n, [EDITS], { looks: true, nvram }), last = () => { o.do('menu', 'left', 'down', 'down', 'down', 'right', 'right', ...Array(ROWS).fill('down'), 'wait:200'); };
    /* the row above it, AF Targeting Pad, is the camera's own: the same keys must do the same on both */
    const both = (keys, value, what, open = false) => {
      for (const [row, now, other] of [['live', o.on, 'up'], ['pad', () => o.ok('setting:867').setting.value, 'down']]) {
        o.do(...keys, 'wait:200'); assert.equal(now(), value, `${row}: ${what}`); o.shot(`${row}_${what}`);
        o.do(...(open ? ['menu', 'wait:200'] : []), other, 'wait:200');
      }
    };
    o.do('SET:867=0'); last(); o.shot('row_off'); assert.equal(o.on(), 0);
    both(['ok'], 0, 'ok_opens_the_list', true);
    both(['right'], 0, 'right_opens_the_list', true);
    both(['ok', 'down'], 0, 'nothing_before_ok', true);
    both(['ok', 'down', 'menu'], 0, 'menu_leaves_it');
    both(['ok', 'down', 'ok'], 1, 'on'); assert.equal(o.label(), 'Live Info (On)', 'the button knows');
    both(['ok'], 1, 'list_starts_at_on', true);
    both(['ok', 'ok'], 1, 'on_again');
    both(['right', 'up', 'ok'], 0, 'off'); assert.equal(o.label(), 'Live Info (Off)');
    both(['ok', 'down', 'ok'], 1, 'on_for_good');
    o.do('menu', 'wait:300', 'menu', 'wait:700'); o.shot('back'); o.write(MOUNTED, '0100'); o.write(DISTANCE, le(1234, 4)); o.do('wait:700'); assert.equal(o.item('distance'), 'FD 1.23m'); o.shot('live_view');
    const again = () => { o.do('power:off', 'restart', 'wait:2500'); o.write(0xa1c18044, 'ff'); };
    again(); assert.equal(o.on(), 1, 'kept over a power-off'); assert.equal(o.label(), 'Live Info (On)');
    o.do(`SET:48=${FUNC}`, 'rec', 'wait:300'); assert.equal(o.on(), 0, 'the button switches the same setting');
    again(); assert.equal(o.on(), 0, 'and that is kept too');
    o.close(); fs.rmSync(nvram, { force: true });
    return 'the row above Lens Info. Settings opens the stock list of Off and On with OK and RIGHT, as AF Targeting Pad does with the same keys; the button switches the same setting, both are kept over a power-off';
  },
  async meter(n) {
    const o = await open(n), buf = o.DMA, area = 4 * 16 + 4, seen = []; o.do(`SET:48=${FUNC}`, 'rec', 'wait:500');
    assert.equal(o.item('meter'), null, 'none without numbers');
    /* the camera's numbers for S-AF: three channels of 9 x 9, here in the room of the client, which is idle */
    o.write(FCS.cols, '0909'); o.write(FCS.pattern, '00'); o.write(FCS.words, le(144, 4)); o.write(FCS.buf, le(buf, 4));
    const bar = () => { const b = o.read(o.O, 0x220); const at = ITEM_AT + 4 * ITEM_LEN + 48; return [...b.subarray(at, at + 4)]; };
    for (const [v, cells] of [[2 ** 11, 0], [2 ** 15, 5], [2 ** 19, 10], [2 ** 13, 3]]) {
      o.write(buf + 4 * (288 + area), le(v, 4)); o.do('wait:300'); const [shown, lit, peak, green] = bar(); seen.push(`${v}: ${bar()}`);
      assert.ok(shown && o.item('meter'), `${v}: shown`); assert.equal(lit, cells, `${v}: ${lit} cells`); assert.equal(green, +(cells === 10)); assert.equal(peak, v === 2 ** 13 ? 10 : 0, 'the peak stays'); o.shot(`cells_${cells}`);
    }
    o.do('wait:2000'); assert.ok(o.item('meter'), 'the last bar stays a moment'); o.do('wait:2500'); assert.equal(o.item('meter'), null, 'then goes');
    o.close(); fs.writeFileSync(path.join(TMP, `${n}.txt`), seen.join('\n'));
    return 'the bar follows the autofocus numbers of the AF point, 0 to 10 cells, green when full, peak held; it goes when they stop';
  },
  /* manual focus: the meter's own client. The camera's autofocus and its driver do not run here, so their state is made up, and the
   * driver's calls are made by hand */
  async client(n) {
    const o = await open(n), ctx = o.DMA, set = ctx + 0xd24, tf = 0xa1c1c3f0, seen = []; o.do(`SET:48=${FUNC}`, 'wait:1000');
    const C = () => { const b = o.read(o.C, 0x500), u = (i) => b.readUInt32LE(4 * i); return { state: u(0), err: u(14), calls: u(15), done: u(16), stops: u(17), snapped: b[104], gates: u(24), attaches: u(25) }; };
    const at = (word) => o.C + 4 * word;
    o.do('rec', 'wait:300'); seen.push(`before: ${JSON.stringify(C())}`);
    /* S-AF, live view, a 9 x 9 grid: the settings are copied */
    o.write(0xa1c1c3ec, le(tf, 4)); o.write(tf + 6, '00'); o.write(tf + 8, '00'); o.write(HALF, '00');
    o.write(FCS.cols, '0909'); o.write(FCS.pattern, '00'); o.write(0x6187d7d4, le(ctx, 4)); o.write(0x6187d7d8, le(0xbb544e80, 4)); o.write(FCS.buf, le(0xbb548e80, 4));
    o.write(set, 'ffff'); o.write(set + 0x7c, '0900'); o.write(set + 0x8a, '00'); o.write(set + 0x8c, le(0xbb544e80, 4)); o.write(set + 0x90, le(0xbb548e80, 4));
    o.write(ctx + 0xc2c + 0x1c, le(set, 4)); o.write(0x61879a48, '02'); o.do('wait:1200');
    seen.push(`S-AF: ${JSON.stringify(C())}`); assert.equal(C().snapped, 1, 'the settings are copied'); assert.equal(C().attaches, 0, 'nothing is asked of the camera outside manual focus');
    /* manual focus: one request, with the copy; its frames are ours to give */
    const SETTING = o.C + 660, REQ = o.C + 1212, IDLE = 0, ATTACHED = 2, area = 4 * 16 + 4;
    const until = (what, f, max = 80) => { for (let i = 0; i < max; i++) { if (f(C())) return seen.push(`${what}: ${JSON.stringify(C())}`); o.do('wait:50'); } assert.fail(`${what}: ${JSON.stringify(C())}`); };
    const frame = (fn = 0x4c) => o.call(o.u32(REQ + fn), { a0: REQ, d0: 0, d1: 2 }, { frame: [0, 0] }), number = () => o.read(SETTING, 2).readUInt16LE(0);
    const run = (ms, v) => { for (let i = 0; i < ms / 100; i++) { if (v) o.write(o.DMA + 4 * (640 + 288 + area), le(v + i, 4)); frame(); o.do('wait:100'); } };
    o.write(0x61879a48, '00'); o.write(tf + 6, '01');
    until('request', (c) => c.attaches === 1); assert.equal(number(), 0xffff);
    assert.equal(o.u32(SETTING + 0x90), (o.DMA & 0x1fffffff | 0xa0000000) + 2560 >>> 0, 'the numbers go to our own room');
    for (let i = 640; i < 1152; i += 144) o.write(o.DMA + 4 * i, '00'.repeat(576));
    frame(); until('frames', (c) => c.state === ATTACHED, 8); run(400, 2 ** 15); assert.ok(o.item('meter'), 'the meter shows in manual focus'); o.shot('manual_focus');
    /* a half-press: let go in the very next frame; taken up again later */
    o.write(HALF, '01'); frame(); assert.equal(number(), 0, 'a half-press lets go at once'); o.do('wait:100'); frame(0x38); until('let go', (c) => c.state === IDLE, 10); assert.equal(C().err, 0);
    o.do('wait:1500'); assert.equal(C().attaches, 1, 'not while the button is held'); o.write(HALF, '00');
    until('again', (c) => c.attaches === 2); frame(); run(300, 2 ** 14);
    /* a movie, then the button: let go, and after that the task sleeps */
    o.write(tf + 8, '01'); o.do('wait:150'); assert.equal(number(), 0, 'a movie lets go'); assert.equal(o.item('meter'), null); frame(); frame(0x38); until('movie', (c) => c.state === IDLE, 10); o.write(tf + 8, '00');
    until('third', (c) => c.attaches === 3); frame(); run(300, 2 ** 14); o.do('rec', 'wait:150'); assert.equal(number(), 0, 'switching off lets go'); frame(); frame(0x38); until('off', (c) => c.state === IDLE, 10);
    o.do('wait:300'); const asleep = o.u32(o.C + 80); o.do('wait:1000'); assert.equal(o.u32(o.C + 80), asleep, 'asleep when off'); assert.equal(C().err, 0);
    /* on again without any frames: gives up, and stays quiet */
    o.do('rec'); until('fourth', (c) => c.attaches === 4); until('no frames', (c) => c.err === 2, 20); assert.equal(number(), 0); o.do('wait:3000'); assert.equal(C().attaches, 4, 'does not try again'); assert.equal(o.item('meter'), null); assert.ok(o.item('distance'), 'the other displays go on');
    const free = o.read(o.STACK, 0xc00).findIndex((x, i) => x !== [0xef, 0xbe, 0xad, 0xde][i & 3]); seen.push(`stack: ${free} of 3072 bytes never used`); assert.ok(free > 1536, `stack: ${free}`);
    fs.writeFileSync(path.join(TMP, `${n}.txt`), seen.join('\n'));
    o.close(); return 'settings copied in S-AF; in manual focus one request, numbers in our own room, the bar shows; lets go on a half-press, in movies and when switched off; gives up without frames';
  },
  screens_monitor: (n) => screens(n, 'tft', 1),
  screens_viewfinder: (n) => screens(n, 'evf', 1.6),
  async menu(n) {
    const o = await open(n); o.do('SET:47=2395'); for (const k of ['menu', 'left', 'down', 'down', 'down', 'right', 'down', 'right', 'right', 'right', 'down']) o.ok(k);
    o.shot('live_info'); o.do('ok'); assert.equal(o.ok('setting:47').setting?.value, FUNC, 'the row after Lens Corr.'); o.shot('list');
    o.do('right', 'down', 'ok'); assert.equal(o.ok('setting:47').setting?.value, 2397, 'then Pre-capture'); o.do('right', 'down', 'ok'); assert.equal(o.ok('setting:47').setting?.value, 0x3bf, 'then Screenshot'); o.close();
    return 'the row after Lens Corr. chooses it; Screenshot follows';
  },
};

const names = process.argv.slice(2);
if (process.env.OSD_CHILD) {
  console.log(`- ${names[0]}: PASS (${await CASES[names[0]](names[0])})`);
} else {
  fs.mkdirSync(TMP, { recursive: true });
  const r = spawnSync('python3', ['port/scripts/build_em10ii.py', '--module', 'precap_osd', '--emit-edits', EDITS, '--verify-determinism'], { cwd: ROOT, encoding: 'utf8' });
  assert.equal(r.status, 0, r.stderr);
  fs.rmSync(CARD, { force: true });
  let q = spawnSync('node', [path.join(EMU, 'bin/card.mjs'), 'new', CARD], { encoding: 'utf8' }); assert.equal(q.status, 0, q.stderr);
  q = spawnSync('python3', ['-c', `import sys;sys.path.insert(0,'port/scripts');import make_starter_looks as s;open(${JSON.stringify(LOOKS)},'wb').write(s.build_starter())`], { cwd: ROOT, encoding: 'utf8' });
  assert.equal(q.status, 0, q.stderr);
  const runs = (names.length ? names : Object.keys(CASES)).map((c) => new Promise((done) => {
    const p = spawn(process.execPath, [ME, c], { env: { ...process.env, OSD_CHILD: '1' }, stdio: ['ignore', 'pipe', 'pipe'] }); let t = '';
    for (const x of [p.stdout, p.stderr]) x.on('data', (d) => { t += d; });
    p.on('close', (code) => { console.log(code ? `- ${c}: FAIL\n${t.slice(0, 1500)}` : t.trim()); done(code); });
  }));
  process.exitCode = (await Promise.all(runs)).some(Boolean) ? 1 : 0;
}
