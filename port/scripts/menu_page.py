"""Pages for the stock menu code, built from tables of our own that take the places of stock pages this camera never opens."""
from __future__ import annotations

import struct

# Stock tables (section 4)
CONFIGS, N_CONFIGS = 0x60D30DCC, 0x59      # 36 B: id, kind, list, L1 records, n, RIGHT records, n, OK records, n
LISTS, N_LISTS = 0x60D33B30, 70            # 12 B: list id, row ids, n
LISTS_2, N_LISTS_2 = 0x60D31D64, 16        # 12 B: key, list id (u16), n (u16), records: menus without a config
PAGES, N_PAGES = 0x60D73B30, 45            # 20 B: page id, rows, n, title pair, footer
STATES_SUB, N_STATES_SUB = 0x60D27A78, 61  # 24 B: page state, 0x16, config, 0x30, page id, 0
EMPTY_TEXT = 0x60D6D86C
TITLE_ICON = 0x00810004                    # second half of every page's title pair
GRP_SUBPAGE, GRP_CONTROLLER = 0xE, 0x8
ACCESSORY_CONFIG = 0x3E                    # the Accessory Port tab, which this camera does not show,
ACCESSORY_SUB = 0x28                       # and its page, which feature_lens_info replaces
OWN_CONFIGS = {0x28, 0x2A, 0x48}           # configs of pages that this port took over; their lists are free to use
FOOTER_PAGE = 0x18                         # the page whose key hints ours use


def words(*w: int) -> bytes:
    return struct.pack(f"<{len(w)}I", *w)


def label(addr: int) -> tuple[int, int]:
    return 5, addr  # kind 5: ASCII text at addr


def record(row: int, group: int, target: int, fn: int = 0, chooser: int = 0) -> bytes:
    """What a key does on a row. fn: 0, or a callback that returns 1 (handled) or 4 (open the target). chooser: 0, or a
    function that writes the group and the target to open."""
    return words(1, row, fn, group, target, chooser)


class Tables:
    """Bytes for the memory from `at` on, handed out in order."""

    def __init__(self, at: int) -> None:
        self.at = at
        self.data = bytearray()

    def put(self, b: bytes) -> int:
        self.data += bytes(-len(self.data) % 4)
        at = self.at + len(self.data)
        self.data += b
        return at

    def text(self, s: str) -> tuple[int, int]:
        assert len(s) <= 32 and s.isascii()
        return label(self.put(s.encode() + b"\0"))


class Menus:
    """Edits of stock data, each with the bytes it replaces."""

    def __init__(self, module: str, main_dec: bytes, base: int, tables: Tables) -> None:
        self.module, self.main, self.base, self.t = module, main_dec, base, tables
        self.edits: list[dict] = []
        self.sites: list[tuple[int, int]] = []

    def rd(self, a: int, n: int) -> bytes:
        return self.main[a - self.base : a - self.base + n]

    def u32(self, a: int) -> int:
        return struct.unpack("<I", self.rd(a, 4))[0]

    def patch(self, addr: int, new: bytes, why: str, expect: bytes | None = None) -> None:
        old = self.rd(addr, len(new))
        if expect is not None and old != expect:
            raise RuntimeError(f"{self.module}: {addr:#x} holds {old.hex()}, not {expect.hex()}")
        self.edits.append({"kind": "0x100", "addr": f"0x{addr:08x}", "expect": old.hex(), "new": new.hex(), "is_data": True,
                           "why": why})
        self.sites.append((addr, addr + len(new)))

    def find(self, table: int, n: int, stride: int, key: int) -> int:
        hits = [table + stride * i for i in range(n) if self.u32(table + stride * i) == key]
        if not hits:
            raise RuntimeError(f"{self.module}: no record {key:#x} in the table at {table:#x}")
        return hits[0]

    def page(self, ref: tuple[int, int, int, int], name: str, title_label: tuple[int, int],
             rows: list[tuple[int, tuple, int]], right: list[bytes], ok: list[bytes], was: tuple | None = None,
             from_list: int | None = None, shared: bool = False) -> int | None:
        """ref: state, config, list and page id of the stock page to replace; rows: (row id, label, address of the value text).
        was: for a page state that showed something else, the stock kind of its config, the config's list, and the last three
        words of its state record. Then the page is a new id that the stock table does not have: the address of its record is
        returned, and the module must hand it to the stock lookup.
        from_list: the config's stock list, if ref names another one. shared: another module's page fills the list, with as many
        rows; use the same row ids. A list or page id that no config or state names is NOT free: stock code swaps page 0x1A for
        0x1B, and a second table (LISTS_2) names lists too."""
        rd, u32, t, patch, find = self.rd, self.u32, self.t, self.patch, self.find
        state, config, lst, pg = ref
        st = find(STATES_SUB, N_STATES_SUB, 24, state)
        if rd(st, 24) != words(state, 0x16, config, *(was[2:] if was else (0x30, pg, 0))):
            raise RuntimeError(f"{self.module}: page state {state:#x} is not as mapped")
        if was:
            if any(u32(PAGES + 20 * i) == pg for i in range(N_PAGES)):
                raise RuntimeError(f"{self.module}: page {pg:#x} is a stock page")
            patch(st + 12, words(0x30, pg, 0), f"{name}: page")
        owners = {u32(CONFIGS + 36 * i) for i in range(N_CONFIGS) if u32(CONFIGS + 36 * i + 8) == lst}
        if any(u32(LISTS_2 + 12 * i + 4) & 0xFFFF == lst for i in range(N_LISTS_2)) or not owners <= OWN_CONFIGS:
            raise RuntimeError(f"{self.module}: list {lst:#x} is in use")
        for i in range(N_CONFIGS):       # nothing but the unused Accessory Port tab may open it
            c = CONFIGS + 36 * i
            for p, n in ((u32(c + 20), u32(c + 24)), (u32(c + 28), u32(c + 32))):
                for k in range(n):
                    if (u32(p + 24 * k + 12) == GRP_SUBPAGE and u32(p + 24 * k + 16) == state
                            and u32(c) not in (ACCESSORY_CONFIG, ACCESSORY_SUB)):
                        raise RuntimeError(f"{self.module}: page state {state:#x} is used by config {u32(c):#x}")
        le = find(LISTS, N_LISTS, 12, lst)
        if not shared:
            patch(le + 4, words(t.put(struct.pack(f"<{len(rows)}H", *(r[0] for r in rows))), len(rows)), f"{name}: row ids")
        recs = b"".join(words(i, *lb, t.put(words(0, *label(val))), 1, 0, EMPTY_TEXT, 0, 0) for i, lb, val in rows)
        footer = u32(find(PAGES, N_PAGES, 20, FOOTER_PAGE) + 16)
        body = words(t.put(recs), len(rows), t.put(words(*title_label, TITLE_ICON, EMPTY_TEXT)), footer)
        made = t.put(words(pg) + body) if was else patch(find(PAGES, N_PAGES, 20, pg) + 4, body, f"{name}: title and rows")
        ce = find(CONFIGS, N_CONFIGS, 36, config)
        if (u32(ce + 4), u32(ce + 8)) != (was[:2] if was else (3, from_list or lst)):
            raise RuntimeError(f"{self.module}: config {config:#x} is not as mapped")
        if was:
            patch(ce + 4, words(3, lst), f"{name}: kind and list")
        elif from_list:
            patch(ce + 8, words(lst), f"{name}: list")
        patch(ce + 12, words(0, 0, t.put(b"".join(right)), len(right), t.put(b"".join(ok)), len(ok)), f"{name}: keys")
        return made
