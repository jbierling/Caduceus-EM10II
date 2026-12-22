#!/usr/bin/env python3
"""Build the starter EM10MOD/LOOKS.BIN for E120 — 32 looks (format maximum, 2,624 B).

Matches the full 32-look EP7B v4 starter pack from Caduceus-EM10IV, with E120
header metadata (fw_build=1400, sha_prefix=309682c0) and E120 IR swap enabled on
the Infrared preset.
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))
from make_looks_bin import build_looks_bin  # noqa: E402

STARTER_LOOKS = [
    dict(name="Portra 400", hue=[4, 2, -2, -3, -2, 0, 2, 3, 2, 1, 2, 3],
         light=[1, 2, 1, -1, -2, -1, 0, 1, 2, 1, 0, 1],
         sat=[2, 3, 2, -1, -2, -2, -1, 1, 2, 2, 2, 2],
         tone=dict(blacks=2, whites=-1, highlights=-3, midtones=2, shadows=3),
         matrix=[6, -10, 4, -6, -8, 4], curve="standard", grain=1,
         split=dict(sh_color=8, sh=1, hl_color=1, hl=1)),
    dict(name="Ektar 100", hue=[0, 2, 0, -3, -4, -2, 0, 2, 4, 3, 1, 0],
         light=[-1, -1, 0, 1, 1, 0, 0, -1, -1, -1, 0, 0],
         sat=[4, 5, 5, 4, 2, 2, 3, 4, 5, 5, 4, 3],
         tone=dict(blacks=-1, whites=1, highlights=2, midtones=1, shadows=-2),
         matrix=[-10, -4, -6, -4, -4, -8], curve="standard", grain=0),
    dict(name="Gold 200", hue=[6, 4, 0, -3, -4, -1, 2, 4, 3, 2, 3, 4],
         light=[2, 2, 1, 0, -1, 0, 1, 1, 2, 2, 1, 2],
         sat=[3, 4, 3, 0, -1, -1, 0, 2, 3, 3, 3, 3],
         tone=dict(blacks=4, whites=-1, highlights=-4, midtones=2, shadows=4),
         matrix=[8, -12, 2, -4, -10, 6], curve="light", grain=1),
    dict(name="Velvia 50", hue=[0, 2, 0, -4, -6, -4, 0, 4, 6, 4, 2, 0],
         light=[-2, -1, 0, 1, 2, 1, 0, -1, -2, -1, 0, -1],
         sat=[4, 5, 4, 4, 3, 2, 3, 4, 5, 4, 4, 4],
         tone=dict(blacks=-2, whites=2, highlights=3, midtones=1, shadows=-4),
         matrix=[-12, -6, -8, -6, -6, -10], curve="pop", grain=0),
    dict(name="Kodachrome 64", hue=[2, 3, 1, -2, -3, -1, 1, 3, 4, 3, 2, 1],
         light=[-1, 0, 0, 1, 1, 0, 0, -1, -1, 0, 0, -1],
         sat=[3, 4, 4, 3, 2, 2, 2, 3, 4, 4, 3, 3],
         tone=dict(blacks=-2, whites=1, highlights=2, midtones=1, shadows=-2),
         matrix=[-8, -4, -4, -8, -4, -4], curve="standard", grain=0,
         split=dict(sh_color=3, sh=1, hl_color=8, hl=1)),
    dict(name="CineStill 800T", hue=[-6, -3, 0, 2, 4, 2, -2, -6, -8, -6, -5, -6],
         light=[0, 1, 1, 1, 0, 0, 1, 1, 1, 1, 1, 1],
         sat=[1, 3, 3, 2, 1, 1, 1, 2, 3, 3, 3, 2],
         tone=dict(blacks=4, whites=-2, highlights=-3, midtones=2, shadows=4),
         matrix=[0, -6, 12, 4, -10, 10], curve="flat", grain=1,
         split=dict(sh_color=7, sh=3, hl_color=1, hl=2)),
    dict(name="Split Glow", hue=[0] * 12, light=[0] * 12, sat=[0] * 12,
         tone=dict(blacks=2, whites=0, highlights=0, midtones=0, shadows=0),
         split=dict(sh_color=7, sh=4, hl_color=1, hl=4),
         effect_id=1, effect_strength=4, flags=2, **{"class": 0, "slot_mask": 1}),
    dict(name="Tri-X 400", hue=[0] * 12,
         light=[2, 2, 1, -2, -4, -2, 1, 2, 3, 2, 1, 0],
         sat=[-5] * 12,
         tone=dict(blacks=-8, whites=6, highlights=8, midtones=-2, shadows=-8),
         matrix=[64, 24, 40, 24, 40, 64], curve="standard", grain=3),
    dict(name="HP5 Plus", hue=[0] * 12,
         light=[2, 2, 1, -1, -3, -1, 1, 2, 3, 2, 1, 0],
         sat=[-5] * 12,
         tone=dict(blacks=4, whites=2, highlights=4, midtones=0, shadows=-2),
         matrix=[43, 42, 43, 42, 43, 43], curve="pale", grain=3),
    dict(name="Split Only", hue=[0] * 12, light=[0] * 12, sat=[0] * 12,
         tone=dict(blacks=0, whites=0, highlights=0, midtones=0, shadows=0),
         split=dict(sh_color=7, sh=5, hl_color=1, hl=5),
         flags=2, **{"class": 0, "slot_mask": 1}),
    dict(name="Golden Hour", hue=[10, 8, 3, -2, -4, -2, 2, 6, 8, 7, 8, 9],
         light=[4, 4, 3, 1, 0, 1, 2, 3, 3, 3, 3, 4],
         sat=[2, 3, 3, 1, 0, 0, 1, 2, 3, 3, 3, 2],
         tone=dict(blacks=4, whites=-2, highlights=-4, midtones=3, shadows=5),
         matrix=[12, -14, -2, -4, -10, 8], curve="light", grain=1,
         split=dict(sh_color=1, sh=2, hl_color=0, hl=3)),
    dict(name="Teal & Orange", hue=[6, 5, 2, -4, -5, -2, 4, 8, 10, 8, 6, 5],
         light=[0] * 12,
         sat=[3, 4, 4, 4, 3, 2, 2, 3, 4, 4, 4, 3],
         tone=dict(blacks=2, whites=0, highlights=0, midtones=1, shadows=3),
         matrix=[6, -10, 6, 6, -12, 10], curve="standard", grain=0,
         split=dict(sh_color=7, sh=4, hl_color=1, hl=4)),
    dict(name="Neon Night", hue=[-8, -4, 2, 6, 8, 5, -2, -8, -10, -8, -6, -8],
         light=[-2, -1, 0, 2, 3, 1, -1, -2, -3, -2, -1, -2],
         sat=[2, 4, 4, 3, 2, 1, 1, 2, 4, 4, 4, 3],
         tone=dict(blacks=-4, whites=-2, highlights=-4, midtones=2, shadows=4),
         matrix=[-8, 2, 14, 10, -12, 8], curve="pop", grain=2,
         split=dict(sh_color=5, sh=3, hl_color=8, hl=3)),
    dict(name="Nordic Cool", hue=[-2, -1, 1, 3, 4, 2, -2, -4, -4, -3, -2, -2],
         light=[1, 2, 2, 1, 0, 1, 2, 2, 2, 2, 2, 1],
         sat=[-2, -1, 0, 0, 0, 0, -1, -2, -2, -2, -2, -2],
         tone=dict(blacks=4, whites=-2, highlights=-3, midtones=2, shadows=4),
         matrix=[-4, 0, 10, 0, -6, 8], curve="pale", grain=0,
         split=dict(sh_color=7, sh=2, hl_color=6, hl=1)),
    dict(name="Faded Film", hue=[2, 2, 1, 0, 0, 0, 1, 1, 1, 1, 1, 2],
         light=[3, 3, 3, 2, 2, 2, 3, 3, 3, 3, 3, 3],
         sat=[-3, -2, -2, -2, -2, -2, -2, -2, -3, -3, -3, -3],
         tone=dict(blacks=12, whites=-8, highlights=-6, midtones=2, shadows=6),
         matrix=[6, -8, 2, 0, -8, 6], curve="flat", grain=2,
         split=dict(sh_color=0, sh=1, hl_color=6, hl=-1)),
    dict(name="Silver Fade", hue=[0] * 12,
         light=[3, 3, 3, 2, 1, 2, 3, 3, 3, 3, 3, 3],
         sat=[-4] * 12,
         tone=dict(blacks=14, whites=-10, highlights=-8, midtones=1, shadows=6),
         matrix=[4, -4, 8, 2, -6, 6], curve="flat", grain=1,
         split=dict(sh_color=0, sh=1, hl_color=0, hl=1)),
    dict(name="Cross Process", hue=[-6, -3, 1, 5, 7, 4, -1, -5, -6, -4, -5, -6],
         light=[0, 0, 1, 2, 2, 1, 0, -1, -1, -1, 0, 0],
         sat=[2, 3, 3, 3, 2, 2, 2, 3, 4, 3, 3, 2],
         tone=dict(blacks=-2, whites=1, highlights=2, midtones=2, shadows=-3),
         matrix=[-8, 4, 6, -6, 10, 8], curve="pop", grain=2,
         split=dict(sh_color=9, sh=4, hl_color=4, hl=4)),
    dict(name="Bleach Bypass", hue=[0] * 12,
         light=[-1, -1, -1, -1, 0, 0, 0, -1, -1, -1, -1, -1],
         sat=[-3] * 12,
         tone=dict(blacks=-5, whites=4, highlights=7, midtones=-2, shadows=-5),
         matrix=[-20, -14, -16, -14, -14, -20], curve="standard", grain=2),
    dict(name="Infrared", hue=[6, 4, 0, -4, -6, -2, 4, 8, 6, 2, 4, 6],
         light=[-2, -2, -1, 0, 1, 0, -1, -2, -2, -2, -2, -2],
         sat=[2, 3, 3, 2, 1, 0, 1, 2, 3, 3, 3, 2],
         tone=dict(blacks=-4, whites=4, highlights=6, midtones=0, shadows=-4),
         matrix=[40, 10, -8, -4, -20, -8], curve="pop", grain=1, ir_swap=True),
    dict(name="Cyanotype", hue=[-2, -1, 0, 1, 2, 1, -1, -2, -3, -2, -2, -2],
         light=[2, 2, 2, 1, 1, 1, 2, 2, 2, 2, 2, 2],
         sat=[-4, -4, -3, -3, -3, -3, -3, -3, -4, -4, -4, -4],
         tone=dict(blacks=5, whites=-3, highlights=-3, midtones=1, shadows=4),
         matrix=[-16, -8, -4, 0, 24, 24], curve="pale", grain=1,
         split=dict(sh_color=6, sh=1, hl_color=8, hl=1)),
    dict(name="Sepia", hue=[8, 6, 3, -1, -2, 0, 2, 4, 3, 2, 4, 6],
         light=[3, 3, 2, 1, 1, 1, 2, 2, 3, 3, 3, 3],
         sat=[-4] * 12,
         tone=dict(blacks=6, whites=-4, highlights=-4, midtones=1, shadows=4),
         matrix=[18, 14, -6, -4, -10, -6], curve="light", grain=2),
    dict(name="Lomochrome", hue=[-4, -2, 2, 6, 8, 5, -2, -5, -4, -2, -3, -4],
         light=[1, 1, 1, 0, 0, 0, 1, 1, 1, 1, 1, 1],
         sat=[3, 4, 4, 4, 3, 3, 3, 4, 4, 4, 4, 3],
         tone=dict(blacks=-1, whites=1, highlights=2, midtones=2, shadows=-2),
         matrix=[-6, 10, -10, -4, 16, 10], curve="pop", grain=2,
         split=dict(sh_color=9, sh=2, hl_color=4, hl=3)),
    dict(name="Glow Only", hue=[0] * 12, light=[0] * 12, sat=[0] * 12,
         tone=dict(blacks=0, whites=0, highlights=0, midtones=0, shadows=0),
         effect_id=1, effect_strength=5, bloom_tint=2, flags=2, **{"class": 0, "slot_mask": 1}),
    dict(name="Halo Red", hue=[0] * 12, light=[0] * 12, sat=[0] * 12,
         tone=dict(blacks=0, whites=0, highlights=0, midtones=0, shadows=0),
         curve="standard", effect_id=2, effect_strength=4, bloom_tint=1,
         flags=2, **{"class": 0, "slot_mask": 1}),
    dict(name="Clarity Pop", hue=[0] * 12, light=[0] * 12, sat=[0] * 12,
         tone=dict(blacks=0, whites=0, highlights=0, midtones=0, shadows=0),
         curve="pop", matrix=[-12, -6, -8, -6, -6, -10],
         effect_id=3, effect_strength=4, flags=2, **{"class": 0, "slot_mask": 1}),
    dict(name="Sunset Glow", hue=[10, 8, 4, -1, -3, 0, 3, 6, 6, 5, 7, 9],
         light=[3, 3, 2, 1, 0, 1, 2, 2, 3, 3, 3, 3],
         sat=[2, 3, 3, 2, 1, 1, 2, 3, 3, 3, 3, 2],
         tone=dict(blacks=3, whites=-2, highlights=-3, midtones=2, shadows=4),
         matrix=[12, 4, -4, -2, -6, 10], curve="light", grain=1,
         split=dict(sh_color=2, sh=4, hl_color=5, hl=4)),
    dict(name="Rose Gold", hue=[7, 6, 2, -2, -3, -1, 2, 4, 3, 2, 4, 6],
         light=[3, 3, 2, 1, 1, 1, 2, 2, 3, 3, 2, 3],
         sat=[1, 2, 2, 1, 0, 0, 1, 2, 2, 2, 2, 1],
         tone=dict(blacks=4, whites=-3, highlights=-3, midtones=2, shadows=4),
         matrix=[10, 8, -4, -2, 0, 6], curve="light", grain=1,
         split=dict(sh_color=4, sh=2, hl_color=0, hl=2)),
    dict(name="Graphite", hue=[0] * 12,
         light=[0, 0, 0, -1, -2, -1, 0, 1, 1, 0, 0, 0],
         sat=[-5] * 12,
         tone=dict(blacks=-6, whites=6, highlights=7, midtones=-2, shadows=-6),
         matrix=[0] * 6, curve="standard", grain=0),
    dict(name="Duotone Teal", hue=[-2, -1, 1, 2, 3, 1, -1, -3, -4, -2, -2, -2],
         light=[2, 2, 1, 1, 0, 1, 2, 2, 2, 2, 2, 2],
         sat=[-3, -3, -2, -2, -2, -2, -2, -2, -3, -3, -3, -3],
         tone=dict(blacks=4, whites=-3, highlights=-3, midtones=1, shadows=4),
         matrix=[-10, -4, -2, 2, 18, 16], curve="pale", grain=1,
         split=dict(sh_color=7, sh=3, hl_color=0, hl=2)),
    dict(name="HSL Shift", hue=[7, 7, 7, 7, 7, 7, -7, -7, -7, -7, -7, -7],
         light=[0] * 12,
         sat=[5, 5, 5, 5, 5, 5, -5, -5, -5, -5, -5, -5],
         tone=dict(blacks=0, whites=-3, highlights=0, midtones=0, shadows=0),
         flags=2, **{"class": 0, "slot_mask": 1}),
    dict(name="Vintage Chrome", hue=[6, 5, 2, -1, -2, 0, 2, 4, 3, 2, 3, 5],
         light=[4, 4, 3, 2, 2, 2, 3, 3, 4, 4, 3, 4],
         sat=[0, 1, 1, 0, -1, -1, 0, 1, 1, 1, 1, 1],
         tone=dict(blacks=8, whites=-5, highlights=-4, midtones=3, shadows=5),
         matrix=[10, 4, -4, -2, -6, 8], curve="flat", grain=2,
         split=dict(sh_color=0, sh=2, hl_color=2, hl=1)),
    dict(name="Prism", hue=[-10, -6, 2, 8, 10, 6, -4, -10, -12, -8, -9, -10],
         light=[-3, -2, 0, 2, 3, 1, -2, -3, -4, -2, -3, -3],
         sat=[2, 4, 4, 3, 2, 1, 2, 3, 4, 4, 4, 3],
         tone=dict(blacks=-4, whites=3, highlights=4, midtones=2, shadows=-4),
         matrix=[-40, 24, 28, -30, 32, -28], curve="pop", grain=2,
         split=dict(sh_color=6, sh=4, hl_color=1, hl=4)),
]


def build_starter() -> bytes:
    assert len(STARTER_LOOKS) == 32, f"starter pack must fill 32 slots, got {len(STARTER_LOOKS)}"
    looks = []
    for raw in STARTER_LOOKS:
        l = {k: (list(v) if isinstance(v, list) else dict(v) if isinstance(v, dict) else v) for k, v in raw.items()}
        assert len(l["name"].encode("ascii")) <= 15, f"name too long: {l['name']}"
        l.setdefault("class", 0)
        l.setdefault("slot_mask", 3)
        l.setdefault("flags", 3)
        for key in ("hue", "light"):
            if key in l:
                l[key] = [max(-7, min(7, v)) for v in l[key]]
        tone = l.get("tone")
        if tone:
            for key, lim in (("blacks", 5), ("whites", 5), ("highlights", 7), ("midtones", 7), ("shadows", 7)):
                if key in tone:
                    tone[key] = max(-lim, min(lim, tone[key]))
        looks.append(l)
    return build_looks_bin(looks, force_v4=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    args = ap.parse_args()
    blob = build_starter()
    Path(args.out).parent.mkdir(parents=True, exist_ok=True)
    Path(args.out).write_bytes(blob)
    print(f"wrote starter {args.out} ({len(STARTER_LOOKS)} looks, {len(blob)} B)")


if __name__ == "__main__":
    main()
