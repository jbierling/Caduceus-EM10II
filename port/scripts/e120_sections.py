#!/usr/bin/env python3
"""E120 (Olympus E-M10 Mark II, v1.4) 0x100 section map and cave/tail/gap verifier.

Verified from stock OLY_E_120_1400_0000_0000.BIN:
  - Image runtime base: 0x60021020 (len 21,364,672 B -> 0x61480fe0)
  - Reset boot0 copy (0x600211bf): 0x60030000..0x60128800 (flash 0x4030f000)
  - section_end switch: 0x6004200d (imm32s at 0x60042031..0x60042069)
  - section_loaded byte: u8 @ 0xA1C18044 (section_wait 0x6004206f sets bit n-1)
  - 12-byte section descriptors: 0x60026cd0 (8 rows: dst, flash_addr, dst)
"""
from __future__ import annotations

import struct

MAIN_BASE = 0x60021020
BOOT_END = 0x60130000
SECTION_TABLE_ADDR = 0x60026CD0
SECTION_END_FN = 0x6004200D
SECTION_WAIT_FN = 0x6004206F
SECTION_LOAD_FN = 0x6004212D
SECTION_LOADED_FLAG = 0xA1C18044

# Case immediate addresses inside section_end (0x6004200d) for sections 1..8
SECTION_END_IMM_ADDRS = {
    1: 0x60042031,
    2: 0x60042039,
    3: 0x60042041,
    4: 0x60042049,
    5: 0x60042051,
    6: 0x60042059,
    7: 0x60042061,
    8: 0x60042069,
}

# Verified loaded 0xFF caves / tails and extendable inter-section 0xFF gaps
RESIDENT_BOOT1_CAVE = (0x6005B7C0, 0x60060000)  # 18,496 B inside 0x60030000..0x60128800 reset copy
RESIDENT_BOOT1_TAIL = (0x60128070, 0x60128800)  # 1,936 B at end of 0x60030000..0x60128800 reset copy

SECTION_DEFS = [
    # (sec_num, dst, loaded_end, next_sec_start, tail_start, ext_gap_end, bit_mask, role)
    (1, 0x60130000, 0x601C9000, 0x60210000, 0x601C8F40, 0x601D0000, 0x01, "Early drivers / init (before sec 2)"),
    (2, 0x60210000, 0x603D8000, 0x603F0000, 0x603D7B10, 0x603F0000, 0x02, "UI rules, dial tables, pmode, validator"),
    (3, 0x603F0000, 0x60662000, 0x60673000, 0x60661FD0, 0x60673000, 0x04, "Pipeline, SD/fileif, EXIF, still YC, tiny 48B tail"),
    (4, 0x60673000, 0x60DA5000, 0x60E10000, 0x60DA4E10, 0x60E10000, 0x08, "GUI/SCP/ART UI + 438 KiB extendable gap"),
    (5, 0x60E10000, 0x60F8A800, 0x61010000, 0x60F8A3E0, 0x61010000, 0x10, "Middleware + 546 KiB extendable gap"),
    (6, 0x61010000, 0x610F2000, 0x61100000, 0x610F1E80, 0x61100000, 0x20, "Movie/tkhd + 57 KiB extendable gap"),
    (7, 0x61100000, 0x61100000, 0x61104000, None,       0x61104000, 0x40, "Zero-length stub + 16 KiB extendable gap to 0x61104000"),
    (8, 0x61104000, 0x61104000, 0x61480FE0, None,       0x61104000, 0x80, "Zero-length stub before sec8 data/lib"),
]


def parse_sections(main_dec: bytes) -> list[dict]:
    """Read E120 12-byte descriptors and section_end immediates from decoded 0x100."""
    out = []
    for n, exp_dst, exp_end, next_start, tail_start, ext_end, mask, role in SECTION_DEFS:
        tbl_off = (SECTION_TABLE_ADDR + (n - 1) * 12) - MAIN_BASE
        dst, flash, dst2 = struct.unpack_from("<3I", main_dec, tbl_off)
        end_imm_addr = SECTION_END_IMM_ADDRS[n]
        loaded_end = struct.unpack_from("<I", main_dec, end_imm_addr - MAIN_BASE)[0]
        if dst != exp_dst or dst2 != exp_dst:
            raise RuntimeError(f"Section {n} descriptor mismatch: {dst:#x}/{dst2:#x} != {exp_dst:#x}")
        out.append({
            "section": n,
            "dst": dst,
            "flash": flash,
            "loaded_end": loaded_end,
            "stock_loaded_end": exp_end,
            "next_start": next_start,
            "tail_start": tail_start,
            "ext_gap_end": ext_end,
            "tail_bytes": (loaded_end - tail_start) if tail_start else 0,
            "gap_bytes": next_start - loaded_end,
            "bit_mask": mask,
            "end_imm_addr": end_imm_addr,
            "role": role,
        })
    return out


def verify_all_ff(main_dec: bytes, lo: int, hi: int, label: str) -> None:
    sub = main_dec[lo - MAIN_BASE : hi - MAIN_BASE]
    if not sub or set(sub) != {0xFF}:
        bad = next((lo + i for i, b in enumerate(sub) if b != 0xFF), lo)
        raise RuntimeError(f"Space {label} ({lo:#x}..{hi:#x}) contains non-0xFF byte at {bad:#x}")


def verify_stock_spaces(main_dec: bytes) -> dict:
    """Verify boot1 cave/tail and all loaded section tails/gaps are pure 0xFF."""
    verify_all_ff(main_dec, *RESIDENT_BOOT1_CAVE, "boot1_cave")
    verify_all_ff(main_dec, *RESIDENT_BOOT1_TAIL, "boot1_tail")
    secs = parse_sections(main_dec)
    for s in secs:
        if s["tail_start"] is not None:
            verify_all_ff(main_dec, s["tail_start"], s["loaded_end"], f"sec{s['section']}_tail")
        if s["loaded_end"] < s["ext_gap_end"]:
            verify_all_ff(main_dec, s["loaded_end"], s["ext_gap_end"], f"sec{s['section']}_ext_gap")
    return {
        "boot1_cave": RESIDENT_BOOT1_CAVE,
        "boot1_tail": RESIDENT_BOOT1_TAIL,
        "sections": secs,
    }
