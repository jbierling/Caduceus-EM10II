#!/usr/bin/env node
/**
 * test_lens_info_emu.mjs - checks for the lens list (feature_lens_info, port/docs/lens_info.md). Emulator-only.
 *   node port/scripts/test_lens_info_emu.mjs [case ...]
 * Without arguments it builds once and runs every case in its own process, four at a time. Screenshots: tmp/lens_info/.
 * The emulator has no saved settings in flash and refuses flash writes: a saved image is staged, and the camera's own save is
 * run up to the flash write only. It holds the whole firmware from the start and never sets the camera's "section loaded"
 * flags, so they are set here. It makes JPEG files only: ORF headers come from the camera's own EXIF writer, called directly.
 */
import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';

const ME = fileURLToPath(import.meta.url), ROOT = path.resolve(path.dirname(ME), '../..');
const TMP = path.join(ROOT, 'tmp/lens_info'), EDITS = path.join(ROOT, 'build/lens_info/edits.json'), SYMS = path.join(TMP, 'syms.json');
const EMU = path.join(ROOT, 'refs_om_emu/emu');
const RAM = 0x61b3cac0, RAM_U = 0xa1b3cac0, SHADOW = 0xa1e92c00, SIZE = 0x20000, BLOCK = 0x1c000, LEN = 512;
const FLAG = 0xa1bf83f4, BANK_PTR = 0x61b5eb10, NOTATION = 0x10021020, KEYS = 0x60d4e860, STATE = 0x60da8000, CODE = [0x60da5000, 0x60da6800];
const LOADED = 0xa1c18044, SIGN = 0x60da8ffc, EXIF_WRITE = 0x6050e78f, RECORD = 0x618943fc, RECORD_LEN = 20004, SCRATCH = 0x60dc0000;   // RECORD: the camera's blank EXIF record
const T = 36, UI = STATE, VARS = STATE + T * 27, DB = VARS + 20, WHEEL = DB + LEN;   // struct ui, then cur, field, confirm, stores, refused, block, number screen
const h = (x) => '0x' + (x >>> 0).toString(16);
const run = (cmd, args) => spawnSync(cmd, args, { cwd: ROOT, encoding: 'utf8' });

function prepare() {
  fs.mkdirSync(TMP, { recursive: true });
  let r = run('python3', ['port/scripts/build_em10ii.py', '--module', 'precap_osd', '--emit-edits', EDITS, '--verify-determinism']);
  assert.equal(r.status, 0, r.stderr);
  r = run('python3', ['-c', `import sys,json;sys.path.insert(0,'port/scripts')
import build_em10ii as b
c=json.loads(b.CFG_PATH.read_text());m=b.check_stock_and_decode(c)[2][0x100]['dec']
h={'symbols':{},'selected_modules':set(b.TARGETS['lens_info']),'assemble_asm':b.assemble_asm,'assemble_multi_asm':b.assemble_multi_asm,'audit_mn10300_code':b.audit_mn10300_code}
p=b.load_patch_module('feature_lens_info').build(c,m,h);o=${KEYS}-int(c['stock']['main_base'],16)
print(json.dumps({'symbols':p['symbols'],'keys':m[o:o+910].hex()}))`]);
  assert.equal(r.status, 0, r.stderr);
  fs.writeFileSync(SYMS, r.stdout);
}

const fixSum = (img) => { img.writeUInt16LE(0, 2); let t = 0; for (let i = 0; i < SIZE; i += 2) t += img.readUInt16LE(i); img.writeUInt16LE(-t & 0xffff, 2); };
const sum16 = (img) => { let t = 0; for (let i = 0; i < SIZE; i += 2) t += img.readUInt16LE(i); return t & 0xffff; };

/* the stored block, written independently of the C code */
function encode(lenses, selected = 0, serial = 7) {
  const b = Buffer.alloc(LEN); b.write('CADLENS1', 0, 'latin1'); b.writeUInt16LE(1, 8); b.writeUInt16LE(LEN, 10); b.writeUInt16LE(10, 12); b.writeUInt16LE(selected, 14); b.writeUInt32LE(serial, 16);
  lenses.forEach((l, i) => { if (!l) return; const o = 32 + 48 * i; b.write(l[0], o, 'latin1'); b.writeUInt32LE(Math.round(l[1] * 100), o + 32); b.writeUInt32LE(Math.round(l[2] * 100), o + 36); });
  b.writeUInt32LE(zlib.crc32(b) >>> 0, 20);
  return b;
}
function decode(b) {
  const z = Buffer.from(b); z.writeUInt32LE(0, 20);
  assert.equal(b.toString('latin1', 0, 8), 'CADLENS1'); assert.equal(b.readUInt32LE(20), zlib.crc32(z) >>> 0, 'block checksum');
  return { selected: b.readUInt16LE(14), serial: b.readUInt32LE(16), lenses: Array.from({ length: 10 }, (_, i) => { const o = 32 + 48 * i; return [b.toString('latin1', o, o + 32).replace(/\0[^]*$/, ''), b.readUInt32LE(o + 32) / 100, b.readUInt32LE(o + 36) / 100]; }) };
}

