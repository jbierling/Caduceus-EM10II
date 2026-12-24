"""feature_movie_s2: "Shutter in Video", the last row of Custom Menu B -> Button Function (setting 793: 0 = stock, 1 = the
shutter button starts and stops a movie). Brought over from Caduceus-EM10IV (feature_movie_s2, sid 789 there).

Setting 793 is in the stock firmware ("Shutter Function") but no stock menu row leads to it. With 793 = 1 the stock routine that
hands the shutter keys to the camera in Video mode gives (half-press, full press, movie key) = (0, 0, S2), so a full press is the
REC button, by stock code alone. This module leaves that as it is and
  1. turns a half-press in that mode into the REC button, which is "Off" there, and has it do what the stock firmware does with an
     "Off" button in Video: lock the focus (movie_s2.s);
  2. makes the texts of the row and of its picker (stock picker state 244, page 57). The row itself is made by
     feature_custom_buttons, which owns the page.
With feature_movie_s2_noaf selected too, 1 is left out.
See port/docs/shutter_in_video.md."""
from __future__ import annotations

import struct
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "scripts"))
import sec4_ext  # noqa: E402

SID = 793
START, END = sec4_ext.REGIONS["feature_movie_s2"]
CODE_END = START + 0x100
HALF = CODE_END                             # state byte, with 32 bytes of its own; used uncached
TEXT_AT = HALF + 0x20
ROWS_AT = END - 4 - 10 * 36                # left to feature_custom_buttons for the page's ten rows
COND_ZERO = 0x60D799BC                      # the stock picker's third word, kept
TITLE, NAMES = "Shutter in Video", ("Stock", "Shutter records")
HELP = ("REC records, half-press AF", "Shutter starts/stops video")
HELP_NOAF = (HELP[0], "Shutter records, no AF")

EVENT_WORD, EVENT = 0x60BB8474, 0x609282FA   # the shooting screens' event routine and its word in their table
LIVE_VIEW = 0x5300                          # their state while nothing is open and no button is held
FUNC_HOOK, FUNC_STOCK = 0x6090D7C6, "cdb200c00c"                  # call 0x6090d878,[d2,d3],12, in the lookup of a button's function
STOCK_SYMS = {"EVENT": EVENT, "LIVE_VIEW": LIVE_VIEW, "SETTING": 0x60912DC2, "NOT_NOW": 0x60917CF5,
              "FUNC_1": 0x6090D878, "FUNC_RESUME": 0x6090D7CB, "FUNC_DONE": 0x6090D7FB}

