"""feature_precap: the drive mode "Pro Cap" - silent sequential H in which a held half-press keeps the last six frames, and a full press
saves them with the burst. From fovea (MIT, LICENSE.fovea). See precap.c, glue.s, drive.py and port/docs/precap.md.

Until the drive mode is chosen nothing of it runs and no shooting code or table differs from stock: the module adds the drive mode
to the camera's lists and a sign to the live view panel. The panel's table words belong to feature_lens_corr and the look-up of
pictures to feature_aspect_pano; both are built after this module and take what they need from its symbols."""
from __future__ import annotations

import importlib.util
import struct
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "scripts"))
import sec4_ext  # noqa: E402


def _load(name: str):
    spec = importlib.util.spec_from_file_location(f"precap_{name}", HERE / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


sign, icons, drive = _load("sign"), _load("icons"), _load("drive")

START, END = sec4_ext.REGIONS["feature_precap"]
# the data, the code after it, the word for the photo memory planner, the zero-filled struct precap_state and the signature word
STATE_AT = END - 4 - 0x100
PLAN_AT = sec4_ext.PRECAP_PLAN              # before it, in a cache line of its own; feature_caduceus reads it
RODATA = 112                               # bytes of constants in precap.gen.s, at most
MESSAGE = (0x60C981B4, 0x609B44D4)         # the panel's message entry and its stock routine; feature_osd owns the word if it is there
ISO_ITEM, ITEM_LEN, ITEM_ID = 0x60C95AAC, 0x58, 0xF8   # the stock item that ours is a copy of; no stock item has this id
PANEL = {"panel_create_next": 0x609B4503, "panel_destroy_next": 0x6096C6E7}        # the stock routines
# table words that the running code replaces, and the stock routines in them
WORDS = ((0x60B4A720, 0x607E1CB0), (0x60B4A74C, 0x607E2083), (0x60B4AA90, 0x607E646C))

# stock routines, by their names in glue.s
ROUTINES = {"SEQ_FRAME_DONE": 0x607E1CB0, "SEQ_TAKE_FAIL": 0x607E2083, "SEQ_TAKE_END": 0x607E646C, "PSW_GET": 0x6006D547,
            "IRQ_OFF": 0x6006D517, "IRQ_RESTORE": 0x6006D540, "CACHE_LOCK": 0x60088483, "DCACHE_FLUSH": 0x6007F577,
            "CACHE_UNLOCK": 0x600884CC, "MALLOC": 0x600233DF, "FREE": 0x6002341E, "TASK_SLEEP": 0x6006992F,
            "TASK_CREATE": 0x60069CAD, "KEY_INJECT": 0x6017F37B, "SEQ_DISCARD": 0x607EDE90, "SEQ_RECORD": 0x607EACB5,
            "SEQ_PAINT_BLACK": 0x607E4C7C, "REC_PLAN": 0x604F9B9D,
            "TAKE_FREE": 0x6022E4ED, "GUI_POST": 0x60A6DC3B, "STOCK_MESSAGE": MESSAGE[1]}


def uncached(at: int) -> int:
    return at & 0x1FFFFFFF | 0xA0000000


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    for owner in ("feature_aspect_pano", "feature_lens_corr", "feature_caduceus"):
        if owner not in helpers["selected_modules"]:
            raise RuntimeError(f"feature_precap needs {owner}")
    for at, stock in WORDS:
        if main_dec[at - base : at - base + 4] != struct.pack("<I", stock):
            raise RuntimeError(f"feature_precap: unexpected word at {at:#x}")
    blob, at = bytearray(END - START), START

    def put(data: bytes) -> int:
        nonlocal at
        here, at = at, at + len(data) + 3 & ~3
        if at > PLAN_AT:
            raise RuntimeError("feature_precap: the data does not fit")
        blob[here - START : here - START + len(data)] = data
        return here

    name, item_at, panel_at = put(b"PRECAP\0"), put(bytes(4)), put(bytes(4))

    def image(w: int, h: int, packed: bytes) -> int:
        return put(struct.pack("<4H4I", 0x0E, w, h, 8, 0, len(packed), uncached(put(packed)), 0))

    handles = [put(struct.pack("<I", image(sign.W, sign.H, packed))) for packed in sign.images()]
    pictures = put(struct.pack("<4I", *(image(*i) for i in icons.images())))        # drive.PICTURE, _CHOSEN, _PANEL, _LIST
    drive_edits, drive_sites, name_text = drive.build(base, main_dec, put)
    item = bytearray(main_dec[ISO_ITEM - base : ISO_ITEM - base + ITEM_LEN])
    if struct.unpack_from("<HH", item) != (0x8003, 0x91) or item[0x34:0x36] != b"\x02\x01":
        raise RuntimeError("feature_precap: unexpected ISO item")
    struct.pack_into("<HI", item, 2, ITEM_ID, put(struct.pack("<8h", *(v for p in sign.PLACES for v in (*p, sign.W, sign.H)))))
    struct.pack_into("<II", item, 0x38, put(struct.pack("<8H", 0xFFFF, 0, 0, 0, 0, 0, 1147, 0)), put(bytes(4)))
    syms = {"_precap": STATE_AT, "_precap_plan": uncached(PLAN_AT), "TASK_NAME": name, "ITEM": put(bytes(item)), "SIGN_ITEM": item_at, "SIGN_PANEL": panel_at, "_pc_sign_panel": panel_at,
            "HANDLES": put(struct.pack("<2I", *handles)), "NAME_TEXT": name_text, "NAME_ID": drive.TEXT, "GUI_APP": 0x615E83BC,
            "WIDGET_CREATE": 0x6095D5F0, "APPEND": 0x6093A4CA, "SET_HANDLE": 0x60971757, **ROUTINES,
            **{n[:-5].upper(): int(str(helpers["symbols"].get(n, hex(stock))), 16) for n, stock in PANEL.items()}}
    ro_at, code_at = put(bytes(RODATA)), put(b"")
    secs, sym = helpers["assemble_multi_asm"](
        (HERE / "precap.gen.s").read_text() + (HERE / "glue.s").read_text(),
        regions={".text": (code_at, PLAN_AT), ".rodata": (ro_at, code_at)}, syms=syms, audit=False)
    code = secs[".text"]
    helpers["audit_mn10300_code"](code, code_at, "feature_precap")
    blob[ro_at - START : ro_at - START + len(secs[".rodata"])] = secs[".rodata"]
    blob[code_at - START : code_at - START + len(code)] = code
    blob[-4:] = struct.pack("<I", sec4_ext.SIGN)
    hook = helpers["assemble_asm"]("    .text\n    jmp TGT\n", drive.TEXT_GET, syms={"TGT": sym["pc_text"]}, audit=False)
    if len(hook) != 5 or main_dec[drive.TEXT_GET - base :][: len(drive.TEXT_GET_STOCK)] != drive.TEXT_GET_STOCK:
        raise RuntimeError("feature_precap: the look-up of texts is not as studied")
    load_edits, load_sites, ext_ranges = sec4_ext.load("feature_precap", helpers)
    if "feature_osd" not in helpers["selected_modules"]:       # else it passes on what is not its own message
        slot, stock = MESSAGE[0], struct.pack("<I", MESSAGE[1])
        if main_dec[slot - base : slot - base + 4] != stock:
            raise RuntimeError(f"feature_precap: unexpected word at {slot:#x}")
        load_edits = [*load_edits, {"kind": "0x100", "addr": f"0x{slot:08x}", "expect": stock.hex(), "is_data": True,
                                    "new": struct.pack("<I", sym["pc_panel_message"]).hex(),
                                    "why": "Live view information panel: messages go through pc_panel_message"}]
        load_sites = [*load_sites, (slot, slot + 4)]
    return {
        "name": "feature_precap",
        "edits": [
            {"kind": "0x100", "addr": f"0x{START:08x}", "expect": "ff" * len(blob), "new": blob.hex(), "is_data": True,
             "why": f"Pro Cap: names, lists, images, code ({len(code)} B), zero-filled state"},
            *drive_edits,
            {"kind": "0x100", "addr": f"0x{drive.TEXT_GET:08x}", "expect": drive.TEXT_GET_STOCK[:5].hex(), "new": hook.hex(),
             "why": "Look-up of a text: the name of the drive mode is ours"},
            *load_edits,
        ],
        "allowlisted_sites": [*drive_sites, (drive.TEXT_GET, drive.TEXT_GET + 5), *load_sites],
        "ext_ranges": ext_ranges,
        "symbols": {"precap_pictures": hex(pictures),
                    "panel_create_next": hex(sym["pc_panel_create"]), "panel_destroy_next": hex(sym["pc_panel_destroy"]),
                    "panel_message_next": hex(sym["pc_panel_message"]),
                    "precap_state": hex(STATE_AT), "precap_plan": hex(uncached(PLAN_AT)), **{f"precap_{n.lstrip('_')}": hex(v) for n, v in sym.items()
                                                      if n in ("_precap_main", "_seq_frame_done_cb", "_seq_take_fail_cb",
                                                               "_seq_take_end_cb", "_pc_sign")}},
    }
