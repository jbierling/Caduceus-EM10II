"""feature_look_icon: "Velvia 50" shows as "V5" where the camera shows the symbol "ART 4". The work is in look_icon.c.

One hook in the camera's symbol drawing (section 4). Its first part is in the boot1 cave and checks that the rest is there: code,
letters and a drawing buffer are in the gap after section 4.
"""
from __future__ import annotations

import struct
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "scripts"))
import sec4_ext  # noqa: E402

CODE_AT, END = sec4_ext.REGIONS["feature_look_icon"]
DATA = 5120                                # as in regen.sh
STATE_AT = END - 0x1500
TABLES_AT = CODE_AT + 0x800
STUBS_MAX = 112

SITE, SITE_OLD, RESUME = 0x609406A5, "938683b500c905", 0x609406AF
BLIT = 0x60940748
# symbol numbers of ART 1..14, found by drawing them (port/docs/address_map.md)
SYMBOLS = [
    [*range(0x5E3, 0x5ED), 0xA41, 0x63E, 0x09F, 0x0A0],                # menu, 44x32
    [*range(0x238, 0x242), 0x971, 0x2B0, 0x254, 0x255],                # live view and panels, 50x38
    [*range(0x227, 0x231), 0x96E, 0x2B1, 0x07B, 0x07C],                # large, 64x48
    [*range(0x4A4, 0x4AC), 0x4A3, 0x515, 0x93B, 0x6C4, 0x259, 0x25A],  # mode dial badge, 54x54
]

# 5x7 letters, one digit pair per row, top first (own drawing of the usual dot-matrix shapes)
FONT = {
    "0": "0E 11 11 11 11 11 0E", "1": "04 0C 04 04 04 04 0E", "2": "0E 11 01 06 08 10 1F", "3": "1E 01 01 0E 01 01 1E",
    "4": "02 06 0A 12 1F 02 02", "5": "1F 10 1E 01 01 11 0E", "6": "0E 10 10 1E 11 11 0E", "7": "1F 01 02 04 04 04 04",
    "8": "0E 11 11 0E 11 11 0E", "9": "0E 11 11 0F 01 01 0E", "A": "04 0A 11 11 1F 11 11", "B": "1E 11 11 1E 11 11 1E",
    "C": "0E 11 10 10 10 11 0E", "D": "1E 11 11 11 11 11 1E", "E": "1F 10 10 1E 10 10 1F", "F": "1F 10 10 1E 10 10 10",
    "G": "0E 11 10 17 11 11 0E", "H": "11 11 11 1F 11 11 11", "I": "0E 04 04 04 04 04 0E", "J": "01 01 01 01 01 11 0E",
    "K": "11 12 14 18 14 12 11", "L": "10 10 10 10 10 10 1F", "M": "11 1B 15 15 11 11 11", "N": "11 19 15 13 11 11 11",
    "O": "0E 11 11 11 11 11 0E", "P": "1E 11 11 1E 10 10 10", "Q": "0E 11 11 11 15 12 0D", "R": "1E 11 11 1E 14 12 11",
    "S": "0F 10 10 0E 01 01 1E", "T": "1F 04 04 04 04 04 04", "U": "11 11 11 11 11 11 0E", "V": "11 11 11 11 0A 0A 04",
    "W": "11 11 11 15 15 1B 11", "X": "11 11 0A 04 0A 11 11", "Y": "11 11 0A 04 04 04 04", "Z": "1F 01 02 04 08 10 1F",
}


