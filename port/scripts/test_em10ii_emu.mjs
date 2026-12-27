#!/usr/bin/env node
/**
 * test_em10ii_emu.mjs - Automated om-emu regression suite for Caduceus-EM10II (E120 v1.4).
 * Exercises builds, deterministic output, and live emulator execution (labeled emulator-only).
 */
import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '../..');
const BUILD_DIR = path.join(ROOT, 'build');
const TMP_DIR = path.join(ROOT, 'tmp/emu_test');
const EMU_DIR = path.join(ROOT, 'refs_om_emu');
const CARD_MJS = path.join(EMU_DIR, 'emu/bin/card.mjs');
const TEST_CARD = path.join(TMP_DIR, 'e120_blank_card.bin');
const FIXTURES_DIR = path.join(TMP_DIR, 'looks_fixtures');
const DEBUG_TRIGGER = path.join(TMP_DIR, 'debug_trigger.txt');

const { openSession } = await import(path.join(EMU_DIR, 'emu/host/session.mjs'));

const tp = (rel) => path.join(TMP_DIR, rel);
const LOG = [];
function log(msg) {
  console.log(msg);
  LOG.push(msg);
}

function ensureCardAndFixtures() {
  fs.mkdirSync(TMP_DIR, { recursive: true });
  if (fs.existsSync(TEST_CARD)) fs.unlinkSync(TEST_CARD);
  const cRes = spawnSync('node', [CARD_MJS, 'new', TEST_CARD, '--model', 'E120', '--force'], {
    cwd: ROOT,
    encoding: 'utf8',
    timeout: 120000,
  });
  assert.equal(cRes.status, 0, `card.mjs new failed: ${cRes.stderr}`);
  execFileSync('python3', [path.join(ROOT, 'port/scripts/make_looks_bin.py'), '--fixtures-dir', FIXTURES_DIR], {
    cwd: ROOT,
    encoding: 'utf8',
  });
  fs.writeFileSync(DEBUG_TRIGGER, 'debug\n');
}

function buildTarget(name) {
  const editsPath = path.join(BUILD_DIR, `${name}/edits.json`);
  const out = execFileSync(
    'python3',
    [
      path.join(ROOT, 'port/scripts/build_em10ii.py'),
      '--module', name,
      '--emit-edits', editsPath,
      '--verify-determinism',
    ],
    { cwd: ROOT, encoding: 'utf8' }
  );
  return { editsPath, spec: JSON.parse(fs.readFileSync(editsPath, 'utf8')), logLine: out.trim() };
}

async function withEmuSession(name, patchFiles, { cardPuts = [], cardGets = [] } = {}, fn) {
  const cardFile = tp(`card_${name.replace(/[^a-z0-9]/gi, '_')}.bin`);
  fs.copyFileSync(TEST_CARD, cardFile);
  const s = await openSession({
    model: 'E120',
    patch: patchFiles,
    card: cardFile,
    cardPut: cardPuts.map(([d, l]) => `${d}=${l}`),
    cardGet: cardGets.map(([d, l]) => `${d}=${l}`),
    say: () => {},
  });
  try {
    const res = await fn(s);
    const sum = s.close();
    assert.equal(sum.ok, true, `${name}: session closed with ok=false: ${JSON.stringify(sum.errors)}`);
    return { res, sum };
  } catch (err) {
    try { s.close(); } catch {}
    throw err;
  } finally {
    try { fs.unlinkSync(cardFile); } catch {}
  }
}

async function testSafetyStep3() {
  log('\n## 1. Safety Step 3: Firmware Screen Text');
  const { spec, editsPath, logLine } = buildTarget('step3_text');
  log(`- build: ${logLine}`);
  const hookAddr = parseInt(spec.edits[1].addr, 16); // step3_hook_fn
  const strAddr = parseInt(spec.edits[0].addr, 16);

  const { sum } = await withEmuSession('step3_text', [editsPath], {}, async (s) => {
    assert.equal(s.step('wait:1500').ok, true);
    assert.equal(s.step(`trace:0x${hookAddr.toString(16)}`).ok, true);
    for (const tok of ['menu', 'up', 'right', 'up', 'ok', 'wait:300']) {
      assert.equal(s.step(tok).ok, true, `step3 nav ${tok} failed`);
    }
    const verBuf = Buffer.from(s.step(`read:0x${strAddr.toString(16)}:16`).hex, 'hex').toString('utf16le').split('\0')[0];
    assert.ok(verBuf.startsWith('Cad '), `unexpected UTF-16 banner: ${JSON.stringify(verBuf)}`);
  });
  const pcs = sum.traces?.now?.trace?.pcs || [];
  let hits = 0;
  for (const pc of pcs) hits += sum.traces?.counts?.[pc] ?? 0;
  assert.ok(hits >= 1, `expected step3_hook_fn hit >= 1, got ${hits}`);
  log(`- safety_step3_text: PASS (emulator-only; hit ${hits}x on Setup -> Firmware)`);
}

async function testSafetyStep4() {
  log('\n## 2. Safety Step 4: Pure Data Block Proof');
  const { editsPath, logLine } = buildTarget('step4_data');
  log(`- build: ${logLine}`);
  await withEmuSession('step4_data', [editsPath], {}, async (s) => {
    assert.equal(s.step('wait:1500').ok, true);
    const hex = s.step('read:0x6005ff80:32').hex;
    assert.equal(hex.slice(-8), '45313230', `expected E120 sentinel at 0x6005ff9c, got ${hex}`);
    for (const tok of ['menu', 'menu', 's1', 's2', 'wait:600']) {
      assert.equal(s.step(tok).ok, true, `step4 ${tok} failed`);
    }
  });
  log('- safety_step4_data: PASS (emulator-only; sentinel intact & S1/S2 ok)');
}

async function testSafetyStep5() {
  log('\n## 3. Safety Step 5: No-Op Trampoline Proof');
  const { spec, editsPath, logLine } = buildTarget('step5_noop');
  log(`- build: ${logLine}`);
  const trampAddr = parseInt(spec.edits[0].addr, 16);
  const { sum } = await withEmuSession('step5_noop', [editsPath], {}, async (s) => {
    assert.equal(s.step('wait:1500').ok, true);
    assert.equal(s.step(`trace:0x${trampAddr.toString(16)}`).ok, true);
    for (const tok of ['s1', 's2', 'wait:600']) {
      assert.equal(s.step(tok).ok, true);
    }
  });
  const pcs = sum.traces?.now?.trace?.pcs || [];
  let hits = 0;
  for (const pc of pcs) hits += sum.traces?.counts?.[pc] ?? 0;
  assert.ok(hits >= 1, `expected step5_noop hit >= 1, got ${hits}`);
  log(`- safety_step5_noop: PASS (emulator-only; trampoline hit ${hits}x across LV/S1/S2)`);
}

function parseCadlog(line) {
  const out = {};
  const mHdr = line.match(/^E120\s+/);
  assert.ok(mHdr, `unexpected CADLOG header: ${JSON.stringify(line)}`);
  for (const tok of line.slice(mHdr[0].length).trim().split(/\s+/)) {
    const [k, v] = tok.split('=');
    if (k && v) out[k] = v;
  }
  return out;
}

