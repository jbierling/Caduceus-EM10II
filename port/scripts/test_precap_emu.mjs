#!/usr/bin/env node
/**
 * test_precap_emu.mjs - checks for the drive mode "Pro Cap" (feature_precap, port/docs/precap.md).
 *   node port/scripts/test_precap_emu.mjs [case ...]
 * Emulator-only. Without arguments it builds the test target once and runs every case in its own process. Screenshots: tmp/precap/.
 * The emulator never runs the camera's own half, so no burst can be taken there. In the cases with bursts the real task, wrappers
 * and key routine run, but this file plays the camera: it writes the take states, makes the frames, and stands in for the stock
 * routines that record or free a frame (STANDINS). So a pass says that the module holds, saves and frees the right frames in the
 * right order, not that the camera does its part.
 */
import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ME = fileURLToPath(import.meta.url), ROOT = path.resolve(path.dirname(ME), '../..');
const TMP = path.join(ROOT, 'tmp/precap'), EDITS = path.join(ROOT, 'build/precap/edits.json'), SYMS = path.join(TMP, 'symbols.json');
const CARD = path.join(TMP, 'blank.card'), LOOKS = path.join(TMP, 'LOOKS.BIN');
const OLD_FUNC = 2397;                                  // the button function that chose it until 0.5.3
const WORDS = [[0x60b4a720, 0x607e1cb0], [0x60b4a74c, 0x607e2083], [0x60b4aa90, 0x607e646c]];   // frame done, take fail, take end
const PROP = { seq: 0x8391, h: 0x85b1, silent: 0xf101, procap: 0x8da1, flash: 0x83a1, nr: 0xf121, af: 0xc021, aeb: 0x85f1, flashBkt: 0x96c1, focusBkt: 0x96e2, interval: 0xde11, pool: 0xe951, tv: 0xa02a };
const KEY1 = 0xa1c1802c, KEY0 = 0xa1c18030, SHADOW = 0x6182fa44, FULL = 1, HALF = 2;            // a key's bit is 0 while pressed
const TAKE = 0x6184409c, HIST = 0x618442b6, HIST_WR = 0x618442b2, HANDLES = 0x618471a8, INFLIGHT = 0x615e4530, FLAGS = 0x615e451c, SHOOTING = 0x615e07a4;
const POOLS = [0xa1c28708, 0xa1c2874c, 0xa1c29020], SEQ_BASE = 0x615e4910, FOCUS = 0xa1c1c3ec;
/* made-up objects in the loaded, unused part after section 4 */
const LOG = 0x60e01000, CODE = 0x60e01800, SEQ = 0x60e02000, MGR = 0x60e02400, BUF = 0x60e02800, BUFS = 20;
const TAKE1 = 24, WAIT = 28, READY = 5;
/* places in struct precap_state (precap.c) */
const ST = { held: 12, task: 48, failed: 53, lastFail: 152 };
const h = (x) => '0x' + (x >>> 0).toString(16);

/* Stand-ins. Each writes (what << 8 | frame) to the log; the ones that take a frame move the head of the list of finished frames on */
const OP = { save: 1, free: 2, stock: 3, held: 4, fail: 5, end: 6, black: 7 };
const STANDINS = `
pop:    mov (0x208,a0),a1
        mov (0x118,a1),a2
        mov (0x28,a2),d1
        mov d1,(0x118,a1)
        mov 5,d1
        mov d1,(0x38,a2)
        movhu (0x190,a0),d1
        add -1,d1
        movhu d1,(0x190,a0)
        mov (0x40,a2),d1
        or d1,d0
log:    mov LOG,a1
        mov (a1),d1
        inc d1
        mov d1,(a1)
        asl2 d1
        add d1,a1
        mov d0,(a1)
        rets
        .global frame_done
frame_done:
        movm [d2,a2],(sp)
        add -4,sp
        mov (FLAGS),d2
        mov INFLIGHT,a1
        movhu (a1),d1
        add -1,d1
        movhu d1,(a1)
        and 0x4200,d2
        beq 1f
        mov 0x400,d0
        calls log
        ret [d2,a2],12
1:      mov 0x300,d0
        calls pop
        ret [d2,a2],12
        .global discard
discard:                            /* the handle goes back too */
        mov 0x200,d0
        calls pop
        mov (0xc,a2),d0
        mov 20,d1
        mulu d1,d0
        mov HANDLES,a1
        add d0,a1
        clr d0
        movhu d0,(a1)
        ret [d2,a2],12
        .global record
record: mov 0x100,d0
        calls pop
        ret [d2,d3,a2,a3],60
        .global take_fail
take_fail:
        add -4,sp
        mov 0x500,d0
        calls log
        ret [],4
        .global take_end
take_end:
        add -4,sp
        mov 0x600,d0
        calls log
        ret [],4
        .global black
black:  clr d0
        mov d0,(SHOOTING)
        mov 0x700,d0
        calls log
        ret [a2],20
`;
const REPLACED = { frame_done: WORDS[0][1], take_fail: WORDS[1][1], take_end: WORDS[2][1], discard: 0x607ede90, record: 0x607eacb5, black: 0x607e4c7c };