VALIDATOR, VALUES = 0x6038FF24 + 698 * 20, 0x6038FE92             # setting 793: two 1-byte values
PICKER_STATE = 0x60D278C8
PAGE = 0x60D7B4AC                           # {page 57, title, 2, names, help}
PAGE_TITLE, PAGE_NAMES, PAGE_HELP = 0x60D7AE6C, 0x60D7AE74, 0x60D7AE8C
KEY_RECORDS = ((0x60D2D5EC, 0xA8), (0x60D2FAC4, 0xD1))            # OK / right on a row: {1, sid, 0, 8, picker state, 0}


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    selected = helpers["selected_modules"]
    noaf = "feature_movie_s2_noaf" in selected
    if "feature_custom_buttons" not in selected:
        raise RuntimeError("feature_movie_s2 needs feature_custom_buttons: it makes the menu row")
    edits, sites = [], []

    def need(at: int, want: bytes, what: str) -> None:
        got = main_dec[at - base : at - base + len(want)]
        if got != want:
            raise RuntimeError(f"feature_movie_s2: {what} at {at:#x} is {got.hex()}, expected {want.hex()}")

    def patch(at: int, old: bytes, new: bytes, why: str, *, data: bool = True) -> None:
        need(at, old, why)
        edits.append({"kind": "0x100", "addr": f"0x{at:08x}", "expect": old.hex(), "new": new.hex(),
                      "why": f"Shutter in Video: {why}", **({"is_data": True} if data else {})})
        sites.append((at, at + len(old)))

    need(VALIDATOR, struct.pack("<5I", 0x800000 | SID, VALUES, 0, 0x10002, 0x100), "record of the setting's values")
    need(VALUES, b"\x00\x01", "values of the setting")
    need(PICKER_STATE, struct.pack("<6I", 244, 5, SID, 27, 57, 0), "picker state")
    need(PAGE, struct.pack("<5I", 57, PAGE_TITLE, 2, PAGE_NAMES, PAGE_HELP), "picker page")

    # code, texts and the row's two options
    blob = bytearray(ROWS_AT - START)
    if not noaf:
        secs, sym = helpers["assemble_multi_asm"](
            (HERE / "movie_s2.s").read_text(), regions={".text": (START, CODE_END)},
            syms={**STOCK_SYMS, "HALF": HALF + 0x40000000})
        blob[: len(secs[".text"])] = secs[".text"]
        patch(EVENT_WORD, struct.pack("<I", EVENT), struct.pack("<I", sym["ms_event"]), "event routine -> ms_event")
        patch(FUNC_HOOK, bytes.fromhex(FUNC_STOCK), b"\xdc" + struct.pack("<i", sym["ms_func"] - FUNC_HOOK),
              "function lookup -> ms_func", data=False)
    at = TEXT_AT

    def put(data: bytes) -> int:
        nonlocal at
        here, at = at, at + len(data) + 3 & ~3
        if at > ROWS_AT:
            raise RuntimeError("feature_movie_s2: the texts do not fit")
        blob[here - START : here - START + len(data)] = data
        return here

    title = put(TITLE.encode() + b"\0")
    names = [put(t.encode() + b"\0") for t in NAMES]
    helps = [put(t.encode() + b"\0") for t in (HELP_NOAF if noaf else HELP)]
    options = put(b"".join(struct.pack("<IHHI", v, 5, 0, names[v]) for v in (0, 1)))
    for where, part, why in ((START, bytes(blob), "code and menu texts"), (END - 4, struct.pack("<I", sec4_ext.SIGN), "signature")):
        edits.append({"kind": "0x100", "addr": f"0x{where:08x}", "expect": "ff" * len(part), "new": part.hex(), "is_data": True,
                      "why": f"Shutter in Video: {why}"})

    # the stock picker's own texts name the setting in 30 languages ("Shutter Function"): ours in their place
    patch(PAGE_TITLE, struct.pack("<HHI", 4, 2515, COND_ZERO), struct.pack("<HHI", 5, 0, title), "picker title")
    for table, ids, texts, what in ((PAGE_NAMES, (1675, 1676), names, "name"), (PAGE_HELP, (2517, 2518), helps, "help")):
        for v in (0, 1):
            patch(table + 12 * v, struct.pack("<IHHI", v, 4, ids[v], COND_ZERO), struct.pack("<IHHI", v, 5, 0, texts[v]),
                  f"picker {what} of value {v}")
    # the two records of setting 54, a button this camera does not have and the page never lists
    for rec, state in KEY_RECORDS:
        patch(rec, struct.pack("<6I", 1, 54, 0, 8, state, 0), struct.pack("<6I", 1, SID, 0, 8, 244, 0), "the row opens picker 244")

    load_edits, load_sites, ext_ranges = sec4_ext.load("feature_movie_s2", helpers)
    return {
        "name": "feature_movie_s2",
        "edits": [*edits, *load_edits],
        "allowlisted_sites": [*sites, *load_sites],
        "ext_ranges": ext_ranges,
        "symbols": {"ms_row_label": hex(title), "ms_row_options": hex(options), "ms_rows_at": hex(ROWS_AT), "ms_half": hex(HALF),
                    **({} if noaf else {n: hex(sym[n]) for n in ("ms_event", "ms_func")})},
    }
