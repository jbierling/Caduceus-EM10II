"""feature_lens_info: "Lens Info. Settings" in Custom Menu A, a stored list of up to ten lenses. Design: port/docs/lens_info.md.

Like the E-M10 Mark IV's own screen of that name, which this camera does not have. The pages are drawn by the stock menu
code from tables built here; they take the places of two sub-pages and one keyboard slot that only the Accessory Port menus
use, and this camera never shows those menus. Artist Name and Copyright Name keep their own keyboard slots.

Focal length and aperture have a screen of digit boxes. It takes over a stock digit screen (screen 248, GUI class 0x20) that no
page of this camera opens, opened through one more unused Accessory Port keyboard state. Its widgets are copies of the
"dpi Settings" screen's records, with places of our own.

Photos: the two calls of the EXIF writer that the shooting code makes (JPEG, ORF) go through a gate that lets li_exif() put
the marked lens into the record first. Edited copies made in playback have a writer call of their own, which is not touched.

The code and the tables go into the unused gap after section 4: section_end's value for section 4 is raised, so the camera
loads them from flash with the rest of the section.
"""
from __future__ import annotations

import importlib.util
import struct
from pathlib import Path

HERE = Path(__file__).resolve().parent
_spec = importlib.util.spec_from_file_location("lens_info_layout", HERE / "layout.py")
lay = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(lay)

from menu_page import (CONFIGS, GRP_CONTROLLER, GRP_SUBPAGE, N_CONFIGS, Menus, Tables, label, record,  # noqa: E402
                       words)

# Stock tables (section 4); the others are in menu_page.py
STATES_CTL, N_STATES_CTL = 0x60D26350, 247 # 24 B: controller state, class, slot, GUI class, slot, 0
TAB_A = 0x60D3C5F0                         # Custom Menu A: u16 id, u16 rows, title, rows, ...
TAB_A_ROWS, TAB_A_N = 0x60D3B570, 13
TAB_A_LIST = 0x60D33F58                    # u16 0, u16 n, row ids (which are in initialised data, copied from here:)
TAB_A_IDS_ROM, TAB_A_IDS_N = 0x601E7BE0, 12
CONFIG_TAB_A = 0x33
LIST_LOOKS, N_LIST_LOOKS = 0x60D3C774, 80  # u16 row id, u16 look of its list of values (1 = plain); an id not in it gets a scale
LIST_LOOKS_IMM, LIST_LOOKS_COUNT = 0x609F96C0, 0x609F96DA   # the only code that uses it: address and number
# page state, config, list, page: Accessory Port only, no other record opens them
LIST_PAGE = (0x28, 0x28, 0x2F, 0x18)
EDIT_PAGE = (0x32, 0x48, 0x33, 0x21)
KB_STATE = 0x57                            # keyboard slot 3 (the Accessory Port's own device name)
KB_LOAD_IMM, KB_LOAD_STOCK = 0x60A03A4D, 0x60A0373A
KB_DONE_IMM, KB_DONE_STOCK = 0x60A03AD1, 0x60A038F8
KB_TITLE = 0x60D7BEB0

# The number screen
WHEEL_STATE = 0x54                         # keyboard slot 2 (the Accessory Port's own pass code)
WHEEL_CLASS, WHEEL_SLOT = 0xE, 42          # controller class of the stock digit screens; no state uses this slot
WHEEL_SLOTS, N_WHEEL_SLOTS = 0x60D536B0, 36   # 8 B: slot, open function
WHEEL_SLOT_STOCK = 0x60A18674
WHEEL_GUI = 0x20
GUI_CLASSES, N_GUI_CLASSES = 0x60D37FDC, 106  # 8 B: class, factory
WHEEL_GUI_FACTORY = 0x60A5BB80
WHEEL_GUI_DRAW, WHEEL_GUI_DRAW_STOCK = 0x60D6B2F4, 0x60A5BC32
WHEEL_TITLE, WHEEL_TITLE_STOCK = 0x60D6B2E8, 0x60D6B224
GROUP_ALLOC, GROUP_ALLOC_STOCK = 0x60960F18, 896          # imm16 of "mov 896,d0"
GROUP_COUNTS = (0x60990FE7, 0x60991046)                   # imm8 of "cmp 7,...": clear the child pointers, look one up
GROUP_VTABLE = 0x60C2AC8C
GROUP_HOOKS = ((0x16C, 0x60991152, "li_wheel_first_cb"), (0x190, 0x6099117D, "li_wheel_update_cb"),
               (0x1A8, 0x60991058, "li_wheel_create_cb"))