function assemble() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'precap')), at = (f) => path.join(dir, f);
  const tool = process.env.MN10300_PREFIX || path.join(os.homedir(), 'ep7fw-toolchains/mn10300/bin/mn10300-elf-');
  const run = (t, ...a) => { const r = spawnSync(tool + t, a, { encoding: 'latin1' }); assert.equal(r.status, 0, `${t}: ${r.stderr}`); return r.stdout; };
  fs.writeFileSync(at('s.s'), `.text\n${STANDINS}`); run('as', '-o', at('s.o'), at('s.s'));
  run('ld', '-e', '0', '-Ttext', h(CODE), ...Object.entries({ LOG, FLAGS, INFLIGHT, HANDLES, SHOOTING }).map(([k, v]) => `--defsym=${k}=${h(v)}`), '-o', at('s.elf'), at('s.o'));
  run('objcopy', '-O', 'binary', '-j', '.text', at('s.elf'), at('s.bin'));
  const syms = Object.fromEntries(run('nm', at('s.elf')).trim().split('\n').map((l) => l.split(' ')).map(([a, , n]) => [n, parseInt(a, 16)]));
  const code = fs.readFileSync(at('s.bin')); fs.rmSync(dir, { recursive: true });
  return { code, syms };
}

async function open(name, patch = [EDITS], opts = {}) {
  const { openSession } = await import(path.join(ROOT, 'refs_om_emu/emu/host/session.mjs'));
  const s = await openSession({ model: 'E120', patch, say: () => {}, ...opts });
  const o = { shots: 0, sym: patch.length ? JSON.parse(fs.readFileSync(SYMS)) : {} };
  o.ok = (t) => { const q = s.step(t); assert.ok(q.ok, `${name}: ${t}: ${q.error}`); return q; };
  o.do = (...ts) => { for (const t of ts.flatMap((t) => { const m = /^(\w+)\*(\d+)$/.exec(t); return m ? Array(+m[2]).fill(m[1]) : [t]; })) o.ok(t); };
  o.read = (a, n) => Buffer.from(o.ok(`read:${h(a)}:${n}`).hex, 'hex');
  o.get = (a, n = 4) => o.read(a, n).readUIntLE(0, n);
  o.put = (a, v, n = 4) => { const b = Buffer.alloc(n); b.writeUIntLE(v >>> 0, 0, n); o.ok(`write:${h(a)}=${b.toString('hex')}`); };
  o.shot = (t) => o.ok(`shot:${path.join(TMP, `${name}_${String(++o.shots).padStart(2, '0')}_${t}.png`)}`);
  o.call = (fn, regs, x = {}) => { const q = s.input({ type: 'debug', op: 'call', fn, regs, ...x }); assert.ok(q.debug?.ok, `${name}: call ${h(fn)}: ${JSON.stringify(q).slice(0, 400)}`); return q.debug; };
  o.close = () => { const q = s.close(); assert.ok(q.ok, `${name}: ${JSON.stringify(q.errors)}`); };
  /* a setting's place, as the stock lookup 0x60076078 finds it */
  o.prop = (id) => { const e = 8 * (id >> 4) + 4; return (o.get(0xa1be81f0, 2) && o.get(0xa1bf01f4 + e)) || o.get(0xa1be81f4 + e); };
  o.setProp = (id, v) => { const n = id & 7; o.put(o.prop(id), v & 2 ** (8 * n) - 1, n); };
  o.state_ = (at, n = 4) => o.get(parseInt(o.sym.precap_state) + at, n);
  /* the drive mode without the menus. The task starts with the next message of the live view panel */
  o.drive = (procap, silent = 1) => { o.setProp(PROP.seq, 1); o.setProp(PROP.h, 2); o.setProp(PROP.silent, silent); o.setProp(PROP.procap, procap); };
  o.screen = () => o.do('menu', 'wait:300', 'menu', 'wait:500');
  /* as a user does, from the control panel: n places right of Single; H Silent is 4, Pro Cap 5 */
  o.pick = (n) => { o.do('ok', 'wait:500', 'down*3', 'right', 'up', 'wait:300', 'ok', 'wait:500'); for (let i = 0; i < n; i++) o.do('right', 'wait:200'); };
  o.now = () => [PROP.seq, PROP.h, PROP.silent, PROP.procap].map((p) => o.get(o.prop(p), 1));
  o.words = () => WORDS.map(([a]) => o.get(a));
  o.stock = (why) => assert.deepEqual(o.words(), WORDS.map((w) => w[1]), `${why}: the camera's own table words`);
  o.ours = (why) => assert.deepEqual(o.words(), ['_seq_frame_done_cb', '_seq_take_fail_cb', '_seq_take_end_cb'].map((n) => parseInt(o.sym[`precap_${n.slice(1)}`])), `${why}: the module's table words`);
  o.do('wait:1500'); o.put(0xa1c18044, 0xff, 1);              // the emulator never sets "section loaded"
  return o;
}

