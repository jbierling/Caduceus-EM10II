"""feature_video_rot: Portrait MOV tkhd rotation matrix override via CAD_STATE.rot_mode."""
from __future__ import annotations

import struct

HOOK_SITE = 0x6103C760       # call 0x601336d6,[a2,a3],8 (dd766f0fff3008)
STOCK_MEMCPY = 0x601336D6
RESUME_ADDR = 0x6103C767


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    alloc = helpers["boot1_alloc"]
    code_at = alloc.allocate("video_rot_code", 256, align=4)
    tbl_at = alloc.allocate("video_rot_mats", 128, align=4)

    def be_mat(*vals: int) -> bytes:
        return struct.pack(">9I", *(v & 0xFFFFFFFF for v in vals))

    mats = (
        be_mat(0, 0x00010000, 0, 0xFFFF0000, 0, 0, 0, 0, 0x40000000) +
        be_mat(0, 0xFFFF0000, 0, 0x00010000, 0, 0, 0, 0, 0x40000000) +
        be_mat(0xFFFF0000, 0, 0, 0, 0xFFFF0000, 0, 0, 0, 0x40000000)
    )

    src = (
        "    .text\n"
        "    .global _start\n"
        "    .global video_rot_hook\n"
        "    .global video_rot_select\n"
        "_start:\n"
        "video_rot_hook:\n"
        "    mov  a0,(4,sp)\n"        # Wait: NO! Never overwrite (4,sp) of caller! Save a0 in a1? No, pass a1->a0 to video_rot_select?
        "    /* Preserve a0 (= tkhd+48): pass a1 (stock mat) in a1, select returns matrix in a1 */\n"
        "    jmp  vr_wrap\n"
        "\n"
        "/* video_rot_select(a0 = stock_mat) -> a0 = rotated BE matrix or stock_mat */\n"
        "video_rot_select:\n"
        "    mov  CAD_STATE,a1\n"
        "    mov  (28,a1),d0\n"
        "    cmp  E120_MAGIC,d0\n"
        "    bne  vr_ret\n"
        "    movbu (19,a1),d0\n"
        "    cmp  1,d0\n"
        "    blt  vr_ret\n"
        "    cmp  3,d0\n"
        "    bgt  vr_ret\n"
        "    add  -1,d0\n"
        "    mov  36,d1\n"
        "    mul  d0,d1\n"
        "    mov  ROT_MATS,a0\n"
        "    add  d1,a0\n"
        "vr_ret:\n"
        "    ret  [d2,d3],12\n"
        "\n"
        "vr_wrap:\n"
        "    add  -8,sp\n"
        "    mov  a0,(4,sp)\n"
        "    mov  a1,a0\n"
        "    call video_rot_select,[d2,d3],12\n"
        "    mov  a0,a1\n"
        "    mov  (4,sp),a0\n"
        "    add  8,sp\n"
        "    mov  36,d0\n"
        "    call STOCK_MEMCPY,[a2,a3],8\n"
        "    jmp  RESUME\n"
    )
    src_clean = src.replace("    mov  a0,(4,sp)\n", "", 1)
    secs, out_syms = helpers["assemble_multi_asm"](
        src_clean,
        regions={".text": (code_at, code_at + 256)},
        syms={
            "CAD_STATE": 0xA005FF80,
            "E120_MAGIC": 0x30323145,
            "ROT_MATS": tbl_at,
            "STOCK_MEMCPY": STOCK_MEMCPY,
            "RESUME": RESUME_ADDR,
        },
        audit=True,
    )
    code_blob = secs[".text"]

    exp = bytes.fromhex("dd766f0fff3008")
    actual = main_dec[HOOK_SITE - base : HOOK_SITE - base + 7]
    assert actual == exp, f"unexpected bytes at {HOOK_SITE:#x}: {actual.hex()}"
    jmp_blob = helpers["assemble_asm"](
        "    .text\n    jmp TGT\n    nop\n    nop\n",
        HOOK_SITE,
        syms={"TGT": out_syms["video_rot_hook"]},
        audit=False,
    )
    assert len(jmp_blob) == 7

    return {
        "name": "feature_video_rot",
        "edits": [
            {
                "kind": "0x100",
                "addr": f"0x{tbl_at:08x}",
                "expect": "ff" * len(mats),
                "new": mats.hex(),
                "why": "QuickTime tkhd big-endian rotation matrices (90/270/180)",
            },
            {
                "kind": "0x100",
                "addr": f"0x{code_at:08x}",
                "expect": "ff" * len(code_blob),
                "new": code_blob.hex(),
                "why": f"video_rot_hook ({len(code_blob)} B)",
            },
            {
                "kind": "0x100",
                "addr": f"0x{HOOK_SITE:08x}",
                "expect": exp.hex(),
                "new": jmp_blob.hex(),
                "why": "Hook tkhd matrix memcpy 0x6103c760 (sec 6) -> video_rot_hook",
            },
        ],
        "allowlisted_sites": [(HOOK_SITE, HOOK_SITE + 7)],
        "symbols": {
            "video_rot_hook": hex(out_syms["video_rot_hook"]),
            "video_rot_select": hex(out_syms["video_rot_select"]),
            "video_rot_mats": hex(tbl_at),
        },
    }
