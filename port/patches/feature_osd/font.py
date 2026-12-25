"""The letters of the live view displays, drawn from lines and arcs. Two bits a point: 0 clear, 1 outline, 2 edge, 3 full."""
from __future__ import annotations

import math

H, TOP, CAP, PEN, EDGE = 20, 3.0, 14.0, 0.95, 1.6   # cell height, first line, capital height, half the line width, outline


def arc(cx, cy, rx, ry, a, b, n=20):
    """from angle a to b in degrees, 0 = up, clockwise"""
    return [(cx + rx * math.sin(math.radians(a + (b - a) * i / n)), cy - ry * math.cos(math.radians(a + (b - a) * i / n)))
            for i in range(n + 1)]


# width of the cell, polylines in points: x from the cell's left edge, y from the capital's top (14 = the base line)
_O = [arc(5.5, 7, 3.4, 7, 0, 360, 32)]
LETTERS = {
    "0": (11, _O),
    "1": (11, [[(3, 3), (6, 0), (6, 14)]]),
    "2": (11, [[*arc(5.5, 3.7, 3.3, 3.7, -75, 115), (2.2, 14), (9, 14)]]),
    "3": (11, [[*arc(5.3, 3.5, 3.1, 3.5, -65, 180)], [*arc(5.3, 10.4, 3.5, 3.6, 0, 250)]]),
    "4": (11, [[(7, 14), (7, 0), (1.8, 9.8), (9.5, 9.8)]]),
    "5": (11, [[(8.4, 0), (2.9, 0), (2.4, 6.2), *arc(5.3, 9.6, 3.5, 4.4, -45, 235)]]),
    "6": (11, [arc(5.5, 9.8, 3.4, 4.2, 0, 360, 28), [(8, 0.6), (5, 2.2), (3, 5.4), (2.1, 9.5)]]),
    "7": (11, [[(2, 0), (9, 0), (4.4, 14)]]),
    "8": (11, [arc(5.5, 3.4, 2.9, 3.4, 0, 360, 24), arc(5.5, 10.4, 3.5, 3.6, 0, 360, 24)]),
    "9": (11, [arc(5.5, 4.2, 3.4, 4.2, 0, 360, 28), [(8.9, 4.5), (8, 8.6), (6, 11.8), (3, 13.4)]]),
    ".": (6, [[(3, 13.4), (3, 14)]]),
    "%": (17, [arc(4.6, 3.4, 2.5, 3.4, 0, 360, 20), arc(12.2, 10.6, 2.5, 3.4, 0, 360, 20), [(12.4, 0), (4.4, 14)]]),
    "m": (17, [[(2.4, 4), (2.4, 14)], [*arc(5.4, 7.2, 3, 3.2, -90, 90), (8.4, 14)], [*arc(11.4, 7.2, 3, 3.2, -90, 90), (14.4, 14)]]),
    "c": (10, [arc(5.4, 9, 3.2, 5, 130, 410)]),
    "k": (10, [[(2.4, 0), (2.4, 14)], [(7.8, 4.4), (2.4, 10)], [(4.4, 8), (8, 14)]]),
    "F": (10, [[(8.6, 0), (2.4, 0), (2.4, 14)], [(2.4, 6.6), (7.6, 6.6)]]),
    "D": (12, [[(2.4, 0), *arc(4.4, 7, 5, 7, 0, 180), (2.4, 14), (2.4, 0)]]),
    "o": (11, [arc(5.5, 9, 3.4, 5, 0, 360, 28)]),
    " ": (5, []),
    "~": (22, [[(11 + 8.2 * math.sin(t), 8.5 - 3.9 * math.sin(2 * t)) for t in (math.tau * i / 48 for i in range(49))]]),
}


def _distance(px, py, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0.0, min(1.0, ((px - a[0]) * dx + (py - a[1]) * dy) / (dx * dx + dy * dy or 1)))
    return math.hypot(px - a[0] - t * dx, py - a[1] - t * dy)


def draw(c: str) -> list[list[int]]:
    w, lines = LETTERS[c]
    pairs = [p for line in lines for p in zip(line, line[1:])]
    rows = []
    for y in range(H):
        row = []
        for x in range(w):
            d = min((_distance(x + 0.5, y + 0.5 - TOP, a, b) for a, b in pairs), default=99)
            row.append(3 if d < PEN + 0.15 else 2 if d < PEN + 0.55 else 1 if d < PEN + EDGE else 0)
        rows.append(row)
    return rows


def tables() -> tuple[bytes, list[tuple[str, int, int]]]:
    """(the points, [letter, width, place in them]); the last one is also drawn for a letter that is missing: the space"""
    bits, index = bytearray(), []
    for c in sorted(LETTERS, key=lambda c: c == " "):
        points = [p for row in draw(c) for p in row]
        points += [0] * (-len(points) % 4)
        index.append((c, LETTERS[c][0], len(bits)))
        bits += bytes(sum(points[i + k] << 2 * k for k in range(4)) for i in range(0, len(points), 4))
    return bytes(bits), index
