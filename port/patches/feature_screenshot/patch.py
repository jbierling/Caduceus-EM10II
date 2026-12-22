"""feature_screenshot: button function "Screenshot" (Custom Menu B, Button Function). See shot.c and glue.s.
The entries in the menu's lists are made by feature_ir_swap, which owns the longer copies of those lists."""
from __future__ import annotations

import struct
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "scripts"))
import sec4_ext  # noqa: E402

START, END = sec4_ext.REGIONS["feature_screenshot"]
FUNC = 0x3BF                               # Off for every other part of the camera; the stock mode rules allow it
LABEL, HELP = b"Screenshot\0", b"Save this screen to the card.\0"
LABEL_AT, HELP_AT = START, START + len(LABEL)
CODE_AT = START + 0x40
STATE_AT = END - 0x1200
STUBS_MAX = 80
SITE, SITE_OLD, RESUME = 0x6018052B, "ddfd1eecffe010", 0x60180532   # call 0x60042428,[d2,d3,a2],16: post the key event


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    if "feature_ir_swap" not in helpers["selected_modules"]:
        raise RuntimeError("feature_screenshot needs feature_ir_swap: it makes the menu entries")
    stubs_at = helpers["boot1_alloc"].allocate("shot_stub", STUBS_MAX, align=4)
    secs, sym = helpers["assemble_multi_asm"](
        (HERE / "shot.gen.s").read_text() + (HERE / "glue.s").read_text(),
        regions={".text": (CODE_AT, STATE_AT - 0x100), ".rodata": (STATE_AT - 0x100, STATE_AT), ".stubs": (stubs_at, stubs_at + STUBS_MAX)},
        syms={"_ST": STATE_AT, "SH_SIGN_AT": sec4_ext.sign_at("feature_screenshot"), "SH_SIGN": sec4_ext.SIGN,
              "E120_EVENT_POST": 0x60042428, "E120_EVENT_RESUME": RESUME,
              **{f"E120_{n}": int(cfg["services"][k], 16) for n, k in (("FOPEN", "rpc_fopen"), ("FCLOSE", "rpc_fclose"), ("FWRITE", "rpc_fwrite"))},
              "E120_FREMOVE": 0x60564BF2, "E120_MEDIA_STATUS": 0x6056556D, "E120_KEY_STATE": 0x6017F252, "E120_MALLOC": 0x600233DF,
              "E120_IRQ_LOCK": 0x60088483, "E120_IRQ_UNLOCK": 0x600884CC, "E120_DCACHE_FLUSH": 0x6007F577,
              "E120_TASK_SLEEP": 0x6006992F, "E120_TASK_WAIT": 0x60037B8B, "E120_TASK_WAKE": 0x600698D7, "E120_TASK_CREATE": 0x60069CAD,
              "E120_BLOCK_GET": 0x6050AC48, "E120_BLOCK_AT": 0x6050AEAA, "E120_BLOCK_FREE": 0x6050AD33},
        audit=False,
    )
    code, table, stub = secs[".text"], secs[".rodata"], secs[".stubs"]
    helpers["audit_mn10300_code"](stub, stubs_at, "feature_screenshot stub")
    blob = bytearray(END - START)
    for at, part in ((START, LABEL + HELP), (CODE_AT, code), (STATE_AT - 0x100, table), (END - 4, struct.pack("<I", sec4_ext.SIGN))):
        blob[at - START : at - START + len(part)] = part
    if main_dec[SITE - base : SITE - base + 7] != bytes.fromhex(SITE_OLD):
        raise RuntimeError(f"feature_screenshot: unexpected bytes at {SITE:#x}")
    load_edits, load_sites, ext_ranges = sec4_ext.load("feature_screenshot", helpers)
    return {
        "name": "feature_screenshot",
        "edits": [
            {"kind": "0x100", "addr": f"0x{stubs_at:08x}", "expect": "ff" * len(stub), "new": stub.hex(),
             "why": f"Screenshot: key event hook ({len(stub)} B)"},
            {"kind": "0x100", "addr": f"0x{START:08x}", "expect": "ff" * len(blob), "new": bytes(blob).hex(), "is_data": True,
             "why": f"Screenshot: texts, code ({len(code)} B), tables, zero-filled state"},
            {"kind": "0x100", "addr": f"0x{SITE:08x}", "expect": SITE_OLD,
             "new": (b"\xdc" + struct.pack("<i", sym["sh_hook"] - SITE) + b"\xcb\xcb").hex(), "why": "Key events: a press of a Screenshot button"},
            *load_edits,
        ],
        "allowlisted_sites": [(SITE, SITE + 7), *load_sites],
        "ext_ranges": ext_ranges,
        "symbols": {"shot_state": hex(STATE_AT), "shot_key": hex(sym["_shot_key"]), "shot_task": hex(sym["_shot_task"])},
    }
