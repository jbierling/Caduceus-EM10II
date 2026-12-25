"""feature_caduceus: Core TruePic VII film-simulation engine (CCM + 12 hue sectors + Tone + Mono).

Supports --film-entry = art-mode | color-wheel | both.
"""
from __future__ import annotations

import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
import sec4_ext  # noqa: E402
import settings_map  # noqa: E402
import sector_curves  # noqa: E402

CAD_STATE_UNCACHED = 0xA005FF80
E120_MAGIC = 0x30323145

HOOK_CCM_SITE = 0x604BA7B2   # call 0x604b6acd,[d2,d3,a2,a3],84 (cd1bc3f054)
STOCK_STAGE1_CCM = 0x604B6ACD
HOOK_CCM_RESUME = 0x604BA7B7

HOOK_SECT_SITE = 0x604BA814  # call 0x604b974d,[d2,a2,a3],16 (12 colour records at output+676)
STOCK_SECT_STAGE = 0x604B974D
HOOK_SECT_RESUME = 0x604BA819

HOOK_TONE_SITE = 0x604BA829  # call 0x604ba622,[d2,a2,a3],20 (tint / monochrome word at output+76)
STOCK_TINT_STAGE = 0x604BA622
HOOK_TONE_RESUME = 0x604BA82E

CCM_PACK = 0x604B6A22        # retf [d2,a2,a3],12

TONE_GEN = 0x60481ED8        # (a0 = 5 s16 steps, a1 = 8 s16 knots), the stock tone control
TONE_APPLY = 0x60482199      # (a0 = 256 u16 curve, a1 = knots)

PROP_GETTER = 0x60076B84
SV_READ = 0x60538335
LV_BULK_SITE = 0x6051F3F1    # last bulk property read into the live-view settings block
LV_BULK = 0x6051F88B
SHOT_CB = 0x604F3E0F         # completion callback of every photo develop job (input+0)
PROP_ART_BKT = 0xD191        # ART bracketing on/off

# Picture mode (prop 0x9481) copies redirected so a look shot runs as Natural.
# (call site, stock callee, wrapper symbol, what the value feeds)
# 0x604F9F03 stays stock: the photo memory planner. For ART modes it sets aside the block that the two-pass photo route
# (feature_still_fx) needs; for Natural it may not. Only a build with feature_precap changes it, see PLAN_READ.
PICMODE_READS = [
    (0x605B4880, PROP_GETTER, "cad_pm_get", "live-view parameter block"),
    (0x60237DC1, PROP_GETTER, "cad_pm_get_rec", "shot record (+ look index)"),
    (0x6023B8CE, PROP_GETTER, "cad_pm_get", "exposure settings"),
    (0x6052A69E, PROP_GETTER, "cad_pm_get", "live-view program line"),
    (0x6052BA23, SV_READ, "cad_pm_sv", "Grainy Film doubled limit"),
]
PLAN_READ = (0x604F9F03, PROP_GETTER, "cad_pm_plan", "photo memory planner, only while pre-capture is ready")