async function testSdLoader() {
  log('\n## 4. Stage B: feature_sd_loader');
  const { editsPath, logLine } = buildTarget('sd_loader');
  log(`- build: ${logLine}`);

  const cases = [
    { name: 'valid_v4', file: 'valid_v4.bin', tokens: ['wait:1500'], expState: 1, expPNonZero: true, expN: '00040004' },
    { name: 'valid_v3', file: 'valid_v3.bin', tokens: ['wait:1500'], expState: 1, expPNonZero: true, expN: '00030004' },
    {
      name: 'missing',
      file: null,
      tokens: ['wait:1500', 'menu', 'menu', 's1', 's1', 'wait:500'],
      expState: 0xff,
      expPNonZero: false,
      expN: '00000000',
    },
    { name: 'empty', file: 'empty.bin', tokens: ['wait:1500'], expState: 0xff, expPNonZero: false, expN: '00000000' },
    { name: 'truncated', file: 'truncated.bin', tokens: ['wait:1500'], expState: 0xff, expPNonZero: false, expN: '00000000' },
    { name: 'bad_magic', file: 'bad_magic.bin', tokens: ['wait:1500'], expState: 0xff, expPNonZero: false, expN: '00000000' },
    { name: 'bad_crc', file: 'bad_crc.bin', tokens: ['wait:1500'], expState: 0xff, expPNonZero: false, expN: '00000000' },
    { name: 'bad_count', file: 'bad_count.bin', tokens: ['wait:1500'], expState: 0xff, expPNonZero: false, expN: '00000000' },
    { name: 'bad_ver', file: 'bad_ver.bin', tokens: ['wait:1500'], expState: 0xff, expPNonZero: false, expN: '00000000' },
  ];

  for (const tc of cases) {
    const outLog = tp(`cadlog_${tc.name}.txt`);
    try { fs.unlinkSync(outLog); } catch {}
    const cardPuts = [['EM10MOD\\DEBUG.TXT', DEBUG_TRIGGER]];
    if (tc.file) cardPuts.push(['EM10MOD\\LOOKS.BIN', path.join(FIXTURES_DIR, tc.file)]);
    const cardGets = [['EM10MOD\\CADLOG.TXT', outLog]];

    let stBuf;
    await withEmuSession(`sd_loader_${tc.name}`, [editsPath], { cardPuts, cardGets }, async (s) => {
      for (const tok of tc.tokens) assert.equal(s.step(tok).ok, true, `${tc.name} ${tok}`);
      stBuf = Buffer.from(s.step('read:0x6005ff80:32').hex, 'hex');
    });

    assert.equal(stBuf[4], tc.expState, `${tc.name}: sd_state mismatch (attempts=${stBuf[5]})`);
    assert.equal(stBuf.readUInt32LE(0) !== 0, tc.expPNonZero, `${tc.name}: p_ptr mismatch`);
    assert.equal(fs.existsSync(outLog), true, `${tc.name}: CADLOG.TXT missing`);
    const cadlog = fs.readFileSync(outLog, 'utf8').trim();
    const parsed = parseCadlog(cadlog);
    assert.equal(parsed.S.slice(-2).toUpperCase(), tc.expState.toString(16).padStart(2, '0').toUpperCase(), `${tc.name}: S`);
    assert.equal(parsed.P !== '00000000', tc.expPNonZero, `${tc.name}: P`);
    assert.equal(parsed.N, tc.expN, `${tc.name}: N`);
    log(`- sd_loader_${tc.name}: PASS (${cadlog})`);
  }

  // Refresh test on apply_count change
  const refreshLog = tp('cadlog_refresh.txt');
  try { fs.unlinkSync(refreshLog); } catch {}
  await withEmuSession(
    'sd_loader_refresh',
    [editsPath],
    {
      cardPuts: [
        ['EM10MOD\\DEBUG.TXT', DEBUG_TRIGGER],
        ['EM10MOD\\LOOKS.BIN', path.join(FIXTURES_DIR, 'valid_v4.bin')],
      ],
      cardGets: [['EM10MOD\\CADLOG.TXT', refreshLog]],
    },
    async (s) => {
      assert.equal(s.step('wait:1500').ok, true);
      const wr = s.input({ type: 'debug', op: 'write', addr: 0x6005ff88, hex: '05000000' });
      assert.equal(wr.debug?.ok, true);
      assert.equal(s.step('s1').ok, true);
      const stAfter = Buffer.from(s.step('read:0x6005ff80:32').hex, 'hex');
      assert.equal(stAfter.readUInt32LE(12), 5, 'last_logged_ap must update to 5');
    }
  );
  const refParsed = parseCadlog(fs.readFileSync(refreshLog, 'utf8').trim());
  assert.equal(refParsed.A, '00000005', `expected A=00000005, got ${refParsed.A}`);
  log(`- sd_loader_apply_refresh: PASS (A=${refParsed.A})`);

  // DEBUG.TXT absent: 0 SD writes, debug_state == 2, looks loaded
  const { sum: noDbgSum } = await withEmuSession(
    'sd_loader_no_debug',
    [editsPath],
    { cardPuts: [['EM10MOD\\LOOKS.BIN', path.join(FIXTURES_DIR, 'valid_v4.bin')]] },
    async (s) => {
      assert.equal(s.step('wait:1500').ok, true);
      const stBuf = Buffer.from(s.step('read:0x6005ff80:32').hex, 'hex');
      assert.equal(stBuf[4], 1, 'sd_state must be 1');
      assert.equal(stBuf[16], 2, 'debug_state must be 2 (absent)');
    }
  );
  assert.equal(noDbgSum.card.some((e) => e.path.toUpperCase() === 'EM10MOD/CADLOG.TXT'), false);
  log('- sd_loader_no_debug: PASS (0 CADLOG.TXT writes, debug_state=2)');
}

function getBuildSymbols(modNames, filmEntry = 'both') {
  const out = execFileSync(
    'python3',
    [
      '-c',
      `import json, sys; sys.path.insert(0, 'port/scripts'); import build_em10ii as b, module_layout as ml; ` +
      `cfg = json.loads(open('port/config/e120.json').read()); _, _, bk = b.check_stock_and_decode(cfg); ` +
      `h = {'assemble_asm': b.assemble_asm, 'assemble_multi_asm': b.assemble_multi_asm, 'audit_mn10300_code': b.audit_mn10300_code, ` +
      `'objdump': b.OBJDUMP, 'ROOT': b.ROOT, 'version': '0.5.4', 'film_entry': '${filmEntry}', ` +
      `'selected_modules': set(${JSON.stringify(modNames)}), 'symbols': {}, ` +
      `'boot1_alloc': ml.SectionTailAllocator(0x6005B7C0, 0x6005FA00, align=4), ` +
      `'boot1_tail_alloc': ml.SectionTailAllocator(0x60128070, 0x60128800, align=4), ` +
      `'sec1_alloc': ml.SectionTailAllocator(0x601C8F40, 0x601C9000, align=4), ` +
      `'sec2_alloc': ml.SectionTailAllocator(0x603D7B10, 0x603D8000, align=4), ` +
      `'sec4_tail_alloc': ml.SectionTailAllocator(0x60DA4E10, 0x60DA5000, align=4), ` +
      `'sec5_alloc': ml.SectionTailAllocator(0x60F8A3E0, 0x60F8A800, align=4), ` +
      `'sec6_alloc': ml.SectionTailAllocator(0x610F1E80, 0x610F2000, align=4)}; ` +
      `mods = ${JSON.stringify(modNames)}; ` +
      `[h['symbols'].update(b.load_patch_module(m).build(cfg, bk[0x100]['dec'], h).get('symbols', {})) for m in mods]; ` +
      `print(json.dumps(h['symbols']))`,
    ],
    { cwd: ROOT, encoding: 'utf8' }
  );
  return JSON.parse(out.trim());
}

// Drives the looks engine with correctly shaped structs, through the stock develop routine itself.
// What a look record must give in the 12 colour records (hue, saturation, lightness of sector w = 2 * (r % 6) + r / 6 in
// record r), in the units the E-P7, E-M5 II and E-M10 IV use. Sector 0 is yellow.
const SAT_UP = [225, 225, 225, 240, 224, 199, 232, 232, 281, 374, 243, 399], SAT_DOWN = [360, 360, 370, 462, 312, 240, 234, 234, 370, 240, 240, 240];
const LIGHT = [0, 25, 50, 100, 150, 200, 250, 300];
function sectors(rec) {
  const clamp = (v, m) => Math.max(-m, Math.min(m, v));
  return Array.from({ length: 12 }, (_, r) => {
    const w = 2 * (r % 6) + Math.floor(r / 6), hl = rec[31] & 2;
    let s = clamp(rec.readInt8(33 + w), 5);
    if (rec[32] === 1) {
      const n = rec[44] === 1 ? (rec[38 + (w >> 1)] >> (w & 1 ? 4 : 0)) & 15 : 0;
      s = clamp(n > 7 ? n - 16 : n, 5);
    }
    const l = hl ? rec.readInt8(12 + w) : 0;
    return [hl ? rec.readInt8(w) * 1000 : 0, Math.trunc((s * (s < 0 ? SAT_DOWN : SAT_UP)[w]) / 5), Math.sign(l) * LIGHT[Math.abs(l)]]
      .map((v) => v + 0 || 0);
  });
}
// Stock matrix m (rows R G B, 128 = 1) with the look's six off-diagonal terms ext[1..6] applied after it
function mixMatrix(m, ext) {
  const l = (i) => ext.readInt8(1 + i), at = (r, c) => m[r * 3 + c], n = [];
  const others = [[1, 2], [0, 2], [0, 1]];
  for (let r = 0; r < 3; r++) {
    const [a, b] = others[r];
    const row = [0, 1, 2].map((c) => at(r, c) + ((l(2 * r) * (at(a, c) - at(r, c)) + l(2 * r + 1) * (at(b, c) - at(r, c)) + 64) >> 7));
    n.push(...row);
  }
  // the camera's own packing (0x604b6a22): some terms even, the diagonal fills the row up to 128
  n[1] &= ~1; n[7] &= ~1;
  if ((n[3] + n[5]) & 1) { n[3] &= ~1; n[5] &= ~1; }
  n[0] = 128 - n[1] - n[2]; n[4] = 128 - n[3] - n[5]; n[8] = 128 - n[6] - n[7];
  return n;
}

