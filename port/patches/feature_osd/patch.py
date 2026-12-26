"""feature_osd: battery percentage below the camera's battery sign; "Live Info": focus meter, focus distance and depth of field in
live view. Design: port/docs/osd.md. The button function's menu entries and the button itself are made by feature_ir_swap, which
owns them, the row in Custom Menu A by feature_lens_info.

osd.c is compiled by regen.sh; this file adds the letters (font.py) and the tables, and gives every part its place in the
module's region of the gap after section 4."""
from __future__ import annotations

import importlib.util
import re
import struct
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "scripts"))
import sec4_ext  # noqa: E402

_spec = importlib.util.spec_from_file_location("osd_font", HERE / "font.py")
font = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(font)

START, END = sec4_ext.REGIONS["feature_osd"]
LABEL, HELP = b"Live Info (Off)\0", b"Focus, distance, depth of field\0"          # at most 31 letters fit
STATE_TEXT = LABEL.index(b"(")              # osd.c rewrites 8 bytes from here: "(On)" or "(Off)"
LABEL_AT, HELP_AT = START + 2, START + 2 + STATE_TEXT + 8   # puts the 8 bytes on a word boundary
CODE_AT = START + 0x60
# x, y, width, height on the panel of 640 x 480: battery, focus meter, focus distance, depth of field
# The battery sign is at 8, 11, 35 x 16; the signs next to it end at y 32 and the live view items below begin at y 56. (The one at
# 8, 28 is for a battery grip, which this camera has not.) The others: a block in the second column, which has no stock items
PLACES = ((8, 33, 60, 20), (100, 281, 64, 9), (100, 233, 112, 20), (100, 256, 112, 20))
ISO_ITEM, SIGN_ITEM = 0x60C95AAC, 0x60CF8C98   # the stock items that ours are copies of: ISO, battery sign
ITEM_LEN, ITEM_ID = 0x58, 0xF1               # neither panel has a stock item 0xF1..0xF4
PANEL_MESSAGE = (0x60C981B4, 0x609B44D4)    # the information panel's message entry: ours takes one event no stock code sends
SIGN_AT, SIGN_WAS = 0x609DA0D9, "92274003f17b"   # shows, hides or changes the battery sign: ours runs after it
DESTROY_STOCK = 0x6096C6E7                  # its destroy entry belongs to feature_lens_corr, which calls ours first
LINK_AT = sec4_ext.sign_at("feature_lens_info") - 12   # osd.c has it too: feature_lens_info leaves two addresses there
ROW_ID = 0xF4F                              # the row in Custom Menu A: a number that is no setting and no stock row
# The camera's settings object and the entries of its table that the menu uses for a row with a list of values
SETTINGS, SETTINGS_TABLE = 0x606F13EC, 0x60AED2E4
ENTRIES = {"osd_set": (0, "E120_SETTING_SET", 0x606F21B6), "osd_get": (8, "E120_SETTING_GET", 0x606F17F2),
           "osd_count": (24, "E120_SETTING_COUNT", 0x606F1814), "osd_value": (28, "E120_SETTING_VALUE", 0x606F1A3C),
           "osd_allowed": (36, "E120_SETTING_ALLOWED", 0x606F147E)}
SETTINGS_CALLS = {0x609EE412: "list: number of values", 0x609EE437: "list: value now", 0x609EE529: "list: values",
                  0x609EE562: "list: allowed values", 0x609EF652: "list: OK", 0x609F9928: "row: value now"}
LINE = 128                                  # parts that are used past the cache share no cache line with others
STOCK = {"E120_TASK_CREATE": 0x60069CAD, "E120_TASK_WAIT": 0x60037B8B, "E120_TASK_SLEEP": 0x6006992F, "E120_TASK_WAKE": 0x600698D7,
         "E120_IRQ_LOCK": 0x60088483, "E120_IRQ_UNLOCK": 0x600884CC, "E120_FLUSH": 0x6007F577, "E120_GUI_POST": 0x60A6DC3B,
         "E120_FOCAL": 0x60171AE1, "E120_CAM_REQUEST": 0x601C8954, "E120_GUI_APP": 0x615E83BC, "E120_WIDGET_CREATE": 0x6095D5F0,
         "E120_APPEND": 0x6093A4CA, "E120_SET_HANDLE": 0x60971757, "STOCK_MESSAGE": PANEL_MESSAGE[1], "SIGN_REST": SIGN_AT + 6,
         "E120_SETTINGS": SETTINGS, "ROW_ID": ROW_ID, **{name: at for _, name, at in ENTRIES.values()}}


def uncached(at: int) -> int:
    return at & 0x1FFFFFFF | 0xA0000000


def codes(row: list[int]) -> int:
    """run-length codes for a row of points"""
    n = x = 0
    while x < len(row):
        run = 1
        while run < 4 and x + run < len(row) and row[x + run] == row[x]:
            run += 1
        x, n = x + run, n + 1
    return n


