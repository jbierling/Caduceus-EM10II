"""feature_gamma: Base curve (v4 ext[0] = 1..7) shaping TruePic VII 10-bit Y LUT."""
from __future__ import annotations

from pathlib import Path

HOOK_SITE = 0x604BA81B       # call 0x604b9ebf,[d2,d3,a2,a3],28 (cda4f6f01c)
STOCK_GAMMA_STAGE = 0x604B9EBF
RESUME_ADDR = 0x604BA820


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    resolve_look = helpers.get("symbols", {}).get("resolve_look")
    if not resolve_look:
        raise RuntimeError("feature_gamma requires feature_caduceus (missing resolve_look symbol)")

    alloc = helpers["boot1_alloc"]
    code_at = alloc.allocate("gamma_code", 256, align=4)
    ro_at = alloc.allocate("gamma_ro", 128, align=4)

    syms = {
        "E120_GAMMA_STAGE": STOCK_GAMMA_STAGE,
        "E120_GAMMA_RESUME": RESUME_ADDR,
        "E120_LUT_FRESH": int(helpers["symbols"]["cad_lut_fresh"], 16),
        "E120_RESOLVE_LOOK": int(resolve_look, 16) if isinstance(resolve_look, str) else int(resolve_look),
    }

    s_path = Path(__file__).resolve().parent / "gamma.s"
    secs, out_syms = helpers["assemble_multi_asm"](
        s_path.read_text(),
        regions={".text": (code_at, code_at + 256), ".rodata": (ro_at, ro_at + 128)},
        syms=syms,
        audit=False,
    )
    code_blob = secs[".text"]
    ro_blob = secs[".rodata"]
    helpers["audit_mn10300_code"](code_blob, code_at, "feature_gamma")

    exp = bytes.fromhex("cda4f6f01c")
    actual = main_dec[HOOK_SITE - base : HOOK_SITE - base + 5]
    assert actual == exp, f"unexpected bytes at {HOOK_SITE:#x}: {actual.hex()}"
    jmp_blob = helpers["assemble_asm"](
        "    .text\n    jmp TGT\n",
        HOOK_SITE,
        syms={"TGT": out_syms["gm_hook"]},
        audit=False,
    )
    assert len(jmp_blob) == 5

    return {
        "name": "feature_gamma",
        "edits": [
            {
                "kind": "0x100",
                "addr": f"0x{code_at:08x}",
                "expect": "ff" * len(code_blob),
                "new": code_blob.hex(),
                "why": f"feature_gamma base-curve LUT shaper ({len(code_blob)} B)",
            },
            {
                "kind": "0x100",
                "addr": f"0x{ro_at:08x}",
                "expect": "ff" * len(ro_blob),
                "new": ro_blob.hex(),
                "why": f"feature_gamma 9-knot curve LUTs ({len(ro_blob)} B)",
            },
            {
                "kind": "0x100",
                "addr": f"0x{HOOK_SITE:08x}",
                "expect": exp.hex(),
                "new": jmp_blob.hex(),
                "why": "Hook dev_stage_list gamma_stage call -> gm_hook",
            },
        ],
        "allowlisted_sites": [(HOOK_SITE, HOOK_SITE + 5)],
        "symbols": {k: hex(v) for k, v in out_syms.items() if not k.startswith("E120_")},
    }