async function open(name, { block = null, stage = true, late = [], loaded = 'ff' } = {}) {
  const { openSession } = await import(path.join(EMU, 'host/session.mjs'));
  const { symbols, keys } = JSON.parse(fs.readFileSync(SYMS)), sym = Object.fromEntries(Object.entries(symbols).map(([k, v]) => [k, parseInt(v, 16)])), kt = Buffer.from(keys, 'hex');
  const hits = [];
  /* the emulator's lens is an electronic one that reports 25 mm; a manual lens reports none: 0/10 in the photo's record */
  let cleared = 0, wrote = false;
  const atStop = (r) => { wrote = !wrote; if (wrote) return `write:${h(+r.stopped.regs.a0 + 2388)}=000000000a000000`; cleared++; return 'resume'; };
  const s = await openSession({ model: 'E120', patch: [EDITS], say: () => {}, atStop, onRecord: (r) => { if (r.hits) hits.push(...r.hits); assert.ok(!r.hits_dropped, 'trace hits dropped'); } });
  const o = { sym, hits, shots: 0, key: 0 };
  o.ok = (t) => { const q = s.step(t); assert.ok(q.ok, `${name}: ${t}: ${q.error}`); return q; };
  o.do = (...ts) => { for (const t of ts.flatMap((t) => { const m = /^(\w+)\*(\d+)$/.exec(t); return m ? Array(+m[2]).fill(m[1]) : [t]; })) o.ok(t); };
  o.read = (a, n) => { const p = []; for (let i = 0; i < n; i += 4096) p.push(Buffer.from(o.ok(`read:${h(a + i)}:${Math.min(4096, n - i)}`).hex, 'hex')); return Buffer.concat(p); };
  o.write = (a, b) => { for (let i = 0; i < b.length; i += 4096) o.ok(`write:${h(a + i)}=${b.subarray(i, i + 4096).toString('hex')}`); };
  o.shot = (t) => o.ok(`shot:${path.join(TMP, `${name}_${String(++o.shots).padStart(2, '0')}_${t}.png`)}`);
  o.text = (i) => o.read(UI + T * i, T).toString('latin1').replace(/\0[^]*$/, '');
  o.list = () => Array.from({ length: 10 }, (_, i) => [o.text(i), o.text(10 + i)]);
  o.edit = () => ({ head: o.text(20), fields: [21, 22, 23, 24].map(o.text) });
  o.vars = () => { const b = o.read(VARS, 20); return { cur: b.readUInt32LE(0), field: b.readUInt32LE(4), confirm: b.readUInt32LE(8), stores: b.readUInt32LE(12), refused: b.readUInt32LE(16) }; };
  o.block = (v = RAM) => o.read(v + BLOCK, LEN);
  o.menuA = () => { o.do('menu', 'left', 'down*3', 'right', 'right', 'down*13'); };
  o.openList = () => { o.menuA(); o.do('right'); };
  /* the stock keyboard: shortest way over its own key table {up, down, left, right, character}; 90 = END */
  o.go = (to) => {
    const from = new Map([[o.key, null]]), q = [o.key];
    while (q.length && !from.has(to)) { const k = q.shift(); ['up', 'down', 'left', 'right'].forEach((d, i) => { const n = kt.readUInt16LE(10 * k + 2 * i); if (!from.has(n)) { from.set(n, [k, d]); q.push(n); } }); }
    const w = []; for (let k = to; from.get(k); k = from.get(k)[0]) w.unshift(from.get(k)[1]);
    for (const k of w) o.do(`${k}:down`, 'wait:50', `${k}:up`, 'wait:150');   // short presses: a held key repeats
    o.key = to;
  };
  o.type = (str) => { for (const c of str) { let k = 0; while (kt.readUInt16LE(10 * k + 8) !== c.charCodeAt(0)) assert.ok(++k < 91, `no key ${c}`); o.go(k); o.do('ok'); } };
  o.end = () => { o.go(90); o.do('ok'); };
  o.enter = (str) => { o.key = 0; o.do('right'); o.type(str); o.end(); };     // from the field's row: keyboard, text, END
  /* the number screen */
  o.wheel = () => { const b = o.read(WHEEL, 8); return { digits: [...b.subarray(0, b[5])].join(''), cursor: b[6], fnum: b[7] }; };
  o.dial = (str) => {                                        // the screen is open: turn every digit to str's the shorter way
    const { digits, cursor, fnum } = o.wheel(); assert.equal(str.length, digits.length); o.do(...Array(cursor).fill('left'));
    [...str].forEach((c, i) => { const n = !fnum && !i ? 3 : 10, up = (+c - +digits[i] + n) % n; o.do(...(up <= n / 2 ? Array(up).fill('up') : Array(n - up).fill('down')), ...(i + 1 < str.length ? ['right'] : [])); });
    assert.equal(o.wheel().digits, str);
  };
  o.set = (str) => { o.do('right'); o.dial(str); o.do('ok'); };               // from the field's row
  o.close = () => { const q = s.close(); assert.ok(q.ok, `${name}: ${JSON.stringify(q.errors)}`); };
  o.photo = () => {                                          // the newest file on the card
    const n = cleared; o.do(`break:${h(o.sym.lens_exif_gate)}`, 's1', 's2', 'wait:2000', 'break:off'); assert.equal(cleared, n + 1, 'one photo record written');
    const p = JSON.stringify(o.ok('card-ls')).match(/DCIM[^"]*?\.JPG/g).sort().at(-1), f = path.join(TMP, `${name}_${path.basename(p)}`);
    o.ok(`card-get:${p}=${f}`); return fs.readFileSync(f);
  };
  o.ok('wait:1500'); o.ok(`write:${h(LOADED)}=${loaded}`);
  if (stage) {
    const img = o.read(RAM, SIZE); img.writeUInt32LE(41, 4); if (block) block.copy(img, BLOCK); fixSum(img);
    for (const b of [RAM, RAM_U, SHADOW]) o.write(b, img);
    o.ok(`write:${h(FLAG)}=0000`);
    o.before = img;
  }
  for (const w of late) o.ok(w);
  return o;
}
const three = (o) => [RAM, RAM_U].map((v) => o.block(v));
const lenses = [['Helios 44-2', 58, 2], ['Samyang 7.5mm Fisheye', 7.5, 3.5], ['Voigtlander Nokton 25mm F0.95 II', 25, 0.95].map((x, i) => (i ? x : x.slice(0, 31)))];

/* --- EXIF, read independently of the C code: { 'ifd:tag': value }, values as arrays, texts cut at the zero --- */
function tiff(b, at = 0) {
  const out = {}, SIZES = [0, 1, 1, 2, 4, 8, 1, 1, 2, 4, 8, 4, 8, 4];
  const ifd = (name, off, base) => {
    for (let i = 0, n = b.readUInt16LE(base + off); i < n; i++) {
      const e = base + off + 2 + 12 * i, tag = b.readUInt16LE(e), type = b.readUInt16LE(e + 2), cnt = b.readUInt32LE(e + 4), len = SIZES[type] * cnt;
      const p = len > 4 ? base + b.readUInt32LE(e + 8) : e + 8;
      const val = type === 2 ? b.toString('latin1', p, p + cnt).replace(/\0[^]*$/, '') : type === 5 ? Array.from({ length: cnt }, (_, k) => `${b.readUInt32LE(p + 8 * k)}/${b.readUInt32LE(p + 8 * k + 4)}`)
        : type === 3 ? Array.from({ length: cnt }, (_, k) => b.readUInt16LE(p + 2 * k)) : b.toString('hex', p, p + Math.min(len, 64));
      out[`${name}:${tag.toString(16)}`] = val;
      if (name === 'ifd0' && tag === 0x8769) ifd('exif', b.readUInt32LE(e + 8), base);
      if (tag === 0x927c) { assert.equal(b.toString('latin1', p, p + 10), 'OLYMPUS\0II'); ifd('oly', 12, p); }
      if (name === 'oly' && tag === 0x2010) ifd('equip', b.readUInt32LE(e + 8), base);
    }
  };
  ifd('ifd0', b.readUInt32LE(at + 4), at); return out;
}
const LENS_TAGS = ['exif:829d', 'exif:920a', 'exif:9205', 'exif:a432', 'exif:a434', 'equip:201', 'equip:203', 'equip:205', 'equip:206', 'equip:207', 'equip:208', 'equip:20a'];
const lensOf = (t) => Object.fromEntries(LENS_TAGS.map((k) => { assert.ok(k in t, `tag ${k} is not in the file`); return [k, t[k]]; }));
const others = (t) => Object.fromEntries(Object.entries(t).filter(([k]) => !LENS_TAGS.includes(k)));
const jpegTiff = (b) => { assert.equal(b.readUInt16BE(0), 0xffd8); assert.equal(b.toString('latin1', 6, 10), 'Exif'); return tiff(b, 12); };
const HELIOS = { 'exif:829d': ['20/10'], 'exif:920a': ['58/1'], 'exif:9205': ['512/256'], 'exif:a432': ['58/1', '58/1', '20/10', '20/10'], 'exif:a434': 'Helios 44-2', 'equip:201': '000000000000', 'equip:203': 'Helios 44-2',
  'equip:205': [512], 'equip:206': [512], 'equip:207': [58], 'equip:208': [58], 'equip:20a': [512] };

const refuse = (code, o, why) => async (n) => {
  const s = await open(n, o); const b = three(s);
  s.openList(); s.do('right'); s.enter('A');
  assert.equal(s.vars().refused, code); assert.equal(s.vars().stores, 0); three(s).forEach((x, i) => assert.ok(x.equals(b[i]), 'block changed'));
  assert.equal(s.edit().head, 'Lens 1 - NOT SAVED'); s.shot('edit'); s.do('menu'); assert.equal(s.text(26), `NOT SAVED: reason ${code}`); s.shot('list'); s.close();
  return `${why}: nothing written, the screen says so`;
};
const cases = {
  create: async (n) => {                                     // the whole way, by key presses
    const o = await open(n); o.menuA(); o.shot('menu_a'); o.do('right'); o.shot('empty_list');
    assert.deepEqual(o.list()[0], ['1. ---', '']);
    o.do('ok'); o.shot('empty_lens');                        // OK on an empty place opens it
    for (const v of [RAM, RAM_U]) { o.ok(`trace:mem:${h(v)}:${BLOCK}:w`); o.ok(`trace:mem:${h(v + BLOCK + LEN)}:${SIZE - BLOCK - LEN}:w`); }   // all but the block
    o.key = 0; o.do('right'); o.type('Helios 44-2'); o.shot('keyboard_name'); o.end();
    assert.equal(o.edit().fields[0], 'Helios 44-2');
    o.do('down', 'right'); o.shot('focal_empty'); o.dial('00580'); o.shot('focal'); o.do('ok');
    o.do('down', 'right'); o.shot('aperture_empty'); o.dial('0200'); o.shot('aperture'); o.do('ok'); o.shot('lens');
    assert.deepEqual(o.edit(), { head: 'Lens 1', fields: ['Helios 44-2', '58.0mm', 'F 2.00', ''] });
    o.do('menu'); o.shot('list'); assert.deepEqual(o.list()[0], ['1. Helios 44-2', '58mm F2.0']);
    o.do('ok'); o.shot('selected'); assert.equal(o.list()[0][0], '* 1. Helios 44-2');
    o.ok('trace:off');
    const want = encode([lenses[0]], 1, 4); three(o).forEach((b) => assert.ok(b.equals(want), `stored ${b.toString('hex')}`));
    const ours = o.hits.filter((x) => { const pc = Number(x.pc) + NOTATION; return pc >= CODE[0] && pc < CODE[1]; });
    assert.equal(ours.length, 0, `${ours.length} stores outside the block`); assert.equal(o.vars().stores, 4);
    const img = o.read(RAM, SIZE); assert.ok(img.subarray(BLOCK + LEN).equals(o.before.subarray(BLOCK + LEN)));
    assert.ok(o.read(SHADOW, SIZE).equals(o.before), 'saved copy changed');
    const obj = o.read(BANK_PTR, 4).readUInt32LE(0);         // the camera's own save, up to its flash write
    o.ok(`call:0x60074ead:a0=${h(obj)},stop=0x60074f0f,limit=50000000`);
    const sv = o.read(RAM, SIZE); assert.equal(sum16(sv), 0); assert.equal(sv.readUInt32LE(4), 42); assert.ok(sv.subarray(BLOCK, BLOCK + LEN).equals(want));
    o.close();
    return 'typed with the camera\'s keys, stored in both views as designed, no store of ours outside the block, and the camera\'s own save then makes a valid image';
  },
  reload: async (n) => {
    const o = await open(n, { block: encode(lenses, 2) }); o.openList(); o.shot('list');
    assert.deepEqual(o.list().slice(0, 4), [['1. Helios 44-2', '58mm F2.0'], ['* 2. Samyang 7.5mm Fi..', '7.5mm F3.5'], ['3. Voigtlander Nokt..', '25mm F0.95'], ['4. ---', '']]);
    o.do('ok'); assert.equal(decode(o.block()).selected, 1); assert.equal(o.vars().stores, 1);
    o.do('ok'); assert.equal(decode(o.block()).selected, 0);
    o.do('down', 'down', 'right'); o.shot('lens3'); assert.deepEqual(o.edit(), { head: 'Lens 3', fields: ['Voigtlander ..', '25.0mm', 'F 0.95', ''] });
    o.do('right'); o.shot('long_name'); o.do('ok*2'); o.key = 0; o.go(90); o.do('ok'); // already 31 characters: no more go in
    assert.deepEqual(decode(o.block()).lenses.slice(0, 3), lenses);
    o.write(RAM + BLOCK, encode([['W'.repeat(31), 9999.99, 99.99], ['m'.repeat(31), 1234.5, 0], ['', 50, 0]], 1));
    o.do('menu', 'menu', 'right'); o.shot('widest'); assert.deepEqual(o.list()[2], ['3. (no name)', '50mm']); o.do('right'); o.shot('widest_lens'); o.close();
    return 'a saved list comes back, OK marks and unmarks, a 31-character name is kept and cannot grow';
  },
  delete: async (n) => {
    const o = await open(n, { block: encode(lenses, 2) }); o.openList(); o.do('down', 'right', 'down*3', 'ok'); o.shot('confirm');
    assert.equal(o.edit().fields[3], 'Press OK again'); assert.equal(o.vars().stores, 0);
    o.do('up', 'right', 'menu', 'down'); assert.equal(o.edit().fields[3], '', 'opening a field takes the question back');
    o.do('ok', 'ok'); o.shot('deleted'); assert.deepEqual(o.edit().fields, ['', '---', '-.-', '']);
    const d = decode(o.block()); assert.deepEqual(d.lenses[1], ['', 0, 0]); assert.equal(d.selected, 0); assert.deepEqual(d.lenses[0], lenses[0]);
    o.do('ok'); assert.equal(o.vars().stores, 1); o.close();
    return 'needs two presses, removes only that lens and its mark';
  },
  cancel: async (n) => {
    const b = encode(lenses, 1), o = await open(n, { block: b }); o.openList(); o.do('right', 'right'); o.key = 0; o.type('XY'); o.do('menu');
    assert.equal(o.edit().fields[0], 'Helios 44-2'); assert.ok(o.block().equals(b)); assert.equal(o.vars().stores, 0); o.close();
    return 'MENU on the keyboard keeps the old name and writes nothing';
  },
  numbers: async (n) => {                                     // what goes in comes out, in the list and on the screen
    const o = await open(n, { block: encode(lenses, 1) }); o.openList(); o.do('right', 'down'); let k = 0;
    const put = (f, str, val, text, again = str) => { o.set(str); assert.equal(decode(o.block()).lenses[0][f], val); assert.equal(o.edit().fields[f], text); o.do('right'); assert.equal(o.wheel().digits, again); o.do('menu'); k++; };
    for (const x of [['00075', 7.5, '7.5mm'], ['20001', 2000, '2000.0mm', '20000'], ['29999', 2000, '2000.0mm', '20000'], ['20000', 2000, '2000.0mm'], ['19999', 1999.9, '1999.9mm'], ['09999', 999.9, '999.9mm'], ['10000', 1000, '1000.0mm'], ['00001', 0.1, '0.1mm'], ['00000', 0, '---'], ['00850', 85, '85.0mm']]) put(1, ...x);
    o.do('down'); for (const x of [['0095', 0.95, 'F 0.95'], ['9999', 99.99, 'F 99.99'], ['0001', 0.01, 'F 0.01'], ['0000', 0, '-.-'], ['1108', 11.08, 'F 11.08']]) put(2, ...x);
    assert.deepEqual(decode(o.block()).lenses, [['Helios 44-2', 85, 11.08], ...lenses.slice(1), ...Array(7).fill(['', 0, 0])]); assert.equal(o.vars().stores, k); o.close();
    return `${k} values set with the keys, stored, shown and shown again as digits`;
  },
  digits: async (n) => {                                      // the keys of the number screen
    const b = encode(lenses, 1), o = await open(n, { block: b }); o.openList(); o.do('right', 'down', 'right');
    const is = (digits, cursor) => { const w = o.wheel(); assert.deepEqual([w.digits, w.cursor], [digits, cursor]); };
    is('00580', 2); o.do('up'); is('00680', 2); o.do('down*7'); is('00980', 2); o.do('up'); is('00080', 2);
    o.do('left*4'); is('00080', 0); o.do('up'); is('10080', 0); o.do('up'); is('20080', 0); o.do('up'); is('00080', 0); o.do('down*2'); is('10080', 0);   // the first digit is 0, 1 or 2
    o.do('right*6'); is('10080', 4); o.do('down'); is('10089', 4); o.shot('last');
    for (const key of ['info', 'delete']) o.do(key); is('10089', 4);
    o.do('menu'); assert.equal(o.edit().fields[1], '58.0mm'); assert.ok(o.block().equals(b), 'MENU must not store');
    o.do('down', 'right'); is('0200', 1); o.do('left*3', 'down'); is('9200', 0); o.do('up', 'right*5', 'up'); is('0201', 3); o.shot('aperture_last');
    o.do('s1', 'wait:500'); assert.ok(o.block().equals(b), 'closing with the shutter button must not store');
    // dials: one changes the digit, the other one moves
    const dial = (sub, steps) => o.ok(`call:${h(o.sym.lens__li_dial)}:d0=${sub},d1=${h(steps)},frame=0/0,limit=5000000`);
    is('0201', 3); dial(0, -1); is('0202', 3); dial(0, 1); is('0201', 3); dial(1, -1); is('0201', 2); dial(1, 1); is('0201', 3);
    assert.equal(o.vars().stores, 0); o.close();
    return 'digits turn both ways and wrap, the cursor stops at the ends, no other characters, MENU and the shutter button leave without storing';
  },
  stock_digits: async (n) => {                                // the camera's own digit screens, against the stock firmware
    const { openSession } = await import(path.join(EMU, 'host/session.mjs')); const seen = [];
    for (const st of [0x4c, 0xa2, 0x105]) { const two = [];
      for (const patch of [[], [EDITS]]) {
        const s = await openSession({ model: 'E120', patch, say: () => {} }), f = []; const ok = (t) => { const q = s.step(t); assert.ok(q.ok, `${h(st)} ${t}: ${q.error}`); return q; };
        for (const t of ['wait:1200', 'menu', 'right', ...Array(6).fill('down'), 'right', 'down', 'right', 'down', 'right', 'wait:200', `write:0x60d2d464=${Buffer.from([st & 255, st >> 8, 0, 0]).toString('hex')}`]) ok(t);
        for (const t of ['right', 'up', 'right', 'down', 'down', 'ok']) f.push(ok(t).frame); s.close(); two.push(f);
      }
      assert.deepEqual(two[1], two[0]); assert.ok(new Set(two[0]).size >= 4); seen.push(h(st)); }
    return `the camera's digit screens ${seen.join(', ')} look and work as in the stock firmware`;
  },
  damaged: async (n) => {
    const b = encode(lenses, 1); b[40] ^= 1; const o = await open(n, { block: b }); o.openList(); assert.deepEqual(o.list()[0], ['1. ---', '']);
    o.do('right'); o.enter('B'); assert.deepEqual(decode(o.block()).lenses.map((x) => x[0]), ['B', ...Array(9).fill('')]); o.close();
    return 'a list with a wrong checksum counts as empty';
  },
  foreign: refuse(6, { block: Buffer.concat([Buffer.alloc(300), Buffer.from([1]), Buffer.alloc(LEN - 301)]) }, 'other data in the place'),
  save_running: refuse(5, { late: [`write:${h(RAM + 4)}=2a000000`, `write:${h(RAM_U + 4)}=2a000000`] }, 'save counters differ'),
  refused_image: refuse(4, { late: [`write:${h(FLAG)}=0100`] }, 'camera refused its saved settings at this start'),
  not_loaded: refuse(3, { stage: false }, 'no saved image in the camera'),
  artist: async (n) => {
    const b = encode(lenses, 1), o = await open(n, { block: b }); o.do('menu', 'left', 'down*3', 'right', 'down*7', 'right', 'down*6', 'right'); o.shot('copyright_page'); o.do('down', 'right');
    o.key = 0; o.type('Joe'); o.shot('artist_keyboard'); o.end(); o.shot('after'); o.do('right'); o.shot('artist_again');
    const t = o.read(0x619a5de0, 32), txt = o.read(t.readUInt32LE(20), 2 * t.readUInt16LE(24)).toString('utf16le');
    assert.equal(txt, 'Joe'); assert.equal(t.readUInt16LE(28), 63); assert.ok(o.block().equals(b)); assert.equal(o.vars().stores, 0); o.close();
    return 'Artist Name still loads and stores its own text (63 characters), the lens list is not touched';
  },
  shooting: async (n) => {                                    // nothing else uses the memory the module sits in
    const b = encode(lenses, 1), o = await open(n, { block: b }); const code = o.read(CODE[0], STATE - CODE[0]);
    o.ok(`trace:mem:${h(CODE[0])}:0x4000:w`); o.ok(`trace:mem:${h(CODE[0] + 0x40000000)}:0x4000:w`);
    o.do('s1', 's2', 'wait:2000', 's2', 'wait:2000', 'play', 'wait:1000', 'play', 'wait:500');
    o.ok('trace:off'); assert.deepEqual(o.hits, []); assert.match(JSON.stringify(o.ok('card-ls')), /\.(JPG|ORF)/i, 'no photo on the card');
    o.openList(); o.do('ok', 'right');
    assert.ok(o.read(CODE[0], STATE - CODE[0]).equals(code), 'code or tables changed'); assert.equal(o.edit().head, 'Lens 1'); o.close();
    return 'two photos and playback work; nothing writes to the module\'s memory meanwhile; the list works afterwards';
  },
  photo: async (n) => {                                       // no mark, then the mark set with the camera's keys, then taken away
    const o = await open(n, { block: encode(lenses, 0) }), a = jpegTiff(o.photo());
    o.openList(); o.do('ok', 'menu', 'menu', 'menu', 'wait:500'); assert.equal(decode(o.block()).selected, 1); const b = jpegTiff(o.photo());
    o.do('menu', 'right', 'down*13', 'right', 'ok'); o.shot('unmarked');       // the menu opens where it was left
    assert.equal(decode(o.block()).selected, 0); o.do('menu', 'menu', 'menu', 'wait:500'); const c = jpegTiff(o.photo()); o.close();
    assert.deepEqual(lensOf(b), HELIOS); assert.deepEqual(lensOf(c), lensOf(a)); assert.equal(a['exif:a434'], ''); assert.deepEqual(a['exif:920a'], ['0/10']);
    const same = (x) => { const y = others(x); for (const k of Object.keys(y)) if (/:(132|9003|9004|929[0-2]|927c)$/.test(k)) delete y[k]; return y; };
    assert.deepEqual(same(b), same(a)); assert.ok(Object.keys(same(a)).length > 60);
    return 'marking a lens puts name, focal length and aperture into the next photo, taking the mark away stops it; the other tags stay the same';
  },
  photo_same: async (n) => {                                  // nothing to add, or the code not there: the stock file, byte for byte
    const t = async (o, w) => { const s = await open(n, o); for (const x of w ?? []) s.ok(x); const p = s.photo(); s.close(); return p; };
    const bad = encode(lenses, 1); bad[70] ^= 1;
    const [none, closed, unsigned, damaged, marked] = [await t({ block: encode(lenses, 0) }), await t({ block: encode(lenses, 1), loaded: 'f7' }), await t({ block: encode(lenses, 1) }, [`write:${h(SIGN)}=00000000`]), await t({ block: bad }), await t({ block: encode(lenses, 1) })];
    assert.ok(closed.equals(none), 'section 4 not loaded'); assert.ok(unsigned.equals(none), 'code not loaded'); assert.ok(damaged.equals(none), 'damaged list'); assert.ok(!marked.equals(none));
    assert.equal(marked.length, none.length); return 'no mark, damaged list, section 4 or our code not loaded: the photo is byte for byte the same as without the feature\'s part';
  },
  raw: async (n) => {                                         // the camera's writer for each kind of file
    const o = await open(n, { block: encode(lenses, 1) }), rec = o.read(RECORD, RECORD_LEN); let k = 0;
    const write = (fn, type) => { const r = Buffer.from(rec); r.writeUInt16LE(type, 0x47c4); o.write(SCRATCH, r); o.write(SCRATCH + 0x8000, Buffer.alloc(0x8000)); o.ok(`call:${h(fn)}:a0=${h(SCRATCH)},a1=${h(SCRATCH + 0x8000)},frame=0xf0/40,limit=20000000`); return o.read(SCRATCH + 0x8000, 0x8000); };
    for (const type of [0, 1, 2]) {
      const stock = write(EXIF_WRITE, type), ours = write(o.sym.lens_exif_gate, type); assert.equal(ours.toString('latin1', 0, 4), type === 2 ? 'IIRO' : 'II*\0');
      const a = tiff(stock), b = tiff(ours); assert.equal(a['exif:a434'], ''); assert.deepEqual(lensOf(b), HELIOS); assert.deepEqual(others(b)['ifd0:10f'], others(a)['ifd0:10f']);
      let d = 0; stock.forEach((x, i) => { d += x !== ours[i]; }); assert.ok(d > 20 && d < 120, `${d} bytes differ`); k++;
    }
    o.write(LOADED, Buffer.from([0])); assert.ok(write(o.sym.lens_exif_gate, 2).equals(write(EXIF_WRITE, 2))); o.close();
    return `${k} kinds of file header from the camera's own writer, ORF included, carry the lens`;
  },
  record: async (n) => {                                      // which records are filled, and with what
    const o = await open(n, { block: encode(lenses, 1) }), rec = o.read(RECORD, RECORD_LEN); let k = 0;
    const fill = (block, edit = () => {}) => { const r = Buffer.from(rec); edit(r); o.write(SCRATCH, r); if (block) o.write(RAM_U + BLOCK, block);
      o.ok(`call:${h(o.sym.lens__li_exif)}:d0=${h(SCRATCH)},frame=0/0,limit=5000000`); k++; return [r, o.read(SCRATCH, RECORD_LEN)]; };
    const kept = (why, block, edit) => { const [a, b] = fill(block, edit); assert.ok(a.equals(b), why); };
    const good = encode(lenses, 1), bend = (f, fix = true) => { const b = Buffer.from(good); f(b); if (fix) { b.writeUInt32LE(0, 20); b.writeUInt32LE(zlib.crc32(b) >>> 0, 20); } return b; };
    // an electronic lens reported anything: its values stay
    kept('focal length', good, (r) => r.writeUInt32LE(14, 2388)); kept('lens type', good, (r) => r.writeUInt8(2, 2811)); kept('lens name', good, (r) => r.write('OLYMPUS M.14-42mm', 2480)); kept('maker lens name', good, (r) => r.write('OLYMPUS', 2844));
    // lists that do not count
    for (const [why, b] of Object.entries({ zeros: Buffer.alloc(LEN), 'no mark': encode(lenses, 0), 'empty lens marked': encode(lenses, 9), magic: bend((b) => b.write('X', 7)), version: bend((b) => b.writeUInt16LE(2, 8)), size: bend((b) => b.writeUInt16LE(511, 10)), count: bend((b) => b.writeUInt16LE(9, 12)),
      'mark 11': bend((b) => b.writeUInt16LE(11, 14)), 'mark 65535': bend((b) => b.writeUInt16LE(65535, 14)), checksum: bend((b) => { b[500] ^= 1; }, false) })) kept(why, b);
    // only the documented bytes change, and only for what is set
    const spans = { name: [[2480, 32], [2844, 32]], focal: [[2388, 8], [2448, 16], [2884, 4]], fnum: [[2396, 8], [2372, 8], [2464, 16], [2880, 4], [2890, 2]] };
    for (const [what, l] of [[['name'], ['Only a name', 0, 0]], [['focal'], ['', 50, 0]], [['fnum'], ['', 0, 1.4]], [['name', 'focal', 'fnum'], ['Z'.repeat(31), 9999.99, 99.99]]]) {
      const [a, b] = fill(encode([null, null, null, null, null, null, null, null, null, l], 10)), ok = new Set(what.flatMap((w) => spans[w]).flatMap(([at, len]) => Array.from({ length: len }, (_, i) => at + i)));
      let d = 0; a.forEach((x, i) => { if (x !== b[i]) { d++; assert.ok(ok.has(i), `${what}: byte ${i} changed`); } }); assert.ok(d);
      if (l[0]) for (const at of [2480, 2844]) assert.equal(b.toString('latin1', at, at + 32), l[0].padEnd(32, '\0'));
    }
    const [once] = [fill(good)[1]]; const twice = fill(encode(lenses, 2), (r) => once.copy(r))[1]; assert.ok(twice.equals(once), 'a second file of the same shot');
    for (const f of [0.01, 0.95, 1, 1.01, 1.2, 1.25, 1.4, 1.8, 2, 2.8, 3.5, 4, 5.6, 8, 11, 16.5, 22, 32, 64, 99.99]) for (const mm of f === 2 ? [0.01, 7.5, 12, 42.5, 58, 123.45, 500, 9999.99] : [58]) {
      const b = fill(encode([['L', mm, f]], 1))[1], q = (at) => b.readUInt32LE(at) / b.readUInt32LE(at + 4), av = Math.max(0, 512 * Math.log2(f));
      for (const at of [2396, 2464, 2472]) assert.equal(q(at), f); for (const at of [2388, 2448, 2456]) assert.equal(q(at), mm);
      for (const at of [2880, 2882, 2890, 2372]) assert.ok(Math.abs(b.readUInt16LE(at) - av) <= 1, `F${f}: ${b.readUInt16LE(at)} for ${av}`); assert.equal(b.readUInt32LE(2376), 256); assert.equal(b.readUInt16LE(2884), Math.round(mm)); assert.equal(b.readUInt16LE(2886), Math.round(mm));
    }
    o.close(); return `${k} records: an electronic lens's values stay, lists that are damaged or have no mark change nothing, numbers are right, only the lens bytes change`;
  },
  section: async (n) => {                                     // what the camera's loader will copy
    const o = await open(n, { stage: false }); const r = o.ok('call:0x6004200d:d0=4'); const d0 = Number((r.result ?? r.call ?? r).regs?.d0 ?? r.d0);
    assert.equal(d0 >>> 0, 0x60e10000, JSON.stringify(r).slice(0, 300)); o.close();
    return 'section 4\'s end, which the camera\'s loader asks for, now includes the new code';
  },
};

const args = process.argv.slice(2);
if (args[0] === '--one') console.log(`PASS ${args[1]}: ${await cases[args[1]](args[1])} (emulator-only)`);
else {
  prepare();
  const todo = args.length ? [...args] : Object.keys(cases); let bad = 0;
  await Promise.all(Array.from({ length: 4 }, async () => { while (todo.length) { const n = todo.shift();
    await new Promise((done) => { const p = spawn('node', [ME, '--one', n], { cwd: ROOT }); let o = ''; p.stdout.on('data', (d) => o += d); p.stderr.on('data', (d) => o += d);
      p.on('close', (rc) => { if (rc) { bad++; console.log(`FAIL ${n}\n${o.slice(0, 1500)}`); } else process.stdout.write(o); done(); }); }); } }));
  console.log(bad ? `${bad} FAILED` : 'all lens list checks pass (emulator-only)'); process.exitCode = bad ? 1 : 0;
}