/* a camera for the bursts, played by this file */
async function camera(name) {
  const o = await open(name), { code, syms } = assemble(); let frame = 0, log = 0;
  o.ok(`write:${h(CODE)}=${code.toString('hex')}`);
  for (const [n, at] of Object.entries(REPLACED)) { const b = Buffer.from([0xdc, 0, 0, 0, 0]); b.writeInt32LE(syms[n] - at, 1); o.ok(`write:${h(at)}=${b.toString('hex')}`); }
  o.put(LOG, 0); for (let i = 0; i < 0x300; i += 64) o.ok(`write:${h(SEQ + i)}=${'00'.repeat(64)}`);
  o.put(SEQ, 0x60b49990); o.put(SEQ + 0x208, MGR); o.put(SEQ + 0x260, 1); o.put(MGR + 0x118, 0); o.put(SEQ_BASE, SEQ);
  o.put(LOG + 0x508, 0, 1); o.put(FOCUS, LOG + 0x500);                                   // not Video mode
  o.put(0x61847904, 3, 1); o.put(0x61847a82, 2, 1); o.put(SHADOW, 0x1ff, 2); o.put(KEY1, 0x1ff, 2);
  for (const p of POOLS) { o.put(p + 0x14, 12, 2); o.put(p + 0x18, 12, 2); }
  o.state = (s) => { const w = o.get(HIST_WR, 2) & 0xff; o.ok(`write:${h(HIST + 2 * w)}=40${Buffer.from([s]).toString('hex')}`); o.put(HIST_WR, w + 1 & 0xff, 2); o.put(TAKE, s, 2); };
  o.ourPress = () => !(o.get(KEY1, 2) & FULL);
  o.full = (down) => o.put(SHADOW, down ? 0x1fe : 0x1ff, 2);
  o.half = () => { o.do('s1:down', 'wait:40'); assert.ok(!(o.get(KEY0, 1) & HALF)); o.state(READY); };
  /* TAKE starts the burst */
  o.start = () => { o.state(12); o.state(13); o.state(TAKE1); o.put(SHOOTING, 1); o.put(SEQ + 0x194, 0); o.put(INFLIGHT, 4, 2); };
  /* one more finished frame at the end of the list; then the camera calls the table's routine */
  o.frame = ({ busy = 0, last = false, left = last ? 0 : 3 } = {}) => {     // left: requests still out after this frame
    const id = ++frame, b = BUF + 0x80 * (id % BUFS), ht = 1 + id % BUFS;
    for (const [at, v] of [[0x28, 0], [0x38, 3], [0xc, ht], [0x10, 0], [8, 0], [0x40, id]]) o.put(b + at, v);
    o.put(HANDLES + 20 * ht, 1, 2); o.put(HANDLES + 20 * ht + 0x12, busy, 2);
    let at = MGR + 0x118; while (o.get(at)) at = o.get(at) + 0x28; o.put(at, b);
    o.put(SEQ + 0x190, o.get(SEQ + 0x190, 2) + 1, 2); o.put(INFLIGHT, left + 1, 2);
    o.call(o.get(WORDS[0][0]), { a0: h(SEQ) }, { frame: [0, 0] }); o.do('wait:60'); return id;
  };
  o.frames = (n, x) => Array.from({ length: n }, () => o.frame(x));
  o.fail = () => { o.call(o.get(WORDS[1][0]), { a0: h(SEQ) }, { frame: [0, 0] }); };
  o.end = () => { o.call(o.get(WORDS[2][0]), { a0: h(SEQ) }, { frame: [0, 0] }); };
  /* what the stand-ins did since the last time */
  o.log = () => { const n = o.get(LOG), r = []; for (; log < n; log++) { const v = o.get(LOG + 4 * (log + 1)); r.push(`${Object.keys(OP)[(v >> 8) - 1]}${v & 255 ? ` ${v & 255}` : ''}`); } return r; };
  o.listed = () => { const r = []; for (let b = o.get(MGR + 0x118); b; b = o.get(b + 0x28)) r.push(o.get(b + 0x40)); return r; };
  /* the camera has developed and written everything */
  o.done = () => { for (let i = 0; i <= BUFS; i++) o.put(HANDLES + 20 * i, 0, 2); o.put(SHOOTING, 0); o.put(SEQ + 0x190, 0, 2); };
  o.idle = () => { o.put(INFLIGHT, 0, 2); o.state(0); o.do('wait:60'); };
  o.on = () => { o.do('s1', 'wait:300'); o.drive(1); o.screen(); o.ours('Pro Cap'); assert.equal(o.state_(ST.failed, 1), 0); };
  /* half-press until the module's own full press */
  o.arm = () => { o.half(); o.do('wait:200'); assert.ok(!o.ourPress(), 'not before 0.3 s'); o.do('wait:200'); assert.ok(o.ourPress(), 'full press after 0.3 s'); o.start(); };
  return o;
}
const many = (what, from, to) => Array.from({ length: to - from + 1 }, (_, i) => `${what} ${from + i}`);
/* n frames of a burst that nobody asked to save: held, and the oldest let go once there are more than six */
const holding = (n) => Array.from({ length: n }, (_, i) => i < 6 ? ['held'] : ['held', `free ${i - 5}`]).flat();

