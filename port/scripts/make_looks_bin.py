#!/usr/bin/env python3
"""Generate and validate Caduceus Control Panel-compatible EP7B v3/v4 LOOKS.BIN files for E120.

Canonical 64-byte header + N x 64-byte look records (+ optional N x 16-byte v4 extension):
- Magic: 'EP7B', version: 3 or 4, hdr_len: 64, fw_build: 1400, payload: 64*n
- crc32: zlib CRC-32 over buf[0..16] + buf[20..64 + 64*n]
- ext_crc: zlib CRC-32 over ext[0..16*n] (v4) or 0 (v3)
"""
from __future__ import annotations

import argparse
import struct
import zlib
from pathlib import Path

MAGIC = b"EP7B"
E120_SHA_PREFIX = bytes.fromhex("309682c0")
FW_BUILD = 1400
CURVES = ("standard", "auto", "pale", "light", "pop", "flat", "log")


def pack_look_record(spec: dict) -> bytes:
    rec = bytearray(64)
    hue = spec.get("hue", [0] * 12)
    light = spec.get("light", [0] * 12)
    sat = spec.get("sat", [0] * 12)
    assert len(hue) == 12 and len(light) == 12 and len(sat) == 12
    for v in hue:
        assert -15 <= v <= 15
    for v in light:
        assert -15 <= v <= 15
    for v in sat:
        assert -5 <= v <= 5

    rec[0:12] = struct.pack("<12b", *hue)
    rec[12:24] = struct.pack("<12b", *light)
    rec[24] = int(spec.get("grain", 0))
    rec[28] = int(spec.get("effect_id", 0))
    rec[29] = int(spec.get("effect_strength", 0))
    rec[30] = int(spec.get("vignette", 0)) & 0xFF
    flags = spec.get("flags")
    if flags is None:
        flags = 2 if (any(hue) or any(light)) else 0
    rec[31] = int(flags) & 0xFF

    tone = spec.get("tone")
    if tone:
        rec[32] = 1
        rec[33] = int(tone.get("blacks", 0)) & 0xFF
        rec[34] = int(tone.get("whites", 0)) & 0xFF
        rec[35] = int(tone.get("highlights", 0)) & 0xFF
        rec[36] = int(tone.get("midtones", 0)) & 0xFF
        rec[37] = int(tone.get("shadows", 0)) & 0xFF
        for i, v in enumerate(sat):
            rec[38 + (i // 2)] |= (int(v) & 0xF) << (4 * (i & 1))
        rec[44] = 1
    else:
        rec[32] = 0
        rec[33:45] = struct.pack("<12b", *sat)

    rec[45] = int(spec.get("class", 0))
    rec[46] = int(spec.get("slot_mask", 1))
    rec[47] = int(spec.get("bloom_tint", 0))
    name_b = spec["name"].encode("ascii")[:15]
    rec[48 : 48 + len(name_b)] = name_b
    return bytes(rec)


def pack_split_field(color: int, strength: int) -> int:
    if not (0 <= color < 12) or not (-5 <= strength <= 5) or strength == 0:
        return 0
    nib = strength if strength > 0 else strength + 16
    return ((nib & 0xF) << 4) | (color & 0xF)


def pack_ext_record(spec: dict) -> bytes:
    e = bytearray(16)
    curve = spec.get("curve")
    if curve:
        e[0] = CURVES.index(curve) + 1
    mat = spec.get("matrix")
    if mat:
        assert len(mat) == 6
        e[1:7] = struct.pack("<6b", *mat)
    split = spec.get("split")
    if split:
        e[7] = pack_split_field(int(split.get("sh_color", 0)), int(split.get("sh", 0)))
        e[8] = pack_split_field(int(split.get("hl_color", 0)), int(split.get("hl", 0)))
    # Extended feature bits in byte 9 (backward compatible: 0 on stock/v4)
    # bit 0: ir_swap, bit 1: sharp_off, bit 2: aspect_xpan, bit 3: border
    ext_flags = 0
    if spec.get("ir_swap"):
        ext_flags |= 1
    if spec.get("sharp_off"):
        ext_flags |= 2
    if spec.get("xpan") or spec.get("aspect_pano"):
        ext_flags |= 4
    if spec.get("border"):
        ext_flags |= 8
    e[9] = ext_flags
    return bytes(e)


def build_looks_bin(looks: list[dict], force_v4: bool = False) -> bytes:
    n = len(looks)
    assert 1 <= n <= 32
    use_v4 = force_v4 or any(
        l.get("curve") or l.get("matrix") or l.get("split")
        or l.get("ir_swap") or l.get("sharp_off") or l.get("xpan") or l.get("border")
        for l in looks
    )
    recs = b"".join(pack_look_record(l) for l in looks)
    ext = b"".join(pack_ext_record(l) for l in looks) if use_v4 else b""
    ext_crc = (zlib.crc32(ext) & 0xFFFFFFFF) if use_v4 else 0
    ver = 4 if use_v4 else 3
    ext_len = 16 if use_v4 else 0

    hdr0 = (
        MAGIC
        + struct.pack("<HHIII", ver, 64, FW_BUILD, 64 * n, 0)
        + E120_SHA_PREFIX
        + struct.pack("<HHIIH", n, 64, 0, ext_crc, ext_len)
    )
    hdr0 += bytes(64 - len(hdr0))
    v3_part = bytearray(hdr0 + recs)
    crc = zlib.crc32(v3_part[:16] + v3_part[20:]) & 0xFFFFFFFF
    struct.pack_into("<I", v3_part, 16, crc)
    return bytes(v3_part) + ext


DIAGNOSTIC_LOOKS = [
    {
        "name": "Portra Warm",
        "hue": [4, 2, -2, -3, -2, 0, 2, 3, 2, 1, 2, 3],
        "light": [1, 2, 1, -1, -2, -1, 0, 1, 2, 1, 0, 1],
        "sat": [2, 3, 2, -1, -2, -2, -1, 1, 2, 2, 2, 2],
        "tone": {"blacks": 2, "whites": -1, "highlights": -3, "midtones": 2, "shadows": 3},
        "matrix": [6, -10, 4, -6, -8, 4],
        "curve": "standard",
    },
    {
        "name": "Velvia Pop",
        "hue": [0, 2, 0, -4, -6, -4, 0, 4, 6, 4, 2, 0],
        "light": [-2, -1, 0, 1, 2, 1, 0, -1, -2, -1, 0, -1],
        "sat": [4, 5, 4, 4, 3, 2, 3, 4, 5, 4, 4, 4],
        "tone": {"blacks": -2, "whites": 2, "highlights": 3, "midtones": 1, "shadows": -4},
        "matrix": [-12, -6, -8, -6, -6, -10],
        "curve": "pop",
    },
    {
        "name": "Classic Chrome",
        "hue": [6, 4, -4, -7, -6, -2, 4, 6, 4, 0, -2, 4],
        "light": [-1, -2, -3, -2, -1, 0, 1, -1, -2, -1, 0, 1],
        "sat": [-2, -3, -4, -5, -4, -3, -3, -4, -3, -3, -2, -2],
        "tone": {"blacks": 3, "whites": -2, "highlights": -2, "midtones": 0, "shadows": 4},
        "matrix": [14, 10, 10, 8, 10, 12],
        "curve": "standard",
    },
    {
        "name": "Diag Shift",
        "hue": [7, -7, 6, -6, 5, -5, 4, -4, 3, -3, 2, -2],
        "light": [-5, 5, -4, 4, -3, 3, -2, 2, -1, 1, 0, 0],
        "sat": [5, 5, -5, -5, 5, 5, -5, -5, 5, 5, -5, -5],
        "tone": {"blacks": 4, "whites": -4, "highlights": -5, "midtones": 5, "shadows": 5},
        "matrix": [32, -32, -16, 16, 24, -24],
        "curve": "flat",
    },
]


def generate_fixtures(out_dir: Path) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    valid_v4 = build_looks_bin(DIAGNOSTIC_LOOKS, force_v4=True)
    valid_v3 = build_looks_bin([{k: v for k, v in l.items() if k not in ("matrix", "curve", "split")} for l in DIAGNOSTIC_LOOKS], force_v4=False)
    (out_dir / "valid_v4.bin").write_bytes(valid_v4)
    (out_dir / "valid_v3.bin").write_bytes(valid_v3)
    (out_dir / "empty.bin").write_bytes(b"")
    (out_dir / "truncated.bin").write_bytes(valid_v4[:80])
    bm = bytearray(valid_v4)
    bm[0:4] = b"NOPE"
    (out_dir / "bad_magic.bin").write_bytes(bytes(bm))
    bc = bytearray(valid_v4)
    bc[16] ^= 0xFF
    (out_dir / "bad_crc.bin").write_bytes(bytes(bc))
    bn = bytearray(valid_v4)
    struct.pack_into("<H", bn, 24, 99)
    (out_dir / "bad_count.bin").write_bytes(bytes(bn))
    bv = bytearray(valid_v4)
    struct.pack_into("<H", bv, 4, 99)
    (out_dir / "bad_ver.bin").write_bytes(bytes(bv))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", help="Output LOOKS.BIN path")
    ap.add_argument("--fixtures-dir", help="Write test fixtures to directory")
    ap.add_argument("--v3", action="store_true", help="Emit v3 instead of v4")
    args = ap.parse_args()
    if args.fixtures_dir:
        generate_fixtures(Path(args.fixtures_dir))
        print(f"wrote fixtures to {args.fixtures_dir}")
    if args.out:
        blob = build_looks_bin(DIAGNOSTIC_LOOKS, force_v4=not args.v3)
        Path(args.out).parent.mkdir(parents=True, exist_ok=True)
        Path(args.out).write_bytes(blob)
        print(f"wrote {args.out} ({len(blob)} B)")


if __name__ == "__main__":
    main()
