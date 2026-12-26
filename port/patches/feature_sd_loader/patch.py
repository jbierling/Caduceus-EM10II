"""feature_sd_loader: SD C:\\EM10MOD\\LOOKS.BIN v3/v4 loader + opt-in DEBUG.TXT -> CADLOG.TXT."""
from __future__ import annotations

import struct
from pathlib import Path

CAD_STATE_ADDR = 0x6005FF80
CAD_STATE_UNCACHED = 0xA005FF80
E120_MAGIC = 0x30323145  # 'E120'

GUI_APP_ON_MSG = 0x6096311B
GUI_APP_VTABLE_SLOT = 0x60BD88C0  # Section 4 vtable pointer -> GUI_APP::OnMessage


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    svc = cfg["services"]
    alloc = helpers["boot1_alloc"]
    selected = helpers.get("selected_modules", set())
    enable_crash = int("feature_crash_log" in selected)

    code_at = alloc.allocate("sd_loader_code", 1408, align=4)
    ro_at = alloc.allocate("sd_loader_ro", 128, align=4)

    syms = {
        "E120_GUI_APP_ON_MSG": GUI_APP_ON_MSG,
        "E120_SEC_LOADED": int(svc["section_loaded_flag"], 16),
        "E120_CAD_STATE": CAD_STATE_UNCACHED,
        "E120_MAGIC": E120_MAGIC,
        "E120_MALLOC": int(svc["malloc"], 16),
        "E120_FREE": int(svc["free"], 16),
        "E120_FOPEN": int(svc["rpc_fopen"], 16),
        "E120_FCLOSE": int(svc["rpc_fclose"], 16),
        "E120_FWRITE": int(svc["rpc_fwrite"], 16),
        "E120_FREAD": int(svc["rpc_fread"], 16),
        "E120_FSEEK": int(svc["fileif_fseek"], 16),
        "E120_FTELL": 0x60564A4A,
        "ENABLE_CRASH_LOG": enable_crash,
        "E120_CRASH_FLUSH": int(helpers["symbols"].get("crash_flush", 0), 16)
        if isinstance(helpers["symbols"].get("crash_flush", 0), str)
        else int(helpers["symbols"].get("crash_flush", 0)),
    }

    s_path = Path(__file__).resolve().parent / "sd_loader.s"
    secs, out_syms = helpers["assemble_multi_asm"](
        s_path.read_text(),
        regions={".text": (code_at, code_at + 1408), ".rodata": (ro_at, ro_at + 128)},
        syms=syms,
        audit=False,
    )
    code_blob = secs[".text"]
    ro_blob = secs[".rodata"]
    helpers["audit_mn10300_code"](code_blob, code_at, "feature_sd_loader")

    slot_exp = main_dec[GUI_APP_VTABLE_SLOT - base : GUI_APP_VTABLE_SLOT - base + 4]
    assert slot_exp == struct.pack("<I", GUI_APP_ON_MSG), (
        f"unexpected GUI_APP::OnMessage vtable at {GUI_APP_VTABLE_SLOT:#x}: {slot_exp.hex()}"
    )
    slot_new = struct.pack("<I", out_syms["sd_on_msg"])

    edits = [
        {
            "kind": "0x100",
            "addr": f"0x{code_at:08x}",
            "expect": "ff" * len(code_blob),
            "new": code_blob.hex(),
            "why": f"SD LOOKS.BIN v3/v4 loader + opt-in CADLOG logger code ({len(code_blob)} B)",
        },
        {
            "kind": "0x100",
            "addr": f"0x{ro_at:08x}",
            "expect": "ff" * len(ro_blob),
            "new": ro_blob.hex(),
            "why": f"SD LOOKS.BIN loader ASCII paths & format strings ({len(ro_blob)} B)",
        },
        {
            "kind": "0x100",
            "addr": f"0x{GUI_APP_VTABLE_SLOT:08x}",
            "expect": slot_exp.hex(),
            "new": slot_new.hex(),
            "why": "Hook GUI_APP::OnMessage vtable slot -> sd_on_msg",
        },
    ]

    if "safety_step4_data" not in selected:
        st_blob = bytearray(64)
        st_blob[28:32] = b"E120"
        if "feature_ir_swap" in selected:
            st_blob[0x32:0x40] = b"IR Swap (Off)\0"      # its menu text, see sd_loader.s
        edits.append({
            "kind": "0x100",
            "addr": f"0x{CAD_STATE_ADDR:08x}",
            "expect": "ff" * len(st_blob),
            "new": bytes(st_blob).hex(),
            "why": "Zero-initialized Caduceus state block + 'E120' sentinel in boot1_cave",
        })

    return {
        "name": "feature_sd_loader",
        "edits": edits,
        "allowlisted_sites": [(GUI_APP_VTABLE_SLOT, GUI_APP_VTABLE_SLOT + 4)],
        "symbols": {k: hex(v) for k, v in out_syms.items() if not k.startswith("E120_")},
    }
