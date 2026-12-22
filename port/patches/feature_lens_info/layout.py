"""Addresses, sizes and limits of feature_lens_info: one definition for lens_info.c (as layout.h), patch.py and the tests."""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
import settings_map as nv  # noqa: E402
import sec4_ext  # noqa: E402  (the gap after section 4)

LENSES, FIELDS, TEXT = 10, 4, 36
NAME_MAX, FOCAL_MAX = 31, 200000             # FOCAL_MAX in 1/100 mm; the E-M10 Mark IV stops at 1000 mm
DIGITS = 5                                 # digit boxes of the number screen; the aperture uses four of them
MAGIC, VERSION = b"CADLENS1", 1
BLOCK_SIZE = 512
ROW_HANDLED, ROW_OPEN = 1, 4

# Our part of the gap after section 4
CODE_AT, END = sec4_ext.REGIONS["feature_lens_info"]
TABLES_AT, STATE_AT = 0x60DA6800, 0x60DA8000
SIGN_AT, SIGN = sec4_ext.sign_at("feature_lens_info"), sec4_ext.SIGN   # shows the photo hook that all of it is there

# The number screen's widgets, in the order of its list: five of each kind for the digits, then three texts
W_BOX, W_BACK, W_MARK, W_UP, W_DOWN, W_DIGIT, W_TEXT = 1, 6, 7, 12, 17, 22, 27
WIDGETS = W_TEXT + 3                       # list entries including the unused first one
RECTS = 4 * DIGITS + 3                     # box (shared by both kinds), up, down, digit for each digit; the texts
RECT_AT = STATE_AT + TEXT * (2 * LENSES + FIELDS + 3) + 20 + BLOCK_SIZE + 8   # struct state: rect
GROUP_CHILDREN = 792                       # in the stock widget group: one pointer per list entry, then our copy of the data
GROUP_DATA = GROUP_CHILDREN + 4 * WIDGETS
WHEEL_SCREEN, WHEEL_DATA, WHEEL_DATA_SIZE = 248, 99, 76   # stock numbers of the unused screen that is used

DEFINES = {
    "LENSES": LENSES, "FIELDS": FIELDS, "TEXT": TEXT, "NAME_MAX": NAME_MAX, "FOCAL_MAX": FOCAL_MAX, "DIGITS": DIGITS,
    **{k: v for k, v in list(globals().items()) if k.startswith("W_")}, "WIDGETS": WIDGETS, "RECTS": RECTS,
    "STATE_AT": STATE_AT, "RECT_AT": RECT_AT,
    "GROUP_CHILDREN": GROUP_CHILDREN, "GROUP_DATA": GROUP_DATA, "WHEEL_SCREEN": WHEEL_SCREEN,
    "MAGIC0": int.from_bytes(MAGIC[:4], "little"), "MAGIC1": int.from_bytes(MAGIC[4:], "little"), "VERSION": VERSION,
    "ROW_HANDLED": ROW_HANDLED, "ROW_OPEN": ROW_OPEN,
    "NV_RAM": nv.RAM, "NV_SHADOW": nv.SHADOW, "NV_SIZE": nv.SIZE, "NV_ID": nv.BANK_ID, "NV_BANK_PTR": nv.BANK_PTR,
    "NV_OBJ_LO": nv.OBJ_LO, "NV_OBJ_HI": nv.OBJ_HI, "NV_FAIL_MODE": nv.FAIL_FLAGS + 4,
    "NV_BLOCK_C": nv.RAM + nv.BLOCK, "NV_BLOCK_U": nv.RAM_U + nv.BLOCK,
}

if __name__ == "__main__":
    print("/* written by layout.py: do not edit */")
    for k, v in DEFINES.items():
        print(f"#define {k} {v if v < 65536 else f'{v:#x}u'}")