def packed(n: int) -> int:
    return 4 + 8 * -(-n // 6)


def text_room(width: int, forms: list[str]) -> int:
    """most bytes a text can need: '#' is any digit"""
    cost = {c: sum(map(codes, font.draw(c))) for c in font.LETTERS}
    cost["#"] = max(cost[d] for d in "0123456789")
    size = {c: font.LETTERS[c.replace("#", "0")][0] for c in cost}
    worst = 0
    for f in forms:
        used = sum(size[c] for c in f)
        if used > width:
            raise RuntimeError(f"feature_osd: {f!r} is {used} points wide, not {width}")
        worst = max(worst, sum(cost[c] for c in f) + font.H * -(-(width - used) // 4))
    return packed(worst)


DISTANCES = ["##mm", "##.#cm", "#.##m", "##.#m", "###m", "#.##km", "##.#km", "###km", "###0km", "~"]
ROOMS = (text_room(PLACES[0][2], ["###%"]), packed(PLACES[1][3] * (PLACES[1][2] // 2)),   # a bar has at least 2 equal points in a run
         text_room(PLACES[2][2], ["FD " + d for d in DISTANCES]), text_room(PLACES[3][2], ["DoF " + d for d in DISTANCES]))
EMPTIES = {(w, h): packed(h * -(-w // 4)) for _, _, w, h in PLACES}   # items of one size share the empty picture


class Region:
    def __init__(self, at: int):
        self.at, self.blob = at, bytearray(END - START)

    def room(self, size: int, align: int = 4) -> int:
        here = self.at + align - 1 & -align
        self.at = here + size
        if self.at > END - 4:
            raise RuntimeError(f"feature_osd: does not fit, {self.at - END + 4} B too much")
        return here

    def write(self, at: int, data: bytes) -> None:
        self.blob[at - START : at - START + len(data)] = data

    def put(self, data: bytes) -> int:
        at = self.room(len(data))
        self.write(at, data)
        return at


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    for need in ("feature_ir_swap", "feature_lens_corr"):
        if need not in helpers["selected_modules"]:
            raise RuntimeError(f"feature_osd needs {need}")
    c = (HERE / "osd.c").read_text()
    size = {n: int(re.search(rf"^#define {n}_SIZE (\w+)", c, re.M)[1], 0) for n in ("OSD", "CLIENT", "SCRATCH", "STACK")}
    if max(w * h for _, _, w, h in PLACES) > size["SCRATCH"]:
        raise RuntimeError("feature_osd: SCRATCH is too small")

    if f"#define LINK_AT {LINK_AT:#010X}u".replace("0X", "0x") not in c:
        raise RuntimeError("feature_osd: LINK_AT in osd.c")
    source = (HERE / "osd.gen.s").read_text() + (HERE / "glue.s").read_text()
    names = ("_O", "_C", "_C_DMA", "_C_OTHER_CORE", "_SCRATCH", "_STACK", "_RECORDS", "_PLACES", "_BITS", "_LETTERS",
             "_LETTER_BITS", "_LABEL_STATE", "SETTINGS_PROXY")

    def assemble(consts: int, syms: dict) -> tuple[dict, dict]:
        return helpers["assemble_multi_asm"](
            source, regions={".text": (CODE_AT, END), ".rodata": (consts, consts + 0x400)},
            syms={**STOCK, "NEXT_DESTROY": int(str(helpers["symbols"].get("panel_destroy_next", hex(DESTROY_STOCK))), 16),
                  "STOCK_MESSAGE": int(str(helpers["symbols"].get("panel_message_next", hex(PANEL_MESSAGE[1]))), 16), **syms},
            audit=False)

    # first pass for the sizes; no address changes the length of the code
    secs, _ = assemble(CODE_AT + 0x4000, {n: 0x60E0F000 for n in names})
    r = Region(CODE_AT + len(secs[".text"]))
    consts = r.room(len(secs[".rodata"]))

    images = struct.pack("<II", r.put(struct.pack("<8H", 0xFFFF, 0, 0, 0, 0, 0, 1147, 0)), r.put(bytes(4)))
    records = b""
    for i, place in enumerate(PLACES):
        # each panel's items have properties of their own, so ours are copies of one from the same panel
        stock, sid, pics = (SIGN_ITEM, 0x16, 3) if i == 0 else (ISO_ITEM, 0x91, 1)
        item = bytearray(main_dec[stock - base : stock - base + ITEM_LEN])
        if struct.unpack_from("<HH", item) != (0x8003, sid) or item[0x34:0x36] != bytes((2, pics)):
            raise RuntimeError(f"feature_osd: unexpected item at {stock:#x}")
        item[0x35], item[0x38:0x40] = 1, images
        struct.pack_into("<HI", item, 2, ITEM_ID + i, r.put(struct.pack("<8h", *place * 2)))
        records += item
    bits, index = font.tables()
    letters = b"".join(struct.pack("<BBH", ord(ch) if ch != " " else 0, w, at) for ch, w, at in index)
    syms = {"_RECORDS": r.put(records), "_LETTERS": r.put(letters), "_LETTER_BITS": r.put(bits), "_LABEL_STATE": LABEL_AT + STATE_TEXT,
            "_PLACES": r.put(b"".join(struct.pack("<3H", w, h, room) for (_, _, w, h), room in zip(PLACES, ROOMS)))}
    proxy, entries = r.room(8), r.room(4 * 10)
    syms["SETTINGS_PROXY"] = proxy
    pictures = r.room(12 * len(PLACES))
    syms |= {"_BITS": pictures, "_O": r.room(size["OSD"]), "_C": r.room(size["CLIENT"]), "_SCRATCH": r.room(size["SCRATCH"]),
             "_STACK": r.room(size["STACK"], 8)}
    # used past the cache from here on
    syms["_C_DMA"] = r.room(4 * 1152, LINE)
    syms["_C_OTHER_CORE"] = uncached(r.room(4, LINE))
    empties = {(w, h): uncached(r.room(n)) for (w, h), n in EMPTIES.items()}
    at = [a for (_, _, w, h), n in zip(PLACES, ROOMS) for a in (uncached(r.room(n)), uncached(r.room(n)), empties[w, h])]
    r.write(pictures, struct.pack(f"<{len(at)}I", *at))
    if r.at > END - LINE:
        raise RuntimeError("feature_osd: the last cache line is not ours alone")

    secs, sym = assemble(consts, syms)
    code = secs[".text"]
    helpers["audit_mn10300_code"](code, CODE_AT, "feature_osd")
    for where, part in ((LABEL_AT, LABEL), (HELP_AT, HELP), (CODE_AT, code), (consts, secs[".rodata"]),
                        (END - 4, struct.pack("<I", sec4_ext.SIGN))):
        r.write(where, part)
    if HELP_AT + len(HELP) > CODE_AT or CODE_AT + len(code) > consts:
        raise RuntimeError("feature_osd: texts or code too long")

    table = [0] * 10
    for name, (at, _, was) in ENTRIES.items():
        if struct.unpack_from("<I", main_dec, SETTINGS_TABLE + at - base)[0] != was:
            raise RuntimeError(f"feature_osd: unexpected entry {at} in the settings object's table")
        table[at // 4] = sym[name]
    r.write(entries, struct.pack("<10I", *table))
    r.write(proxy, struct.pack("<II", entries, 0))
    call = lambda at, to: b"\xdd" + struct.pack("<i", to - at) + b"\x00\x04"      # call to,[],4
    for at in SETTINGS_CALLS:
        if main_dec[at - base : at - base + 7] != call(at, SETTINGS):
            raise RuntimeError(f"feature_osd: unexpected bytes at {at:#x}")

    slot, stock = PANEL_MESSAGE
    old, new = struct.pack("<I", stock), struct.pack("<I", sym["osd_panel_message"])
    if main_dec[slot - base : slot - base + 4] != old:
        raise RuntimeError(f"feature_osd: unexpected bytes at {slot:#x}")
    if main_dec[SIGN_AT - base : SIGN_AT - base + 6].hex() != SIGN_WAS:
        raise RuntimeError(f"feature_osd: unexpected bytes at {SIGN_AT:#x}")
    jump = b"\xdc" + struct.pack("<i", sym["osd_sign_hook"] - SIGN_AT) + b"\xcb"
    load_edits, load_sites, ext_ranges = sec4_ext.load("feature_osd", helpers)
    return {
        "name": "feature_osd",
        "edits": [
            {"kind": "0x100", "addr": f"0x{START:08x}", "expect": "ff" * len(r.blob), "new": bytes(r.blob).hex(), "is_data": True,
             "why": f"Live view displays: menu texts, code ({len(code)} B), letters, zero-filled state; {END - 4 - r.at} B free; "
                    f"state {syms['_O']:#x}, meter {syms['_C']:#x}, meter data {syms['_C_DMA']:#x}, stack {syms['_STACK']:#x}"},
            {"kind": "0x100", "addr": f"0x{slot:08x}", "expect": old.hex(), "new": new.hex(), "is_data": True,
             "why": "Live view information panel: messages go through osd_panel_message"},
            {"kind": "0x100", "addr": f"0x{SIGN_AT:08x}", "expect": SIGN_WAS, "new": jump.hex(),
             "why": "Battery sign: after it our percentage is shown or hidden (osd_sign_hook)"},
            *({"kind": "0x100", "addr": f"0x{at:08x}", "expect": call(at, SETTINGS).hex(), "new": call(at, sym["osd_settings"]).hex(),
               "why": f"Menu {what}: the Live Info row is answered by osd_settings"} for at, what in SETTINGS_CALLS.items()),
            *load_edits,
        ],
        "allowlisted_sites": [(slot, slot + 4), (SIGN_AT, SIGN_AT + 6), *((at, at + 7) for at in SETTINGS_CALLS), *load_sites],
        "ext_ranges": ext_ranges,
        "symbols": {"osd_label": hex(LABEL_AT), "osd_help": hex(HELP_AT), "osd_btn": hex(sym["osd_btn"]),
                    "osd_row": hex(ROW_ID), "osd_link": hex(LINK_AT),
                    "panel_destroy_next": hex(sym["osd_panel_destroy"]), "osd_state": hex(syms["_O"]), "osd_client": hex(syms["_C"]),
                    "osd_dma": hex(syms["_C_DMA"]), "osd_main": hex(sym["_osd_main"])},
    }