UI_CODE = {"E120_UI_CREATE": 0x6095D5F0, "E120_UI_ROOT": 0x60935BC2, "E120_UI_ADD": 0x6093A4CA, "E120_UI_SHOW": 0x60A58E4B,
           "E120_UI_TEXT": 0x60974F9C, "E120_UI_TITLE": 0x609F7DA3, "E120_UI_PUBLISH": 0x609367B5, "E120_UI_FETCH": 0x6093679D,
           "E120_UI_IS_DATA": 0x60936E3B, "E120_UI_FIRST_DRAWN": 0x60A6E0C4, "E120_UI_PAINT": 0x60A6DE03,
           "E120_SETTINGS": 0x606F13EC}
# Widget records of the stock dpi screen: first of its kind, size, distance to the next one
DPI_BOX, DPI_MARK, DPI_UP, DPI_DOWN = 0x60C03A10, 0x60C035F0, 0x60C03750, 0x60C038B0   # images, 88 B
DPI_DIGIT, DPI_BACK = 0x60C03B70, 0x60C035C0              # texts, 92 B; background, 48 B

EXIF_WRITE = 0x6050E78F                     # a0 = record, a1 = output
EXIF_CALLS = (0x604F93FE, 0x604FEC6B)      # JPEG, ORF; both "call EXIF_WRITE,[d2,d3,a2,a3],40"
GATE = (0x60661FD0, 0x60662000)            # free end of section 3, where both calls are
SECTION_LOADED, SECTION4_BIT = 0xA1C18044, 8

