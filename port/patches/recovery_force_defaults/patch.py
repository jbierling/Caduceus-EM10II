"""recovery_force_defaults: stock firmware that refuses the saved settings image at every start.

One site, 10 bytes long, in the start-up load of the settings banks (MODE bank only). Stock: bank_load, which checks the
image and copies it to memory, then a branch if it was accepted. Here: only the check, which also sets the state the next
save needs, and no branch. The saved image never reaches memory, and stock's own path for a refused image always runs:
factory defaults, then (later in start-up, 0x6029b9b3) every setting set to its default and saved. THE USER'S SETTINGS ARE LOST; that is the purpose. Use it alone, never with other modules, and put
normal firmware back afterwards: with this build the settings are reset at every power-on.
"""
from __future__ import annotations

import struct

SITE = 0x60077387
# call 0x60074e13,[d2,a2,a3],20 (bank_load) ; exthu d0 ; cmp 0,d0 ; beq 0x600773b1 (accepted)
STOCK = bytes.fromhex("cd8cdab0141ca000c822")
CHECK_ONLY = 0x60074CB5  # bank_check_all(a0 = bank), first call of bank_load; its own frame is [d2,d3,a2,a3],28


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    if helpers["selected_modules"] != {"recovery_force_defaults"}:
        raise RuntimeError("recovery_force_defaults must be built alone, on stock firmware")
    off = SITE - int(cfg["stock"]["main_base"], 16)
    assert main_dec[off : off + len(STOCK)] == STOCK, f"unexpected code at {SITE:#x}"
    # The assembler only makes the 7-byte call, so the short one (cd, disp16, register mask, frame size) is encoded here.
    call = b"\xcd" + struct.pack("<h", CHECK_ONLY - SITE) + b"\xf0\x1c"
    new = call + STOCK[5:8] + b"\xcb\xcb"  # exthu d0 ; cmp 0,d0 as in stock ; nop ; nop
    helpers["audit_mn10300_code"](new, SITE, "recovery_force_defaults")
    assert len(new) == len(STOCK), new.hex()
    return {
        "name": "recovery_force_defaults",
        "allowlisted_sites": [(SITE, SITE + len(STOCK))],
        "symbols": {},
        "edits": [
            {"kind": "0x100", "addr": f"0x{SITE:08x}", "expect": STOCK.hex(), "new": new.hex(),
             "why": "Always take stock's own refused-settings path (factory defaults, then save)"},
        ],
    }
