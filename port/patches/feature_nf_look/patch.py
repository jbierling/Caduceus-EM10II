"""feature_nf_look: Noise Filter for photos taken with a look.

The camera copies its Noise Filter setting (property 0x9719: -2 Off, -1 Low, 0 Standard, 1 High) into the record of each photo.
That read goes through nf_get here. For a look in an ART place the look settings page decides: Off, Low, Std or Camera. "Look" is
what the look's byte 24 says: 1 Low, 2..5 Off, 6 Standard, else the camera's setting (as on the E-M10 Mark IV). The development and
the photo's EXIF data both use the record. The code is in the boot1 cave, so it is there whenever a photo is taken.
"""
from __future__ import annotations

import struct

SITE, SITE_OLD = 0x602371F9, "dd8bf9e3ffc00c"   # call prop_getter,[d2,d3],12 in the shot record fill
BEFORE = (0x602371F0, "fccc19970000900004")     # mov 0x9719,d0; mov 0,a0; clr d1
AFTER = (0x60237200, "f1e8fa501e48")            # mov d2,a0; movbu d0,(18462,a0)
SIZE = 128

SOURCE = """
.text
.global nf_get
nf_get:
    call PROP_GETTER,[d2,d3],12
    mov  d0,d3                   /* the camera's setting */
    mov  PROP_PICMODE,d0
    clr  d1
    mov  0,a0
    call PROP_GETTER,[d2,d3],12
    extbu d0
    call LK_FROM_PM,[d2,d3],12
    cmp  0,d0
    beq  camera
    mov  d0,d2                   /* look + 1 */
    call LOOK_WORD,[d2],8
    lsr  18,d0
    and  7,d0
    beq  look
    cmp  4,d0
    bcc  camera
    add  -3,d0                   /* 1, 2, 3 -> -2, -1, 0 */
    ret  [d2,d3],12
look:
    asl  6,d2
    mov  (CAD_STATE),a0
    add  d2,a0
    movbu (24,a0),d1
    mov  -1,d0
    cmp  1,d1
    beq  1f
    bcs  camera
    clr  d0
    cmp  6,d1
    beq  1f
    bhi  camera
    mov  -2,d0
1:  ret  [d2,d3],12
camera:
    mov  d3,d0
    ret  [d2,d3],12
"""


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    for at, stock in ((SITE, SITE_OLD), BEFORE, AFTER):
        if main_dec[at - base : at - base + len(stock) // 2].hex() != stock:
            raise RuntimeError(f"feature_nf_look: unexpected bytes at {at:#x}")
    sym = lambda name: int(str(helpers["symbols"][name]), 16)
    code_at = helpers["boot1_alloc"].allocate("nf_look", SIZE, align=4)
    secs, out = helpers["assemble_multi_asm"](
        SOURCE, regions={".text": (code_at, code_at + SIZE)},
        syms={"PROP_GETTER": int(cfg["services"]["prop_getter"], 16), "PROP_PICMODE": 0x9481, "CAD_STATE": 0xA005FF80,
              "LK_FROM_PM": sym("lk_from_pm"), "LOOK_WORD": sym("cad_look_word")},
        audit=False,
    )
    code = secs[".text"]
    helpers["audit_mn10300_code"](code, code_at, "feature_nf_look")
    return {
        "name": "feature_nf_look",
        "edits": [
            {"kind": "0x100", "addr": f"0x{code_at:08x}", "expect": "ff" * len(code), "new": code.hex(),
             "why": f"Noise Filter of a look ({len(code)} B)"},
            {"kind": "0x100", "addr": f"0x{SITE:08x}", "expect": SITE_OLD,
             "new": (b"\xdd" + struct.pack("<i", out["nf_get"] - SITE)).hex() + SITE_OLD[10:],
             "why": "Shot record: Noise Filter read goes through nf_get"},
        ],
        "allowlisted_sites": [(SITE, SITE + 7)],
        "symbols": {"nf_get": hex(out["nf_get"])},
    }
