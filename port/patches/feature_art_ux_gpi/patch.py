"""feature_art_ux_gpi: Global GetString hook (0x60946549) for ART/CC look names & Firmware label."""
from __future__ import annotations

import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
import sec4_ext  # noqa: E402

HOOK_SITE = 0x60946549       # mov d0,d2; call 0x60946560,[],0 (82cd16000000)
STOCK_LANG_ID = 0x60946560
RESUME_ADDR = 0x6094654F

STR_BODY = 0x06BD

# (str_id, slot_tag): slot_tag 0..13 = ART filter index; 0xFF = active Color Creator hue
ART_STR_MAP: list[tuple[int, int]] = [
    # Full ART names (Picture Mode picker, SCP header, Info)
    (0x0043, 0),   # Pop Art
    (0x0044, 1),   # Soft Focus
    (0x0042, 2),   # Pale&Light Color
    (0x0041, 3),   # Light Tone
    (0x0040, 4),   # Grainy Film
    (0x0045, 5),   # Pin Hole
    (0x003D, 6),   # Diorama
    (0x003C, 7),   # Cross Process
    (0x003F, 8),   # Gentle Sepia
    (0x003E, 9),   # Dramatic Tone
    (0x05FF, 10),  # Key Line
    (0x0708, 11),  # Watercolor
    (0x0489, 12),  # Vintage
    (0x048A, 13),  # Partial Color
    # Icon-prefixed ART names (menus)
    (0x0255, 0),   # @A032@Pop Art
    (0x0256, 1),   # @A034@Soft Focus
    (0x0257, 2),   # @A035@Pale&Light Color
    (0x0258, 3),   # @A036@Light Tone
    (0x0259, 4),   # @A037@Grainy Film
    (0x04A3, 4),   # @A042@Grainy Film
    (0x025A, 5),   # @A038@Pin Hole
    (0x04C9, 5),   # @A043@Pin Hole
    (0x025B, 6),   # @A039@Diorama
    (0x04D6, 6),   # @A044@Diorama
    (0x0246, 7),   # @A03A@Cross Process
    (0x028A, 8),   # @A03B@Gentle Sepia
    (0x0247, 9),   # @A033@Dramatic Tone
    (0x04F7, 9),   # @A045@Dramatic Tone
    (0x0600, 10),  # @A067@Key Line
    (0x0709, 11),  # @A06F@Watercolor
    (0x048B, 12),  # @A082@Vintage
    (0x048C, 13),  # @A083@Partial Color
    # Short SCP cell tile labels (ART1..ART14)
    (0x06C4, 0), (0x06C5, 1), (0x06C6, 2), (0x06C7, 3),
    (0x06C8, 4), (0x06C9, 5), (0x06CA, 6), (0x06CB, 7),
    (0x06DF, 8), (0x06E0, 9), (0x06FB, 10), (0x07FC, 11),
    (0x04E2, 12), (0x04E3, 13),
    # Alternate ART1..ART10 short IDs
    (0x0155, 0), (0x0156, 1), (0x0157, 2), (0x0158, 3),
    (0x0159, 4), (0x015A, 5), (0x015B, 6), (0x015C, 7),
    (0x0160, 8), (0x0161, 9),
    # Color Creator
    (0x04F6, 0xFF),  # Color Creator
    (0x0913, 0xFF),  # @A077@Color Creator
]


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    svc = cfg["services"]
    alloc = helpers["boot1_alloc"]

    tbl_bytes = b"".join(struct.pack("<HH", sid, tag) for sid, tag in ART_STR_MAP) + b"\x00\x00\x00\x00"
    cad_label = "CadOS".encode("utf-16-le") + b"\x00\x00"

    ring_buf = alloc.allocate("art_ux_utf16_buf", 192, align=4)      # 4 x 48B UTF-16LE slots
    ring_idx = alloc.allocate("art_ux_ring_idx", 4, align=4)
    cad_str_at = alloc.allocate("art_ux_caduceus_str", len(cad_label), align=2)
    tbl_at = alloc.allocate("art_ux_str_tbl", len(tbl_bytes), align=4)
    code_at = alloc.allocate("art_ux_gpi_code", 384, align=4)

    # text numbers 0x7C01..0x7C08: the names feature_play_name found in photos, ready as UTF-16 (32 bytes each)
    play_name = (
        "    mov  d2,d0\n"
        "    add  -0x7C01,d0\n"
        "    cmp  8,d0\n"
        "    bcc  .Lno_play\n"
        "    asl  5,d0\n"
        "    add  PLAY_NAMES,d0\n"
        "    mov  d0,a0\n"
        "    ret  [d2,d3,a2,a3],28\n"
        ".Lno_play:\n"
    ) if "feature_play_name" in helpers["selected_modules"] else ""
    src = (
        "    .text\n"
        "    .global _start\n"
        "    .global osd_str_hook\n"
        "    .global osd_str_resolve\n"
        "    .global art_ux_widen\n"
        "_start:\n"
        "osd_str_hook:\n"
        "    mov  d0,d2\n"
        "    call osd_str_resolve,[d2,d3,a2,a3],28\n"
        "    cmp  0,a0\n"
        "    beq  .Lstock\n"
        "    ret  [d2],8\n"
        ".Lstock:\n"
        "    mov  d2,d0\n"
        "    call STOCK_LANG_ID,[],0\n"
        "    jmp  RESUME\n"
        "\n"
        "/* osd_str_resolve(d0 = str_id) -> a0 = UTF-16LE* or 0 for stock */\n"
        "osd_str_resolve:\n"
        "    exthu d0\n"
        "    mov  d0,d2\n"
        "    cmp  STR_BODY,d2\n"
        "    bne  .Lchk_state\n"
        "    mov  CAD_STR,a0\n"
        "    ret  [d2,d3,a2,a3],28\n"
        ".Lchk_state:\n"
        + play_name +
        "    mov  CAD_STATE,a2\n"
        "    mov  (28,a2),d0\n"
        "    cmp  E120_MAGIC,d0\n"
        "    bne  .Lnone\n"
        "    movbu (4,a2),d0\n"
        "    cmp  1,d0\n"
        "    bne  .Lnone\n"
        "    mov  (0,a2),a3\n"
        "    cmp  0,a3\n"
        "    beq  .Lnone\n"
        "    movbu (7,a2),d3\n"
        "    cmp  1,d3\n"
        "    bcs  .Lnone\n"
        "    cmp  32,d3\n"
        "    bhi  .Lnone\n"
        "\n"
        "    mov  STR_TBL,a0\n"
        ".Lfind:\n"
        "    movhu (0,a0),d0\n"
        "    cmp  0,d0\n"
        "    beq  .Lnone\n"
        "    cmp  d2,d0\n"
        "    beq  .Lmatch\n"
        "    add  4,a0\n"
        "    bra  .Lfind\n"
        "\n"
        ".Lmatch:\n"
        "    movhu (2,a0),d0\n"
        "    cmp  0xff,d0\n"
        "    bne  .Lslot\n"
        "    mov  PROP_CC_HUE,d0\n"
        "    clr  d1\n"
        "    mov  0,a0\n"
        "    call PROP_GETTER,[d2,d3],12\n"
        ".Lslot:\n"
        "    cmp  d3,d0\n"
        "    bcc  .Lnone\n"
        "    asl  6,d0\n"
        "    add  112,d0\n"
        "    mov  a3,a1\n"
        "    add  d0,a1\n"
        "    movbu (a1),d0\n"
        "    cmp  0x20,d0\n"
        "    bcs  .Lnone\n"
        "    cmp  0x7f,d0\n"
        "    bcc  .Lnone\n"
        "\n"
        "    mov  RING_IDX,a2\n"
        "    mov  (a2),d0\n"
        "    inc  d0\n"
        "    and  3,d0\n"
        "    mov  d0,(a2)\n"
        "    mov  d0,d1\n"
        "    asl  5,d0\n"
        "    asl  4,d1\n"
        "    add  d1,d0\n"
        "    mov  RING_BUF,a0\n"
        "    add  d0,a0\n"
        "    mov  a0,(4,sp)\n"
        "    call art_ux_widen,[d2,d3],12\n"
        "    mov  (4,sp),a0\n"
        "    ret  [d2,d3,a2,a3],28\n"
        ".Lnone:\n"
        "    mov  0,a0\n"
        "    ret  [d2,d3,a2,a3],28\n"
        "\n"
        "/* art_ux_widen(a0 = dst_utf16, a1 = src_ascii) -> d0 = char count */\n"
        "art_ux_widen:\n"
        "    clr  d1\n"
        "1:\n"
        "    movbu (a1),d0\n"
        "    cmp  0,d0\n"
        "    beq  2f\n"
        "    movhu d0,(a0)\n"
        "    add  2,a0\n"
        "    inc  a1\n"
        "    inc  d1\n"
        "    cmp  15,d1\n"
        "    bne  1b\n"
        "2:\n"
        "    clr  d0\n"
        "    movhu d0,(a0)\n"
        "    mov  d1,d0\n"
        "    ret  [d2,d3],12\n"
    )
    secs, out_syms = helpers["assemble_multi_asm"](
        src,
        regions={".text": (code_at, code_at + 384)},
        syms={
            "STOCK_LANG_ID": STOCK_LANG_ID,
            "RESUME": RESUME_ADDR,
            "STR_BODY": STR_BODY,
            "CAD_STR": cad_str_at,
            "CAD_STATE": 0xA005FF80,
            "E120_MAGIC": 0x30323145,
            "STR_TBL": tbl_at,
            "PROP_CC_HUE": 0xDDD1,
            "PROP_GETTER": int(svc["prop_getter"], 16),
            "RING_BUF": ring_buf,
            "RING_IDX": ring_idx,
            "PLAY_NAMES": sec4_ext.REGIONS["feature_play_name"][1] - 0x200 + 16,
        },
        audit=True,
    )
    code_blob = secs[".text"]

    exp = bytes.fromhex("82cd16000000")
    actual = main_dec[HOOK_SITE - base : HOOK_SITE - base + 6]
    assert actual == exp, f"unexpected bytes at {HOOK_SITE:#x}: {actual.hex()}"
    jmp_blob = helpers["assemble_asm"](
        "    .text\n    jmp TGT\n    nop\n",
        HOOK_SITE,
        syms={"TGT": out_syms["osd_str_hook"]},
        audit=False,
    )
    assert len(jmp_blob) == 6

    return {
        "name": "feature_art_ux_gpi",
        "edits": [
            {
                "kind": "0x100",
                "addr": f"0x{ring_buf:08x}",
                "expect": "ff" * 192,
                "new": "00" * 192,
                "why": "Zero-initialized 4x48B UTF-16LE GetString ring buffer",
            },
            {
                "kind": "0x100",
                "addr": f"0x{ring_idx:08x}",
                "expect": "ff" * 4,
                "new": "00" * 4,
                "why": "Zero-initialized UTF-16LE ring buffer index",
            },
            {
                "kind": "0x100",
                "addr": f"0x{cad_str_at:08x}",
                "expect": "ff" * len(cad_label),
                "new": cad_label.hex(),
                "why": "UTF-16LE 'CadOS' Firmware screen Body label (fits left rect unclipped)",
            },
            {
                "kind": "0x100",
                "addr": f"0x{tbl_at:08x}",
                "expect": "ff" * len(tbl_bytes),
                "new": tbl_bytes.hex(),
                "why": f"E120 ART1..14 + Color Creator str_id lookup table ({len(ART_STR_MAP)} entries)",
            },
            {
                "kind": "0x100",
                "addr": f"0x{code_at:08x}",
                "expect": "ff" * len(code_blob),
                "new": code_blob.hex(),
                "why": f"Global GetString OSD look-name hook ({len(code_blob)} B)",
            },
            {
                "kind": "0x100",
                "addr": f"0x{HOOK_SITE:08x}",
                "expect": exp.hex(),
                "new": jmp_blob.hex(),
                "why": "Hook global GetString 0x60946549 (sec 4) -> osd_str_hook",
            },
        ],
        "allowlisted_sites": [(HOOK_SITE, HOOK_SITE + 6)],
        "symbols": {
            "osd_str_hook": hex(out_syms["osd_str_hook"]),
            "osd_str_resolve": hex(out_syms["osd_str_resolve"]),
            "art_ux_widen": hex(out_syms["art_ux_widen"]),
        },
    }
