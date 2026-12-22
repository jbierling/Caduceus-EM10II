"""feature_split: split toning of a look in live view and photos. See split.c and glue.s."""
from __future__ import annotations

import struct
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "scripts"))
import sec4_ext  # noqa: E402

CODE_AT, END = sec4_ext.REGIONS["feature_split"]
STATE_AT = END - 0xC40                     # 2 sets of 3 x 256 x u16, and the signature word
TABLE_AT = STATE_AT - 0x40
STUBS_MAX = 64
SITE, SITE_OLD = 0x604B85C9, "cdcffaf01c"   # call 0x604b8098: which curve for red, green and blue


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    stubs_at = helpers["boot1_alloc"].allocate("split_stub", STUBS_MAX, align=4)
    secs, sym = helpers["assemble_multi_asm"](
        (HERE / "split.gen.s").read_text() + (HERE / "glue.s").read_text(),
        regions={".text": (CODE_AT, TABLE_AT), ".rodata": (TABLE_AT, STATE_AT), ".stubs": (stubs_at, stubs_at + STUBS_MAX)},
        syms={"_ST": STATE_AT, "ST_SIGN_AT": sec4_ext.sign_at("feature_split"), "ST_SIGN": sec4_ext.SIGN,
              "E120_CURVES": 0x604B8098, "E120_CURVES_RESUME": SITE + 5,
              "E120_RESOLVE_LOOK": int(str(helpers["symbols"]["resolve_look"]), 16)},
        audit=False,
    )
    code, table, stub = secs[".text"], secs[".rodata"], secs[".stubs"]
    helpers["audit_mn10300_code"](stub, stubs_at, "feature_split stub")
    helpers["audit_mn10300_code"](code, CODE_AT, "feature_split")
    blob = bytearray(END - CODE_AT)
    blob[: len(code)] = code
    blob[TABLE_AT - CODE_AT : TABLE_AT - CODE_AT + len(table)] = table
    blob[-4:] = struct.pack("<I", sec4_ext.SIGN)
    old = bytes.fromhex(SITE_OLD)
    if main_dec[SITE - base : SITE - base + 5] != old:
        raise RuntimeError(f"feature_split: unexpected bytes at {SITE:#x}")
    load_edits, load_sites, ext_ranges = sec4_ext.load("feature_split", helpers)
    return {
        "name": "feature_split",
        "edits": [
            {"kind": "0x100", "addr": f"0x{stubs_at:08x}", "expect": "ff" * len(stub), "new": stub.hex(),
             "why": f"Split toning: hook ({len(stub)} B)"},
            {"kind": "0x100", "addr": f"0x{CODE_AT:08x}", "expect": "ff" * len(blob), "new": bytes(blob).hex(), "is_data": True,
             "why": f"Split toning: code ({len(code)} B), colors, zero-filled curves"},
            {"kind": "0x100", "addr": f"0x{SITE:08x}", "expect": SITE_OLD,
             "new": (b"\xdc" + struct.pack("<i", sym["st_hook"] - SITE)).hex(), "why": "Tone curves of red, green and blue: split toning"},
            *load_edits,
        ],
        "allowlisted_sites": [(SITE, SITE + 5), *load_sites],
        "ext_ranges": ext_ranges,
        "symbols": {"split_state": hex(STATE_AT), "split_tone": hex(sym["_split_tone"])},
    }
