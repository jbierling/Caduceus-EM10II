// Olympus OM-D E-M10 Mark II (E120 v1.4, TruePic VII) with Caduceus-EM10II.
// Exports the shared EP7B v3/v4 container as EM10MOD/LOOKS.BIN; the E-M10 II firmware
// reads it from the card root. One format, one panel, one set of pk1_ share codes.
//
// Drop-in target for upstream caduceus-ep7/webapp/src/targets/em10ii.ts (see README.md).
// Applied by E120 firmware:
//   - 12-sector hue / saturation / lightness (TruePic VII's own 12 colour records)
//   - v4 3x3 colour matrix (dev_stage1_ccm)
//   - Tone (Blacks/Whites/H/M/S) & Base Gamma curve (gamma_stage)
//   - Still FX: Grain, Halation / Glow, Film Border (still_em10ii)
//   - Extended flags (byte 9 of v4 ext): IR R/B swap, Sharpness Off, XPan 21:9 aspect
import { encodeLooksBin, validateLook } from '../format';
import type { Look } from '../pack';
import type { Target } from './types';

export const EM10II = {
  short: 'E-M10 II',
  hl: 7,
  sat: 5,
  wb: 7,
  mono: true,
  tints: false,          // TruePic VII gamma LUT is 1-channel Y; split-tone chroma uses chroma_stage
  lensCorrection: false,
  arts: ['off', 'soft_focus', 'pin_hole', 'grainy_film'] as Look['art_effect'][],
  settings: false,
  lookNr: false,
  lookHw: true,          // v4 3x3 CCM + curve fields travel in the file
  halo: true,
};

export const em10ii: Target = {
  id: 'em10ii-caduceus',
  label: 'Olympus OM-D E-M10 II (Caduceus)',
  status: 'ready',
  doc: 'https://github.com/hessius/Caduceus-EM10II/blob/main/README.md',
  note:
    'EM10MOD/LOOKS.BIN for the ART Filter or Color Creator (30 slots) UX, shared Caduceus v3/v4 format. ' +
    '12-sector colour, 3x3 matrix, tone/gamma and still effects run on the camera\'s own colour hardware.',
  supports(look) {
    const problems = validateLook(look);
    return problems.length ? problems[0].message : true;
  },
  export: (pack) => [{ name: 'EM10MOD/LOOKS.BIN', data: encodeLooksBin(pack) }],
};