/* how many green points a screenshot has around the focus sign: 689, 25 of 720 x 480 on the monitor (user's photo, 2026-12-27), 609, 25 of 640 x 480 in the viewfinder, whose picture is darker */
const green = (file) => {
  const r = spawnSync('python3', ['-c', `import sys
from PIL import Image
m=Image.open(sys.argv[1]).convert("RGB");w,h=m.size;W,X=(720,666) if w==720 else (640,586);m=m.crop((w*X//W,h*2//480,w*(X+46)//W,h*48//480))
print(sum(p[1]>150 and p[0]<60 and p[2]<90 for p in m.getdata()))`, file], { encoding: 'utf8' });
  assert.equal(r.status, 0, r.stderr); return +r.stdout;
};
const arrows = (file, want) => { const n = green(file); assert.ok(want ? n >= 60 : n === 0, `${path.basename(file)}: ${want ? 'arrows' : 'no arrows'}: ${n}`); };

/* The sign. device: tft = monitor, evf = viewfinder, whose picture has more pixels. The emulator runs one camera at a time */
async function sign(n, device, scale) {
  for (const x of fs.readdirSync(TMP)) if (x.startsWith(`${n}_`)) fs.rmSync(path.join(TMP, x));
  const run = async (tag, patch, n5) => {
    const o = await open(`${n}_${tag}`, patch, { device }), f = {}, shot = (t) => { f[t] = path.join(TMP, `${n}_${tag}_${String(o.shots + 1).padStart(2, '0')}_${t}.png`); o.shot(t); };
    o.put(LOG + 0x508, 0, 1); o.put(FOCUS, LOG + 0x500); o.put(SHADOW, 0x1ff, 2); o.put(SEQ, 0x60b49990); o.put(SEQ_BASE, SEQ); o.do('SET:47=568'); o.do('s1', 'wait:500'); shot('single');
    o.pick(n5); assert.deepEqual(o.now(), [1, 2, 1, n5 - 4]); o.do('ok', 'wait:500');
    for (let i = 0; i < 4; i++) { shot(`info${i}`); o.do('info', 'wait:300'); }
    o.do('s1:down', 'wait:200'); shot('half'); o.do('s1:up', 'wait:300'); shot('released');
    o.do('menu', 'wait:300', 'menu', 'wait:500'); shot('after_menu'); o.do('play', 'wait:500'); shot('play'); o.do('play', 'wait:500'); shot('after_play');
    o.close(); return f;
  };
  const stock = await run('stock', [], 4), off = await run('off', [EDITS], 4), on = await run('on', [EDITS], 5), seen = [];
  /* without the ISO value, which blinks in the stock firmware too */
  const box = (a, b) => JSON.parse(spawnSync('python3', ['-c', 'import sys,json;from PIL import Image,ImageChops as C;d=C.difference(*[Image.open(p).convert("RGB") for p in sys.argv[1:]]);w,h=d.size;d.paste(0,(w//100,h*42//100,w*13//100,h*53//100));print(json.dumps(d.getbbox()))', a, b], { encoding: 'utf8' }).stdout);
  for (const t of Object.keys(stock)) {
    assert.equal(box(stock[t], off[t]), null, `${t}: the same as stock in H Silent`);
    const d = box(off[t], on[t]); seen.push(`${t}: ${d}`);
    if (t === 'play' || t === 'single') assert.equal(d, null, `${t}: the same as stock`);
    else if (t !== 'half') assert.ok(!d || d[2] - d[0] <= 52 * scale && d[3] - d[1] <= 40 * scale, `${t}: only the picture of the drive mode differs: ${d}`);
    arrows(on[t], t === 'half');
  }
  assert.ok(box(off.info0, on.info0), 'its own picture');
  fs.writeFileSync(path.join(TMP, `${n}.txt`), seen.join('\n'));
  return 'the arrows are there only during the half-press; else only the picture of the drive mode differs from H Silent; H Silent = stock screens';
}

