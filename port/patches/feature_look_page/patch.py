"""feature_look_page: a look's settings page, opened with RIGHT on the look in Shooting Menu 1 > Picture Mode.

It replaces the ART filter's "Filter Type / Add Effects" page for slots that hold a look; other slots, and all of them without
LOOKS.BIN, keep the stock page. Design: port/docs/look_grain.md. The page takes the place of a stock page that no record,
table or code of this camera opens (state 0x2A). Rows: Grain to Noise Filter, eleven. The list of a row's values takes the
place of a page that only the hidden Accessory Port page opened (state 0x29); its page id is new, and the stock page lookup asks
us when it does not find an id. Its row list is 0x32, which nothing in this camera names; our code sets how many rows it has.
"""
from __future__ import annotations

import struct
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "scripts"))
import sec4_ext  # noqa: E402
from menu_page import GRP_SUBPAGE, LISTS, N_LISTS, Menus, Tables, label, record, words  # noqa: E402

CODE_AT, END = sec4_ext.REGIONS["feature_look_page"]
TABLES_AT, STATE_AT = CODE_AT + 0x0C00, END - 0x500
VALUES_PTR = TABLES_AT + 0x240             # address of the value page's record
TEXT = 36

PAGE = (0x2A, 0x2A, 0x36, 0x19)            # page state, config, list, page
VALUE_LIST = 0x32                          # named by no config, second table or special list
VALUE_PAGE = (0x29, 0x29, VALUE_LIST, 0x40) # the page id is new
VALUE_WAS = (1, 0x12, 0x32, 0, 0)
ROW, ROW_VALUE = 0xF60, 0xF70              # row ids no stock table uses
FOUND, MISSED = 0x60A5DBF8, 0x60A5DC00     # page lookup: the branch after a hit, and the check behind the loop, which our
FOUND_WAS, FOUND_NEW = "ca08", "ca12"      # branch skips, so that only an id that was not found gets there
MISSED_WAS = "5c0870a000c905ccd500"
ITEMS = ("Grain", "Halation", "Halo Color", "Glow", "Shadow Tint", "Shadow Amount", "Highlight Tint", "Highlight Amount",
         "Sharpness", "Border", "Noise Filter")
VALUES = 11                                # of the border; the others have five
SPECIAL_LISTS, N_SPECIAL_LISTS = 0x60D34020, 37   # 8 B: list, its own constructor
ART_RIGHT = 0x60D2D1B4                     # Picture Mode list, RIGHT key: records of the 14 ART filters, 24 B each
ART_ROWS = (*range(8, 0x14), 0x1A, 0x1B)
STOCK_FIRST = 9                            # page state of the first filter's stock page


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    lens = helpers["symbols"]
    ro_max = 0x240
    find_menus = Menus("feature_look_page", main_dec, base, Tables(0))
    count_at = find_menus.find(LISTS, N_LISTS, 12, VALUE_LIST) + 8
    if any(find_menus.u32(SPECIAL_LISTS + 8 * i) == VALUE_LIST for i in range(N_SPECIAL_LISTS)):
        raise RuntimeError("feature_look_page: the value page's row list is a special one")
    secs, sym = helpers["assemble_multi_asm"](
        (HERE / "look_page.gen.s").read_text() + (HERE / "glue.s").read_text(),
        regions={".text": (CODE_AT, TABLES_AT), ".rodata": (TABLES_AT, TABLES_AT + ro_max)},
        syms={"_LP": STATE_AT, "VALUES_PTR": VALUES_PTR, "VALUE_PAGE_ID": VALUE_PAGE[3], "PAGE_FOUND": 0x60A5DC0A,
              "PAGE_NONE": 0x60A5DCDC, "_li_looks_words": int(lens["lens__li_looks_words"], 16),
              "_li_store_looks_words": int(lens["lens__li_store_looks_words"], 16), "_LIST_COUNT": count_at},
        audit=False,
    )
    code = secs[".text"]
    helpers["audit_mn10300_code"](code, CODE_AT, "feature_look_page")
    t = Tables(TABLES_AT)
    t.put(secs[".rodata"].ljust(VALUES_PTR - TABLES_AT, b"\0") + bytes(4))
    menus = Menus("feature_look_page", main_dec, base, t)

    title, value = STATE_AT, STATE_AT + TEXT                       # struct state in look_page.c
    list_title = value + len(ITEMS) * TEXT
    choice = list_title + TEXT
    mark = choice + VALUES * TEXT
    keys = [record(ROW + i, GRP_SUBPAGE, VALUE_PAGE[0], sym["lp_open_cb"] + 4 * i) for i in range(len(ITEMS))]
    menus.page(PAGE, "Look settings", label(title),
               [(ROW + i, t.text(n), value + TEXT * i) for i, n in enumerate(ITEMS)], keys, keys)
    take = [record(ROW_VALUE + i, GRP_SUBPAGE, PAGE[0], sym["lp_pick_cb"] + 4 * i) for i in range(VALUES)]
    values = menus.page(VALUE_PAGE, "Look setting values", label(list_title),
               [(ROW_VALUE + i, label(choice + TEXT * i), mark + 4 * i) for i in range(VALUES)], take, take, VALUE_WAS)
    t.data[VALUES_PTR - TABLES_AT : VALUES_PTR - TABLES_AT + 4] = words(values)
    menus.patch(FOUND, bytes.fromhex(FOUND_NEW), "page lookup: a page that was found needs no check", bytes.fromhex(FOUND_WAS))
    menus.patch(MISSED, b"\xdc" + struct.pack("<i", sym["lp_page_missed"] - MISSED) + b"\xcb" * 5,
                "page lookup: an id that is not in the stock table", bytes.fromhex(MISSED_WAS))
    for i, row in enumerate(ART_ROWS):
        at = ART_RIGHT + 24 * i
        menus.patch(at + 20, words(sym["lp_choose_cb"] + 4 * i), f"RIGHT on ART slot {i + 1}: the look's page, if it holds one",
                    words(0))
        if menus.rd(at, 20) != record(row, GRP_SUBPAGE, STOCK_FIRST + i)[:20]:
            raise RuntimeError(f"feature_look_page: the record of ART slot {i + 1} is not as mapped")

    if mark + 4 * VALUES + 12 > END - 4:
        raise RuntimeError("feature_look_page: state too long")
    if TABLES_AT + len(t.data) > STATE_AT:
        raise RuntimeError(f"feature_look_page: tables too long ({len(t.data)} B)")
    blob = bytearray(END - CODE_AT)
    blob[: len(code)] = code
    blob[TABLES_AT - CODE_AT : TABLES_AT - CODE_AT + len(t.data)] = t.data
    blob[-4:] = struct.pack("<I", sec4_ext.SIGN)
    edits = [*menus.edits, {"kind": "0x100", "addr": f"0x{CODE_AT:08x}", "expect": "ff" * len(blob), "new": bytes(blob).hex(),
                            "is_data": True, "why": f"Look settings: code ({len(code)} B), tables ({len(t.data)} B), zero-filled state"}]
    load_edits, load_sites, ext_ranges = sec4_ext.load("feature_look_page", helpers)
    return {
        "name": "feature_look_page",
        "edits": edits + load_edits,
        "allowlisted_sites": menus.sites + load_sites,
        "ext_ranges": ext_ranges,
        "symbols": {"look_page_list_count": hex(count_at), "look_page_state": hex(STATE_AT), "look_page_choose_cb": hex(sym["lp_choose_cb"]),
                    "look_page_open_cb": hex(sym["lp_open_cb"]), "look_page_pick_cb": hex(sym["lp_pick_cb"])},
    }
