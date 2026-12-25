#!/usr/bin/env node
/**
 * test_movie_s2_emu.mjs - checks for "Shutter in Video" (feature_movie_s2, port/docs/shutter_in_video.md).
 *   node port/scripts/test_movie_s2_emu.mjs [case ...]
 * Emulator-only. Without arguments it builds both test targets once and runs every case in its own process. Screenshots:
 * tmp/movie_s2/. The emulator runs the screens and buttons, but never the camera's own half, which focuses, takes photos and
 * records: the message with the keys is sent and nothing receives it, with the stock firmware either. So a pass here says that the
 * right keys and commands are given, not what the camera does with them (test builds A and C passed and failed on a camera).
 */
import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ME = fileURLToPath(import.meta.url), ROOT = path.resolve(path.dirname(ME), '../..'), TMP = path.join(ROOT, 'tmp/movie_s2');
const TARGETS = ['precap_osd', 'movie_s2_noaf'], edits = (t) => path.join(ROOT, `build/${t}/edits.json`);
const SID = 793, FIRST_ROW = ['menu', 'left', 'down', 'down', 'down', 'right', 'down', 'right', 'right'];
const TO_LAST_ROW = 7;                                          // the two arrow button rows are greyed out and skipped
/* ctrlRelease fills in the message to the camera: half-press, full press and movie key, and the ReleaseMovie field */
const MESSAGE = '0x6068f13a', KEY = { 0: '-', 0x02000100: 'S1', 0x02000101: 'S2', 0x0200000b: 'REC', 0x0200120a: 'REC' };
/* the routine that carries out a button's function (d0), and the lookup's end; function 9 = lock the focus */
const DO_FUNC = '0x6091a70f', EVENT = '0x609282fa', AFL = 9;
const LIVE_VIEW = '00530000', SCREENS = [0x61200000, 0x61280000];  // state of the shooting screens; its object's place changes with the emulator
const DIAL = { P: 8, Video: 4 };                                // the emulator does not finish a change to A, S or M, stock firmware or not

async function open(name, patch) {
  const { openSession } = await import(path.join(ROOT, 'refs_om_emu/emu/host/session.mjs'));
  const s = await openSession({ model: 'E120', patch, say: () => {} });
  const o = { shots: 0 };
  o.ok = (t) => { const q = s.step(t); assert.ok(q.ok, `${name}: ${t}: ${q.error}`); return q; };
  o.do = (...ts) => ts.map(o.ok);
  o.value = () => o.ok(`setting:${SID}`).setting?.value;
  o.shot = (t) => o.ok(`shot:${path.join(TMP, `${name}_${++o.shots}_${t}.png`)}`);
  o.close = () => { const q = s.close(); assert.ok(q.ok, `${name}: ${JSON.stringify(q.errors)}`); };
  o.do('wait:1500'); assert.equal(o.value(), 0, 'Stock is the default');
  /* the one object with -1 and then the state 0x5100 (P) before anything is pressed */
  const at = []; for (let a = SCREENS[0]; a < SCREENS[1]; a += 4096) { const b = Buffer.from(o.ok(`read:0x${a.toString(16)}:4096`).hex, 'hex'); for (let i = 4; i < 4096; i += 4) if (b.readUInt32LE(i) === 0x5100 && b.readUInt32LE(i - 4) === 0xffffffff) at.push(a + i); }
  assert.equal(at.length, 1, 'the shooting screen\'s state is found once'); o.screen = `0x${at[0].toString(16)}`;
  return o;
}

/* every key set given to the camera after a change to the mode, a visit to the menu, two full presses and the movie button */
async function keys(name, patch, value, dial) {
  const o = await open(name, patch); if (value) o.do(`SET:${SID}=${value}`);
  o.do(`switch:mode_dial=${dial === DIAL.P ? DIAL.Video : DIAL.P}`, 'wait:5000');           // so that the change to the mode is one
  o.do('menu', 'wait:300', 'menu', 'wait:500', `trace:${MESSAGE}:stack=12`);
  const seen = [];
  for (const q of o.do(`switch:mode_dial=${dial}`, 'wait:5000', 'menu', 'wait:300', 'menu', 'wait:800', 's1', 's2', 'wait:1500', 's1', 's2', 'wait:1500', 'rec', 'wait:1000')) {
    for (const { stack } of q.hits ?? []) seen.push(`${[11, 1, 2].map((i) => KEY[parseInt(stack[i], 16)] ?? stack[i]).join(',')}/${parseInt(stack[3], 16)}`);
  }
  o.close(); return seen;
}

const none = '-,-,-/0', STOCK = [none, 'S1,S2,REC/0', none, 'S1,S2,REC/0'];
async function shutter(n, target, want) {
  for (const [mode, dial] of Object.entries(DIAL)) {
    assert.deepEqual(await keys(`${n}_stock`, [], 0, dial), STOCK, `${mode}, stock firmware`);
    assert.deepEqual(await keys(`${n}_off`, [edits(target)], 0, dial), STOCK, `${mode}, Stock`);
    assert.deepEqual(await keys(`${n}_on`, [edits(target)], 1, dial), mode === 'P' ? STOCK : [none, want, none, want], `${mode}, Shutter records`);
  }
  return `Shutter records gives ${want} in Video (half-press, full press, movie key / mark) and leaves P alone; Stock = the stock firmware in both`;
}

