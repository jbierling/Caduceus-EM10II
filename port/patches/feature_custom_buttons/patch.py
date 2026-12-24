"""feature_custom_buttons: Remappable Delete button (SID 572 / CUSTOM8) under B. Button/Dial -> Button Function."""
from __future__ import annotations

import struct
from pathlib import Path

from module_layout import SectionTailAllocator

SEC4_TAIL_START = 0x60DA4E10
SEC4_TAIL_END = 0x60DA5000

DEL_HOOK_SITE = 0x60180526   # mov a3,d1; mov 0,a0; mov d2,d0 (f1dd900088)
DEL_POST_ADDR = 0x6018052B   # call appevent_post

KEY_POLL_SITE = 0x602E32B9   # call 0x6017f252,[d2,d3,a2],24 (dd99bfe9ffe018)
KEY_POLL_FN = 0x6017F252
KEY_POLL_RESUME = 0x602E32C0

BTN_MENU_NODE = 0x60D73C88   # +0x00 ptr -> 0x60d7243c, +0x04 cnt = 8
BTN_ROWS_STOCK = 0x60D7243C  # 8 x 36 B item descriptors
BTN_OPTS_STOCK = 0x60D70174  # 38 x 12 B options
BTN_COND_ZERO = 0x60D6D86C

BTN_ORDER_ENTRY = 0x60D33C98 # { u32 id=0x20, u32 ptr=0x60d33a10, u32 cnt=8 }
BTN_ORDER_STOCK = 0x60D33A10 # u16[8]: [47, 49, 571, 48, 53, 51, 158, 56]
BTN_ORDER_NEW = (47, 49, 571, 48, 572, 53, 51, 158, 56)

HELP_DEL_TITLE_PTRS = (0x60D78F48, 0x60D78F9C) # help[5] (key=9) & help[8] (key=11) title ptrs
HELP_DEL_TITLE_EXP = 0x60D789E0

SID_572 = 572
SID_SHUTTER = 793
VLIST_572_SOVF = 0x6038FB78 + 26 * 2  # stock 453 -> 774 (matches Fn1/Fn2/Fn3/REC)
INIT_572_DEFAULT = 0x6037C6C8         # stock 473 -> 2000 (Off)


def _pad4(data: bytes) -> bytes:
    rem = len(data) & 3
    return data if rem == 0 else data + b"\xff" * (4 - rem)