const CASES = {
  /* chosen as a user does; the places around it; the names and pictures are for the eye */
  async drive(n) {
    const o = await open(n), at = []; o.do('SET:47=568', 's1', 'wait:500'); assert.equal(o.state_(ST.task), 0, 'no task yet');
    o.pick(3); for (let i = 3; i < 7; i++) { at.push(o.now().join()); if (i === 5) o.shot('picker'); o.do('right', 'wait:200'); }
    assert.equal(at[1], '1,2,1,0', 'H Silent'); assert.equal(at[2], '1,2,1,1', 'Pro Cap right of it'); assert.ok(at[3].endsWith(',0') && at[3] !== at[1], `the next is another mode: ${at}`);
    o.do('left', 'wait:200', 'left', 'wait:200'); assert.deepEqual(o.now(), [1, 2, 1, 1]); o.do('ok', 'wait:500'); assert.deepEqual(o.now(), [1, 2, 1, 1]);
    assert.ok(o.state_(ST.task) > 0, 'the task runs'); o.shot('live_view'); o.do('ok', 'wait:500'); o.shot('panel'); o.do('ok', 'wait:500', 'left', 'wait:200', 'ok', 'wait:500'); assert.deepEqual(o.now(), [1, 2, 1, 0], 'back to H Silent'); o.close();
    return `right of H Silent, chosen and left with the picker; places 3 to 6: ${at.join(' / ')}`;
  },
  /* the button function of 0.5.x is gone: a button that still has it does nothing, in the menu too */
  async old_button(n) {
    const o = await open(n); o.do('SET:48=2357'); const place = o.ok('setting:48').setting; o.put(o.prop(0xecc2) + 2, OLD_FUNC, 2); assert.equal(o.ok('setting:48').setting?.value, OLD_FUNC, JSON.stringify(place)); o.do('s1', 'wait:300'); const was = o.now();
    const q = (o.ok('rec'), o.ok('wait:300')); assert.equal(q.gui, 'SS_COMMON/ID_ST_CA_REQ_DISP', 'stays in live view'); assert.deepEqual(o.now(), was); assert.equal(o.state_(ST.task), 0); o.stock('after the press');
    o.do('menu', 'left', 'down*3', 'right', 'down', 'right'); o.shot('button_menu'); o.do('right', 'wait:300'); o.shot('movie_button');
    o.do('SET:48=2395', 'menu', 'wait:300', 'menu', 'wait:300', 's1', 'wait:300', 'rec', 'wait:200'); assert.equal(o.get(0xa01c8f40, 1), 1, 'Lens Correction still works'); o.do('SET:48=2357', 'rec', 'wait:200'); assert.equal(o.get(0x6005ffb1, 1), 1, 'IR Swap still works'); o.close();
    return 'a button that still has the old function does nothing; Lens Correction and IR Swap still work';
  },
  async words(n) {
    const o = await open(n); o.put(SHADOW, 0x1ff, 2);
    o.put(SEQ, 0x60b49990); o.put(SEQ_BASE, SEQ); o.drive(0); o.do('wait:500', 's1', 'wait:300'); o.screen(); o.stock('H Silent'); assert.equal(o.state_(ST.task), 0, 'no task yet');
    o.drive(1); o.screen(); o.ours('Pro Cap');
    for (const p of ['seq', 'h', 'silent', 'procap']) { o.setProp(PROP[p], 0); o.do('wait:200'); o.stock(`${p} changed`); o.drive(1); o.do('wait:200'); o.ours(`${p} back`); }
    o.put(SHOOTING, 1); o.drive(0); o.do('wait:200'); o.ours('another mode during a burst'); o.put(SHOOTING, 0); o.do('wait:200'); o.stock('after it'); o.close();
    return 'the camera\'s own routines stay in place until Pro Cap is chosen, and come back in every other drive mode';
  },
  async save(n) {
    const o = await camera(n); o.on(); o.arm();
    o.frames(10); assert.deepEqual(o.log(), holding(10)); assert.deepEqual(o.listed(), [5, 6, 7, 8, 9, 10]);
    o.full(true); o.do('wait:40'); o.frames(3); assert.deepEqual(o.log(), [...many('save', 5, 10), ...many('stock', 11, 13)], 'six earlier frames, oldest first, then the burst');
    o.full(false); o.do('s1:up', 'wait:100'); assert.ok(!o.ourPress(), 'full press let go');
    o.put(SEQ + 0x194, 0x8000); o.state(30); o.frame({ last: true }); o.end(); assert.deepEqual(o.log(), ['stock 14', 'end']);
    o.idle(); o.do('wait:2000'); assert.equal(o.state_(ST.failed, 1), 0); o.done(); o.do('wait:35000'); o.ours('ready again');
    /* a second one, saved before six frames are there */
    o.state(0); o.arm(); o.frames(2); o.log(); o.full(true); o.do('wait:40'); const last = o.frame(); assert.deepEqual(o.log(), [...many('save', last - 2, last - 1), `stock ${last}`]);
    o.full(false); o.do('s1:up', 'wait:100'); o.put(SEQ + 0x194, 0x8000); o.state(30); o.end(); o.idle(); o.done(); o.do('wait:35000');
    o.drive(0); o.do('wait:300'); o.stock('H Silent'); o.close();
    return 'ten frames held as six, a full press saves those six oldest first and then the burst; also a second time with two';
  },
  /* the camera has no memory for one more frame: with its last request out the oldest frame makes room, so that the burst goes on */
  async few(n) {
    const o = await camera(n), blocks = (n) => o.put(POOLS[0] + 0x14, n, 2); o.on(); o.arm();
    o.frames(3); o.frame({ left: 1 }); assert.deepEqual(o.log(), many('held', 1, 4).map(() => 'held'), 'memory left: nothing goes');
    blocks(0); o.frame({ left: 2 }); assert.deepEqual(o.log(), ['held'], 'requests still out');
    o.frame({ left: 1 }); assert.deepEqual(o.log(), ['held', 'free 1']); o.frame({ left: 1 }); assert.deepEqual(o.log(), ['held', 'free 2']);
    o.frame({ left: 2 }); assert.deepEqual(o.log(), ['held'], 'six'); o.frame({ left: 1 }); assert.deepEqual(o.log(), ['held', 'free 3', ], 'seven');
    assert.equal(o.state_(ST.failed, 1), 0, 'no failure');
    o.full(true); o.do('wait:40'); const from = o.listed()[0]; o.frame(); assert.deepEqual(o.log(), [...many('save', from, 9), 'stock 10'], 'what is left is saved');
    o.full(false); o.do('s1:up', 'wait:100'); o.put(SEQ + 0x194, 0x8000); o.state(30); o.end(); blocks(12); o.idle(); o.done(); o.do('wait:35000'); assert.equal(o.state_(ST.failed, 1), 0); o.ours('ready again');
    /* the last request comes back: all go, as nothing would end the burst */
    o.state(0); o.arm(); o.frames(3); o.log(); blocks(0); o.frame({ last: true }); assert.equal(o.log().filter((x) => /^free/.test(x)).length, 4); assert.deepEqual(o.listed(), []); blocks(12);
    o.do('s1:up', 'wait:100'); o.put(SEQ + 0x194, 0x8000); o.state(30); o.end(); o.idle(); o.done(); o.do('wait:6000'); assert.equal(o.state_(ST.failed, 1), 0); o.close();
    return 'without memory for one more frame only the oldest goes, one at a time, and the rest is saved';
  },
  async cancel(n) {
    const o = await camera(n); o.on(); o.arm(); o.frames(8); assert.deepEqual(o.log(), holding(8));
    o.do('s1:up', 'wait:100'); assert.ok(!o.ourPress(), 'full press let go'); o.put(SEQ + 0x194, 0x8000); o.state(30);
    const last = o.frame({ last: true }); o.end(); assert.deepEqual(o.log(), ['held', ...many('free', 3, last), 'end', 'black'], 'nothing is saved, the screen is freed');
    assert.deepEqual(o.listed(), []); o.idle(); o.do('wait:6000'); assert.equal(o.state_(ST.failed, 1), 0, 'no failure'); o.ours('ready again');
    /* a frame the camera still works on is let go later */
    o.arm(); o.frames(6); o.frame({ busy: 0 }); o.log(); o.do('s1:up', 'wait:100'); o.put(SEQ + 0x194, 0x8000); o.state(30); o.frame({ last: true }); o.end(); o.idle(); o.do('wait:6000');
    assert.equal(o.state_(ST.failed, 1), 0); assert.deepEqual(o.listed(), []); o.close();
    return 'letting the half-press go saves nothing, frees every frame and unblocks the screen; twice in a row';
  },
  async direct(n) {
    const o = await camera(n); o.on(); o.half(); o.do('wait:100', 's2:down'); o.full(true); o.do('wait:500'); o.start();
    o.frames(3); assert.deepEqual(o.log(), many('stock', 1, 3), 'a full press before 0.3 s is the camera\'s own burst');
    o.full(false); o.do('s2:up', 's1:up', 'wait:100'); o.end(); o.idle(); o.done(); o.do('wait:300'); o.half(); o.do('wait:100', 's1:up', 'wait:500'); assert.ok(!o.ourPress(), 'a short half-press does nothing');
    o.close(); return 'a quick full press gives the camera\'s own burst; a short half-press does nothing';
  },
  async gate(n) {
    const o = await camera(n); o.on(); const seen = [];
    const no = (why, late) => { o.half(); late?.(); o.do('wait:600'); assert.ok(!o.ourPress(), why); o.do('s1:up', 'wait:100'); o.state(0); seen.push(why); };
    for (const [p, v] of [['flash', 1], ['nr', 1], ['af', 2], ['aeb', 1], ['flashBkt', 1], ['focusBkt', 1], ['interval', 1], ['pool', 1]]) {
      const was = o.get(o.prop(PROP[p]), PROP[p] & 7); o.setProp(PROP[p], v); no(`${p} ${v}`); o.setProp(PROP[p], was);
    }
    /* the camera sets the shutter time again at the half-press */
    for (const v of [0x8000, 0x8001]) no(`live ${v === 0x8000 ? 'bulb' : 'composite'}`, () => o.setProp(PROP.tv, v));
    const focus = o.get(FOCUS); o.put(LOG + 0x408, 1, 1); o.put(FOCUS, LOG + 0x400); no('Video mode'); o.put(FOCUS, 0); no('no focus state'); o.put(FOCUS, focus);
    o.put(0x615e4520, 10, 2); no('multiple exposure'); o.put(0x615e4520, 1, 2);
    o.arm(); o.do('s1:up', 'wait:100'); o.close(); return `no press of its own with: ${seen.join(', ')}`;
  },
  async failures(n) {
    const o = await camera(n); o.on();
    const failed = (e) => { assert.equal(o.state_(ST.failed, 1), 1, `failure ${e}`); assert.equal(o.state_(ST.lastFail), e); };
    const again = () => { o.drive(0); o.do('wait:200'); assert.equal(o.state_(ST.failed, 1), 0); o.drive(1); o.do('wait:300'); o.ours('chosen again'); };
    /* the burst does not start: our press is let go, the table words go back, and choosing another mode clears it */
    o.half(); o.do('wait:400'); assert.ok(o.ourPress()); o.do('wait:1300'); assert.ok(!o.ourPress(), 'let go'); failed(22); o.do('s1:up', 'wait:200'); o.state(0); o.do('wait:3000'); o.stock('after a failure');
    again();
    /* a frame request fails while frames are held */
    o.arm(); o.frames(4); o.log(); o.fail(); assert.deepEqual(o.log(), [...many('free', 1, 4), 'fail'], 'held frames go first');
    o.do('s1:up', 'wait:100'); o.put(SEQ + 0x194, 0x8000); o.state(30); o.end(); o.idle(); o.done(); o.do('wait:6000'); o.log();
    /* the camera does not let go of the first frame */
    o.arm(); o.frame({ busy: 1 }); o.frames(7); failed(12); assert.ok(o.log().every((x) => x === 'held'), 'nothing is freed while the camera has it');
    o.do('wait:100'); assert.ok(!o.ourPress(), 'let go'); for (let i = 1; i <= BUFS; i++) o.put(HANDLES + 20 * i + 0x12, 0, 2);
    o.do('s1:up'); o.put(SEQ + 0x194, 0x8000); o.state(30); const log = (o.frame({ last: true }), o.log()); assert.equal(log.filter((x) => /^free/.test(x)).length, 8, `${log}`); assert.match(log.at(-1), /^stock/);
    o.end(); o.idle(); o.done(); o.do('wait:300'); o.stock('after a failure'); again(); o.close();
    return 'no start within 1 s, a failed request and a stuck frame: held frames are freed, the press is let go, the camera\'s own routines come back';
  },
  /* how the camera divides its photo memory: plan 1 sets 8 of the 12 raw picture blocks aside (ART places); Natural gets plan 2,
   * 3 blocks, or none, by its settings. While on, a look must get exactly what Natural gets */
  async plan(n) {
    const run = async (tag, looks) => {
      const img = path.join(TMP, `${n}_${tag}_${process.pid}.card`); fs.copyFileSync(CARD, img);
      const hits = [], o = await open(`${n}_${tag}`, [EDITS], { card: img, cardPut: looks ? [`EM10MOD/LOOKS.BIN=${LOOKS}`] : [], onRecord: (r) => hits.push(...r.hits ?? []) });
      const plan = () => [o.get(0xa1c2b048, 2), o.get(0xa1c28748)], ART = [1, 0xff0], PM = 0x9481;
      const camera = () => o.call(0x604f9b9d, {}, { frame: [0, 4] });                      // what the camera does after a change of a setting
      const is = (want, why) => assert.deepEqual(plan(), want, `${tag}: ${why}`), proCap = () => o.drive(1);
      o.put(SEQ, 0x60b49990); o.put(SEQ_BASE, SEQ); o.put(SHADOW, 0x1ff, 2); o.do('s1', 'wait:300');
      o.drive(0); o.setProp(PM, 2); camera(); const NATURAL = plan(); assert.ok(NATURAL[0] !== 1); o.setProp(PM, 0x6b); camera(); is(ART, 'an ART place, H Silent');
      /* the task's stack: what the planner leaves of it */
      o.ok(`trace:${o.sym.precap_precap_main}`); proCap(); o.screen(); o.setProp(PROP.seq, 0); o.do('wait:200'); is(ART, 'the task runs, single drive');
      const top = parseInt(hits.at(-1).regs.sp), low = top - 0xf00; for (let i = 0; i < 0xb00; i += 64) o.ok(`write:${h(low + i)}=${'a5'.repeat(64)}`);
      proCap(); o.do('wait:200'); o.ours('on'); is(looks ? NATURAL : ART, 'Pro Cap'); camera(); is(looks ? NATURAL : ART, 'the camera plans again');
      o.setProp(PROP.seq, 0); o.do('wait:200'); is(ART, 'back to single'); proCap(); o.do('wait:200');
      const left = o.read(low, 0xb00).findIndex((b) => b !== 0xa5); assert.ok(left < 0 || left > 0x400, `stack left: ${left}`);
      o.setProp(PM, 2); camera(); is(NATURAL, 'Natural'); o.setProp(PM, 0x6b); camera(); is(looks ? NATURAL : ART, 'the ART place again');
      /* noise reduction makes the camera set 3 blocks aside for Natural */
      o.setProp(PROP.nr, 1); o.setProp(PM, 2); camera(); is([2, 0xe00], 'Natural with noise reduction'); o.setProp(PM, 0x6b); camera(); is(looks ? [2, 0xe00] : ART, 'the ART place with it'); o.setProp(PROP.nr, 0); camera();
      /* a photo memory in use is planned again only after the burst */
      if (looks) { o.put(SHOOTING, 1); o.drive(0); o.do('wait:200'); is(NATURAL, 'another mode during a burst'); o.put(SHOOTING, 0); o.do('wait:200'); } else { o.drive(0); o.do('wait:200'); }
      is(ART, 'H Silent'); o.stock('H Silent'); camera(); is(ART, 'H Silent, the camera plans again');
      o.close(); fs.rmSync(img, { force: true }); return left < 0 ? 'more than 0xb00' : h(left);
    };
    const left = [await run('look', true), await run('no_looks', false)];
    return `in Pro Cap a look gets the memory plan of Natural, and that of ART places again after; without LOOKS.BIN always the latter; stack left ${left}`;
  },
  sign_monitor: (n) => sign(n, 'tft', 1.1),
  sign_viewfinder: (n) => sign(n, 'evf', 1.7),
  /* at the lowest speed (H fps 5) the camera waits in HsContTake2 for the next frame, where faster bursts pass HsContTake3 and 4 */
  async slow(n) {
    const o = await camera(n); o.on(); o.arm();
    for (let i = 0; i < 8; i++) { o.frame(); o.state(25); o.do('wait:60'); o.state(WAIT); o.state(29); o.state(TAKE1); o.do('wait:60'); assert.equal(o.state_(ST.failed, 1), 0, `frame ${i + 1}`); }
    assert.equal(o.state_(ST.held), 6); assert.deepEqual(o.log(), holding(8)); o.full(true); o.do('wait:60'); o.frames(2);
    assert.deepEqual(o.log(), [...many('save', 3, 8), 'stock 9', 'stock 10']); assert.equal(o.state_(ST.failed, 1), 0); o.close();
    return 'a burst that waits in HsContTake2 between frames is held and saved like any other';
  },
  /* the arrows follow the button by themselves, without a new screen */
  async arrows_follow(n) {
    const o = await camera(n), at = (t, want) => { o.shot(t); arrows(path.join(TMP, `${n}_${String(o.shots).padStart(2, '0')}_${t}.png`), want); };
    const press = (t, want) => { o.half(); o.do('wait:120'); at(`${t}_half`, want); o.do('s1:up', 'wait:120'); at(`${t}_released`, false); o.state(0); };
    o.do('s1', 'wait:300'); o.drive(0); o.screen(); press('h_silent', false); o.on(); at('pro_cap', false); press('pro_cap', true); press('again', true);
    for (const [k, bad, good] of [['nr', 1, 0], ['af', 2, 0]]) { o.setProp(PROP[k], bad); press(`${k}_does_not_fit`, false); o.setProp(PROP[k], good); }
    press('fits_again', true);
    /* from the half-press through the burst, until the button is let go */
    o.arm(); o.frames(3); o.do('wait:100'); at('holding', true); o.full(true); o.do('wait:60'); o.frames(2); o.do('wait:60'); at('full', true); o.full(false); o.do('s1:up', 'wait:150'); at('full_released', false);
    o.put(SEQ + 0x194, 0x8000); o.state(30); o.frame({ last: true }); o.end(); o.idle(); o.done(); o.do('wait:35000'); at('after', false);
    /* gone when it stops itself */
    o.state(0); o.arm(); o.frames(3); o.do('wait:100'); at('second', true); o.put(WORDS[1][0], WORDS[1][1]); o.do('wait:300'); assert.equal(o.state_(ST.failed, 1), 1); assert.equal(o.state_(ST.lastFail), 8); at('stopped', false); o.close();
    return 'there within 0.12 s of a half-press, through the burst, gone within 0.15 s of the release; never in H Silent, with settings that do not fit, or after it stopped itself';
  },
};