/* real presses of the shutter button and REC: the functions carried out, the first event of each press, and the screen's state */
async function half(n) {
  const run = async (name, patch, value, dial, before = []) => {
    const o = await open(`${n}_${name}`, patch); if (value) o.do(`SET:${SID}=${value}`);
    o.do(`switch:mode_dial=${dial}`, 'wait:5000', 'menu', 'wait:300', 'menu', 'wait:800', ...before, `trace:${DO_FUNC},${EVENT}`);
    const screen = () => o.ok(`read:${o.screen}:4`).hex, out = [];
    for (const keys of [['s1:down', 'wait:600'], ['s1:up', 'wait:600'], ['s1:down', 's2:down', 'wait:300'], ['s2:up', 's1:up', 'wait:600'], ['rec:down', 'wait:300'], ['rec:up', 'wait:600']]) {
      const hits = o.do(...keys).flatMap((q) => q.hits ?? []);
      out.push({ keys: keys[0], funcs: hits.filter((h) => h.regs.pc === DO_FUNC).map((h) => parseInt(h.regs.d0, 16)), first: hits.find((h) => h.regs.pc === EVENT)?.regs.d0, live: screen() === LIVE_VIEW });
    }
    o.close(); return out;
  };
  const e = [edits('precap_osd')], funcs = (r) => r.map((x) => x.funcs.join());
  const on = await run('on', e, 1, DIAL.Video);
  assert.deepEqual(funcs(on), ['9', '', '9', '', '9', ''], 'Shutter records, Video: half-press and REC (Off) lock the focus');
  assert.deepEqual(on.map((x) => x.live), [false, true, true, true, false, true], 'a full press or letting go ends the focus lock');
  assert.deepEqual(funcs(await run('other', e, 1, DIAL.Video, ['SET:48=88'])).slice(0, 4), ['9', '', '9', ''], 'whatever the REC row says');
  for (const [name, value, dial] of [['stock_video', 0, DIAL.Video], ['stock_p', 0, DIAL.P], ['on_p', 1, DIAL.P]]) {
    assert.deepEqual(await run(name, e, value, dial), await run(`${name}_original`, [], value, dial), `${name}: same as the stock firmware`);
  }
  return `half-press gives function ${AFL} (lock the focus) in Video with Shutter records, ended by letting go or a full press; Stock and P as the stock firmware`;
}

async function menu(n, target) {
  const o = await open(n, [edits(target)]), down = Array(TO_LAST_ROW).fill('down');
  o.do(...FIRST_ROW, ...down); o.shot('row_stock');
  o.do('right', 'wait:300'); o.shot('picker_stock'); o.do('down', 'wait:300'); o.shot('picker_records'); assert.equal(o.value(), 0, 'not before OK');
  o.do('ok', 'wait:300'); o.shot('row_records'); assert.equal(o.value(), 1);
  o.do('right', 'wait:300', 'up', 'wait:300', 'menu', 'wait:300'); assert.equal(o.value(), 1, 'MENU leaves it');
  o.do('right', 'wait:300', 'up', 'wait:300', 'ok', 'wait:300'); assert.equal(o.value(), 0, 'back to Stock');
  o.do('down', 'wait:300'); o.shot('first_row'); o.do('up', 'wait:300'); o.shot('last_row'); o.close();
  return 'the last row chooses Stock and Shutter records with OK; MENU changes nothing; up and down go round';
}

const CASES = {
  shutter: (n) => shutter(n, 'precap_osd', '-,-,S2/0'),
  shutter_noaf: (n) => shutter(n, 'movie_s2_noaf', '-,-,S2/0'),
  half,
  menu: (n) => menu(n, 'precap_osd'),
  menu_noaf: (n) => menu(n, 'movie_s2_noaf'),
};

const names = process.argv.slice(2);
if (process.env.MOVIE_S2_CHILD) {
  console.log(`- ${names[0]}: PASS (${await CASES[names[0]](names[0])})`);
} else {
  fs.mkdirSync(TMP, { recursive: true });
  for (const t of TARGETS) {
    const r = spawnSync('python3', ['port/scripts/build_em10ii.py', '--module', t, '--emit-edits', edits(t), '--verify-determinism'], { cwd: ROOT, encoding: 'utf8' });
    assert.equal(r.status, 0, r.stderr);
  }
  const runs = (names.length ? names : Object.keys(CASES)).map((c) => new Promise((done) => {
    const p = spawn(process.execPath, [ME, c], { env: { ...process.env, MOVIE_S2_CHILD: '1' }, stdio: ['ignore', 'pipe', 'pipe'] }); let t = '';
    for (const x of [p.stdout, p.stderr]) x.on('data', (d) => { t += d; });
    p.on('close', (code) => { console.log(code ? `- ${c}: FAIL\n${t.slice(0, 1500)}` : t.trim()); done(code); });
  }));
  process.exitCode = (await Promise.all(runs)).some(Boolean) ? 1 : 0;
}
