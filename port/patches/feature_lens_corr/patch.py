"""feature_lens_corr: button function "Lens Correction" - turns distortion and color fringe correction off for every lens.
See lens_corr.s. The entries in the menu's lists and the button itself are made by feature_ir_swap, which owns them."""
from __future__ import annotations

import importlib.util
import struct
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "scripts"))
import sec4_ext  # noqa: E402

_spec = importlib.util.spec_from_file_location("lens_corr_sign", HERE / "sign.py")
sign = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(sign)

# The sign and the menu texts: a part of the gap after section 4. feature_ir_swap points the menu's lists at the texts.
START, END = sec4_ext.REGIONS["feature_lens_corr"]
LABEL, HELP = b"Lens Corr. (On)", b"Turn lens correction on or off.\0"
STATE_TEXT = LABEL.index(b"(")              # 8 bytes that sign.s rewrites: "(On)" or "(Off)"
LABEL_AT, HELP_AT = START + 1, START + 1 + STATE_TEXT + 8   # puts the 8 bytes on a word boundary
CODE_AT, DATA_AT = START + 0x40, START + 0x200
PLACE = (84, 52)                           # free on every information screen; the panel is 640 x 480
ISO_ITEM, ITEM_LEN, ITEM_ID = 0x60C95AAC, 0x58, 0xF0   # the stock item that ours is a copy of; no stock item has this id
SLOTS = ((0x60C981C4, 0x609B4503, "lc_panel_create"), (0x60C980B4, 0x6096C6E7, "lc_panel_destroy"))


def uncached(at: int) -> int:
    return at & 0x1FFFFFFF | 0xA0000000


def sign_part(main_dec: bytes, base: int, helpers: dict, state: int) -> tuple[bytes, dict]:
    blob, at = bytearray(END - START), DATA_AT

    def put(data: bytes) -> int:
        nonlocal at
        here, at = at, at + len(data) + 3 & ~3
        if at > END - 4:
            raise RuntimeError("feature_lens_corr: the sign does not fit")
        blob[here - START : here - START + len(data)] = data
        return here

    item_at, panel_at = put(bytes(4)), put(bytes(4))
    handles = []
    for packed in sign.images():
        bits = put(packed)
        record = put(struct.pack("<4H4I", 0x0E, sign.W, sign.H, 8, 0, len(packed), uncached(bits), 0))
        handles.append(put(struct.pack("<I", record)))
    item = bytearray(main_dec[ISO_ITEM - base : ISO_ITEM - base + ITEM_LEN])
    if struct.unpack_from("<HH", item) != (0x8003, 0x91) or item[0x34:0x36] != b"\x02\x01":
        raise RuntimeError("feature_lens_corr: unexpected ISO item")
    struct.pack_into("<HI", item, 2, ITEM_ID, put(struct.pack("<8h", *(*PLACE, sign.W, sign.H) * 2)))
    struct.pack_into("<II", item, 0x38, put(struct.pack("<8H", 0xFFFF, 0, 0, 0, 0, 0, 1147, 0)), put(bytes(4)))
    nxt = lambda name, stock: int(str(helpers["symbols"].get(name, hex(stock))), 16)
    secs, sym = helpers["assemble_multi_asm"](
        (HERE / "sign.s").read_text(),
        regions={".text": (CODE_AT, DATA_AT)},
        syms={"LC_OFF": uncached(state), "ITEM": put(bytes(item)), "SIGN_ITEM": item_at, "SIGN_PANEL": panel_at,
              "HANDLE_ON": handles[0], "HANDLE_OFF": handles[1], "LABEL_STATE": LABEL_AT + STATE_TEXT,
              "GUI_APP": 0x615E83BC, "WIDGET_CREATE": 0x6095D5F0, "APPEND": 0x6093A4CA, "SET_HANDLE": 0x60971757,
              # modules built before this one can put their own code in front of the stock code
              "STOCK_CREATE": nxt("panel_create_next", SLOTS[0][1]), "STOCK_DESTROY": nxt("panel_destroy_next", SLOTS[1][1])},
    )
    for where, part in ((LABEL_AT, LABEL), (HELP_AT, HELP), (CODE_AT, secs[".text"]), (END - 4, struct.pack("<I", sec4_ext.SIGN))):
        blob[where - START : where - START + len(part)] = part
    return bytes(blob), sym