def _make_jmp5(assemble_asm, site: int, tgt: int, expect_hex: str) -> tuple[bytes, bytes]:
    exp = bytes.fromhex(expect_hex)
    assert len(exp) == 5
    blob = assemble_asm(
        "    .text\n    jmp TGT\n",
        site,
        syms={"TGT": tgt},
        audit=False,
    )
    assert len(blob) == 5, f"expected 5B jmp at {site:#x}, got {blob.hex()}"
    return exp, blob


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    svc = cfg["services"]
    alloc = helpers["boot1_alloc"]
    film_entry = helpers.get("film_entry") or "both"
    if film_entry not in ("art-mode", "color-wheel", "both"):
        raise RuntimeError(f"Unknown film_entry {film_entry!r}")

    precap = "feature_precap" in helpers["selected_modules"] and film_entry != "color-wheel"

    code_at = alloc.allocate("caduceus_code", 1760, align=4)
    early_at = alloc.allocate("caduceus_early", 384, align=4)
    ro_at = alloc.allocate("caduceus_ro", 256, align=4)
    curves, curve_at = sector_curves.curves()
    curves_at, curves_end = sec4_ext.REGIONS["feature_caduceus"]
    curves = curves.ljust(curves_end - curves_at - 4, b"\0") + struct.pack("<I", sec4_ext.SIGN)

    syms = {
        "ENABLE_ART": int(film_entry in ("art-mode", "both")),
        "ENABLE_CC": int(film_entry in ("color-wheel", "both")),
        "ENABLE_PRECAP": int(precap),
        "E120_SECTION_LOADED": int(svc["section_loaded_flag"], 16),
        "E120_PRECAP_PLAN": sec4_ext.PRECAP_PLAN & 0x1FFFFFFF | 0xA0000000,
        "E120_CAD_STATE": CAD_STATE_UNCACHED,
        "E120_MAGIC": E120_MAGIC,
        "E120_STAGE1_CCM": STOCK_STAGE1_CCM,
        "E120_CCM_RESUME": HOOK_CCM_RESUME,
        "E120_SECT_STAGE": STOCK_SECT_STAGE,
        "E120_SECT_RESUME": HOOK_SECT_RESUME,
        "E120_CURVES": curves_at,
        "E120_CURVE_0": curves_at + curve_at[0],
        "E120_CURVES_SIGN": curves_end - 4,
        "E120_SIGN": sec4_ext.SIGN,
        "E120_RAMP_WORD": sector_curves.RAMP << 16,
        "E120_RAMP_SLOPE": sector_curves.slope(sector_curves.RAMP) << 16,
        "E120_TINT_STAGE": STOCK_TINT_STAGE,
        "E120_TONE_RESUME": HOOK_TONE_RESUME,
        "E120_TONE_GEN": TONE_GEN,
        "E120_TONE_APPLY": TONE_APPLY,
        "E120_CCM_PACK": CCM_PACK,
        "E120_PROP_GETTER": int(svc["prop_getter"], 16),
        "E120_PROP_PICMODE": 0x9481,
        "E120_PROP_CC_HUE": 0xDDD1,
        "E120_PROP_ART_BKT": PROP_ART_BKT,
        "E120_SETTINGS": settings_map.RAM_U + settings_map.BLOCK,      # the lens list's block, magic "CADLENS1"
        "E120_SETTINGS_MAGIC0": 0x4C444143,
        "E120_SETTINGS_MAGIC1": 0x31534E45,
        "E120_SHOT_CB": SHOT_CB,
        "E120_SV_READ": SV_READ,
        "E120_LV_BULK": LV_BULK,
        "E120_LV_BULK_RESUME": LV_BULK_SITE + 5,
    }

    src = (Path(__file__).resolve().parent / "caduceus.s").read_text()
    for name, vals in (("LIGHT_VALUES", sector_curves.LIGHT), ("CURVE_VALUES", curve_at),
                       ("SECT_VALUES", struct.unpack("<72H", sector_curves.records()))):
        src = src.replace(name, ",".join(map(str, vals)))
    secs, out_syms = helpers["assemble_multi_asm"](
        src,
        regions={".text": (code_at, code_at + 1760), ".early": (early_at, early_at + 384), ".rodata": (ro_at, ro_at + 256)},
        syms=syms,
        audit=False,
    )
    code_blob = secs[".text"]
    ro_blob = secs[".rodata"]
    early_blob = secs[".early"]
    helpers["audit_mn10300_code"](code_blob, code_at, "feature_caduceus")
    helpers["audit_mn10300_code"](early_blob, early_at, "feature_caduceus.early")

    hooks = [
        (HOOK_CCM_SITE, out_syms["cad_ccm_hook"], "cd1bc3f054", "[d2,d3,a2,a3]", 84,
         "Hook dev_stage_list dev_stage1_ccm call -> cad_ccm_hook (v4 CCM)"),
        (HOOK_SECT_SITE, out_syms["cad_sect_hook"], "cd39efb010", "[d2,a2,a3]", 16,
         "Hook dev_stage_list sector stage call -> cad_sect_hook (the look's 12 hue sectors)"),
        (HOOK_TONE_SITE, out_syms["cad_tone_hook"], "cdf9fdb014", "[d2,a2,a3]", 20,
         "Hook dev_stage_list tint_stage call -> cad_tone_hook (Blacks/Whites LUT + mono)"),
    ]

    if film_entry != "color-wheel":
        hooks.append((LV_BULK_SITE, out_syms["cad_lv_hook"], "cd9a040004", "[]", 4,
                      "Hook the last bulk settings read for live view -> cad_lv_hook (look active: Natural)"))

    edits = [
        {
            "kind": "0x100",
            "addr": f"0x{code_at:08x}",
            "expect": "ff" * len(code_blob),
            "new": code_blob.hex(),
            "why": f"Caduceus TruePic VII core pipeline ({film_entry}, {len(code_blob)} B)",
        },
        {
            "kind": "0x100",
            "addr": f"0x{early_at:08x}",
            "expect": "ff" * len(early_blob),
            "new": early_blob.hex(),
            "why": f"Picture-mode wrappers, callable from section 2 ({len(early_blob)} B)",
        },
        {
            "kind": "0x100",
            "addr": f"0x{ro_at:08x}",
            "expect": "ff" * len(ro_blob),
            "new": ro_blob.hex(),
            "why": f"Caduceus tables: matrix, sectors ({len(ro_blob)} B)",
        },
        {
            "kind": "0x100",
            "addr": f"0x{curves_at:08x}",
            "expect": "ff" * len(curves),
            "new": curves.hex(),
            "is_data": True,
            "why": f"Brightness curves of the 12 colour sectors ({len(curves)} B)",
        },
    ]

    load_edits, allow, ext_ranges = sec4_ext.load("feature_caduceus", helpers)
    edits += load_edits
    for site, tgt, exp_hex, _mask, _frame, why in hooks:
        exp = bytes.fromhex(exp_hex)
        actual = main_dec[site - base : site - base + 5]
        assert actual == exp, f"unexpected bytes at {site:#x}: {actual.hex()} != {exp_hex}"
        _, new_jmp = _make_jmp5(helpers["assemble_asm"], site, tgt, exp_hex)
        edits.append({
            "kind": "0x100",
            "addr": f"0x{site:08x}",
            "expect": exp.hex(),
            "new": new_jmp.hex(),
            "why": why,
        })
        allow.append((site, site + 5))

    # Color Creator needs no pretend-Natural mode, only the look index carried in the shot record.
    reads = PICMODE_READS if film_entry != "color-wheel" else [r for r in PICMODE_READS if r[2] == "cad_pm_get_rec"]
    for site, callee, sym, what in reads + [PLAN_READ] * precap:
        actual = main_dec[site - base : site - base + 7]
        exp = b"\xdd" + struct.pack("<i", callee - site) + actual[5:7]
        assert actual == exp, f"unexpected bytes at {site:#x}: {actual.hex()}"
        new = b"\xdd" + struct.pack("<i", out_syms[sym] - site) + actual[5:7]
        edits.append({
            "kind": "0x100",
            "addr": f"0x{site:08x}",
            "expect": exp.hex(),
            "new": new.hex(),
            "why": f"Picture mode read for {what} -> {sym} (look active: Natural)",
        })
        allow.append((site, site + 7))

    return {
        "name": "feature_caduceus",
        "edits": edits,
        "allowlisted_sites": allow,
        "ext_ranges": ext_ranges,
        "symbols": {k: hex(v) for k, v in out_syms.items() if not k.startswith("E120_")},
    }