ROW_ENTRY, ROW_LENS, ROW_FIELD = 0xF40, 0xF41, 0xF50   # row ids no stock table uses


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    svc = cfg["services"]

    syms = {"_S": lay.STATE_AT, "E120_IRQ_LOCK": int(svc["irq_lock"], 16), "E120_IRQ_UNLOCK": int(svc["irq_unlock"], 16),
            "E120_EXIF_WRITE": EXIF_WRITE, **UI_CODE, "E120_WHEEL_SCREEN": lay.WHEEL_SCREEN,
            "E120_WHEEL_DATA": lay.WHEEL_DATA, "E120_WHEEL_DATA_SIZE": lay.WHEEL_DATA_SIZE}
    secs, sym = helpers["assemble_multi_asm"](
        (HERE / "lens_info.gen.s").read_text() + (HERE / "glue.s").read_text(),
        regions={".text": (lay.CODE_AT, lay.TABLES_AT), ".rodata": (0, 0x200)},
        syms={**syms, "_li_widgets": lay.TABLES_AT},
        audit=False,
    )
    # second pass: the constants go to the start of the tables, the number screen's widget list after them
    t = Tables(lay.TABLES_AT)
    t.put(bytes(len(secs[".rodata"])))
    widget_list = t.put(bytes(4 * lay.WIDGETS))
    secs, sym = helpers["assemble_multi_asm"](
        (HERE / "lens_info.gen.s").read_text() + (HERE / "glue.s").read_text(),
        regions={".text": (lay.CODE_AT, lay.TABLES_AT), ".rodata": (lay.TABLES_AT, lay.TABLES_AT + 0x200)},
        syms={**syms, "_li_widgets": widget_list},
        audit=False,
    )
    code = secs[".text"]
    helpers["audit_mn10300_code"](code, lay.CODE_AT, "feature_lens_info")
    t.data[: len(secs[".rodata"])] = secs[".rodata"]

    menus = Menus("feature_lens_info", main_dec, base, t)
    edits, sites, rd, u32, patch, find, page = (menus.edits, menus.sites, menus.rd, menus.u32, menus.patch, menus.find,
                                                menus.page)

    # Row texts in the state block (struct ui)
    title = lambda i: lay.STATE_AT + lay.TEXT * i
    value = lambda i: title(lay.LENSES + i)
    head = title(2 * lay.LENSES)
    field = lambda i: title(2 * lay.LENSES + 1 + i)
    kb_title = field(lay.FIELDS)
    list_title = field(lay.FIELDS + 1)

    # --- the row in Custom Menu A ---
    row = words(ROW_ENTRY, 0, *t.text("Lens Info. Settings"), *t.text("Info for lenses without contacts"), 0, 0, 0)
    assert len(row) == 36
    others = helpers["symbols"]
    live = "osd_row" in others               # the row of feature_osd, above ours
    new = [int(others["osd_row"], 16), ROW_ENTRY] if live else [ROW_ENTRY]
    if live:
        like = TAB_A_ROWS + 36 * (TAB_A_N - 1)      # AF Targeting Pad: Off and On, in the camera's language
        if u32(like) != 2 << 16 | 0x363 or u32(like + 4) != 2:
            raise RuntimeError("feature_lens_info: AF Targeting Pad's row is not as mapped")
        # RIGHT and OK open the stock list of values, which feature_osd answers for this row
        row = words(2 << 16 | new[0], 2, *t.text("Live Info"), *t.text("Focus, distance, depth of field")) + rd(like + 24, 12) + row
    rows = t.put(rd(TAB_A_ROWS, 36 * TAB_A_N) + row)
    patch(TAB_A, words((TAB_A_N + len(new)) << 16 | 0x846), "Custom Menu A: one more row", words(TAB_A_N << 16 | 0x846))
    patch(TAB_A + 12, words(rows), "Custom Menu A: rows with ours added", words(TAB_A_ROWS))
    ids = t.put(rd(TAB_A_IDS_ROM, 2 * TAB_A_IDS_N) + struct.pack(f"<{len(new)}H", *new))
    patch(TAB_A_LIST, words((TAB_A_IDS_N + len(new)) << 16, ids), "Custom Menu A: row ids with ours added")
    if edits[-1]["expect"][:8] != words(TAB_A_IDS_N << 16).hex():
        raise RuntimeError("feature_lens_info: Custom Menu A's row list is not as mapped")
    conf = find(CONFIGS, N_CONFIGS, 36, CONFIG_TAB_A)
    entry = record(ROW_ENTRY, GRP_SUBPAGE, LIST_PAGE[0], sym["li_open_cb"])
    if live:                                 # the rows with a list of values, 12 B each: ours is a copy of AF Targeting Pad's
        p, n = u32(conf + 12), u32(conf + 16)
        lists = rd(p, 12 * n)
        pad = [lists[i : i + 12] for i in range(0, len(lists), 12) if struct.unpack_from("<I", lists, i + 4)[0] == 0x363]
        if len(pad) != 1:
            raise RuntimeError("feature_lens_info: Custom Menu A's rows with a list are not as mapped")
        patch(conf + 12, words(t.put(lists + pad[0][:4] + words(new[0]) + pad[0][8:]), n + 1), "Custom Menu A: Live Info opens a list")
        looks = rd(LIST_LOOKS, 4 * N_LIST_LOOKS)
        if struct.pack("<HH", 0x363, 1) not in looks:
            raise RuntimeError("feature_lens_info: the lists' looks are not as mapped")
        patch(LIST_LOOKS_IMM, words(t.put(looks + struct.pack("<HH", new[0], 1))), "Lists of values: ours is a plain list too", words(LIST_LOOKS))
        patch(LIST_LOOKS_COUNT, bytes([N_LIST_LOOKS + 1]), "Lists of values: one more", bytes([N_LIST_LOOKS]))
    for at, name in ((conf + 20, "RIGHT"), (conf + 28, "OK")):
        p, n = u32(at), u32(at + 4)
        patch(at, words(t.put(rd(p, 24 * n) + entry), n + 1), f"Custom Menu A: {name} opens Lens Info. Settings")

    # --- the two pages ---
    n = range(lay.LENSES)
    page(LIST_PAGE, "Lens list", label(list_title), [(ROW_LENS + i, label(title(i)), value(i)) for i in n],
         [record(ROW_LENS + i, GRP_SUBPAGE, EDIT_PAGE[0], sym["li_edit_cb"] + 4 * i) for i in n],
         [record(ROW_LENS + i, GRP_SUBPAGE, EDIT_PAGE[0], sym["li_sel_cb"] + 4 * i) for i in n])
    f = range(lay.FIELDS)
    opens = (KB_STATE, WHEEL_STATE, WHEEL_STATE, KB_STATE)   # Delete never opens its one
    keys = [record(ROW_FIELD + i, GRP_CONTROLLER, opens[i], sym["li_field_cb"] + 4 * i) for i in f]
    names = ("Lens Name", "Focal Length", "Aperture Value", "Delete")
    page(EDIT_PAGE, "Lens page", label(head), [(ROW_FIELD + i, t.text(names[i]), field(i)) for i in f], keys, keys)

    # --- the keyboard slot ---
    ks = find(STATES_CTL, N_STATES_CTL, 24, KB_STATE)
    if rd(ks, 24) != words(KB_STATE, 0x15, 3, 0x2C, 3, 0):
        raise RuntimeError("feature_lens_info: the keyboard slot is not as mapped")
    patch(KB_LOAD_IMM, words(sym["li_kb_load_cb"]), "Keyboard slot 3: text comes from the lens list", words(KB_LOAD_STOCK))
    patch(KB_DONE_IMM, words(sym["li_kb_done_cb"]), "Keyboard slot 3: END stores to the lens list", words(KB_DONE_STOCK))
    patch(KB_TITLE, words(*label(kb_title)), "Keyboard slot 3: title")

    # --- the number screen ---
    ws = find(STATES_CTL, N_STATES_CTL, 24, WHEEL_STATE)
    for i in range(N_STATES_CTL):
        st = STATES_CTL + 24 * i
        if u32(st + 12) == WHEEL_GUI or (u32(st + 4), u32(st + 8)) == (WHEEL_CLASS, WHEEL_SLOT):
            raise RuntimeError(f"feature_lens_info: the number screen's class or slot is used by state {u32(st):#x}")
    patch(ws, words(WHEEL_STATE, WHEEL_CLASS, WHEEL_SLOT, WHEEL_GUI, 0, 0), "Number screen: its state",
          words(WHEEL_STATE, 0x15, 2, 0x2C, 2, 0))
    patch(find(WHEEL_SLOTS, N_WHEEL_SLOTS, 8, WHEEL_SLOT) + 4, words(sym["li_wheel_open_cb"]), "Number screen: opens",
          words(WHEEL_SLOT_STOCK))
    if u32(find(GUI_CLASSES, N_GUI_CLASSES, 8, WHEEL_GUI) + 4) != WHEEL_GUI_FACTORY:
        raise RuntimeError("feature_lens_info: the number screen's GUI class is not as mapped")
    patch(WHEEL_GUI_DRAW, words(sym["li_wheel_draw_cb"]), "Number screen: hands over its data", words(WHEEL_GUI_DRAW_STOCK))
    patch(WHEEL_TITLE, words(t.put(words(*label(kb_title)))), "Number screen: title", words(WHEEL_TITLE_STOCK))
    patch(GROUP_ALLOC, struct.pack("<H", lay.GROUP_DATA + lay.WHEEL_DATA_SIZE), "Number screen: room for its widgets",
          struct.pack("<H", GROUP_ALLOC_STOCK))
    for at in GROUP_COUNTS:
        patch(at, bytes([lay.WIDGETS]), "Number screen: number of widgets", b"\x07")
    for off, stock, fn in GROUP_HOOKS:
        patch(GROUP_VTABLE + off, words(sym[fn]), f"Number screen: {fn[9:-3]}", words(stock))

    def widget(stock: int, size: int, kind: int, rect: int | None) -> int:
        d = bytearray(rd(stock, size))
        if struct.unpack_from("<H", d)[0] != kind:
            raise RuntimeError(f"feature_lens_info: no widget record at {stock:#x}")
        if rect is not None:
            d[4:8] = words(lay.RECT_AT + 16 * rect)
        return t.put(bytes(d))

    five, last = range(lay.DIGITS), 3        # the stock screen has four digits: the fifth is a second copy of the last
    row_of = lambda first, size, kind, rect: [widget(first + size * min(i, last), size, kind, rect + i) for i in five]
    images = lambda first, rect: row_of(first, 88, 0x8003, lay.DIGITS * rect)
    texts = 4 * lay.DIGITS
    widgets = [0, *images(DPI_BOX, 0), widget(DPI_BACK, 48, 0x105, None), *images(DPI_MARK, 0), *images(DPI_UP, 1),
               *images(DPI_DOWN, 2), *row_of(DPI_DIGIT, 92, 0x8010, 3 * lay.DIGITS),
               *(widget(DPI_DIGIT + 92 * i, 92, 0x8010, texts + i) for i in range(3))]
    assert len(widgets) == lay.WIDGETS
    struct.pack_into(f"<{lay.WIDGETS}I", t.data, widget_list - lay.TABLES_AT, *widgets)

    # --- photos: section 3 calls into section 4, which loads later and is longer than the stock one: check both ---
    gate = helpers["assemble_asm"](f"""
    .text
        movbu ({SECTION_LOADED:#x}),d0
        and  {SECTION4_BIT},d0
        beq  1f
        mov  ({lay.SIGN_AT:#x}),d0
        cmp  {lay.SIGN:#x},d0
        bne  1f
        jmp  HOOK
    1:  jmp  STOCK
    """, GATE[0], syms={"HOOK": sym["li_exif_hook"], "STOCK": EXIF_WRITE})
    if len(gate) > GATE[1] - GATE[0]:
        raise RuntimeError(f"feature_lens_info: gate too long ({len(gate)} B)")
    helpers["audit_mn10300_code"](gate, GATE[0], "feature_lens_info gate")
    edits.append({"kind": "0x100", "addr": f"0x{GATE[0]:08x}", "expect": "ff" * len(gate), "new": gate.hex(),
                  "why": f"Photo hook gate: only when section 4 and the lens list code are loaded ({len(gate)} B)"})
    for at, kind in zip(EXIF_CALLS, ("JPEG", "ORF")):
        call = lambda to: b"\xdd" + struct.pack("<i", to - at) + bytes([0xF0, 40])
        patch(at, call(GATE[0]), f"Photo hook: {kind} EXIF writer call goes through the gate", call(EXIF_WRITE))

    load_edits, load_sites, ext_ranges = lay.sec4_ext.load("feature_lens_info", helpers)
    edits += load_edits
    sites += load_sites

    if lay.TABLES_AT + len(t.data) > lay.STATE_AT:
        raise RuntimeError(f"feature_lens_info: tables too long ({len(t.data)} B)")
    blob = bytearray(lay.END - lay.CODE_AT)
    blob[: len(code)] = code
    at = lay.TABLES_AT - lay.CODE_AT
    blob[at : at + len(t.data)] = t.data
    blob[lay.SIGN_AT - lay.CODE_AT :] = words(lay.SIGN)
    if live:                                 # feature_osd keeps its switch in our block of the settings memory
        at = int(others["osd_link"], 16)
        if not lay.RECT_AT + 16 * lay.RECTS <= at <= lay.SIGN_AT - 8:
            raise RuntimeError("feature_lens_info: no room for feature_osd's link")
        blob[at - lay.CODE_AT : at - lay.CODE_AT + 8] = words(sym["_li_looks_words"], sym["_db_store"])
    edits.append({"kind": "0x100", "addr": f"0x{lay.CODE_AT:08x}", "expect": "ff" * len(blob), "new": bytes(blob).hex(),
                  "is_data": True, "why": f"Lens list: code ({len(code)} B), tables ({len(t.data)} B), zero-filled state"})
    keep = ("li_open_cb", "li_sel_cb", "li_edit_cb", "li_field_cb", "li_kb_load_cb", "li_kb_done_cb", "_li_kb_done",
            "li_wheel_open_cb", "li_wheel_draw_cb", "li_wheel_create_cb", "_li_dial",
            "li_exif_hook", "_li_exif", "_db_store", "_db_load", "_put_block",
            "_li_looks_words", "_li_store_looks_words")
    return {
        "name": "feature_lens_info",
        "edits": edits,
        "allowlisted_sites": sites,
        "ext_ranges": ext_ranges,
        "symbols": {"lens_state": hex(lay.STATE_AT), "lens_exif_gate": hex(GATE[0]), **{f"lens_{k}": hex(sym[k]) for k in keep if k in sym}},
    }