const names = process.argv.slice(2);
if (process.env.PRECAP_CHILD) {
  console.log(`- ${names[0]}: PASS (${await CASES[names[0]](names[0])})`);
} else {
  fs.mkdirSync(TMP, { recursive: true }); fs.rmSync(CARD, { force: true });
  let c = spawnSync('node', [path.join(ROOT, 'refs_om_emu/emu/bin/card.mjs'), 'new', CARD], { encoding: 'utf8' }); assert.equal(c.status, 0, c.stderr);
  c = spawnSync('python3', ['-c', `
import sys
sys.path.insert(0,'port/scripts')
import make_starter_looks as s
open(${JSON.stringify(LOOKS)},'wb').write(s.build_starter())`], { cwd: ROOT, encoding: 'utf8' }); assert.equal(c.status, 0, c.stderr);
  const r = spawnSync('python3', ['port/scripts/build_em10ii.py', '--module', 'precap_osd', '--emit-edits', EDITS, '--verify-determinism'], { cwd: ROOT, encoding: 'utf8' });
  assert.equal(r.status, 0, r.stderr);
  const q = spawnSync('python3', ['-c', `
import sys,json
sys.path.insert(0,'port/scripts')
import build_em10ii as b
real,out=b.load_patch_module,{}
def load(name):
    m=real(name)
    if name=='feature_precap':
        make=m.build
        def build(*a):
            res=make(*a); out.update(res['symbols']); return res
        m.build=build
    return m
b.load_patch_module=load
sys.argv=['x','--module','precap_osd']
sys.stdout,keep=sys.stderr,sys.stdout
b.main()
json.dump(out,keep)`], { cwd: ROOT, encoding: 'utf8' });
  assert.equal(q.status, 0, q.stderr); fs.writeFileSync(SYMS, q.stdout);
  const runs = (names.length ? names : Object.keys(CASES)).map((c) => new Promise((done) => {
    const p = spawn(process.execPath, [ME, c], { env: { ...process.env, PRECAP_CHILD: '1' }, stdio: ['ignore', 'pipe', 'pipe'] }); let t = '';
    for (const x of [p.stdout, p.stderr]) x.on('data', (d) => { t += d; });
    p.on('close', (code) => { console.log(code ? `- ${c}: FAIL\n${t.slice(0, 1500)}` : t.trim()); done(code); });
  }));
  process.exitCode = (await Promise.all(runs)).some(Boolean) ? 1 : 0;
}
