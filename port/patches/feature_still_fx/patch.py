"""feature_still_fx: glow, halation, film grain and border in photos taken with a look. Design: port/docs/look_grain.md; the work is in still_fx.c.

Four hooks in the photo development (section 3) with small stubs in the boot1 cave, the work in the gap after section 4: a job starts, the camera asks whether it takes
two passes, the face detection between the passes (our effects go there), the stock beauty effect (left out for our photos).
"""
from __future__ import annotations

import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
import sec4_ext  # noqa: E402

HERE = Path(__file__).resolve().parent
STUBS_MAX = 272
CODE_AT, END = sec4_ext.REGIONS["feature_still_fx"]
STATE_AT = END - 0x100
RODATA_AT = STATE_AT - 0x100

EXEC_HELPER, FACE, BEAUTY = 0x604FA74D, 0x604F0971, 0x604F0A33
# site, stock bytes, hook, where stock code goes on
HOOKS = [
    (0x604F8D84, "cdc919b018", "fx_exec_hook", "E120_EXEC_RESUME", 0x604F8D89, "photo job starts"),
    (0x604FA222, "9a44f172f066", "fx_route_hook", "E120_ROUTE_RESUME", 0x604FA228, "one pass or two"),
    (0x604F07D4, "cd9d01f034", "fx_face_hook", "E120_FACE_RESUME", 0x604F07D9, "between the passes"),
    (0x604F07FE, "cd3502f070", "fx_beauty_hook", "E120_BEAUTY_RESUME", 0x604F0803, "stock beauty effect"),
]


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    stubs_at = helpers["boot1_alloc"].allocate("still_fx_stubs", STUBS_MAX, align=4)
    secs, sym = helpers["assemble_multi_asm"](
        (HERE / "still_fx.gen.s").read_text() + (HERE / "glue.s").read_text(),
        regions={".text": (CODE_AT, RODATA_AT), ".rodata": (RODATA_AT, STATE_AT), ".stubs": (stubs_at, stubs_at + STUBS_MAX)},
        syms={"_FX": (STATE_AT & 0x3FFFFFFF) | 0xA0000000, "E120_EXEC_HELPER": EXEC_HELPER, "E120_FACE": FACE, "E120_BEAUTY": BEAUTY,
              "E120_SRC_YC": 0x604F8B93, "E120_FLUSH": 0x6007F577, "E120_TASK_SLEEP": 0x6006992F, "E120_IRQ_LOCK": 0x60088483, "E120_CPUCALL": 0x60071B71,
              "E120_IRQ_UNLOCK": 0x600884CC, "E120_SECTION_LOADED": 0xA1C18044,
              "FX_SIGN_AT": sec4_ext.sign_at("feature_still_fx"), "FX_SIGN": sec4_ext.SIGN,
              "E120_PROP_GETTER": int(cfg["services"]["prop_getter"], 16), **{h[3]: h[4] for h in HOOKS}},
        audit=False,
    )
    code, stubs = secs[".text"], secs[".stubs"]
    helpers["audit_mn10300_code"](code, CODE_AT, "feature_still_fx")
    helpers["audit_mn10300_code"](stubs, stubs_at, "feature_still_fx stubs")
    blob = (code.ljust(RODATA_AT - CODE_AT, b"\0") + secs[".rodata"]).ljust(END - CODE_AT - 4, b"\0") + struct.pack("<I", sec4_ext.SIGN)
    edits = [
        {"kind": "0x100", "addr": f"0x{stubs_at:08x}", "expect": "ff" * len(stubs), "new": stubs.hex(),
         "why": f"Photo effects: hook stubs ({len(stubs)} B)"},
        {"kind": "0x100", "addr": f"0x{CODE_AT:08x}", "expect": "ff" * len(blob), "new": blob.hex(), "is_data": True,
         "why": f"Photo effects: code ({len(code)} B), zero-filled state"},
    ]
    load_edits, load_sites, ext_ranges = sec4_ext.load("feature_still_fx", helpers)
    edits += load_edits
    sites = list(load_sites)
    for site, stock, hook, _, _, why in HOOKS:
        old = bytes.fromhex(stock)
        if main_dec[site - base : site - base + len(old)] != old:
            raise RuntimeError(f"feature_still_fx: unexpected bytes at {site:#x}")
        new = b"\xdc" + struct.pack("<i", sym[hook] - site)
        edits.append({"kind": "0x100", "addr": f"0x{site:08x}", "expect": stock, "new": new.ljust(len(old), b"\xcb").hex(),
                      "why": f"Photo effects: {why}"})
        sites.append((site, site + len(old)))
    keep = ("fx_exec_hook", "fx_route_hook", "fx_face_hook", "fx_beauty_hook", "_fx_grain", "_fx_halo", "_fx_soft", "_fx_border", "_fx_exec", "_fx_route", "_fx_face",
            "_fx_beauty", "_fw_sleep", "_fw_flush", "_fw_post", "_fx_help")
    return {
        "name": "feature_still_fx",
        "edits": edits,
        "allowlisted_sites": sites,
        "ext_ranges": ext_ranges,
        "symbols": {"still_fx_state": hex(STATE_AT), "still_fx_hook": hex(sym["fx_exec_hook"]), **{f"still_{k.lstrip('_')}": hex(sym[k]) for k in keep}},
    }
