"""safety_step3_text: Display Caduceus version cleanly on Setup -> Firmware without clipping."""
from __future__ import annotations

import struct

HOOK_CALL = 0x6099A77C  # call 0x60974f9c, [d2,d3,a2,a3], 24 (7 bytes)
GUI_WIDGET_SET_TEXT = 0x60974F9C


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    ver = helpers["version"]
    selected = helpers.get("selected_modules", set())
    # When feature_art_ux_gpi is active, GetString(0x06bd) renders "Caduceus" in the
    # left Body column and the narrow right value box holds "0.2.0" (5 chars) unclipped.
    # Standalone step3_text uses compact "Cad 0.2" (7 chars) to fit the ~8-char right box.
    text = f"{ver}" if "feature_art_ux_gpi" in selected else f"Cad {ver[:3]}"
    banner = text.encode("utf-16-le") + b"\x00\x00"

    alloc = helpers["boot1_alloc"]
    str_addr = alloc.allocate("step3_ver_utf16", len(banner), align=2)
    fn_addr = alloc.allocate("step3_hook_fn", 16, align=4)

    code = helpers["assemble_asm"](
        f"    .text\n"
        f"    mov {str_addr:#x},a1\n"
        f"    jmp GUI_WIDGET_SET_TEXT\n",
        fn_addr,
        syms={"GUI_WIDGET_SET_TEXT": GUI_WIDGET_SET_TEXT},
    )
    assert len(code) <= 16

    exp_hook = main_dec[HOOK_CALL - base : HOOK_CALL - base + 7]
    assert exp_hook == bytes.fromhex("dd20a8fdfff018"), f"unexpected bytes at {HOOK_CALL:#x}: {exp_hook.hex()}"
    disp = (fn_addr - HOOK_CALL) & 0xFFFFFFFF
    new_hook = b"\xdd" + struct.pack("<I", disp) + b"\xf0\x18"

    return {
        "name": "safety_step3_text",
        "allowlisted_sites": [(HOOK_CALL, HOOK_CALL + 7)],
        "symbols": {"step3_ver_utf16": str_addr, "step3_hook_fn": fn_addr},
        "edits": [
            {
                "kind": "0x100",
                "addr": f"0x{str_addr:08x}",
                "expect": "ff" * len(banner),
                "new": banner.hex(),
                "why": f"UTF-16LE Setup -> Firmware Body version '{text}'",
            },
            {
                "kind": "0x100",
                "addr": f"0x{fn_addr:08x}",
                "expect": "ff" * len(code),
                "new": code.hex(),
                "why": "Firmware screen body version override -> gui_widget_set_text",
            },
            {
                "kind": "0x100",
                "addr": f"0x{HOOK_CALL:08x}",
                "expect": exp_hook.hex(),
                "new": new_hook.hex(),
                "why": "Hook Setup -> Firmware Body gui_widget_set_text call",
            },
        ],
    }
