#!/usr/bin/env node
/**
 * test_force_defaults_emu.mjs - checks for the recovery build (recovery_force_defaults). Emulator-only.
 *   node port/scripts/test_force_defaults_emu.mjs
 *
 * The emulator's session does not run the early settings load, and it refuses flash writes. So this calls the firmware's
 * own routines directly, on a staged settings image: scrambled records with a VALID checksum, which stock accepts.
 * Not covered: a whole start, the flash write, the choice of flash slot, the updater.
 */
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const EDITS = path.join(ROOT, 'build/force_defaults/edits.json');
const { openSession } = await import(path.join(ROOT, 'refs_om_emu/emu/host/session.mjs'));
const h = (x) => '0x' + (x >>> 0).toString(16);

const RAM = 0x61b3cac0, SHADOW = 0xa1e92c00, SIZE = 0x20000, REC_END = 0x15a43, TAIL = 0x1c000;
const FLAG = 0xa1bf83f4;         // "MODE image was refused"
const NOTATION = 0x10021020;      // the emulator's trace records give pc in its disassembly notation: run-time address minus this
const LOAD_MODE = 0x60077381, LOAD_MODE_END = 0x600773c6, BOOT_RESET = 0x6029b9b3, ALL_DEFAULTS = 0x602a45d7, BOOT_SAVE = 0x602cc08a, BANK_SAVE = 0x60074ead;

const r = spawnSync('python3', ['port/scripts/build_em10ii.py', '--module', 'force_defaults', '--emit-edits', EDITS, '--verify-determinism'], { cwd: ROOT, encoding: 'utf8' });
assert.equal(r.status, 0, r.stderr);
const edits = JSON.parse(fs.readFileSync(EDITS)).edits;
assert.equal(edits.length, 1); assert.equal(edits[0].new.length, 20);

async function run(patched) {
  const hits = {};
  const s = await openSession({ model: 'E120', ...(patched ? { patch: [EDITS] } : {}), say: () => {},
    onRecord: (rec) => { for (const x of rec.hits ?? []) hits[x.pc] = (hits[x.pc] ?? 0) + 1; } });
  const ok = (t) => { const q = s.step(t); assert.ok(q.ok, `${patched ? 'recovery' : 'stock'}: ${t.slice(0, 60)}: ${q.error}`); return q; };
  const rd = (a, n) => { const o = []; for (let i = 0; i < n; i += 0x1000) o.push(Buffer.from(ok(`read:${h(a + i)}:${Math.min(0x1000, n - i)}`).hex, 'hex')); return Buffer.concat(o); };
  const wr = (a, b) => { for (let i = 0; i < b.length; i += 0x1000) ok(`write:${h(a + i)}=${b.subarray(i, i + 0x1000).toString('hex')}`); };
  ok('wait:1500');
  assert.equal(rd(0x60077387, 10).toString('hex'), patched ? edits[0].new : edits[0].expect);

  const CURSOR = rd(0x61b5eb10, 4).readUInt32LE(0) + 2;   // in the MODE bank object: which copy is current; a save needs 0 or 1

  // what stock's default builder makes of the image: the reference
  // (over zeroed memory, as after a cold start [I])
  const clean = rd(RAM, SIZE), zero = Buffer.alloc(SIZE);
  wr(RAM, zero);
  ok('call:0x60076458:d0=7');
  const defaults = rd(RAM, SIZE);

  // the bad image: every record byte scrambled, a marker in the spare area, right checksum
  const bad = Buffer.from(clean);
  for (let i = 8, x = 0x1234567; i < REC_END; i++) { x = (x * 1103515245 + 12345) & 0x7fffffff; bad[i] = x >>> 16; }
  bad.write('CADMARK1', TAIL, 'latin1');
  bad.writeUInt16LE(0, 2); bad.writeUInt32LE(651, 4);
  let t = 0; for (let i = 0; i < SIZE; i += 2) t += bad.readUInt16LE(i);
  bad.writeUInt16LE(-t & 0xffff, 2);
  wr(SHADOW, bad);
  wr(RAM, zero);
  ok(`write:${h(CURSOR)}=07`);                           // the load must set this itself
  ok(`write:${h(FLAG)}=0000`);

  // the MODE part of stock's start-up load, 0x60077381..0x600773c6: bank_load, the result check, both branches.
  // (The emulator does not let a script enter the routine at its start.)
  ok(`call:${h(LOAD_MODE)}:stop=${h(LOAD_MODE_END)},frame=0xa0/12,limit=50000000`);
  const flag = rd(FLAG, 2).readUInt16LE(0);
  const loaded = rd(RAM, SIZE), cursor = rd(CURSOR, 1)[0];

  // later in start-up: with the refused flag set, stock resets every setting and saves; without it, it does not reset
  for (const k in hits) delete hits[k];
  ok(`trace:${[ALL_DEFAULTS, BOOT_SAVE, BANK_SAVE].map(h).join(',')}`);
  const q = s.step(`call:${h(BOOT_RESET)}:stop=0x6029b9cf,limit=100000000`);
  const reset = { ended: q.ok ? 'returned' : String(q.error), hits: { ...hits }, at: rd(RAM, SIZE) };
  s.close();
  return { bad, defaults, loaded, flag, cursor, reset };
}

const rec = (b) => b.subarray(16, REC_END);
const stock = await run(false), reco = await run(true);   // one emulator at a time

assert.equal(stock.flag, 0); assert.ok(rec(stock.loaded).equals(rec(stock.bad)), 'stock must accept the staged image, or the test proves nothing');
console.log('ok  stock accepts the scrambled image (valid checksum) and loads every scrambled record');
assert.equal(reco.flag, 1, 'recovery: refused flag');
let diff = 0; for (let i = 0; i < SIZE; i++) if (reco.loaded[i] !== reco.defaults[i]) diff++;
assert.equal(diff, 0, `recovery: ${diff} bytes differ from stock's defaults`);
assert.ok(stock.cursor < 2 && reco.cursor === stock.cursor, `save state: stock ${stock.cursor}, recovery ${reco.cursor}`);
console.log('ok  recovery refuses the same image; the whole image equals stock\'s own default builder; nothing of the bad image, marker included, is in memory; save state as in stock');

for (const [name, x, want] of [['stock', stock, false], ['recovery', reco, true]]) {
  console.log(`    ${name}: start-up reset step: ${x.reset.ended}; calls ${JSON.stringify(x.reset.hits)}`);
  const ran = (fn) => Object.keys(x.reset.hits).some((pc) => Number(pc) + NOTATION === fn);
  assert.equal(ran(ALL_DEFAULTS), want, `${name}: full reset ${want ? 'missing' : 'unexpected'}`);
  assert.ok(ran(BOOT_SAVE), `${name}: the save step is not reached`);
}
console.log('ok  start-up reset step: recovery resets every setting, then reaches the save; stock only reaches the save');
console.log('all recovery-build checks pass (emulator-only)');
