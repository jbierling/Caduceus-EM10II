"""feature_play_name: the look's name on the playback information screen, read from the photo. See play_name.c and glue.s."""
from __future__ import annotations

import struct
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "scripts"))
import sec4_ext  # noqa: E402

CODE_AT, END = sec4_ext.REGIONS["feature_play_name"]
STATE_AT = END - 0x200                     # feature_art_ux_gpi reads the names at +16
TEXT_AT = STATE_AT - 0x20
STUBS_MAX = 48
SITES = {                                  # address: (hook, stock bytes, why)
    0x602D6596: ("pn_exif_hook", "cdeaf3b014", "Reading a photo's EXIF: also look for the look's name"),
    0x608A3DD4: ("pn_convert_hook", "fccc6ff1b760", "Playback answer: mark a photo that has a look"),
    0x60686957: ("pn_take_hook", "f8037c9064", "Screen takes the answer: keep the mark"),
    0x60958E0A: ("pn_text_hook", "cdb91ce01c", "Information screen: the look's name for a marked photo"),
}


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    stubs_at = helpers["boot1_alloc"].allocate("play_name_stub", STUBS_MAX, align=4)
    secs, sym = helpers["assemble_multi_asm"](
        (HERE / "play_name.gen.s").read_text() + (HERE / "glue.s").read_text(),
        regions={".text": (CODE_AT, TEXT_AT), ".rodata": (TEXT_AT, STATE_AT), ".stubs": (stubs_at, stubs_at + STUBS_MAX)},
        syms={"_PN": STATE_AT, "PN_SIGN_AT": sec4_ext.sign_at("feature_play_name"), "PN_SIGN": sec4_ext.SIGN,
              "E120_EXIF_MODE": 0x602D5980, "E120_EXIF_RESUME": 0x602D659B, "E120_CONVERT_LOG": 0x60B7F16F,
              "E120_CONVERT_RESUME": 0x608A3DDA, "E120_TAKE_AT": 100, "E120_TAKE_RESUME": 0x6068695C,
              "E120_TEXT": 0x6095AAC3, "E120_TEXT_RESUME": 0x60958E0F, "E120_TAG": 0x602D2911},
        audit=False,
    )
    code, stub = secs[".text"], secs[".stubs"]
    helpers["audit_mn10300_code"](stub, stubs_at, "feature_play_name stub")
    blob = bytearray(END - CODE_AT)
    blob[: len(code)] = code
    blob[TEXT_AT - CODE_AT : TEXT_AT - CODE_AT + len(secs[".rodata"])] = secs[".rodata"]
    blob[-4:] = struct.pack("<I", sec4_ext.SIGN)
    edits = [
        {"kind": "0x100", "addr": f"0x{stubs_at:08x}", "expect": "ff" * len(stub), "new": stub.hex(),
         "why": f"Playback name: EXIF hook ({len(stub)} B)"},
        {"kind": "0x100", "addr": f"0x{CODE_AT:08x}", "expect": "ff" * len(blob), "new": bytes(blob).hex(), "is_data": True,
         "why": f"Playback name: code ({len(code)} B), zero-filled names"},
    ]
    for site, (hook, old_hex, why) in SITES.items():
        old = bytes.fromhex(old_hex)
        if main_dec[site - base : site - base + len(old)] != old:
            raise RuntimeError(f"feature_play_name: unexpected bytes at {site:#x}")
        new = b"\xdc" + struct.pack("<i", sym[hook] - site)
        edits.append({"kind": "0x100", "addr": f"0x{site:08x}", "expect": old_hex, "new": new.ljust(len(old), b"\xcb").hex(), "why": why})
    load_edits, load_sites, ext_ranges = sec4_ext.load("feature_play_name", helpers)
    return {
        "name": "feature_play_name",
        "edits": [*edits, *load_edits],
        "allowlisted_sites": [*((s, s + len(v[1]) // 2) for s, v in SITES.items()), *load_sites],
        "ext_ranges": ext_ranges,
        "symbols": {"play_name_state": hex(STATE_AT), "play_name_read": hex(sym["_pn_read"])},
    }
