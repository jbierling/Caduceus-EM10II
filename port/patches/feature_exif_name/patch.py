"""feature_exif_name: the look's name in a photo's ImageDescription (record+1448) & UserComment (record+2196).

The hook is in the routine that runs for every photo (0x6051000e, record at (8,sp)). The one at 0x6050f811 only builds the
template once at power-on, before any look is known. The look comes from the photo's own record (feature_caduceus stores
look + 1 at +19175), so changing the selection right after the shot does no harm, and in-camera edits (0) are left alone.
"""
from __future__ import annotations

HOOK_SITE = 0x60510FC7       # call 0x60076b84,[d2,d3],12 with d0 = 24305 (copyright on/off)
RESUME_ADDR = 0x60510FCE
CONTEXT = (0x60510FC1, "2cf15e900004ddbd5bb6ffc00ca000c8225c08")
RECORD_SETUP = (0x6051000E, "fafea4fc4308")   # add -860,sp; mov a0,(8,sp)
REC_LOOK = 19175
CAD_STATE, CAD_MAGIC = 0xA005FF80, 0x30323145


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    svc = cfg["services"]
    if not helpers.get("symbols", {}).get("resolve_look"):
        raise RuntimeError("feature_exif_name requires feature_caduceus")

    alloc = helpers["boot1_alloc"]
    prefix_at = alloc.allocate("exif_uc_prefix", 12, align=4)
    code_at = alloc.allocate("exif_name_code", 384, align=4)

    uc_prefix = b"Caduceus \x00" + b"\xff" * 2
    prefix_hex = (b"Caduceus \x00").hex()

    src = (
        "    .text\n"
        "    .global _start\n"
        "    .global exif_name_hook\n"
        "    .global exif_name_stamp\n"
        "_start:\n"
        "exif_name_hook:\n"
        "    mov  (8,sp),a0\n"
        "    call exif_name_stamp,[d2,d3,a2,a3],24\n"
        "    mov  24305,d0\n"
        "    mov  0,a0\n"
        "    clr  d1\n"
        "    call PROP_GETTER,[d2,d3],12\n"
        "    jmp  RESUME\n"
        "\n"
        "/* exif_name_stamp(a0 = shot record): the look this photo was taken with, +1448 & +2196 */\n"
        "exif_name_stamp:\n"
        "    cmp  0,a0\n"
        "    beq  ex_ret\n"
        "    mov  a0,a3\n"
        "    mov  CAD_STATE,a1\n"
        "    mov  (0x1c,a1),d0\n"
        "    cmp  CAD_MAGIC,d0\n"
        "    bne  ex_ret\n"
        "    movbu (4,a1),d0\n"
        "    cmp  1,d0\n"
        "    bne  ex_ret\n"
        "    mov  (0,a1),a2\n"
        "    cmp  0,a2\n"
        "    beq  ex_ret\n"
        "    movbu (REC_LOOK,a3),d0\n"
        "    cmp  0,d0\n"
        "    beq  ex_ret\n"
        "    movbu (7,a1),d1\n"
        "    cmp  d1,d0\n"
        "    bhi  ex_ret\n"
        "    asl  6,d0               /* record (look + 1) * 64, its name at +48 */\n"
        "    add  48,d0\n"
        "    add  d0,a2\n"
        "    movbu (a2),d0\n"
        "    cmp  0x20,d0\n"
        "    bcs  ex_ret\n"
        "    cmp  0x7f,d0\n"
        "    bcc  ex_ret\n"
        "\n"
        "    /* 1. ImageDescription at exif_buf+1448 (31 chars space-padded + NUL) */\n"
        "    mov  a3,a0\n"
        "    add  1448,a0\n"
        "    mov  a2,a1\n"
        "    clr  d1\n"
        "1:\n"
        "    movbu (a1),d0\n"
        "    cmp  0,d0\n"
        "    beq  2f\n"
        "    movbu d0,(a0)\n"
        "    inc  a0\n"
        "    inc  a1\n"
        "    inc  d1\n"
        "    cmp  16,d1\n"
        "    bne  1b\n"
        "2:\n"
        "    mov  32,d0\n"
        "3:\n"
        "    cmp  31,d1\n"
        "    bcc  4f\n"
        "    movbu d0,(a0)\n"
        "    inc  a0\n"
        "    inc  d1\n"
        "    bra  3b\n"
        "4:\n"
        "    clr  d0\n"
        "    movbu d0,(a0)\n"
        "\n"
        "    /* 2. UserComment at exif_buf+2196 (117 bytes space-padded): 'Caduceus <name>' */\n"
        "    mov  a3,a0\n"
        "    add  2196,a0\n"
        "    mov  UC_PREFIX,a1\n"
        "    clr  d1\n"
        "5:\n"
        "    movbu (a1),d0\n"
        "    cmp  0,d0\n"
        "    beq  6f\n"
        "    movbu d0,(a0)\n"
        "    inc  a0\n"
        "    inc  a1\n"
        "    inc  d1\n"
        "    bra  5b\n"
        "6:\n"
        "    mov  a2,a1\n"
        "7:\n"
        "    movbu (a1),d0\n"
        "    cmp  0,d0\n"
        "    beq  8f\n"
        "    movbu d0,(a0)\n"
        "    inc  a0\n"
        "    inc  a1\n"
        "    inc  d1\n"
        "    cmp  25,d1\n"
        "    bne  7b\n"
        "8:\n"
        "    mov  32,d0\n"
        "9:\n"
        "    cmp  117,d1\n"
        "    bcc  ex_ret\n"
        "    movbu d0,(a0)\n"
        "    inc  a0\n"
        "    inc  d1\n"
        "    bra  9b\n"
        "ex_ret:\n"
        "    ret  [d2,d3,a2,a3],24\n"
    )
    secs, out_syms = helpers["assemble_multi_asm"](
        src,
        regions={".text": (code_at, code_at + 384)},
        syms={
            "PROP_GETTER": int(svc["prop_getter"], 16),
            "CAD_STATE": CAD_STATE,
            "CAD_MAGIC": CAD_MAGIC,
            "REC_LOOK": REC_LOOK,
            "UC_PREFIX": prefix_at,
            "RESUME": RESUME_ADDR,
        },
        audit=True,
    )
    code_blob = secs[".text"]

    for at, want in (CONTEXT, RECORD_SETUP):
        got = main_dec[at - base : at - base + len(want) // 2].hex()
        if got != want:
            raise RuntimeError(f"feature_exif_name: unexpected bytes at {at:#x}: {got}")
    exp = bytes.fromhex("ddbd5bb6ffc00c")
    actual = main_dec[HOOK_SITE - base : HOOK_SITE - base + 7]
    assert actual == exp, f"unexpected bytes at {HOOK_SITE:#x}: {actual.hex()}"
    jmp_blob = helpers["assemble_asm"](
        "    .text\n    jmp TGT\n    nop\n    nop\n",
        HOOK_SITE,
        syms={"TGT": out_syms["exif_name_hook"]},
        audit=False,
    )
    assert len(jmp_blob) == 7

    return {
        "name": "feature_exif_name",
        "edits": [
            {
                "kind": "0x100",
                "addr": f"0x{prefix_at:08x}",
                "expect": "ff" * 10,
                "new": prefix_hex,
                "why": "ASCII 'Caduceus ' prefix for EXIF UserComment",
            },
            {
                "kind": "0x100",
                "addr": f"0x{code_at:08x}",
                "expect": "ff" * len(code_blob),
                "new": code_blob.hex(),
                "why": f"EXIF ImageDescription & UserComment stamping ({len(code_blob)} B)",
            },
            {
                "kind": "0x100",
                "addr": f"0x{HOOK_SITE:08x}",
                "expect": exp.hex(),
                "new": jmp_blob.hex(),
                "why": "Hook the per-photo EXIF setup 0x60510fc7 (sec 3) -> exif_name_hook",
            },
        ],
        "allowlisted_sites": [(HOOK_SITE, HOOK_SITE + 7)],
        "symbols": {
            "exif_name_hook": hex(out_syms["exif_name_hook"]),
            "exif_name_stamp": hex(out_syms["exif_name_stamp"]),
        },
    }