function lookHarness(s, syms) {
  assert.equal(s.step('write:0xa1c18044=ff').ok, true); // all sections loaded (the emulator never sets this)
  const call = (fn, regs) => {
    const d = s.input({ type: 'debug', op: 'call', fn, regs }).debug;
    assert.ok(d?.ok, `call ${fn.toString(16)} failed`);
    return d.regs;
  };
  const alloc = (n) => {
    const p = parseInt(call(0x600233df, { d0: n }).a0, 16);
    assert.ok(p, 'alloc');
    return p;
  };
  const wr = (addr, buf) => assert.equal(s.input({ type: 'debug', op: 'write', addr, hex: buf.toString('hex') }).debug?.ok, true);
  const rd = (a, n) => Buffer.from(s.step(`read:0x${a.toString(16)}:${n}`).hex, 'hex');
  const u32 = (a, v) => { const b = Buffer.alloc(4); b.writeUInt32LE(v >>> 0, 0); wr(a, b); };
  const zero = (a, n) => { for (let o = 0; o < n; o += 512) wr(a + o, Buffer.alloc(Math.min(512, n - o))); };
  const ctx = alloc(256), inp = alloc(4096), out = alloc(16384), per = alloc(16384), ce = alloc(16384);
  for (const [a, n] of [[ctx, 256], [inp, 4096], [out, 16384], [per, 16384], [ce, 16384]]) zero(a, n);
  [[4, inp], [8, ce], [12, out], [16, out + 5212], [52, per]].forEach(([o, v]) => u32(ctx + o, v));
  const setProp = (p, v) => {
    call(0x60076b84, { d0: p, d1: 0, a0: 0 });
    wr(rd(0xA1BE81F4 + 8 * (p >> 4) + 4, 4).readUInt32LE(0), Buffer.from([v]));
  };
  const frame = (key, dirty) => {
    u32(ctx + 48, key); u32(ctx + 56, dirty); u32(ctx + 100, 0xffffffff);
    call(0x604ba774, { a0: ctx });
    const o = rd(out + 676, 292), m = rd(out + 88, 18), p = rd(out + 5172, 40), l = rd(rd(out + 4656, 4).readUInt32LE(0), 512);
    return {
      sectors: Array.from({ length: 12 }, (_, r) => [18, 20, 22].map((f) => o.readInt16LE(r * 24 + f))),
      sectorMask: o.readUInt32LE(288), records: o.toString('hex'), curves: p.toString('hex'),
      axes: rd(out + 108, 24).toString('hex'),
      ccm: Array.from({ length: 9 }, (_, i) => m.readInt16LE(i * 2)),
      tint: rd(out + 76, 4).readUInt32LE(0),
      lut: Array.from({ length: 256 }, (_, i) => l.readUInt16LE(i * 2)),
    };
  };
  return {
    ctx, inp, out, alloc, wr, u32, zero, setProp, frame,
    uploads: () => !!(rd(ctx + 100, 4)[0] & 4), // will this frame's curves be sent to the hardware?
    rd, callRegs: call,
    callFn: (fn, a0) => call(parseInt(fn, 16), { a0 }),
    pmSeen: () => parseInt(call(parseInt(syms.cad_pm_get, 16), { d0: 0x9481, d1: 0, a0: 0 }).d0, 16),
  };
}

async function testCaduceusAndGamma() {
  log('\n## 5. Stage C: feature_caduceus & feature_gamma');
  for (const t of ['caduceus_art', 'caduceus_cc', 'caduceus_both']) {
    const { logLine } = buildTarget(t);
    log(`- build_${t}: ${logLine}`);
  }
  const gammaEditsPath = path.join(BUILD_DIR, 'caduceus_gamma/edits.json');
  execFileSync(
    'python3',
    [
      'port/scripts/build_em10ii.py',
      '--modules', 'safety_step3_text,feature_sd_loader,feature_caduceus,feature_gamma',
      '--film-entry', 'both',
      '--emit-edits', gammaEditsPath,
      '--verify-determinism',
    ],
    { cwd: ROOT, encoding: 'utf8' }
  );
  const syms = getBuildSymbols(['safety_step3_text', 'feature_sd_loader', 'feature_caduceus', 'feature_gamma'], 'both');

  await withEmuSession(
    'caduceus_gamma_pipeline',
    [gammaEditsPath],
    { cardPuts: [['EM10MOD\\LOOKS.BIN', path.join(FIXTURES_DIR, 'valid_v4.bin')]] },
    async (s) => {
      assert.equal(s.step('wait:1500').ok, true);
      const stBoot = Buffer.from(s.step('read:0x6005ff80:64').hex, 'hex');
      assert.equal(stBoot[4], 1, 'LOOKS.BIN must autoload');

      const h = lookHarness(s, syms);
      const { callFn, wr, u32, ctx, inp, out } = h;
      const nameNow = () => Buffer.from(s.step('read:0x6005ffa0:16').hex, 'hex').toString('ascii').replace(/\0+$/, '');

      // 1) What the camera is told the picture mode is, while the property itself keeps 100..122
      for (const [pm, want] of [[2, 2], [9, 9], [99, 99], [100, 2], [101, 2], [110, 110], [118, 118], [123, 123]]) {
        h.setProp(0x9481, pm);
        assert.equal(h.pmSeen(), want, `picture mode ${pm}`);
      }
      const slots = Buffer.from(s.step('read:0x6005ff87:1').hex, 'hex')[0];
      h.setProp(0x9481, 122);
      assert.equal(h.pmSeen(), slots >= 14 ? 2 : 122, 'ART14 is a look only when the file has 14');
      h.setProp(0x9481, 100);
      h.setProp(0xd191, 1);
      assert.equal(h.pmSeen(), 100, 'ART bracketing stays fully stock');
      h.setProp(0xd191, 0);

      // 2) Live view through the real stock develop routine 0x604ba774 (hooks included)
      h.setProp(0x9481, 2);
      const stock = h.frame(2, 0xffffffff);
      h.setProp(0x9481, 100);
      const f0 = h.frame(2, 0), up0 = h.uploads(); // look change must rebuild even though stock sees nothing dirty
      assert.equal(nameNow(), 'Portra Warm');
      assert.notDeepEqual(f0.lut, stock.lut, 'look 0 must change the curve');
      const lkBase = Buffer.from(s.step('read:0x6005ff80:4').hex, 'hex').readUInt32LE(0);
      const recOf = (i) => Buffer.from(s.step(`read:0x${(lkBase + 64 + 64 * i).toString(16)}:64`).hex, 'hex');
      const extOf = (i) => Buffer.from(s.step(`read:0x${(lkBase + 64 + 64 * slots + 16 * i).toString(16)}:16`).hex, 'hex');
      assert.deepEqual(f0.sectors, sectors(recOf(0)), 'hue, saturation and lightness of look 0');
      assert.equal(f0.sectorMask, 0xfff, 'all 12 sectors on');
      assert.equal(stock.sectorMask, 0x3cf, 'Natural has its own set');
      assert.notEqual(f0.curves, stock.curves, 'the look has its own brightness curves');
      assert.ok(up0, 'new curves must be uploaded');
      h.frame(2, 0);
      assert.ok(!h.uploads(), 'nothing to upload on a quiet frame');
      assert.equal(f0.axes, stock.axes, 'the six-axis stage stays as in Natural');
      assert.deepEqual(f0.ccm, mixMatrix([128, 0, 0, 0, 128, 0, 0, 0, 128], extOf(0)), 'colour matrix of look 0');
      assert.deepEqual(stock.ccm, [128, 0, 0, 0, 128, 0, 0, 0, 128], 'stock matrix');
      for (let i = 0; i < 6; i++) assert.deepEqual(h.frame(2, 0), f0, `frame ${i}: curve must not drift`);
      assert.deepEqual(h.frame(2, 0xffffffff), f0, 'half-press (full rebuild) must not change the picture');
      h.setProp(0x9481, 101);
      const f1 = h.frame(2, 0);
      assert.notDeepEqual(f1.lut, f0.lut, 'look 1 differs');
      for (let i = 0; i < 255; i++) assert.ok(f1.lut[i] <= f1.lut[i + 1], `curve monotonic at ${i}`);
      h.setProp(0x9481, 100);
      assert.deepEqual(h.frame(2, 0), f0, 'switching back gives look 0 exactly');
      h.setProp(0x9481, 2);
      assert.deepEqual(h.frame(2, 0), stock, 'Natural returns to the exact stock result');

      // 3) Keys that must stay stock even while a look is selected
      h.setProp(0x9481, 100);
      for (const k of [0x01010065, 0x0101006b, 0x02000009, 0x04010068, 0]) {
        u32(ctx + 48, k);
        assert.equal(parseInt(callFn(syms.resolve_look, ctx).a0, 16), 0, `key ${k.toString(16)} must be stock`);
      }

      // 4) Color Creator: key 9, look chosen by hue
      h.setProp(0x9481, 9);
      h.setProp(0xddd1, 0);
      assert.deepEqual(h.frame(9, 0).lut, f0.lut, 'hue 0 = look 0');
      h.setProp(0xddd1, 1);
      assert.deepEqual(h.frame(9, 0).lut, f1.lut, 'hue 1 = look 1');

      // 5) A photo uses the look saved in its own shot record, whatever is selected now
      const job = h.alloc(256), rec = 0x60dc0000;       // free memory: the camera's malloc gives 16384 bytes at the most
      h.zero(job, 256); h.zero(rec, 19400);
      u32(inp, 0x604f3e0f); u32(inp + 4, job); u32(job + 188, rec);
      wr(rec + 19175, Buffer.from([2]));
      h.setProp(0x9481, 2);
      assert.deepEqual(h.frame(2, 0xffffffff).lut, f1.lut, 'photo job uses the recorded look');
      wr(rec + 19175, Buffer.from([0]));
      h.setProp(0x9481, 100);
      assert.deepEqual(h.frame(2, 0xffffffff).lut, stock.lut, 'photo recorded without a look is stock');
      h.zero(inp, 16);

      // 5b) The stock record fill itself (0x60237db8..0x60237dd0): mode, look byte, leftover ART effect bytes
      for (const [pm, hue, bkt, mode, look, cleared] of [
        [101, 0, 0, 2, 2, true], [2, 0, 0, 2, 0, false], [9, 1, 0, 9, 2, false], [101, 0, 1, 101, 0, false], [118, 0, 0, 118, 0, false],
      ]) {
        h.setProp(0x9481, pm); h.setProp(0xddd1, hue); h.setProp(0xd191, bkt);
        wr(rec + 18475, Buffer.alloc(3, 7)); wr(rec + 19159, Buffer.alloc(18, 7));
        const d = s.input({
          type: 'debug', op: 'call', fn: 0x60237ce2, entry: 0x60237db8, stops: [0x60237dd0],
          frame: [0, 0], stack: Array(8).fill(rec), regs: {},
        }).debug;
        assert.ok(d?.ok, `record fill: ${JSON.stringify(d?.error)}`);
        const a = Buffer.from(s.step(`read:0x${(rec + 18475).toString(16)}:3`).hex, 'hex');
        const b = Buffer.from(s.step(`read:0x${(rec + 19159).toString(16)}:18`).hex, 'hex');
        const fx = cleared ? 0 : 7;
        assert.deepEqual([...a], [mode, fx, fx], `record mode ${pm}`);
        assert.deepEqual([...b], [7, ...Array(10).fill(fx), 7, 7, 7, 7, 7, look, 7], `record look ${pm}/${hue}/${bkt}`);
      }
      h.setProp(0xd191, 0);
      h.setProp(0x9481, 100);

      // 6) Matrix: on top of a real light-source matrix whose rows are rounded a little short, greys stay neutral
      const putCcm = (m) => { const b = Buffer.alloc(20); m.forEach((v, i) => b.writeInt16LE(v, i * 2)); wr(out + 88, b); };
      const getCcm = () => { const b = Buffer.from(s.step(`read:0x${(out + 88).toString(16)}:18`).hex, 'hex'); return Array.from({ length: 9 }, (_, i) => b.readInt16LE(i * 2)); };
      u32(ctx + 48, 2);
      for (const m of [[210, -70, -12, -30, 190, -32, 4, -80, 204], [210, -70, -13, -30, 189, -32, 4, -81, 203]]) {
        putCcm(m);
        callFn(syms.cad_apply_ccm, ctx);
        assert.deepEqual(getCcm(), mixMatrix(m, extOf(0)), 'matrix on a real light source');
        for (let r = 0; r < 3; r++) assert.equal(getCcm().slice(r * 3, r * 3 + 3).reduce((x, y) => x + y), 128, `row ${r} sum`);
      }
      const odd = [100, 0, 0, 0, 100, 0, 0, 0, 100];
      putCcm(odd);
      callFn(syms.cad_apply_ccm, ctx);
      assert.deepEqual(getCcm(), odd, 'a matrix that is not grey-neutral is left alone');
      const stPtr = lkBase;
      const ext0 = extOf(0);
      wr(stPtr + 64 + 64 * slots + 1, Buffer.from([64, 24, 40, 24, 40, 64])); // Tri-X: all three rows become one grey mix
      putCcm([210, -70, -12, -30, 190, -32, 4, -80, 204]);
      callFn(syms.cad_apply_ccm, ctx);
      const g = getCcm();
      for (let c = 0; c < 3; c++) assert.ok(Math.max(g[c], g[c + 3], g[c + 6]) - Math.min(g[c], g[c + 3], g[c + 6]) <= 2, `B&W matrix column ${c}: ${g}`);
      wr(stPtr + 64 + 64 * slots, ext0);

      // 6b) Highlights / midtones / shadows are the camera's own tone control with the look's steps
      const rec0 = recOf(0), plain = Buffer.from(rec0);
      const e0 = extOf(0);
      wr(stPtr + 64 + 64 * slots, Buffer.from([1])); // standard base curve
      plain.set([1, 0, 0, 0, 0, 0], 32);
      wr(stPtr + 64, plain);
      const flat = h.frame(2, 2).lut;
      assert.deepEqual(flat, stock.lut, 'no tone steps = the stock curve');
      const at = h.alloc(1024), cv = Buffer.alloc(512);
      flat.forEach((v, i) => cv.writeUInt16LE(v, i * 2));
      for (const [hi, mid, sh] of [[-3, 2, 3], [7, -2, -7], [0, 4, 0]]) {
        const in5 = Buffer.alloc(32);
        [0, 0, hi, mid, sh].forEach((v, i) => in5.writeInt16LE(v, i * 2));
        wr(at, cv); wr(at + 512, in5);
        h.callRegs(0x60481ed8, { a0: at + 512, a1: at + 528 });
        h.callRegs(0x60482199, { a0: at, a1: at + 528 });
        const o = h.rd(at, 512), want = Array.from({ length: 256 }, (_, i) => o.readUInt16LE(i * 2));
        assert.notDeepEqual(want, flat);
        plain.writeInt8(hi, 35); plain.writeInt8(mid, 36); plain.writeInt8(sh, 37);
        wr(stPtr + 64, plain);
        assert.deepEqual(h.frame(2, 2).lut, want, `tone ${hi} ${mid} ${sh}`);
        assert.deepEqual(h.frame(2, 0).lut, want, 'and it does not add up');
      }
      wr(stPtr + 64, rec0); wr(stPtr + 64 + 64 * slots, e0);

      // 7) Class 1 record = monochrome, on rebuilt frames (every photo) as well as on quiet ones
      wr(stPtr + 64 + 45, Buffer.from([1]));
      for (const dirty of [0xffffffff, 0, 2]) {
        const mono = h.frame(2, dirty);
        assert.equal(mono.tint, 0x00808001, `monochrome, dirty ${dirty}`);
      }
      wr(stPtr + 64 + 45, Buffer.from([0]));

      // Smoke nav + capture with looks active
      for (const tok of ['menu', 'menu', 's1', 's2', 'wait:600']) {
        assert.equal(s.step(tok).ok, true, `caduceus smoke ${tok}`);
      }
    }
  );
  log('- caduceus_gamma_pipeline: PASS (names = colours, no frame-to-frame drift, half-press stable, recorded look in photos, stock fallback)');

  // Entry isolation: ART-only build ignores Color Creator, wheel-only build leaves ART modes stock; no file = stock
  for (const [name, target, fe, card, art, cc] of [
    ['caduceus_art_isolation', 'caduceus_art', 'art-mode', true, true, false],
    ['caduceus_cc_isolation', 'caduceus_cc', 'color-wheel', true, false, true],
    ['caduceus_no_looks_file', 'caduceus_both', 'both', false, false, false],
  ]) {
    const sy = getBuildSymbols(['safety_step3_text', 'feature_sd_loader', 'feature_caduceus'], fe);
    await withEmuSession(
      name,
      [path.join(BUILD_DIR, `${target}/edits.json`)],
      { cardPuts: card ? [['EM10MOD\\LOOKS.BIN', path.join(FIXTURES_DIR, 'valid_v4.bin')]] : [] },
      async (s) => {
        assert.equal(s.step('wait:1500').ok, true);
        const h = lookHarness(s, sy);
        const active = (pm, key) => {
          h.setProp(0x9481, pm);
          h.u32(h.ctx + 48, key);
          return parseInt(h.callFn(sy.resolve_look, h.ctx).a0, 16) !== 0;
        };
        assert.equal(active(100, 2), art, `${name}: ART look`);
        assert.equal(active(9, 9), cc, `${name}: Color Creator look`);
        if (fe === 'color-wheel') { // the live-view picture mode read must be untouched stock code
          assert.equal(s.step('read:0x605b4880:7').hex, 'dd0423acffc00c');
        } else {
          h.setProp(0x9481, 104);
          if (!card) assert.equal(h.pmSeen(), 104, `${name}: Grainy Film must stay stock`);
          h.setProp(0x9481, 100);
          assert.equal(h.pmSeen(), art ? 2 : 100, `${name}: ART1`);
        }
      }
    );
    log(`- ${name}: PASS`);
  }
}