STOCK_NEW, STOCK_OLD = 0x6015C1EE, 0x6015C846
# The last two instructions (call, ret) of the four routines that get the distortion for live view and coordinates. The EXIF has
# routines of its own, which stay stock.
CALLS = (
    (0x6015BE1A, "cdd403f028dff024", "lc_live_new"),
    (0x6015BE4C, "cda203f028dff024", "lc_live_new"),
    (0x6015BEC5, "cd8109f024dff024", "lc_live_old"),
    (0x6015BF25, "cd2109f024dff024", "lc_live_old"),
)
# (site, stock bytes, hook)
SITES = (
    (0x604F808D, "f043f8e007", "lc_photo_dist"),
    (0x604F8127, "f043f8e020", "lc_photo_ca"),
    (0x604E38DA, "f041f8e007", "lc_raw_dist"),
    (0x604E3915, "f041f8e020", "lc_raw_ca"),
)


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    if "feature_ir_swap" not in helpers["selected_modules"]:
        raise RuntimeError("feature_lens_corr needs feature_ir_swap: it makes the menu entries")
    alloc = helpers["sec1_alloc"]
    state = alloc.allocate("lens_corr_state", 4)
    code_at = alloc.allocate("lens_corr_code", alloc.free)
    secs, sym = helpers["assemble_multi_asm"](
        (HERE / "lens_corr.s").read_text(),
        regions={".text": (code_at, alloc.end)},
        syms={"LC_OFF": uncached(state), "STOCK_NEW": STOCK_NEW, "STOCK_OLD": STOCK_OLD,   # uncached: buttons and photos
              "PHOTO_DIST_ON": 0x604F8092, "PHOTO_DIST_NONE": 0x604F80FD,   # may run on different cores
              "PHOTO_CA_ON": 0x604F812C, "PHOTO_CA_NONE": 0x604F8165,
              "RAW_DIST_ON": 0x604E38DF, "RAW_DIST_NONE": 0x604E390B,
              "RAW_CA_ON": 0x604E391A, "RAW_CA_NONE": 0x604E394C},
    )
    code = secs[".text"]
    edits = [
        {"kind": "0x100", "addr": f"0x{state:08x}", "expect": "ff" * 4, "new": "00" * 4, "is_data": True,
         "why": "Lens corrections off: state, 0 at every start"},
    ]
    # two edits, because the load-order check looks at whole edits: the first part is reached before section 3 is loaded
    split = sym["lc_photo_dist"] - code_at
    for at, part, why in ((code_at, code[:split], "live view hook"), (code_at + split, code[split:], "photo hooks")):
        edits.append({"kind": "0x100", "addr": f"0x{at:08x}", "expect": "ff" * len(part), "new": part.hex(),
                      "why": f"Lens corrections off: {why} ({len(part)} B)"})
    sites = []

    def patch(site: int, old: bytes, new: bytes, why: str) -> None:
        if main_dec[site - base : site - base + len(old)] != old:
            raise RuntimeError(f"feature_lens_corr: unexpected bytes at {site:#x}")
        edits.append({"kind": "0x100", "addr": f"0x{site:08x}", "expect": old.hex(), "new": new.hex(), "why": why})
        sites.append((site, site + len(old)))

    for site, old, name in CALLS:
        patch(site, bytes.fromhex(old), b"\xdc" + struct.pack("<i", sym[name] - site) + b"\xcb" * 3,
              f"Live view distortion {site:#x} -> {name}")
    for site, old, name in SITES:
        patch(site, bytes.fromhex(old), b"\xdc" + struct.pack("<i", sym[name] - site), f"Photo correction {site:#x} -> {name}")
    blob, sign_sym = sign_part(main_dec, base, helpers, state)
    edits.append({"kind": "0x100", "addr": f"0x{START:08x}", "expect": "ff" * len(blob), "new": blob.hex(), "is_data": True,
                  "why": "Lens corrections off: menu texts, code, images and state of the sign in live view"})
    for slot, old, name in SLOTS:
        patch(slot, struct.pack("<I", old), struct.pack("<I", sign_sym[name]), f"Live view information panel {slot:#x} -> {name}")
        edits[-1]["is_data"] = True
    load_edits, load_sites, ext_ranges = sec4_ext.load("feature_lens_corr", helpers)
    return {
        "name": "feature_lens_corr",
        "edits": [*edits, *load_edits],
        "allowlisted_sites": [*sites, *load_sites],
        "ext_ranges": ext_ranges,
        "symbols": {"lens_corr_off": hex(state), "lens_corr_label": hex(LABEL_AT), "lens_corr_help": hex(HELP_AT),
                    **{n: hex(v) for n, v in (sym | sign_sym).items() if n.startswith("lc_")}},
    }
