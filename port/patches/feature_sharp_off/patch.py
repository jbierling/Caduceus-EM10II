"""feature_sharp_off: True-zero sharpness override (output+132 = 0) when active_flags & 2."""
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
        "sharp_off_hook:\n"
        "    call STOCK_SHARP,[a2,a3],16\n"
        "    mov  d3,a0\n"
        "    call sharp_off_apply,[d2,d3],12\n"
        "    jmp  RESUME\n"
        "\n"
        "/* sharp_off_apply(a0 = dev_ctx): zero output+132 when active_flags & 2 */\n"
        "sharp_off_apply:\n"
        "    cmp  0,a0\n"
        "    beq  sh_ret\n"
        "    mov  CAD_STATE,a1\n"
        "    mov  (28,a1),d0\n"
        "    cmp  E120_MAGIC,d0\n"
        "    bne  sh_ret\n"
        "    movbu (4,a1),d0\n"
        "    cmp  1,d0\n"
        "    bne  sh_ret\n"
        "    movbu (17,a1),d0\n"
        "    cmp  0,d0\n"
        "    beq  sh_ret\n"
        "    movbu (18,a1),d0\n"
        "    btst 2,d0\n"
        "    beq  sh_ret\n"
        "    mov  (12,a0),a1\n"
        "    cmp  0,a1\n"
        "    beq  sh_ret\n"
        "    clr  d0\n"
        "    mov  d0,(132,a1)\n"
        "sh_ret:\n"
        "    ret  [d2,d3],12\n"
    )
    secs, out_syms = helpers["assemble_multi_asm"](
        src,
        regions={".text": (code_at, code_at + 256)},
        syms={
            "STOCK_SHARP": STOCK_SHARP_STAGE,
            "RESUME": RESUME_ADDR,
            "CAD_STATE": 0xA005FF80,
            "E120_MAGIC": 0x30323145,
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
                "why": f"Zero sharpness floor override (output+132) ({len(code_blob)} B)",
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