async function testStageDFullUx() {
  log('\n## 6. Stage D: Full UX Suite (caduceus_both_full_ux - all 13 modules)');
  const { editsPath, logLine } = buildTarget('precap_osd');
  log(`- build: ${logLine}`);
  const fullMods = [
    'safety_step3_text', 'feature_sd_loader', 'feature_caduceus', 'feature_gamma', 'feature_split', 'feature_art_ux_gpi', 'feature_look_icon', 'feature_exif_name', 'feature_play_name', 'feature_precap', 'feature_osd', 'feature_lens_corr', 'feature_ir_swap', 'feature_movie_s2', 'feature_custom_buttons', 'feature_screenshot', 'feature_sharp_off', 'feature_nf_look', 'feature_aspect_pano', 'feature_video_rot', 'feature_still_fx', 'feature_crash_log', 'feature_panapring', 'feature_lens_info', 'feature_look_page',
  ];
  const syms = getBuildSymbols(fullMods, 'both');
  const crashOut = tp('crash_dump.bin');
  try { fs.unlinkSync(crashOut); } catch {}

  await withEmuSession(
    'caduceus_both_full_ux',
    [editsPath],
    {
      cardPuts: [
        ['EM10MOD\\DEBUG.TXT', DEBUG_TRIGGER],
        ['EM10MOD\\LOOKS.BIN', path.join(FIXTURES_DIR, 'valid_v4.bin')],
      ],
      cardGets: [['EM10MOD\\CRASH.BIN', crashOut]],
    },
    async (s) => {
      assert.equal(s.step('wait:1500').ok, true);

      // 1) Firmware screen banner intact + still_fx live S1/S2 hit
      assert.equal(s.step('write:0xa1c18044=ff').ok, true); // the emulator never sets "section loaded", which the photo hooks ask for
      assert.equal(s.step(`trace:0x${parseInt(syms.still_fx_hook, 16).toString(16)}`).ok, true);
      for (const tok of ['menu', 'up', 'right', 'up', 'ok', 'wait:300', 'menu', 's1', 's2', 'wait:600']) {
        assert.equal(s.step(tok).ok, true, `full_ux step ${tok}`);
      }
      const banner = Buffer.from(s.step(`read:${syms.step3_ver_utf16}:12`).hex, 'hex').toString('utf16le').split('\0')[0];
      assert.equal(banner, '0.5.4', `banner mismatch: ${banner}`);
      const fxSt = Buffer.from(s.step(`read:${syms.still_fx_state}:16`).hex, 'hex');
      assert.ok(fxSt.readUInt32LE(0) >= 1, `still_fx_hook calls must be >= 1, got ${fxSt.readUInt32LE(0)}`);
      log(`- feature_still_fx: PASS (live S1/S2 calls=${fxSt.readUInt32LE(0)})`);

      const alloc = (sz) => parseInt(s.input({ type: 'debug', op: 'call', fn: 0x600233df, regs: { d0: sz } }).debug.regs.a0, 16);
      const wr = (addr, buf) => assert.equal(s.input({ type: 'debug', op: 'write', addr, hex: buf.toString('hex') }).debug?.ok, true);

      // Populate active look metadata in CAD_STATE for helper checks: slot=1, flags=0x07 (IR|SHARP|XPAN), rot_mode=1, name="Portra Warm"
      const cadFlags = Buffer.from([1, 0x07, 1]); // active_slot=1, active_flags=7, rot_mode=1
      wr(0x6005FF91, cadFlags);
      const nm = Buffer.alloc(16);
      Buffer.from('Portra Warm').copy(nm);
      wr(0x6005FFA0, nm);

      // 2) feature_exif_name (set prop 0x9481 -> 100 ART1, the look stored in the shot record)
      const pmPtr = s.input({ type: 'debug', op: 'call', fn: 0x60076b84, regs: { d0: 0x9481, d1: 0, a0: 0 } });
      assert.ok(pmPtr.debug?.ok);
      const pmEntry = Buffer.from(s.step(`read:0x${(0xA1BE81F4 + 8 * (0x9481 >> 4) + 4).toString(16)}:4`).hex, 'hex').readUInt32LE(0);
      const prevPm = Buffer.from(s.step(`read:0x${pmEntry.toString(16)}:1`).hex, 'hex');
      wr(pmEntry, Buffer.from([100])); // ART1 -> looks[0] ("Portra Warm")
      const exifBuf = 0x60dc0000;             // free memory: the camera's malloc gives 16384 bytes at the most
      for (let k = 0; k < 19200; k += 512) wr(exifBuf + k, Buffer.alloc(Math.min(512, 19200 - k)));
      wr(exifBuf + 19175, Buffer.from([1])); // the shot record's look + 1
      const stockDesc = Buffer.from('OLYMPUS DIGITAL CAMERA         \0');
      wr(exifBuf + 1448, stockDesc);
      const stamped = s.input({ type: 'debug', op: 'call', fn: parseInt(syms.exif_name_stamp, 16), regs: { a0: exifBuf }, frame: [0xf0, 24] }); // the call's frame, which the emulator cannot always work out
      assert.ok(stamped.debug?.ok, JSON.stringify(stamped).slice(0, 400));
      wr(pmEntry, prevPm);
      // Restore CAD_STATE test values for helper checks 3..7
      wr(0x6005FF91, cadFlags);
      wr(0x6005FFA0, nm);
      const exifRead = Buffer.from(s.step(`read:0x${(exifBuf + 1448).toString(16)}:32`).hex, 'hex').toString('ascii');
      assert.equal(exifRead, 'Portra Warm                    \0', `EXIF mismatch: ${JSON.stringify(exifRead)}`);
      const ucRead = Buffer.from(s.step(`read:0x${(exifBuf + 2196).toString(16)}:24`).hex, 'hex').toString('ascii');
      assert.ok(ucRead.startsWith('Caduceus Portra Warm'), `UserComment mismatch: ${JSON.stringify(ucRead)}`);
      log('- feature_exif_name: PASS ("Portra Warm" + UserComment)');

      // 3) feature_ir_swap (LOOKS.BIN flag XOR Delete-button toggle @ CAD_STATE+0x31; columns 0/2 swapped per row)
      const matBuf = alloc(32);
      const origMat = Buffer.alloc(18);
      [98, 10, 20, 5, 118, 5, 30, 15, 83].forEach((v, i) => origMat.writeInt16LE(v, i * 2));
      wr(matBuf, origMat);
      s.input({ type: 'debug', op: 'call', fn: parseInt(syms.ir_swap_apply, 16), regs: { a0: matBuf } });
      const swBuf = Buffer.from(s.step(`read:0x${matBuf.toString(16)}:18`).hex, 'hex');
      const swMat = Array.from({ length: 9 }, (_, i) => swBuf.readInt16LE(i * 2));
      assert.deepEqual(swMat, [20, 10, 98, 5, 118, 5, 83, 15, 30]);
      // Toggle +0x31 = 1 with look_ir = 1 -> cancels out (unmodified)
      wr(0x6005ffb1, Buffer.from([1]));
      wr(matBuf, origMat);
      s.input({ type: 'debug', op: 'call', fn: parseInt(syms.ir_swap_apply, 16), regs: { a0: matBuf } });
      const unBuf = Buffer.from(s.step(`read:0x${matBuf.toString(16)}:18`).hex, 'hex');
      assert.deepEqual(Array.from({ length: 9 }, (_, i) => unBuf.readInt16LE(i * 2)), [98, 10, 20, 5, 118, 5, 30, 15, 83]);
      // With stock slot (active_slot=0) + del_toggle=1 -> columns 0/2 swapped!
      wr(0x6005FF91, Buffer.from([0, 0]));
      wr(matBuf, origMat);
      s.input({ type: 'debug', op: 'call', fn: parseInt(syms.ir_swap_apply, 16), regs: { a0: matBuf } });
      const delBuf = Buffer.from(s.step(`read:0x${matBuf.toString(16)}:18`).hex, 'hex');
      assert.deepEqual(Array.from({ length: 9 }, (_, i) => delBuf.readInt16LE(i * 2)), [20, 10, 98, 5, 118, 5, 83, 15, 30]);
      // Restore CAD_STATE for checks 4..7
      wr(0x6005FF91, cadFlags);
      wr(0x6005ffb1, Buffer.from([0]));
      log(`- feature_ir_swap: PASS (CCM cols 0/2 swapped: [${swMat.join(',')}], Delete XOR toggle OK)`);

      // 3b) feature_ir_swap customizable function buttons (SIDs 47,48,49,571,56,51,53 + 572 = 2357 -> act 85)
      for (const sid of [47, 48, 49, 571, 56, 572]) {
        const vis = s.input({ type: 'debug', op: 'call', fn: 0x6029e799, regs: { d0: sid, d1: 0, a0: 2357 } }).debug.regs.d0;
        assert.equal(parseInt(vis, 16), 0, `UI visibility filter 0x6029e799(sid=${sid}, 2357) must allow`);
      }
      const orig158 = s.step('setting:158').setting?.value;
      assert.equal(s.step('SET:158=2').ok, true, 'SET:158=2 Direct Function must succeed');
      for (const sid of [51, 53]) {
        const vis = s.input({ type: 'debug', op: 'call', fn: 0x6029e799, regs: { d0: sid, d1: 0, a0: 2357 } }).debug.regs.d0;
        assert.equal(parseInt(vis, 16), 0, `UI visibility filter 0x6029e799(sid=${sid}, 2357) with 158=2 must allow`);
      }
      for (const sid of [47, 48, 49, 571, 56, 51, 53, 572]) {
        assert.equal(s.step(`SET:${sid}=2357`).ok, true, `SET:${sid}=2357 must be accepted by validator`);
        assert.equal(s.step(`setting:${sid}`).setting?.value, 2357, `setting:${sid} must read back 2357`);
      }
      wr(0x6005ffb1, Buffer.from([0]));
      for (const [idx, key] of ['rec', 'right', 'down', 'delete'].entries()) {
        const res = s.step(key, 'wait:200');
        assert.equal(res.gui, 'SS_COMMON/ID_ST_CA_REQ_DISP', `${key} IR toggle must stay in SS_COMMON`);
        const cur = Buffer.from(s.step('read:0x6005ffb1:1').hex, 'hex')[0];
        assert.equal(cur, (idx + 1) & 1, `${key} must toggle CAD_STATE+0x31 (${cur})`);
      }
      if (orig158 !== undefined && orig158 !== null) s.step(`SET:158=${orig158}`);
      log('- feature_ir_swap_buttons: PASS (UI filter=0 & all 8 SIDs incl. Delete/572 accept 2357; rec/right/down/delete toggle 0<->1)');

      // 3c) feature_custom_buttons (SID 572 / CUSTOM8 -> Delete Function menu, Off no-op, Peaking, AEL/AFL held-key poll)
      const menuCnt = Buffer.from(s.step('read:0x60D73C8C:4').hex, 'hex').readUInt32LE(0);
      const ordCnt = Buffer.from(s.step('read:0x60D33CA0:4').hex, 'hex').readUInt32LE(0);
      assert.equal(menuCnt, 10, 'BTN_MENU_NODE item count must be 10');
      assert.equal(ordCnt, 10, 'BTN_ORDER_ENTRY item count must be 10');
      // Verify AEL/AFL held-key mirroring via 0x607e8442 (0x02001225 -> physical Delete 0x0084)
      assert.equal(s.step('SET:572=44').ok, true);
      const hUp = parseInt(s.input({ type: 'debug', op: 'call', fn: 0x607e8442, regs: {} }).debug.regs.d0, 16);
      s.step('delete:down', 'wait:120');
      const hDn = parseInt(s.input({ type: 'debug', op: 'call', fn: 0x607e8442, regs: {} }).debug.regs.d0, 16);
      s.step('delete:up', 'wait:120');
      const hRel = parseInt(s.input({ type: 'debug', op: 'call', fn: 0x607e8442, regs: {} }).debug.regs.d0, 16);
      assert.deepEqual([hUp, hDn, hRel], [0, 1, 0], 'key_pressed_hook must mirror Delete held state for 0x1225');
      // Verify Peaking (568) dispatch via Delete
      assert.equal(s.step('SET:572=568').ok, true);
      s.step('trace:0x6091d0c0');
      const pkStep = s.step('delete', 'wait:200');
      s.step('trace:off');
      assert.equal(pkStep.hit_counts['0x508fc0a0'], 1, 'Delete=568 must invoke Peaking handler 0x6091d0c0');
      s.step('delete', 'wait:150');
      // Verify Off (2000) does not toggle IR
      assert.equal(s.step('SET:572=2000').ok, true);
      wr(0x6005ffb1, Buffer.from([0]));
      s.step('delete', 'wait:150');
      assert.equal(Buffer.from(s.step('read:0x6005ffb1:1').hex, 'hex')[0], 0, 'Delete=Off (2000) must be a no-op for IR');
      log('- feature_custom_buttons: PASS (9-row Button Function menu, held-key [0,1,0], Peaking 568, Off 2000)');

      // 4) feature_sharp_off
      const devCtx = alloc(64);
      const outBuf = alloc(256);
      wr(devCtx, Buffer.alloc(64));
      const c12 = Buffer.alloc(4); c12.writeUInt32LE(outBuf, 0);
      wr(devCtx + 12, c12);
      const shVal = Buffer.alloc(4); shVal.writeUInt32LE(0x00030002, 0);
      wr(outBuf + 132, shVal);
      s.input({ type: 'debug', op: 'call', fn: parseInt(syms.sharp_off_apply, 16), regs: { a0: devCtx } });
      assert.equal(Buffer.from(s.step(`read:0x${(outBuf + 132).toString(16)}:4`).hex, 'hex').readUInt32LE(0), 0);
      log('- feature_sharp_off: PASS (output+132 zeroed)');

      // 5) feature_aspect_pano
      const fakeStockAspect = alloc(16);
      const rAp = s.input({ type: 'debug', op: 'call', fn: parseInt(syms.aspect_pano_select, 16), regs: { a0: fakeStockAspect, d1: 1 } }).debug.regs;
      assert.equal(parseInt(rAp.a0, 16), parseInt(syms.aspect_xpan_row, 16), 'active LOOKS flag 4 -> 21:9 row');
      const rAp6 = s.input({ type: 'debug', op: 'call', fn: parseInt(syms.aspect_pano_select, 16), regs: { a0: fakeStockAspect, d1: 6 } }).debug.regs;
      assert.equal(parseInt(rAp6.a0, 16), parseInt(syms.aspect_6524_row, 16));
      const row6524 = Buffer.from(s.step(`read:${syms.aspect_6524_row}:16`).hex, 'hex');
      assert.equal(row6524.readUInt16LE(4), 640);
      assert.equal(row6524.readUInt16LE(6), 240);
      const rAp7 = s.input({ type: 'debug', op: 'call', fn: parseInt(syms.aspect_pano_select, 16), regs: { a0: fakeStockAspect, d1: 7 } }).debug.regs;
      assert.equal(parseInt(rAp7.a0, 16), parseInt(syms.aspect_xpan_row, 16));
      const xpanBytes = Buffer.from(s.step(`read:${syms.aspect_xpan_row}:16`).hex, 'hex');
      assert.equal(xpanBytes.readUInt16LE(4), 640);
      assert.equal(xpanBytes.readUInt16LE(6), 272);
      log('- feature_aspect_pano: PASS (65:24 640x240 & 21:9 640x272 rows selected; id=1 stock preserved)');

      // 6) feature_video_rot
      const fakeStockMat = alloc(36);
      const rVr = s.input({ type: 'debug', op: 'call', fn: parseInt(syms.video_rot_select, 16), regs: { a0: fakeStockMat } }).debug.regs;
      const rotMat = Buffer.from(s.step(`read:${rVr.a0}:36`).hex, 'hex');
      assert.equal(rotMat.readInt32BE(0), 0);
      assert.equal(rotMat.readInt32BE(4), 0x00010000);
      assert.equal(rotMat.readInt32BE(12), -0x00010000);
      log('- feature_video_rot: PASS (tkhd 90 CW BE matrix selected)');

      // 7) feature_art_ux_gpi
      const u16Out = alloc(48);
      const asciiIn = alloc(32);
      wr(asciiIn, Buffer.from('Classic Chrome\0'));
      s.input({ type: 'debug', op: 'call', fn: parseInt(syms.art_ux_widen, 16), regs: { a0: u16Out, a1: asciiIn } });
      const u16Str = Buffer.from(s.step(`read:0x${u16Out.toString(16)}:30`).hex, 'hex').toString('utf16le');
      assert.equal(u16Str, 'Classic Chrome\0');
      log('- feature_art_ux_gpi: PASS (UTF-16LE SCP widening)');

      // 8) feature_panapring -> state zeroed/safe pass-through on non-Panasonic HLE lens + F-number step routines hooked
      const panaSt = Buffer.from(s.step(`read:${syms.panapring_state}:20`).hex, 'hex');
      assert.equal(panaSt.readUInt32LE(4), 0, `expected panapring valid==0 for HLE lens, got ${panaSt.readUInt32LE(4)}`);
      const rStk = s.input({ type: 'debug', op: 'call', fn: 0x60076b84, regs: { d0: 0x80ca, d1: 0, a0: 0 } }).debug.regs;
      const rWrp = s.input({ type: 'debug', op: 'call', fn: parseInt(syms.pana_prop_av_wrap, 16), regs: { d0: 0x80ca, d1: 0, a0: 0 } }).debug.regs;
      assert.equal(parseInt(rWrp.d0, 16), parseInt(rStk.d0, 16), 'pana_prop_av_wrap must pass through stock Av when valid==0');
      for (const evSite of ['0x605ad4ed', '0x605ad511', '0x605ad531']) {
        assert.equal(Buffer.from(s.step(`read:${evSite}:1`).hex, 'hex')[0], 0xdc, `F-number step routine ${evSite} must jump to ours (test_ring_steps_emu.mjs tests them)`);
      }
      log(`- feature_panapring: PASS (state=0 valid=0, 0x80ca pass-through d0=${rWrp.d0}, F-number step routines hooked)`);

      // 9) feature_crash_log -> fill NMI dump -> flush via s1 -> verify CRASH.BIN
      s.input({ type: 'debug', op: 'call', fn: parseInt(syms.crash_record_fill, 16), regs: { d0: 0x00000F00, d1: 0x604BA774, a1: 0xA1FF1000 } });
      const stCrash = Buffer.from(s.step('read:0x6005ff98:4').hex, 'hex').readUInt32LE(0);
      assert.equal(stCrash, 0x604BA774, 'CAD_STATE.crash_pc must record 0x604BA774');
      assert.equal(s.step('s1').ok, true);
      const clrMagic = Buffer.from(s.step('read:0xA0000100:4').hex, 'hex').readUInt32LE(0);
      assert.equal(clrMagic, 0, '0xA0000100 magic must clear after CRASH.BIN flush');
    }
  );
  assert.equal(fs.existsSync(crashOut), true, 'EM10MOD\\CRASH.BIN must be written');
  const crBytes = fs.readFileSync(crashOut);
  assert.equal(crBytes.length, 32);
  assert.equal(crBytes.subarray(0, 4).toString('ascii'), 'CRSH');
  assert.equal(crBytes.readUInt32LE(4), 0x00000F00);
  assert.equal(crBytes.readUInt32LE(8), 0x604BA774);
  log('- feature_crash_log: PASS (NMI capture -> EM10MOD/CRASH.BIN flushed 32 B)');
}

