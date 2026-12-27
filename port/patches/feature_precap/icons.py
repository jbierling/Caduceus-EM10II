"""The pictures of the drive mode "Pro Cap": "Pro" above "Cap" in two sizes of the camera's drive pictures, white for the screens
and the green of a chosen one for the drive picker, and "Pro Cap" on one line for the control panel, and a smaller one for the menu lists. Letters are drawn from lines and arcs; image format of feature_lens_corr/sign.py."""
from __future__ import annotations

import importlib.util
import math
from pathlib import Path

_spec = importlib.util.spec_from_file_location("procap_icon_base", Path(__file__).resolve().parents[1] / "feature_lens_corr/sign.py")
base = importlib.util.module_from_spec(_spec)      # a copy of our own, so its size can be changed
_spec.loader.exec_module(base)

WHITE, BLACK = 0x04, 0x10                          # the colors of the camera's own drive pictures
GREEN = ((14, 0x6E), (19, 0x6D), (24, 0x6B), (29, 0x69), (34, 0x65), (99, 0x63))   # up to this line: the chosen picture's green

PANEL, LIST = (0x19, 0x1A, 0x1B), (0x16, 0x17, 0x18)   # as in the stock pictures there


def _arc(cx: float, cy: float, rx: float, ry: float, start: float, end: float) -> list[tuple[float, float]]:
    """Degrees, clockwise on the screen, 0 = right"""
    return [(cx + rx * math.cos(math.radians(start + (end - start) * i / 24)),
             cy + ry * math.sin(math.radians(start + (end - start) * i / 24))) for i in range(25)]


# width and lines; the baseline is y = 0, a capital is 1.5 high and a small letter 1
LETTERS = {
    "P": (0.85, [[(0, 0), (0, -1.5)], [(0, -1.5), (0.45, -1.5)], _arc(0.45, -1.1, 0.4, 0.4, -90, 90), [(0.45, -0.7), (0, -0.7)]]),
    "r": (0.5, [[(0, 0), (0, -1)], _arc(0.45, -0.55, 0.45, 0.45, 180, 275)]),
    "o": (0.9, [_arc(0.45, -0.5, 0.45, 0.5, 0, 360)]),
    "C": (0.95, [_arc(0.52, -0.75, 0.52, 0.75, 45, 315)]),
    "a": (0.8, [_arc(0.4, -0.5, 0.4, 0.5, 0, 360), [(0.8, -1), (0.8, 0)]]),
    "p": (0.8, [_arc(0.4, -0.5, 0.4, 0.5, 0, 360), [(0, -1), (0, 0.5)]]),
}


def _lines(text: str, x: float, y: float, unit: float, gap: float) -> list:
    out = []
    for c in text:
        wide, strokes = LETTERS[c]
        for s in strokes:
            pts = [(x + u * unit, y + v * unit) for u, v in s]
            out += zip(pts, pts[1:])
        x += wide * unit + gap
    return out


def _width(text: str, unit: float, gap: float) -> float:
    return sum(LETTERS[c][0] * unit + gap for c in text) - gap


def draw(w: int, h: int, unit: float, pen: float, tops: tuple[float, float], color) -> bytes:
    gap, lines = 2 * pen + 1.6, []
    for text, base_y in zip(("Pro", "Cap"), tops):
        lines += _lines(text, (w - _width(text, unit, gap)) / 2, base_y, unit, gap)
    ink = {(x, y) for y in range(h) for x in range(w)
           if min(base._distance(x + 0.5, y + 0.5, a, b) for a, b in lines) <= pen}
    edge = {(x + dx, y + dy) for x, y in ink for dx in (-1, 0, 1) for dy in (-1, 0, 1)}
    return bytes(color(y) if (x, y) in ink else BLACK if (x, y) in edge else base.CLEAR for y in range(h) for x in range(w))


def draw_soft(w: int, h: int, unit: float, pen: float, rows: tuple, colors: tuple[int, int, int]) -> bytes:
    """Without a black edge; rows: (text, baseline), colors: full and two thinner ones for the edge of the ink"""
    gap, lines = 2 * pen + 1.4, []
    for text, base_y in rows:
        words = text.split()
        x = (w - sum(_width(t, unit, gap) for t in words) - (len(words) - 1) * unit) / 2
        for t in words:
            lines += _lines(t, x, base_y, unit, gap)
            x += _width(t, unit, gap) + unit
    far = [min(base._distance(x + 0.5, y + 0.5, a, b) for a, b in lines) - pen for y in range(h) for x in range(w)]
    return bytes(colors[0] if d <= 0 else colors[1] if d <= 0.35 else colors[2] if d <= 0.7 else base.CLEAR for d in far)


def pack(pixels: bytes, w: int, h: int) -> bytes:
    base.W, base.H = w, h
    return base.pack(pixels)


def images() -> list[tuple[int, int, bytes]]:
    """(width, height, packed): for the screens, chosen in the picker, for the control panel, and for the menu lists"""
    normal = draw(50, 38, 7.4, 1.25, (16.6, 31.4), lambda y: WHITE)
    chosen = draw(64, 48, 9.4, 1.6, (21.0, 39.8), lambda y: next(c for last, c in GREEN if y < last))
    return [(50, 38, pack(normal, 50, 38)), (64, 48, pack(chosen, 64, 48)),
            (134, 32, pack(draw_soft(134, 32, 11.0, 1.1, (("Pro Cap", 23.5),), PANEL), 134, 32)),
            (52, 32, pack(draw_soft(52, 32, 6.6, 0.9, (("Pro", 13.0), ("Cap", 27.0)), LIST), 52, 32))]
