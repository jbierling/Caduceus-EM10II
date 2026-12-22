"""safety_step5_noop: Minimal no-op trampoline in boot1_cave hooked from rec_jpeg_exec."""
from __future__ import annotations

import struct

HOOK_SITE = 0x604F8D6B  # call 0x604fcfda,[],0 (5 bytes)
STOCK_CALLEE = 0x604FCFDA
RESUME_ADDR = 0x604F8D70


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    alloc = helpers["boot1_alloc"]
    tramp = alloc.allocate("step5_noop_fn", 24, align=4)

    code = helpers["assemble_asm"](
        f"    .text\n"
        f"    nop\n"
        f"    call STOCK_CALLEE,[],0\n"
        f"    jmp RESUME_ADDR\n",
        tramp,
        syms={"STOCK_CALLEE": STOCK_CALLEE, "RESUME_ADDR": RESUME_ADDR},
    )
    assert len(code) <= 24

    exp = main_dec[HOOK_SITE - base : HOOK_SITE - base + 5]
    assert exp == bytes.fromhex("cd6f420000"), f"unexpected bytes at {HOOK_SITE:#x}: {exp.hex()}"
    disp = (tramp - HOOK_SITE) & 0xFFFFFFFF
    new = b"\xdc" + struct.pack("<I", disp)

    return {
        "name": "safety_step5_noop",
        "allowlisted_sites": [(HOOK_SITE, HOOK_SITE + 5)],
        "symbols": {"step5_noop_fn": tramp},
        "edits": [
            {
                "kind": "0x100",
                "addr": f"0x{tramp:08x}",
                "expect": "ff" * len(code),
                "new": code.hex(),
                "why": "No-op trampoline in boot1_cave calling stock helper and resuming",
            },
            {
                "kind": "0x100",
                "addr": f"0x{HOOK_SITE:08x}",
                "expect": exp.hex(),
                "new": new.hex(),
                "why": "Hook rec_jpeg_exec call -> step5_noop_fn",
            },
        ],
    }
