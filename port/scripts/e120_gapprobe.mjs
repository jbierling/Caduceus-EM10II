#!/usr/bin/env node
/**
 * e120_gapprobe.mjs - Verify untouched ROM caves/tails and find/verify safe persistent RAM slots on E120.
 * Runs stock E120 inside om-emu-main across boot, menu navigation, and shutter capture.
 */
import assert from 'node:assert/strict';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '../..');
const EMU_DIR = path.join(ROOT, 'refs_om_emu');

const { openSession } = await import(path.join(EMU_DIR, 'emu/host/session.mjs'));

const REGIONS = [
  { name: 'boot1_cave_start', addr: 0x6005b7c0, len: 256, expByte: 0xff },
  { name: 'boot1_cave_mid',   addr: 0x6005d800, len: 256, expByte: 0xff },
  { name: 'boot1_cave_end',   addr: 0x6005ff00, len: 256, expByte: 0xff },
  { name: 'boot1_tail',       addr: 0x60128070, len: 256, expByte: 0xff },
  { name: 'sec2_tail',        addr: 0x603d7b10, len: 256, expByte: 0xff },
  { name: 'sec4_tail',        addr: 0x60da4e10, len: 128, expByte: 0xff },
  { name: 'sec5_tail',        addr: 0x60f8a3e0, len: 128, expByte: 0xff },
  { name: 'sec6_tail',        addr: 0x610f1e80, len: 128, expByte: 0xff },
];

// Candidate unreferenced / zeroed RAM slots for P pointer / crash marker (checked pre+post run)
const RAM_CANDIDATES = [
  0x6005ff80, // Inside reset-copied boot1 cave (writable DRAM in E120!)
  0x6005ff84,
  0x6005ff88,
  0x615e03f0,
  0x615e03f4,
];

async function main() {
  const s = await openSession({
    model: 'E120',
    strict: 'off',
    cpuFaults: 'lenient',
  });
  try {
    assert.equal(s.step('wait:1500').ok, true);
    const beforeRam = RAM_CANDIDATES.map((a) => ({ addr: a, hex: s.step(`read:${a}:4`).hex }));

    // Exercise menus, dials, and capture
    for (const tok of ['menu', 'down', 'right', 'ok', 'menu', 'wait:200', 's1', 's2', 'wait:800']) {
      assert.equal(s.step(tok).ok, true, `step ${tok} failed`);
    }

    for (const r of REGIONS) {
      const got = s.step(`read:${r.addr}:${r.len}`);
      assert.equal(got.ok, true, `read ${r.name} failed`);
      const buf = Buffer.from(got.hex, 'hex');
      const dirty = buf.findIndex((b) => b !== r.expByte);
      assert.equal(dirty, -1, `${r.name} at 0x${r.addr.toString(16)} modified at +${dirty}`);
      console.log(`[PASS] ${r.name} (0x${r.addr.toString(16)} +${r.len} B): untouched 0x${r.expByte.toString(16)}`);
    }

    for (let i = 0; i < RAM_CANDIDATES.length; i++) {
      const a = RAM_CANDIDATES[i];
      const after = s.step(`read:${a}:4`).hex;
      const same = after === beforeRam[i].hex;
      console.log(`[INFO] RAM 0x${a.toString(16)}: before=${beforeRam[i].hex} after=${after} untouched=${same}`);
    }

    // Test writable DRAM inside boot1_cave (write 0x12345678 & read back)
    const wr = s.input({ type: 'debug', op: 'write', addr: 0x6005ff80, hex: '78563412' });
    assert.equal(wr.debug?.ok, true, 'write to boot1_cave failed');
    const rb = s.step('read:0x6005ff80:4').hex;
    assert.equal(rb, '78563412', 'boot1_cave DRAM readback mismatch');
    console.log('[PASS] boot1_cave DRAM read/write verified at 0x6005ff80');
  } finally {
    await s.close?.();
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