async function testPackagedFirmwareBoot() {
  log('\n## 8. Phase 4 Packaged E1209999.BIN Direct Emulator Boot');
  // the release itself (build_em10ii.py --release): its addresses are the ones looked up below
  const pkgBin = path.join(ROOT, 'dist/v0.5.4/DCOLYMP/E1209999.BIN');
  const looksBin = path.join(ROOT, 'dist/v0.5.4/EM10MOD/LOOKS.BIN');
  assert.equal(fs.existsSync(pkgBin), true, `missing packaged binary: ${pkgBin}`);
  assert.equal(fs.statSync(pkgBin).size, 69599232, 'packaged E1209999.BIN must be 69,599,232 B');
  assert.equal(fs.existsSync(looksBin), true, `missing starter looks: ${looksBin}`);

  const fullMods = [
    'safety_step3_text', 'feature_sd_loader', 'feature_caduceus', 'feature_gamma', 'feature_split', 'feature_art_ux_gpi', 'feature_look_icon', 'feature_exif_name', 'feature_play_name', 'feature_precap', 'feature_osd', 'feature_lens_corr', 'feature_ir_swap', 'feature_movie_s2', 'feature_custom_buttons', 'feature_screenshot', 'feature_sharp_off', 'feature_nf_look', 'feature_aspect_pano', 'feature_video_rot', 'feature_still_fx', 'feature_crash_log', 'feature_panapring', 'feature_lens_info', 'feature_look_page',
  ];
  const syms = getBuildSymbols(fullMods, 'both');

  const cardFile = tp('card_packaged_v0_1_0.bin');
  fs.copyFileSync(TEST_CARD, cardFile);
  const s = await openSession({
    model: 'E120',
    main: pkgBin,
    card: cardFile,
    cardPut: [`EM10MOD\\LOOKS.BIN=${looksBin}`],
    say: () => {},
  });
  let sum;
  try {
    assert.equal(s.step('wait:1500').ok, true, 'packaged boot wait:1500 failed');
    const stBuf = Buffer.from(s.step('read:0x6005ff80:32').hex, 'hex');
    assert.equal(stBuf[4], 1, `expected sd_state=1 on packaged boot, got ${stBuf[4]}`);
    const pPtr = stBuf.readUInt32LE(0);
    assert.ok(pPtr !== 0, 'expected non-zero LOOKS.BIN buffer pointer');
    const hdrBuf = Buffer.from(s.step(`read:0x${pPtr.toString(16)}:32`).hex, 'hex');
    assert.equal(hdrBuf.subarray(0, 4).toString('ascii'), 'EP7B');
    assert.equal(hdrBuf.readUInt16LE(4), 4, 'expected EP7B v4');
    assert.equal(hdrBuf.readUInt16LE(24), 32, 'expected 32 starter looks');

    for (const tok of ['menu', 'up', 'right', 'up', 'ok', 'wait:300']) {
      assert.equal(s.step(tok).ok, true, `packaged fw screen step ${tok} failed`);
    }
    const banner = Buffer.from(s.step(`read:${syms.step3_ver_utf16}:12`).hex, 'hex').toString('utf16le').split('\0')[0];
    assert.equal(banner, '0.5.4', `unexpected packaged banner: ${JSON.stringify(banner)}`);
    const getStr = (id) => {
      const a0 = s.input({ type: 'debug', op: 'call', fn: 0x60946549, regs: { d0: id } }).debug.regs.a0;
      return Buffer.from(s.step(`read:${a0}:48`).hex, 'hex').toString('utf16le').split('\0')[0];
    };
    assert.equal(getStr(0x06bd), 'CadOS', 'GetString(0x06bd) must return CadOS');
    assert.equal(getStr(0x0043), 'Portra 400', 'GetString(0x0043 Pop Art) must return Portra 400');
    assert.equal(getStr(0x06c4), 'Portra 400', 'GetString(0x06c4 ART1) must return Portra 400');
    assert.equal(getStr(0x04f6), 'Portra 400', 'GetString(0x04f6 Color Creator hue=0) must return Portra 400');

    // Return to shooting via s1, open SCP -> select ART1 ("Portra 400") -> capture JPEG
    for (const tok of ['s1', 'wait:300', 'ok', 'wait:200', 'right', 'right', 'right', 'ok', 'wait:200', 'right', 'right', 'right', 'right', 'right', 'right', 'right', 'ok', 'wait:200', 's1', 's2', 'wait:600']) {
      assert.equal(s.step(tok).ok, true, `packaged capture step ${tok} failed`);
    }
    const exRes = s.step('exif:DCIM/100OLYMP/P1010001.JPG');
    assert.equal(exRes.ok, true, 'exif check failed');
    // The emulator writes its photo from the power-on template and never runs the per-photo routine 0x6051000e, so its files stay
    // stock; the look's name is checked on the shot record itself in test_look_grain_emu.mjs photo_name.
    assert.equal(exRes.exif.ImageDescription.trim(), 'OLYMPUS DIGITAL CAMERA', 'the power-on template stays stock');
    assert.equal(exRes.exif.UserComment.trim(), '', 'the power-on template stays stock');

    // Verify Delete defaults to Off (2000), toggles IR Swap when mapped (SID 572 = 2357), and keeps Erase in Play mode
    const rdIrDel = () => Buffer.from(s.step('read:0x6005ffb1:1').hex, 'hex')[0];
    assert.equal(s.step('setting:572').setting?.value, 2000, 'SID 572 must default to 2000 (Off)');
    assert.equal(rdIrDel(), 0, 'initial ir_del_toggle must be 0');
    assert.equal(s.step('delete', 'wait:100').gui, 'SS_COMMON/ID_ST_CA_REQ_DISP');
    assert.equal(rdIrDel(), 0, 'Delete=Off (2000) in LV must NOT toggle ir_del_toggle');
    // Assign Delete Function (SID 572) = IR Swap (2357) and verify LV toggle + SCP stock Delete passthrough
    assert.equal(s.step('SET:572=2357').ok, true);
    assert.equal(s.step('delete', 'wait:100').gui, 'SS_COMMON/ID_ST_CA_REQ_DISP');
    assert.equal(rdIrDel(), 1, 'Delete=2357 in LV must toggle ir_del_toggle -> 1');
    assert.equal(s.step('ok', 'wait:120').gui, 'SS_MENU_LV/ID_ST_MENU_DTL_SCP');
    assert.equal(s.step('delete', 'wait:100').gui, 'SS_MENU_LV/ID_ST_MENU_DTL_SCP');
    assert.equal(rdIrDel(), 1, 'Delete in SCP must stay stock (not toggle IR swap)');
    assert.equal(s.step('s1', 'wait:120').gui, 'SS_COMMON/ID_ST_CA_REQ_DISP');
    assert.equal(s.step('delete', 'wait:100').ok, true);
    assert.equal(rdIrDel(), 0, 'Second Delete=2357 in LV toggles ir_del_toggle -> 0');
    // Switch to Playback -> Delete must open Erase confirmation WITHOUT changing ir_del_toggle
    assert.equal(s.step('play', 'wait:250').gui, 'SS_PLAY_SINGLE/ID_ST_DISP_SIMPLE');
    assert.equal(s.step('delete', 'wait:200').gui, 'SS_MENU_MAIN/ID_ST_WIZARD_MENU_ENTRY');
    assert.equal(rdIrDel(), 0, 'Delete in Play mode must NOT change ir_del_toggle');
    assert.equal(s.step('menu', 'wait:150').ok, true);
    assert.equal(s.step('play', 'wait:200').gui, 'SS_COMMON/ID_ST_CA_REQ_DISP');

    const panaBootSt = Buffer.from(s.step(`read:${syms.panapring_state}:20`).hex, 'hex');
    assert.equal(panaBootSt.readUInt32LE(4), 0, 'packaged panapring valid must start 0 on HLE lens');

    sum = s.close();
    assert.equal(sum.ok, true, `packaged session close failed: ${JSON.stringify(sum.errors)}`);
    log(`- packaged_e1209999_boot: PASS (emulator-only; 69,599,232 B OE booted, EP7B v4 count=32, FW="CadOS:0.5.4", UI/SCP="Portra 400", Delete IR toggle LV/SCP+Play OK; photo hooks and EXIF names: see test_look_grain_emu.mjs)`);
  } catch (err) {
    try { s.close(); } catch {}
    throw err;
  } finally {
    try { fs.unlinkSync(cardFile); } catch {}
  }

  // Packaged E1209999.BIN Aspect Ratio (65:24 & 21:9) SCP UI + Readout + Capture verification
  const cardAspect = tp('card_packaged_aspect.bin');
  fs.copyFileSync(TEST_CARD, cardAspect);
  const sa = await openSession({
    model: 'E120',
    main: pkgBin,
    card: cardAspect,
    cardPut: [`EM10MOD\\LOOKS.BIN=${looksBin}`],
    say: () => {},
  });
  try {
    assert.equal(sa.step('wait:1500').ok, true, 'packaged aspect boot wait failed');
    for (const tok of ['ok', 'wait:150', 'down', 'down', 'down', 'right', 'right', 'wait:100', 'ok', 'wait:150']) {
      assert.equal(sa.step(tok).ok, true, `scp aspect open step ${tok} failed`);
    }
    for (let i = 0; i < 5; i++) {
      assert.equal(sa.step('right').ok, true);
      assert.equal(sa.step('wait:80').ok, true);
    }
    assert.equal(sa.step('setting:270').setting.value, 6, 'expected setting:270 == 6 (65:24) in SCP strip');
    assert.equal(sa.step('ok').ok, true);
    assert.equal(sa.step('wait:150').ok, true);
    assert.equal(sa.step('ok').ok, true);
    assert.equal(sa.step('wait:150').ok, true);
    assert.equal(sa.step('setting:270').setting.value, 6, 'expected setting:270 == 6 on SCP Grid');
    assert.equal(sa.step('ok').ok, true);
    assert.equal(sa.step('wait:150').ok, true);
    assert.equal(sa.step('right').ok, true);
    assert.equal(sa.step('wait:80').ok, true);
    assert.equal(sa.step('setting:270').setting.value, 7, 'expected setting:270 == 7 (21:9) in SCP strip');
    const rdRow0 = Buffer.from(sa.step(`read:${syms.aspect_rd_rows}:30`).hex, 'hex');
    assert.equal(rdRow0.readUInt16LE(12), 4608, 'readout 65:24 L width');
    assert.equal(rdRow0.readUInt16LE(14), 4608, 'readout 21:9 L width');
    assert.equal(rdRow0.readUInt16LE(26), 1696, 'readout 65:24 L height');
    assert.equal(rdRow0.readUInt16LE(28), 1968, 'readout 21:9 L height');

    // Native om-emu calls verifying Split Capture W/H, HiRes W/H, RecView, u16whcode ratios, ORF_JT, S6_JT, and Display rects
    const callDbg = (fn, regs, frame) => {
      const res = sa.input({ type: 'debug', op: 'call', fn, regs, ...(frame ? { frame } : {}) });
      assert.equal(res.debug?.ok, true, `debug call 0x${fn.toString(16)} failed: ${JSON.stringify(res.debug)}`);
      return res.debug.regs;
    };
    const callD0 = (fn, d0, d1 = 0, frame) => parseInt(callDbg(fn, { d0, d1 }, frame).d0, 16) >>> 0;
    const callA0 = (fn, d0, d1 = 0, frame) => parseInt(callDbg(fn, { d0, d1 }, frame).a0, 16) >>> 0;
    const readMem = (addr, len) => Buffer.from(sa.step(`read:0x${addr.toString(16)}:${len}`).hex, 'hex');

    // SplitW (0x604fcf5e) & SplitH (0x604fcf72) across size classes + stock preservation on id=1..4
    assert.equal(callD0(0x604fcf5e, 1, 0), 4608, 'SplitW(4:3, 0)');
    assert.equal(callD0(0x604fcf72, 1, 0), 3456, 'SplitH(4:3, 0)');
    assert.equal(callD0(0x604fcf5e, 3, 5), 640, 'SplitW(16:9, 5)');
    assert.equal(callD0(0x604fcf72, 3, 5), 360, 'SplitH(16:9, 5)');
    for (const [cls, ew6, eh6, ew7, eh7] of [
      [0, 4608, 1696, 4608, 1968],
      [2, 160, 64, 160, 64],
      [3, 1920, 704, 1920, 816],
      [4, 320, 112, 320, 144],
      [5, 640, 240, 640, 272],
      [6, 1024, 384, 1024, 432],
      [7, 1280, 480, 1280, 544],
      [8, 1600, 592, 1600, 688],
      [11, 2560, 944, 2560, 1104],
      [13, 3200, 1184, 3200, 1376],
      [17, 4032, 1488, 4032, 1728],
      [19, 4608, 1696, 4608, 1968],
      [20, 7296, 2688, 7296, 3120],
    ]) {
      assert.equal(callD0(0x604fcf5e, 6, cls), ew6, `SplitW(65:24, ${cls})`);
      assert.equal(callD0(0x604fcf72, 6, cls), eh6, `SplitH(65:24, ${cls})`);
      assert.equal(callD0(0x604fcf5e, 7, cls), ew7, `SplitW(21:9, ${cls})`);
      assert.equal(callD0(0x604fcf72, 7, cls), eh7, `SplitH(21:9, ${cls})`);
    }
    // 2x HiRes (0x604fcf86/96) & RecView (0x604fd146/56)
    assert.equal(callD0(0x604fcf86, 6), 9216, 'HiResW(65:24)');
    assert.equal(callD0(0x604fcf96, 6), 3408, 'HiResH(65:24)');
    assert.equal(callD0(0x604fcf86, 7), 9216, 'HiResW(21:9)');
    assert.equal(callD0(0x604fcf96, 7), 3952, 'HiResH(21:9)');
    assert.equal(callD0(0x604fd146, 6), 640, 'RecViewW(65:24)');
    assert.equal(callD0(0x604fd156, 6), 240, 'RecViewH(65:24)');
    assert.equal(callD0(0x604fd146, 7), 640, 'RecViewW(21:9)');
    assert.equal(callD0(0x604fd156, 7), 272, 'RecViewH(21:9)');
    assert.equal(callD0(0x604fd146, 1), 640, 'RecViewW(4:3)');
    assert.equal(callD0(0x604fd156, 1), 480, 'RecViewH(4:3)');

    // u16whcode getters: 0x604810fe (4608 base) & 0x60494368 (3328 base) including ratio bytes!
    for (const [aid, ew, eh, rw, rh] of [[6, 4608, 1696, 65, 24], [7, 4608, 1968, 21, 9], [1, 4608, 3456, 4, 3]]) {
      const ptr = callA0(0x604810fe, aid, 0, [0, 0]);
      const b6 = readMem(ptr, 6);
      assert.equal(b6.readUInt16LE(0), ew, `0x604810fe(${aid}).w`);
      assert.equal(b6.readUInt16LE(2), eh, `0x604810fe(${aid}).h`);
      assert.equal(b6[4], rw, `0x604810fe(${aid}).ratioW`);
      assert.equal(b6[5], rh, `0x604810fe(${aid}).ratioH`);
    }
    for (const [aid, ew, eh, rw, rh] of [[6, 3328, 1232, 65, 24], [7, 3328, 1424, 21, 9], [3, 3328, 1872, 16, 9]]) {
      const ptr = callA0(0x60494368, aid);
      const b6 = readMem(ptr, 6);
      assert.equal(b6.readUInt16LE(0), ew, `0x60494368(${aid}).w`);
      assert.equal(b6.readUInt16LE(2), eh, `0x60494368(${aid}).h`);
      assert.equal(b6[4], rw, `0x60494368(${aid}).ratioW`);
      assert.equal(b6[5], rh, `0x60494368(${aid}).ratioH`);
    }

    // ORF_JT (0x606149ec) & S6_JT (0x60b80b1c) & Display/Playback geometry tables
    const orfJt = readMem(0x606149ec, 36);
    assert.equal(orfJt.readUInt32LE(20), 0x604f904e, 'ORF_JT[6] width-limited');
    assert.equal(orfJt.readUInt32LE(24), 0x604f904e, 'ORF_JT[7] width-limited');
    const s6Jt = readMem(0x60b80b1c, 36);
    assert.equal(s6Jt.readUInt32LE(24), 0x6089a5d7, 'S6_JT[6] wide fit');
    assert.equal(s6Jt.readUInt32LE(28), 0x6089a5d7, 'S6_JT[7] wide fit');
    const rect16 = readMem(0x606150d8, 32);
    assert.deepEqual([...Array(8)].map((_, i) => rect16.readUInt16LE(i * 2)), [0, 120, 640, 240, 0, 120, 639, 359], 'RECT16[6]');
    assert.deepEqual([...Array(8)].map((_, i) => rect16.readUInt16LE(16 + i * 2)), [0, 104, 640, 272, 0, 104, 639, 375], 'RECT16[7]');
    const playBox = readMem(0x6062354a, 18);
    assert.deepEqual([0, 2, 4, 6].map((o) => playBox.readUInt16LE(o)), [640, 240, 0, 120], 'PLAY_BOX_10B[6]');
    assert.deepEqual([10, 12, 14, 16].map((o) => playBox.readUInt16LE(o)), [640, 272, 0, 104], 'PLAY_BOX_10B[7]');
    const pairU16 = readMem(0x606234fc, 8);
    assert.deepEqual([0, 2, 4, 6].map((o) => pairU16.readUInt16LE(o)), [16, 9, 16, 9], 'PAIR_U16[6,7]');
    const u16wh640 = readMem(0x60625300, 8);
    assert.deepEqual([0, 2, 4, 6].map((o) => u16wh640.readUInt16LE(o)), [640, 240, 640, 272], 'U16WH_SEC3[disp=1][6,7]');
    const pairU8 = readMem(0x601d07d6, 4);
    assert.equal(pairU8.toString('hex'), '10091009', 'PAIR_U8[6,7]');
    const grid320 = readMem(0x603b7022, 16);
    assert.deepEqual([...Array(8)].map((_, i) => grid320.readUInt16LE(i * 2)), [0, 320, 30, 210, 0, 320, 30, 210], 'GRID320[6,7]');
    const tvSd = readMem(0x601acd0c, 8);
    assert.deepEqual([0, 2, 4, 6].map((o) => tvSd.readUInt16LE(o)), [720, 272, 720, 304], 'TV_SD[6,7]');

    for (const tok of ['ok', 'wait:150', 's1', 's2', 'wait:600']) {
      assert.equal(sa.step(tok).ok, true, `21:9 capture step ${tok} failed`);
    }
    const ex219 = sa.step('exif:DCIM/100OLYMP/P1010001.JPG');
    assert.equal(ex219.ok, true, '21:9 capture exif check failed');
    const sumA = sa.close();
    assert.equal(sumA.ok, true, `packaged aspect session close failed: ${JSON.stringify(sumA.errors)}`);
    log('- packaged_aspect_6524_219: PASS (emulator-only; SCP 65:24/21:9 selection, SplitW/H, HiRes, RecView, u16whcode ratios, ORF_JT, S6_JT, RECT16, PLAY_BOX_10B, PAIR_U16/U8, GRID320, TV, S1/S2 capture OK)');
  } catch (err) {
    try { sa.close(); } catch {}
    throw err;
  } finally {
    try { fs.unlinkSync(cardAspect); } catch {}
  }
}

