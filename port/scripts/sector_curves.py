"""The 12-sector colour records a look uses on the E-M10 II, and their brightness curves.

The TruePic VII colour stage has 12 records of 24 bytes at output+676 and an enable mask at output+964 (stock writer 0x604b93d8,
register upload 0x604790a2). The Olympus E-M5 II port of Caduceus drives the same records on a real camera. Record, as s16:
  +0 centre and +2 width of the hue window (32768 = 360 degrees), +4/+6 start and width of the ramp from grey, +8/+10 a second
  ramp (unused here), +12/+14/+16 the slopes of the three as exponent << 8 | mantissa, +18 hue, +20 saturation, +22 lightness.
Centres, widths, gains and the lightness scale are those of the look preview (caduceus-ep7 webapp/src/preview.ts, Apache-2.0),
which looks are designed against. The curves are ours: weight 0..63 over 16 brightness steps, up from black to the brightness at
which the hue can be most saturated, and down again to white."""
from __future__ import annotations

import struct

CENTRE = (12197, 9466, 8192, 6736, 3095, 30401, 28945, 27489, 24212, 20753, 16111, 15019)
WIDTH = (3823, 5461, 3959, 2685, 5006, 9057, 6872, 2867, 4642, 6690, 8055, 5643)
# record value at saturation step +5 and -5 (the gains of preview.ts times the E-M10 IV table's base, 240 or 156, / 256)
SAT_UP = (225, 225, 225, 240, 224, 199, 232, 232, 281, 374, 243, 399)
SAT_DOWN = (360, 360, 370, 462, 312, 240, 234, 234, 370, 240, 240, 240)
LIGHT = (0, 25, 50, 100, 150, 200, 250, 300)       # steps 0..7, the sign follows the step
RAMP = 680                                         # from grey to full weight
# brightness step (of 16) of the most saturated colour of each sector
PEAK = (11.4, 8.0, 5.15, 8.6, 11.6, 9.6, 3.4, 8.1, 11.25, 8.25, 9.25, 2.85)
PEAK_ALL = 9.35
SECTOR = tuple(2 * (r % 6) + r // 6 for r in range(12))   # record -> sector of the look


def slope(width: int) -> int:
    e = 0
    while round(2 ** (e + 8) / width) < 128:
        e += 1
    return e << 8 | round(2 ** (e + 8) / width)


def records() -> bytes:
    """12 x {centre, width, slope, saturation up, saturation down, sector}, in record order"""
    return b"".join(struct.pack("<6H", CENTRE[w], WIDTH[w], slope(WIDTH[w]), SAT_UP[w], SAT_DOWN[w], w) for w in SECTOR)


def curve(peak: float) -> list[int]:
    base = [round(63 * i / peak if i <= peak else 63 * (16 - i) / (16 - peak)) for i in range(17)]
    return [base[i] << 8 | (base[i + 1] - base[i]) & 0xFF for i in range(16)]


def curves() -> tuple[bytes, list[int]]:
    """(tables, offsets of the ten the output block points at, output+5172 .. +5208 in steps of 4)"""
    first, second = ([v for w in SECTOR[g * 6 : g * 6 + 6] for v in curve(PEAK[w])] for g in (0, 1))
    every = curve(PEAK_ALL) * 6
    data, at = b"", {}
    for name, vals, twice in (("a2", first, 1), ("b2", second, 1), ("e2", every, 1), ("a", first, 0), ("b", second, 0),
                              ("e", every, 0), ("full", [63 << 8] * 96, 0)):
        at[name] = len(data)
        data += b"".join(struct.pack("<H", v) * (1 + twice) for v in vals)
    return data, [at[n] for n in ("a2", "b2", "e2", "e", "e2", "e", "full", "full", "a", "b")]


if __name__ == "__main__":
    print(records().hex(), len(curves()[0]), curves()[1])
