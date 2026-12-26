"""The sign of feature_precap: two round arrows, each pointing at the tail of the other, in the size of the camera's green focus
sign. The shape is the one of Caduceus-EM10IV's pre-capture sign. Image format of feature_lens_corr/sign.py."""
from __future__ import annotations

import importlib.util
import math
from pathlib import Path

_spec = importlib.util.spec_from_file_location("precap_sign_base", Path(__file__).resolve().parents[1] / "feature_lens_corr/sign.py")
base = importlib.util.module_from_spec(_spec)      # a copy of our own, so its size can be changed
_spec.loader.exec_module(base)

W = H = base.W = base.H = 24                       # a multiple of 4
CENTER, RADIUS, PEN = 11.5, 7.8, 1.0               # PEN: half the width of the line
ARCS = ((-145, -25), (35, 155))                    # degrees, clockwise on the screen; the head is at the end
HEAD_BACK, HEAD_FRONT, HEAD_WIDE = -0.5, 4.2, 3.4  # the head along the arc's direction, and its half width per 4.7 of length
BLACK = 0x10
# live view palette, in the order of PC_READY, PC_NOT_READY, PC_ERROR in precap.c: green (0, 253, 59) as the focus sign,
# amber (252, 171, 15), red (255, 0, 85)
COLORS = (0x07, 0x37, 0x36)


def shape() -> set[tuple[int, int]]:
    points = set()

    def add(x: float, y: float) -> None:
        x, y = round(x), round(y)
        if 1 <= x < W - 1 and 1 <= y < H - 1:       # room for the outline
            points.add((x, y))

    for start, end in ARCS:
        for i in range(121):
            a = math.radians(start + (end - start) * i / 120)
            for k in range(-2, 3):
                r = RADIUS + PEN * k / 2
                add(CENTER + r * math.cos(a), CENTER + r * math.sin(a))
        a = math.radians(end)
        c, s = math.cos(a), math.sin(a)
        for i in range(-2, 17):
            along = i / 4
            half = HEAD_WIDE * (HEAD_FRONT - along) / (HEAD_FRONT - HEAD_BACK)
            for k in range(-16, 17):
                if abs(k / 4) <= half:
                    r = RADIUS + k / 4
                    add(CENTER + r * c - along * s, CENTER + r * s + along * c)
    return points


def draw(color: int) -> bytes:
    ink = shape()
    edge = {(x + dx, y + dy) for x, y in ink for dx in (-1, 0, 1) for dy in (-1, 0, 1)}
    return bytes(color if (x, y) in ink else BLACK if (x, y) in edge else base.CLEAR for y in range(H) for x in range(W))


def images() -> list[bytes]:
    """The empty image (switched off), then one for each color"""
    return [base.pack(bytes([base.CLEAR]) * (W * H)), *(base.pack(draw(c)) for c in COLORS)]
