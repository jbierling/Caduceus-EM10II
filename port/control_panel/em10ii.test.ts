// Drop-in vitest file for upstream caduceus-ep7/webapp/tests/em10ii-target.test.ts
import { describe, expect, it } from 'vitest';
import { decodeLooksBin, encodeLooksBin } from '../src/format';
import { blankLook, parsePack } from '../src/pack';
import { targetById } from '../src/targets';
import { em10ii } from '../src/targets/em10ii';
import libraryJson from '../src/data/packs/standard-1.0.json';

const LIB = parsePack(libraryJson);
const hex = (b: Uint8Array | string) => Buffer.from(b as Uint8Array).toString('hex');

describe('E-M10 II export target', () => {
  it('is selectable and exports EM10MOD/LOOKS.BIN in the shared format', () => {
    expect(targetById('em10ii-caduceus').id).toBe('em10ii-caduceus');
    expect(targetById('em10ii-caduceus').status).toBe('ready');
    const files = em10ii.export(LIB);
    expect(files.map((f) => f.name)).toEqual(['EM10MOD/LOOKS.BIN']);
    expect(hex(files[0].data)).toBe(hex(encodeLooksBin(LIB)));
  });

  it('round-trips through the shared decoder without losing canonical fields', () => {
    const bin = em10ii.export(LIB)[0].data as Uint8Array;
    const back = decodeLooksBin(bin);
    expect(back.looks.length).toBe(LIB.looks.length);
    const l0 = LIB.looks[0];
    const r0 = back.looks[0];
    expect(r0.name).toBe(l0.name);
    expect(r0.hue).toEqual(l0.hue);
    expect(r0.sat).toEqual(l0.sat);
    expect(r0.light).toEqual(l0.light);
    expect(r0.tone).toEqual(l0.tone);
    expect(r0.matrix).toEqual(l0.matrix);
  });

  it('accepts colour + mono looks and rejects out-of-range fields', () => {
    expect(em10ii.supports(LIB.looks[0])).toBe(true);
    expect(em10ii.supports(blankLook('mono', 'Tri-X 400'))).toBe(true);
    const bad = blankLook('colour', 'Bad');
    bad.hue[0] = 9;
    expect(em10ii.supports(bad)).toMatch(/hue/i);
  });
});