def _make_jmp_pad(assemble_asm, site: int, tgt: int, total_len: int) -> bytes:
    blob = assemble_asm("    .text\n    jmp TGT\n", site, syms={"TGT": tgt}, audit=False)
    if len(blob) != 5 or total_len < 5:
        raise RuntimeError(f"feature_custom_buttons: expected 5 B jmp at {site:#x}, got {len(blob)}")
    return blob + b"\xcb" * (total_len - 5)


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    boot_alloc = helpers["boot1_alloc"]
    sec2_alloc = helpers["sec2_alloc"]
    sec4_tail_alloc = helpers.setdefault(
        "sec4_tail_alloc", SectionTailAllocator(SEC4_TAIL_START, SEC4_TAIL_END, align=4)
    )

    edits: list[dict] = []
    allow: list[tuple[int, int]] = []

    def at(va: int, n: int) -> bytes:
        off = va - base
        return main_dec[off : off + n]

    def patch(va: int, new: bytes, why: str, expect: bytes | None = None) -> None:
        cur = at(va, len(new))
        if expect is not None and cur != expect:
            raise AssertionError(f"feature_custom_buttons: mismatch at {va:#x}: got {cur.hex()}, expected {expect.hex()}")
        edits.append({"kind": "0x100", "addr": f"0x{va:08x}", "expect": cur.hex(), "new": new.hex(), "why": why})
        allow.append((va, va + len(new)))

    def alloc_blob(alloc, name: str, data: bytes, why: str, align: int = 4) -> int:
        padded = _pad4(data)
        addr = alloc.allocate(name, len(padded), align=align)
        edits.append({
            "kind": "0x100",
            "addr": f"0x{addr:08x}",
            "expect": "ff" * len(padded),
            "new": padded.hex(),
            "why": f"feature_custom_buttons: {why}",
            "is_data": True,
        })
        return addr

    # ---- 1) Section 1 Delete remap + Section 2 held-key poll hooks ----
    del_at = boot_alloc.allocate("cb_del_code", 76, align=4)
    hold_at = sec2_alloc.allocate("cb_hold_code", 96, align=4)

    src = (Path(__file__).resolve().parent / "custom_buttons.s").read_text()
    secs, out_syms = helpers["assemble_multi_asm"](
        src,
        regions={
            ".text": (del_at, del_at + 76),
            ".text_hold": (hold_at, hold_at + 96),
        },
        syms={
            "DEL_POST": DEL_POST_ADDR,
            "KEY_POLL_FN": KEY_POLL_FN,
            "KEY_POLL_RESUME": KEY_POLL_RESUME,
        },
        audit=True,
    )
    for sec_at, sec_name, why in (
        (del_at, ".text", "Non-Play Delete -> CUSTOM8 (SID 572) AppEvent translator"),
        (hold_at, ".text_hold", "Held-key poll mirror (0x1225 -> physical Delete 0x0084)"),
    ):
        blob = secs[sec_name]
        edits.append({
            "kind": "0x100",
            "addr": f"0x{sec_at:08x}",
            "expect": "ff" * len(blob),
            "new": blob.hex(),
            "why": f"feature_custom_buttons: {why} ({len(blob)} B)",
        })

    asm = helpers["assemble_asm"]
    patch(DEL_HOOK_SITE, _make_jmp_pad(asm, DEL_HOOK_SITE, out_syms["del_fn_hook"], 5),
          "Hook ui_in.forward 0x60180526 -> del_fn_hook", expect=bytes.fromhex("f1dd900088"))
    patch(KEY_POLL_SITE, _make_jmp_pad(asm, KEY_POLL_SITE, out_syms["key_pressed_hook"], 7),
          "Hook held-key check 0x602e32b9 -> key_pressed_hook", expect=bytes.fromhex("dd99bfe9ffe018"))

    # ---- 2) SID 572 factory default -> 2000 (Off) + validator S-OVF consistency ----
    patch(INIT_572_DEFAULT, struct.pack("<I", 2000),
          "SID 572 factory default 473 -> 2000 (Off)", expect=struct.pack("<I", 473))
    if "feature_ir_swap" not in helpers.get("selected_modules", ()):
        patch(VLIST_572_SOVF, struct.pack("<H", 774),
              "SID 572 validator[26] 453 -> 774 (S-OVF)", expect=struct.pack("<H", 453))

    # ---- 3) Expand Button Function menu (0x60d7243c -> 9 rows, 0x60d33a10 -> 9 SIDs) ----
    syms = helpers.get("symbols", {})
    if "ir_btn_opts" in syms:
        opts_ptr = int(syms["ir_btn_opts"], 16)
        opts_cnt = int(syms["ir_btn_opts_n"], 16)
    else:
        opts_ptr = BTN_OPTS_STOCK
        opts_cnt = 38

    s_del_fn = alloc_blob(sec4_tail_alloc, "cb_del_label", b"Delete Function\x00", "Delete Function label string")
    help_title_at = alloc_blob(sec4_tail_alloc, "cb_del_help_title", struct.pack("<II", 5, s_del_fn),
                               "Delete Function help picker title")
    for title_va in HELP_DEL_TITLE_PTRS:
        patch(title_va, struct.pack("<I", help_title_at),
              f"{title_va:#x} title -> Delete Function",
              expect=struct.pack("<I", HELP_DEL_TITLE_EXP))

    stock_rows = [list(struct.unpack("<9I", at(BTN_ROWS_STOCK + i * 36, 36))) for i in range(8)]
    for row in stock_rows:
        if row[0] != 158:
            row[3] = opts_ptr
            row[4] = opts_cnt

    del_row = [SID_572, 5, s_del_fn, opts_ptr, opts_cnt, 0, BTN_COND_ZERO, 0, 0]
    # Insert right after (O) REC row (idx 2 -> index 3) in descriptor table
    rows_9 = stock_rows[:3] + [del_row] + stock_rows[3:]
    order = BTN_ORDER_NEW
    if "ms_row_label" in syms:             # feature_movie_s2: "Shutter in Video", the last row
        rows_9.append([SID_SHUTTER, 5, int(syms["ms_row_label"], 16), int(syms["ms_row_options"], 16), 2, 0, BTN_COND_ZERO, 0, 0])
        order += (SID_SHUTTER,)
    n = len(order)
    rows_blob = b"".join(struct.pack("<9I", *r) for r in rows_9)
    if "ms_rows_at" in syms:               # ten rows: in that module's part of the gap; the room for nine stays, so that no
        rows_at = int(syms["ms_rows_at"], 16)   # other code moves
        boot_alloc.allocate("cb_btn_rows9", 9 * 36, align=4)
        edits.append({"kind": "0x100", "addr": f"0x{rows_at:08x}", "expect": "ff" * len(rows_blob), "new": rows_blob.hex(),
                      "why": f"feature_custom_buttons: {n}-row Button Function table (with Delete)", "is_data": True})
    else:
        rows_at = alloc_blob(boot_alloc, "cb_btn_rows9", rows_blob, "9-row Button Function table (with Delete)")

    patch(BTN_MENU_NODE + 0, struct.pack("<I", rows_at),
          f"BTN_MENU_NODE ptr -> {n}-row table", expect=struct.pack("<I", BTN_ROWS_STOCK))
    patch(BTN_MENU_NODE + 4, struct.pack("<I", n),
          f"BTN_MENU_NODE cnt 8 -> {n}", expect=struct.pack("<I", 8))

    # Menu row ordering table 0x60d33c98 -> [47, 49, 571, 48, 572, 53, 51, 158, 56]
    assert at(BTN_ORDER_STOCK, 16) == struct.pack("<8H", 47, 49, 571, 48, 53, 51, 158, 56)
    order_at = alloc_blob(sec4_tail_alloc, "cb_btn_order9", struct.pack(f"<{n}H", *order),
                          f"{n}-SID Button Function display order (572 under 48)", align=2)
    patch(BTN_ORDER_ENTRY + 4, struct.pack("<I", order_at),
          f"BTN_ORDER_ENTRY ptr -> {n}-SID order", expect=struct.pack("<I", BTN_ORDER_STOCK))
    patch(BTN_ORDER_ENTRY + 8, struct.pack("<I", n),
          f"BTN_ORDER_ENTRY cnt 8 -> {n}", expect=struct.pack("<I", 8))

    return {
        "name": "feature_custom_buttons",
        "edits": edits,
        "allowlisted_sites": allow,
        "symbols": {
            "cb_del_fn_hook": hex(out_syms["del_fn_hook"]),
            "cb_key_pressed_hook": hex(out_syms["key_pressed_hook"]),
            "cb_btn_rows9": hex(rows_at),
            "cb_btn_order9": hex(order_at),
        },
    }