async function main() {
  ensureCardAndFixtures();
  // `node test_em10ii_emu.mjs testA,testB` runs a subset (lets parts run side by side)
  const only = process.argv[2]?.split(',');
  for (const fn of [
    testSafetyStep3,
    testSafetyStep4,
    testSafetyStep5,
    testSdLoader,
    testCaduceusAndGamma,
    testStageDFullUx,
    testPackagedFirmwareBoot,
  ]) if (!only || only.includes(fn.name)) await fn();
  log(`\n${only ? 'SELECTED' : 'ALL EXECUTED'} E120 EMULATOR TESTS PASSED (emulator-only)`);

  if (only) return; // a subset must not replace the full log
  const logDir = path.join(ROOT, 'port/docs/test_logs');
  fs.mkdirSync(logDir, { recursive: true });
  const header = [
    '# Caduceus-EM10II v0.5.4 Automated Emulator Test Log',
    '',
    '- **Status:** `emulator-only` (all checks + packaged `dist/v0.5.4/DCOLYMP/E1209999.BIN` boot run in `om-emu` with `OM_EMU_MODEL=E120`; what was seen on a camera: `phase4_hardware.md`)',
    '- **Stock Firmware:** `OLY_E_120_1400_0000_0000.BIN` (E120 v1.4, SHA-256 `ff9d302318ecf6e06c0b31c181fc6a185e93623e819749db31cec7977fa92052`)',
    '',
  ].join('\n');
  fs.writeFileSync(path.join(logDir, 'v0.5.4_emu.md'), header + LOG.join('\n') + '\n');
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
