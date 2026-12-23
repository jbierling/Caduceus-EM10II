"""feature_sharp_off: sharpness of a look, in live view and photos.

The look settings page chooses Off, Low, Med or Camera; "Look" is Off for a look with its flag 2, else Camera. Off sets the gain
to zero (output+132 = 0) after the stock stage. Low and Med let the stock stage work with Sharpness -3 or -1 instead of the
camera's value; the camera's own value is put back right after."""
from __future__ import annotations

HOOK_SITE = 0x604BA80D       # call 0x604b8e7a,[a2,a3],16 (cd6de63010)
STOCK_SHARP_STAGE = 0x604B8E7A
RESUME_ADDR = 0x604BA812


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    alloc = helpers["boot1_alloc"]
    code_at = alloc.allocate("sharp_off_code", 256, align=4)

    src = (
        "    .text\n"
        "    .global _start\n"
        "    .global sharp_off_hook\n"
        "    .global sharp_off_apply\n"
        "_start:\n"
        "sharp_off_hook:\n"               # d3 = development context
        "    mov  a0,a2\n"
        "    call sharp_choice,[d2,d3],12\n"
        "    mov  a2,a0\n"
        "    mov  d0,d2\n"
        "    cmp  2,d2\n"
        "    bcs  1f\n"
        "    cmp  3,d2\n"
        "    bhi  1f\n"
        "    mov  d3,a1\n"
        "    mov  (4,a1),a1\n"              # the parameters; +1061: Sharpness, -2..2
        "    cmp  0,a1\n"
        "    beq  1f\n"
        "    add  1061,a1\n"
        "    add  d2,d2\n"
        "    add  -7,d2\n"                  # 2, 3 -> -3, -1
        "    add  -16,sp\n"
        "    mov  a1,(8,sp)\n"
        "    movbu (a1),d0\n"
        "    mov  d0,(12,sp)\n"
        "    movbu d2,(a1)\n"
        "    call STOCK_SHARP,[a2,a3],16\n"
        "    mov  (8,sp),a1\n"
        "    mov  (12,sp),d0\n"
        "    movbu d0,(a1)\n"
        "    add  16,sp\n"
        "    jmp  RESUME\n"
        "1:  call STOCK_SHARP,[a2,a3],16\n"
        "    cmp  1,d2\n"
        "    bne  2f\n"
        "    mov  d3,a0\n"
        "    call sharp_off_apply,[],4\n"
        "2:  jmp  RESUME\n"
        "\n"
        "/* sharp_choice(d3 = dev_ctx) -> d0: 1 off, 2 low, 3 med, 4 the camera's; keeps a2 */\n"
        "sharp_choice:\n"
        "    mov  CAD_STATE,a1\n"
        "    mov  (28,a1),d0\n"
        "    cmp  E120_MAGIC,d0\n"
        "    bne  sc_camera\n"
        "    movbu (4,a1),d0\n"
        "    cmp  1,d0\n"
        "    bne  sc_camera\n"
        "    movbu (17,a1),d0\n"
        "    cmp  0,d0\n"
        "    beq  sc_camera\n"
        "    mov  d3,a0\n"
        "    mov  (48,a0),d0\n"
        "    cmp  9,d0\n"                   # Color Creator: only what the look says
        "    beq  sc_look\n"
        "    call LOOK_WORD,[d2],8\n"
        "    lsr  15,d0\n"
        "    and  7,d0\n"
        "    beq  sc_look\n"
        "    cmp  4,d0\n"
        "    bls  sc_ret\n"
        "sc_look:\n"
        "    mov  CAD_STATE,a1\n"
        "    movbu (18,a1),d1\n"
        "    mov  1,d0\n"
        "    btst 2,d1\n"
        "    bne  sc_ret\n"
        "sc_camera:\n"
        "    mov  4,d0\n"
        "sc_ret:\n"
        "    ret  [d2,d3],12\n"
        "\n"
        "/* sharp_off_apply(a0 = dev_ctx): zero output+132 */\n"
        "sharp_off_apply:\n"
        "    mov  (12,a0),a1\n"
        "    cmp  0,a1\n"
        "    beq  1f\n"
        "    clr  d0\n"
        "    mov  d0,(132,a1)\n"
        "1:  ret  [],4\n"
    )
    secs, out_syms = helpers["assemble_multi_asm"](
        src,
        regions={".text": (code_at, code_at + 256)},
        syms={
            "STOCK_SHARP": STOCK_SHARP_STAGE,
            "RESUME": RESUME_ADDR,
            "CAD_STATE": 0xA005FF80,
            "E120_MAGIC": 0x30323145,
            "LOOK_WORD": int(str(helpers["symbols"]["cad_look_word"]), 16),
        },
        audit=True,
    )
    code_blob = secs[".text"]

    exp = bytes.fromhex("cd6de63010")
    actual = main_dec[HOOK_SITE - base : HOOK_SITE - base + 5]
    assert actual == exp, f"unexpected bytes at {HOOK_SITE:#x}: {actual.hex()}"
    jmp_blob = helpers["assemble_asm"](
        "    .text\n    jmp TGT\n",
        HOOK_SITE,
        syms={"TGT": out_syms["sharp_off_hook"]},
        audit=False,
    )
    assert len(jmp_blob) == 5

    return {
        "name": "feature_sharp_off",
        "edits": [
            {
                "kind": "0x100",
                "addr": f"0x{code_at:08x}",
                "expect": "ff" * len(code_blob),
                "new": code_blob.hex(),
                "why": f"Sharpness of a look ({len(code_blob)} B)",
            },
            {
                "kind": "0x100",
                "addr": f"0x{HOOK_SITE:08x}",
                "expect": exp.hex(),
                "new": jmp_blob.hex(),
                "why": "Hook dev_stage_list sharpness_stage 0x604ba80d -> sharp_off_hook",
            },
        ],
        "allowlisted_sites": [(HOOK_SITE, HOOK_SITE + 5)],
        "symbols": {
            "sharp_off_hook": hex(out_syms["sharp_off_hook"]),
            "sharp_off_apply": hex(out_syms["sharp_off_apply"]),
        },
    }
