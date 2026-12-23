"""The sign "LENS CORR OFF" as a stock GUI image: letters drawn from lines and arcs, then packed in the camera's image format
0x03 (up to 4 equal pixels per 10-bit code, six codes per 8 bytes), as fenykl's hud_rle.c does (MIT)."""
from __future__ import annotations

import math
import struct

W, H = 192, 28                             # both multiples of 4
CLEAR, BOX, INK = 0x00, 0x10, (0x03, 0x02, 0x01)   # live view palette: transparent, black, yellow (two edge shades, full)
CAP, WIDE, STEP, SPACE, PEN = 16.0, 9.0, 13.0, 9.0, 1.35   # letter height and width, distance to the next, space, half the line width

# letters in a box 1 wide and 1 high, y down: polylines
_BOWL = [(0.0, 0.0), (0.55, 0.0), (0.85, 0.06), (1.0, 0.25), (0.85, 0.44), (0.55, 0.5), (0.0, 0.5)]
_RING = [(0.5 + 0.5 * math.sin(math.tau * i / 24), 0.5 - 0.5 * math.cos(math.tau * i / 24)) for i in range(25)]
LETTERS = {
    "L": [[(0, 0), (0, 1), (0.95, 1)]],
    "E": [[(0.95, 0), (0, 0), (0, 1), (0.95, 1)], [(0, 0.48), (0.85, 0.48)]],
    "N": [[(0, 1), (0, 0), (1, 1), (1, 0)]],
    "S": [[(0.95, 0.16), (0.75, 0.03), (0.5, 0), (0.2, 0.04), (0.04, 0.23), (0.18, 0.4), (0.5, 0.49), (0.84, 0.6), (0.98, 0.77),
           (0.82, 0.95), (0.5, 1), (0.2, 0.96), (0, 0.82)]],
    "C": [[*_RING[8:24], *_RING[:5]]],
    "O": [_RING],
    "R": [[(0, 1), *_BOWL], [(0.5, 0.5), (1, 1)]],
    "F": [[(0.95, 0), (0, 0), (0, 1)], [(0, 0.48), (0.85, 0.48)]],
}


def _distance(px: float, py: float, a: tuple[float, float], b: tuple[float, float]) -> float:
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0.0, min(1.0, ((px - a[0]) * dx + (py - a[1]) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - a[0] - t * dx, py - a[1] - t * dy)


def draw(text: str) -> bytes:
    width = sum(SPACE if c == " " else STEP for c in text) - (STEP - WIDE)
    x, y, lines = (W - width) / 2, (H - CAP) / 2, []
    for c in text:
        if c == " ":
            x += SPACE
            continue
        for line in LETTERS[c]:
            pts = [(x + u * WIDE, y + v * CAP) for u, v in line]
            lines += zip(pts, pts[1:])
        x += STEP
    out = bytearray()
    for py in range(H):
        for px in range(W):
            cover = PEN + 0.5 - min(_distance(px + 0.5, py + 0.5, a, b) for a, b in lines)
            out.append(BOX if cover < 0.2 else INK[0] if cover < 0.5 else INK[1] if cover < 0.8 else INK[2])
    return bytes(out)


def pack(pixels: bytes) -> bytes:
    codes = []
    for y in range(H):
        row, x = pixels[y * W : (y + 1) * W], 0
        while x < W:
            run = 1
            while run < 4 and x + run < W and row[x + run] == row[x]:
                run += 1
            codes.append(row[x] << 2 | run - 1)
            x += run
    out = bytearray(struct.pack("<I", H - 1 | W - 1 << 12 | 3 << 24))
    for i in range(0, len(codes), 6):
        out += struct.pack("<Q", sum(c << 10 * k for k, c in enumerate(codes[i : i + 6])))
    return bytes(out)


def images() -> tuple[bytes, bytes]:
    """(corrections on: all transparent, corrections off: the sign)"""
    return pack(bytes([CLEAR]) * (W * H)), pack(draw("LENS CORR OFF"))