def smooth(rows: list[int], size: int) -> list[int]:
    """The letter at size times its size, with slanted instead of stepped edges: a point is black when most of the area
    around it is, measured on the dots joined to their neighbours at the corners."""
    dot = lambda x, y: 0 <= x < 5 and 0 <= y < 7 and rows[y] >> (4 - x) & 1  # noqa: E731
    out = []
    for py in range(7 * size):
        row = 0
        for px in range(5 * size):
            x, y = px // size, py // size
            u, v = (px % size + 0.5) / size - 0.5, (py % size + 0.5) / size - 0.5      # place in the dot, -0.5..0.5
            sx, sy = (1 if u > 0 else -1), (1 if v > 0 else -1)
            side, over = dot(x + sx, y), dot(x, y + sy)
            corner = abs(u) + abs(v) > 0.55
            on = dot(x, y)
            if on and corner and not side and not over and not dot(x + sx, y + sy):
                on = 0                                                                  # round an outer corner
            elif not on and abs(u) + abs(v) > 0.45 and side and over and not dot(x + sx, y + sy):
                on = 1                                                                  # fill the step of a slanted line
            row = row << 1 | (1 if on else 0)
        out.append(row)
    return out


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    glyphs = [[int(v, 16) for v in FONT[c].split()] for c in "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"]
    symbols = b"".join(struct.pack("<14H", *s) for s in SYMBOLS)
    font3 = b"".join(struct.pack("<21H", *smooth(g, 3)) for g in glyphs)
    font4 = b"".join(struct.pack("<28I", *smooth(g, 4)) for g in glyphs)
    tables = symbols + font3 + font4
    stubs_at = helpers["boot1_alloc"].allocate("look_icon_stub", STUBS_MAX, align=4)
    secs, sym = helpers["assemble_multi_asm"](
        (HERE / "look_icon.gen.s").read_text() + (HERE / "glue.s").read_text(),
        regions={".text": (CODE_AT, TABLES_AT), ".stubs": (stubs_at, stubs_at + STUBS_MAX)},
        syms={"_IC": STATE_AT, "_symbols": TABLES_AT, "_font3": TABLES_AT + len(symbols),
              "_font4": TABLES_AT + len(symbols) + len(font3), "E120_SYMBOL_RESUME": RESUME, "E120_BLIT": BLIT,
              "IC_SIGN_AT": sec4_ext.sign_at("feature_look_icon"), "IC_SIGN": sec4_ext.SIGN},
        audit=False,
    )
    code, stub = secs[".text"], secs[".stubs"]
    helpers["audit_mn10300_code"](stub, stubs_at, "feature_look_icon stub")
    helpers["audit_mn10300_code"](code, CODE_AT, "feature_look_icon")
    if TABLES_AT + len(tables) > STATE_AT or 32 + DATA > END - 4 - STATE_AT:
        raise RuntimeError("feature_look_icon: does not fit")
    blob = bytearray(END - CODE_AT)
    blob[: len(code)] = code
    blob[TABLES_AT - CODE_AT : TABLES_AT - CODE_AT + len(tables)] = tables
    blob[-4:] = struct.pack("<I", sec4_ext.SIGN)
    old = bytes.fromhex(SITE_OLD)
    if main_dec[SITE - base : SITE - base + len(old)] != old:
        raise RuntimeError(f"feature_look_icon: unexpected bytes at {SITE:#x}")
    new = b"\xdc" + struct.pack("<i", sym["ic_hook"] - SITE)
    load_edits, load_sites, ext_ranges = sec4_ext.load("feature_look_icon", helpers)
    return {
        "name": "feature_look_icon",
        "edits": [
            {"kind": "0x100", "addr": f"0x{stubs_at:08x}", "expect": "ff" * len(stub), "new": stub.hex(),
             "why": f"Look letters: hook ({len(stub)} B)"},
            {"kind": "0x100", "addr": f"0x{CODE_AT:08x}", "expect": "ff" * len(blob), "new": bytes(blob).hex(), "is_data": True,
             "why": f"Look letters: code ({len(code)} B), symbol numbers and letters ({len(tables)} B), zero-filled buffer"},
            {"kind": "0x100", "addr": f"0x{SITE:08x}", "expect": SITE_OLD, "new": new.ljust(len(old), b"\xcb").hex(),
             "why": "Symbol drawing: the look's letters for ART 1..14"},
            *load_edits,
        ],
        "allowlisted_sites": [(SITE, SITE + len(old)), *load_sites],
        "ext_ranges": ext_ranges,
        "symbols": {"look_icon_state": hex(STATE_AT), "look_icon_hook": hex(sym["ic_hook"])},
    }
