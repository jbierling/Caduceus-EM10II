"""feature_aspect_pano: Selectable 65:24 (XPan) and 21:9 photo aspect ratios + LOOKS.BIN crop."""
from __future__ import annotations

import importlib.util
import struct
from pathlib import Path

HERE = Path(__file__).resolve().parent
_spec = importlib.util.spec_from_file_location("aspect_af_points", HERE / "af_points.py")
af_points = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(af_points)

# Section 3 aspect_table hook (crop / LV framing box)
HOOK_SITE = 0x605022EC
RESUME_ADDR = 0x605022F2

# Selectability & UI tables (Section 2 & Section 4)
VREC = 0x60391B1C
VLIST_STOCK = 0x6038F65A
VALUES_NEW = bytes([1, 3, 2, 4, 9, 6, 7])

MENU_DESC = 0x60D4F8EC
MENU_LIST_STOCK = 0x60D4F440

SUBMENU_DESC = 0x60D77CDC
SUB_NAMES_STOCK = 0x60D7789C
SUB_RAW_STOCK = 0x60D778E4
SUB_L_STOCK = 0x60D77948
SUB_COND_ZERO = 0x60D77870
SUB_STR_RAW = 0x60D778D8
SUB_MID_KEYS = [(13, 0x60D779B8), (11, 0x60D77A28), (3, 0x60D77A98), (8, 0x60D77B04)]
SUB_SML_KEYS = [(7, 0x60D77B6C), (6, 0x60D77BD4), (5, 0x60D77C38)]

SCP_REC = 0x60D4C53C
SCP_A_STOCK, SCP_B_STOCK = 0x60D4B15C, 0x60D4B198
ROW15_REC = 0x60D441DC
ROW15_A_STOCK, ROW15_B_STOCK = 0x60D41C24, 0x60D41C60

# SCP Grid / LV Info state-indexed 0x0502 image widgets (count byte at +1, arr at +4, zero u16[n] at +8)
SCP_GRID_WIDGETS = [
    ("GRID_1", 0x60C6B950, 0x60C6B3F0),
    ("GRID_2", 0x60C6CE0C, 0x60C6C2BC),
    ("GRID_3", 0x60C95D48, 0x60C930C8),
    ("GRID_4", 0x60CE3EDC, 0x60CE2B88),
    ("GRID_5", 0x60CA5E78, 0x60CA3098),
]
# Extra keyed {id, rid} widgets (ptrA, ptrB, u32 count=5 at +8)
SCP_KEYED_WIDGETS = [
    ("KEYED_1", 0x60DA10A4, 0x60DA0F70, 0x60DA0F98),
    ("KEYED_2", 0x60DA1C7C, 0x60DA1AC0, 0x60DA1AE8),
]
# State mappers read by SCP Grid / LV Info
ST_D45FF0_SITES = [(0x60A01076, 0x60A0107A, 0x60D45FF0), (0x60A05F9E, 0x60A05FA2, 0x60D485BC)]
ST_D45A_TABLES = [(0x60A00EFD, 0x60D45A40), (0x60A00F07, 0x60D45A68), (0x60A00EF2, 0x60D45A90)]
LV2_TABLES = [
    (0x60A23ED0, 0x60D59614), (0x60A23ED6, 0x60D597E8),
    (0x60A23EEE, 0x60D595D8), (0x60A23EF4, 0x60D597AC),
    (0x60A23EFC, 0x60D59650), (0x60A23F02, 0x60D59824),
]

# osd_bitmap_get hook in Section 4 (handles custom RIDs 0x7E00..0x7E03)
BITMAP_GET_SITE = 0x60946516
RID0 = 0x7E00
GEO = {"A": (50, 38, 4, 6, 42, 26, 5), "B": (64, 48, 5, 8, 54, 33, 7)}
A_BOX = 0x16
B_GRAD = ((3, 0x70), (5, 0x6F), (8, 0x6E), (12, 0x6D), (16, 0x66), (22, 0x5C), (27, 0x5D), (29, 0x65), (33, 0x67))
DIGIT = 0x10
TILE_PIX = {"A": {"#": 0x00, "=": 0x18, "+": 0x17}, "B": {"#": DIGIT, "=": DIGIT, "+": 0x5A}}

# Pixel-size %dx%d readout (Section 4)
RD_IDS_STOCK = 0x60D8B264
RD_ROWS_STOCK = 0x60D8B26E
RD_SIZE_KEYS = (0, 13, 11, 8, 7, 6, 5, 3, 20)

# Ratio switch at 0x6074a2ec (case 6 -> 65:24, case 7 -> 21:9)
RATIO_ID6 = (0x6074A326, "800742188006ca1c", "804142188018ca1c")
RATIO_ID7 = (0x6074A32E, "8006ca04", "8015cae6")

# 8 x 640-class switches (name, jt_base, width_in_stack, w_reg, h_reg, join_addr)
SWITCHES_640 = [
    ("S1", 0x60B1AF9C, 40, "d0", "d0", 0x60763FB8),
    ("S2", 0x60B1AFC4, 40, "d0", "d0", 0x60764197),
    ("S3", 0x60B1AFEC, 36, "d0", "d0", 0x6076450B),
    ("S4", 0x60B1C4AC, None, "d2", "d3", 0x607694C8),
    ("S5", 0x60B1C4D4, None, "d3", "d2", 0x6076959B),
    ("S6", 0x60B25388, None, "d1", "d0", 0x60777E19),
    ("S7", 0x60B25890, None, "d0", "d1", 0x60779C2B),
    ("S8", 0x60B6D740, None, "a0", "d2", 0x60846E2C),
]

T32_SCAN = (0x60B931C8, 0x60B93B00)
T16_SCAN = (0x60B21F18, 0x60B22420)
ROW_6B_TABLE = 0x605D46EC


def _align16(v: float) -> int:
    return int((v + 8.0) // 16) * 16


def _aspect_dims(w: int, aspect_id: int) -> tuple[int, int]:
    num, den = (24, 65) if aspect_id == 6 else (9, 21)
    return w, _align16(w * num / den)


def _load_tiles() -> dict[str, list[str]]:
    bands: dict[str, list[str]] = {}
    cur = None
    for line in (HERE / "tiles.txt").read_text().splitlines():
        line = line.strip()
        if not line or line.startswith("# "):
            continue
        if line.startswith("[") and line.endswith("]"):
            cur = line[1:-1]
            bands[cur] = []
        elif cur is not None:
            bands[cur].append(line)
    return bands


def _packbits_row(px: list[int]) -> bytes:
    px = list(px)
    while px and px[-1] == 0:
        px.pop()
    out, lit, i = b"", b"", 0

    def flush():
        nonlocal out, lit
        if lit:
            out += bytes([len(lit)]) + lit
            lit = b""

    while i < len(px):
        j = i
        while j < len(px) and px[j] == px[i] and j - i < 127:
            j += 1
        n = j - i
        if n >= 3 or (n == 2 and not lit):
            flush()
            out += bytes([0x80 | n, px[i]])
        else:
            lit += bytes(px[i:j])
            assert len(lit) < 128
        i = j
    flush()
    out += b"\x00"
    return out


def _icon_rows(key: str, band: list[str]) -> list[bytes]:
    w, h, bx, by, bw, bh, ty = GEO[key[0]]
    assert len(band) and all(len(r) == bw for r in band)
    out = []
    for y in range(h):
        r = y - by
        if not 0 <= r < bh:
            out.append(_packbits_row([]))
            continue
        c = A_BOX if key[0] == "A" else next(v for lim, v in B_GRAD if r < lim)
        px = [0] * bx + [c] * bw + [0] * (w - bx - bw)
        if r in (0, bh - 1):
            px[bx] = px[bx + bw - 1] = 0
        if 0 <= r - ty < len(band):
            for x, ch in enumerate(band[r - ty]):
                if ch != ".":
                    px[bx + x] = TILE_PIX[key[0]][ch]
        out.append(_packbits_row(px))
    return out


def _build_packbits_icons(alloc) -> tuple[int, list[dict]]:
    bands = _load_tiles()
    keys = ("A6", "A7", "B6", "B7")
    rows = {k: _icon_rows(k, bands[k]) for k in keys}
    unique_rows = sorted({b for r in rows.values() for b in r}, key=lambda b: (-len(b), b))

    # Layout inside a single cave allocation: [ptrs (16B)] [hdrs (96B)] [row_offs (176+B)] [pool]
    off_tables = 16 + 96
    row_offs_len = sum(2 * len(rows[k]) for k in keys)
    pool_off = off_tables + row_offs_len
    pool_bytes = bytearray()
    place_off: dict[bytes, int] = {}
    for b in unique_rows:
        place_off[b] = pool_off + len(pool_bytes)
        pool_bytes += b

    total_len = pool_off + len(pool_bytes)
    padded_len = (total_len + 3) & ~3
    base_at = alloc.allocate("aspect_bmp_data", padded_len, align=4)

    buf = bytearray(padded_len)
    t_off = off_tables
    for i, k in enumerate(keys):
        w, h = GEO[k[0]][:2]
        hdr_at = base_at + 16 + 24 * i
        t_at = base_at + t_off
        struct.pack_into("<I", buf, 4 * i, hdr_at)
        struct.pack_into("<HHHHHHIII", buf, 16 + 24 * i, 10, w, h, 8, 1, 0,
                         2 * len(rows[k]) + sum(map(len, set(rows[k]))), t_at, 0)
        for j, b in enumerate(rows[k]):
            struct.pack_into("<H", buf, t_off + 2 * j, (base_at + place_off[b]) - t_at)
        t_off += 2 * len(rows[k])
    buf[pool_off : pool_off + len(pool_bytes)] = pool_bytes

    edit = {
        "kind": "0x100",
        "addr": f"0x{base_at:08x}",
        "expect": "ff" * len(buf),
        "new": bytes(buf).hex(),
        "why": f"PackBits fmt=10 65:24 & 21:9 cell/strip bitmaps ({len(buf)} B)",
    }
    return base_at, [edit]


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    alloc = helpers["boot1_alloc"]

    def at(addr: int, n: int) -> bytes:
        return bytes(main_dec[addr - base : addr - base + n])

    def u16(addr: int) -> int:
        return struct.unpack_from("<H", main_dec, addr - base)[0]

    def u32(addr: int) -> int:
        return struct.unpack_from("<I", main_dec, addr - base)[0]

    edits: list[dict] = []
    allow: list[tuple[int, int]] = []

    def patch(addr: int, new: bytes, why: str, expect: bytes | None = None, *, is_allow: bool = True):
        exp = at(addr, len(new)) if expect is None else expect
        if at(addr, len(exp)) != exp:
            raise RuntimeError(f"feature_aspect_pano: {why}: stock mismatch at {addr:#x}")
        if exp == new:
            return
        edits.append({"kind": "0x100", "addr": f"0x{addr:08x}", "expect": exp.hex(), "new": new.hex(),
                      "why": f"feature_aspect_pano: {why}"})
        if is_allow:
            allow.append((addr, addr + len(new)))

    def alloc_blob(name: str, blob: bytes, why: str, align: int = 4) -> int:
        padded = blob + b"\xff" * ((-len(blob)) % 4)
        addr = alloc.allocate(name, len(padded), align=align)
        edits.append({"kind": "0x100", "addr": f"0x{addr:08x}", "expect": "ff" * len(padded),
                      "new": padded.hex(), "why": f"feature_aspect_pano: {why}"})
        return addr

    # ---- 1) Selectability: VREC 270, MENU_DESC, SUBMENU_DESC, SCP_REC, ROW15 ----
    assert (u16(VREC), u16(VREC + 2), u32(VREC + 4), u16(VREC + 12)) == (270, 0x80, VLIST_STOCK, 5)
    vlist_at = alloc_blob("aspect_vlist", VALUES_NEW, "VREC sid 270 values [1,3,2,4,9,6,7]")
    patch(VREC + 4, struct.pack("<I", vlist_at), "sid 270 list -> [1,3,2,4,9,6,7]")
    patch(VREC + 12, b"\x07", "sid 270 count 5 -> 7")

    # Shared ASCII strings ("65:24", "21:9", and WxH dimension strings)
    str_pool = bytearray()
    str_map: dict[str, int] = {}

    def intern_str(s: str) -> int:
        if s not in str_map:
            str_map[s] = len(str_pool)
            str_pool.extend(s.encode("ascii") + b"\x00")
        return str_map[s]

    intern_str("65:24")
    intern_str("21:9")
    for w in (4608, 3200, 2560, 1920, 1600, 1280, 1024, 640):
        for aid in (6, 7):
            sw, sh = _aspect_dims(w, aid)
            intern_str(f"{sw}x{sh}")
    str_base = alloc_blob("aspect_ui_strs", bytes(str_pool), "Aspect UI strings (65:24, 21:9, WxH)")
    sptr = {s: str_base + off for s, off in str_map.items()}

    # Shooting Menu 1 list (type 5 uses inline ASCII ptr)
    assert u32(MENU_DESC) == 0x0005010E and u32(MENU_DESC + 4) == MENU_LIST_STOCK
    menu_rows = (at(MENU_LIST_STOCK, 5 * 12)
                 + struct.pack("<IHHI", 6, 5, 0, sptr["65:24"])
                 + struct.pack("<IHHI", 7, 5, 0, sptr["21:9"]))
    menu_list_at = alloc_blob("aspect_menu_list", menu_rows, "Shooting Menu 1 Aspect 7-item list")
    patch(MENU_DESC + 2, struct.pack("<H", 7), "MENU_DESC count 5 -> 7")
    patch(MENU_DESC + 4, struct.pack("<I", menu_list_at), "MENU_DESC list -> 7-item list")

    # Image Aspect submenu (0x60d77cdc)
    assert u16(SUBMENU_DESC + 2) == 5 and u32(SUBMENU_DESC + 24) == SUB_NAMES_STOCK
    sub_names = (at(SUB_NAMES_STOCK, 5 * 12)
                 + struct.pack("<IHHI", 6, 5, 0, sptr["65:24"])
                 + struct.pack("<IHHI", 7, 5, 0, sptr["21:9"]))
    sub_raw = (at(SUB_RAW_STOCK, 5 * 12)
               + struct.pack("<III", 6, 5, SUB_STR_RAW)
               + struct.pack("<III", 7, 5, SUB_STR_RAW))
    sub_l = (at(SUB_L_STOCK, 5 * 12)
             + struct.pack("<III", 6, 5, sptr["4608x1696"])
             + struct.pack("<III", 7, 5, sptr["4608x1968"]))
    sub_names_at = alloc_blob("aspect_sub_names", sub_names, "Submenu aspect names")
    sub_raw_at = alloc_blob("aspect_sub_raw", sub_raw, "Submenu RAW dims")
    sub_l_at = alloc_blob("aspect_sub_l", sub_l, "Submenu L dims")

    def build_keylist(keys_stocks: list[tuple[int, int]], label: str) -> int:
        kl_blob = bytearray()
        ptrs = []
        for k, stock_sub in keys_stocks:
            w43 = u32(stock_sub + 8)  # row 0 char* "WxH" -> extract W from key's 4:3/16:9 stock width
            w_num = int(main_dec[w43 - base : w43 - base + 12].split(b"x", 1)[0].decode("ascii"))
            w169_ptr = u32(stock_sub + 2 * 12 + 8)
            w169 = int(main_dec[w169_ptr - base : w169_ptr - base + 12].split(b"x", 1)[0].decode("ascii"))
            w_use = max(w_num, w169)
            sw6, sh6 = _aspect_dims(w_use, 6)
            sw7, sh7 = _aspect_dims(w_use, 7)
            sub_blob = (at(stock_sub, 5 * 12)
                        + struct.pack("<III", 6, 5, sptr[f"{sw6}x{sh6}"])
                        + struct.pack("<III", 7, 5, sptr[f"{sw7}x{sh7}"]))
            sub_at = alloc_blob(f"aspect_sub_k{k}", sub_blob, f"Submenu key={k} 7-aspect table")
            kl_blob += struct.pack("<II", k, sub_at)
        return alloc_blob(f"aspect_kl_{label}", bytes(kl_blob), f"Submenu {label} key list")

    mid_kl_at = build_keylist(SUB_MID_KEYS, "mid")
    sml_kl_at = build_keylist(SUB_SML_KEYS, "sml")
    patch(SUBMENU_DESC + 2, struct.pack("<H", 7), "SUBMENU_DESC count 5 -> 7")
    patch(SUBMENU_DESC + 24, struct.pack("<I", sub_names_at), "SUBMENU_DESC +24 names")
    patch(SUBMENU_DESC + 28, struct.pack("<I", sub_raw_at), "SUBMENU_DESC +28 RAW")
    patch(SUBMENU_DESC + 32, struct.pack("<I", sub_l_at), "SUBMENU_DESC +32 L")
    patch(SUBMENU_DESC + 40, struct.pack("<I", mid_kl_at), "SUBMENU_DESC +40 Middle keylist")
    patch(SUBMENU_DESC + 44, struct.pack("<I", sml_kl_at), "SUBMENU_DESC +44 Small keylist")

    af_syms, af_edits = af_points.build(at, u16, u32, patch, helpers)

    # ---- 2) SCP / Live Control PackBits bitmaps & osd_bitmap_get hook ----
    ptrs_at, bmp_edits = _build_packbits_icons(alloc)
    edits.extend(bmp_edits)

    for tag, rec, stock_a, stock_b, off_cnt, off_a, off_b in (
        ("SCP", SCP_REC, SCP_A_STOCK, SCP_B_STOCK, 2, 4, 8),
        ("ROW15", ROW15_REC, ROW15_A_STOCK, ROW15_B_STOCK, 12, 4, 8),
    ):
        cond_a = u32(stock_a + 8)
        cond_b = u32(stock_b + 8)
        a_new = (at(stock_a, 5 * 12)
                 + struct.pack("<IHHI", 6, 3, RID0 + 0, cond_a)
                 + struct.pack("<IHHI", 7, 3, RID0 + 1, cond_a))
        b_new = (at(stock_b, 5 * 12)
                 + struct.pack("<IHHI", 6, 3, RID0 + 2, cond_b)
                 + struct.pack("<IHHI", 7, 3, RID0 + 3, cond_b))
        a_at = alloc_blob(f"aspect_{tag.lower()}_a", a_new, f"{tag} A cell icons")
        b_at = alloc_blob(f"aspect_{tag.lower()}_b", b_new, f"{tag} B strip icons")
        patch(rec + off_cnt, struct.pack("<H", 7), f"{tag} count 5 -> 7")
        patch(rec + off_a, struct.pack("<I", a_at), f"{tag} A ptr")
        patch(rec + off_b, struct.pack("<I", b_at), f"{tag} B ptr")

    # Extend SCP Grid & LV Info 0x0502 image widgets and state mappers
    zero_u16_7 = alloc_blob("aspect_grid_z7", b"\x00" * 16, "zero u16[7] style array")
    for wname, rec, stock_arr in SCP_GRID_WIDGETS:
        assert u32(rec) == 0x00000502 and u32(rec + 4) == stock_arr
        arr7 = (at(stock_arr, 5 * 16)
                + struct.pack("<4I", 0xFFFF, 7, 7, RID0 + 0)
                + struct.pack("<4I", 0xFFFF, 7, 7, RID0 + 1))
        arr7_at = alloc_blob(f"aspect_{wname.lower()}_imgs", arr7, f"{wname} 7-state cell icons")
        patch(rec + 1, b"\x07", f"{wname} count 5 -> 7")
        patch(rec + 4, struct.pack("<I", arr7_at), f"{wname} imgs -> 7-state")
        patch(rec + 8, struct.pack("<I", zero_u16_7), f"{wname} +8 -> zero u16[7]")

    for kname, rec, ptr_a, ptr_b in SCP_KEYED_WIDGETS:
        assert u32(rec) == ptr_a and u32(rec + 4) == ptr_b and u32(rec + 8) == 5
        ka = at(ptr_a, 5 * 8) + struct.pack("<IIII", 6, RID0 + 0, 7, RID0 + 1)
        kb = at(ptr_b, 5 * 8) + struct.pack("<IIII", 6, RID0 + 2, 7, RID0 + 3)
        ka_at = alloc_blob(f"aspect_{kname.lower()}_a", ka, f"{kname} A 7-pair RIDs")
        kb_at = alloc_blob(f"aspect_{kname.lower()}_b", kb, f"{kname} B 7-pair RIDs")
        patch(rec + 0, struct.pack("<I", ka_at), f"{kname} A ptr")
        patch(rec + 4, struct.pack("<I", kb_at), f"{kname} B ptr")
        patch(rec + 8, struct.pack("<I", 7), f"{kname} count 5 -> 7")

    # 0x60a22dc0 (LV #1 & SCP Grid primary mapper)
    lv1_a_at = alloc_blob("aspect_lv1_a", at(0x60D58474, 5 * 8) + struct.pack("<4I", 6, 7, 7, 8), "LV1 primary states")
    lv1_b_at = alloc_blob("aspect_lv1_b", at(0x60D5849C, 5 * 8) + struct.pack("<4I", 6, 5, 7, 6), "LV1 SCP Grid index states")
    patch(0x60A22DD1, struct.pack("<I", lv1_a_at), "LV1 k=0 a3 -> 7 entries")
    patch(0x60A22DDA, struct.pack("<I", lv1_b_at), "LV1 k=0 d0 -> 7 entries")
    patch(0x60A22DD5, bytes.fromhex("8a07"), "LV1 k=0 count 5 -> 7")
    patch(0x60A22E02, struct.pack("<I", lv1_a_at + 8), "LV1 k=1 a3 -> +8 (6 entries)")
    patch(0x60A22E0B, struct.pack("<I", lv1_b_at + 8), "LV1 k=1 d0 -> +8 (6 entries)")
    patch(0x60A22E06, bytes.fromhex("8a06"), "LV1 k=1 count 4 -> 6")

    # 0x60a01074 / 0x60a05f9c / 0x60a00e80 state lookups
    for lit_site, cnt_site, stock_st in ST_D45FF0_SITES:
        st7 = at(stock_st, 5 * 8) + struct.pack("<4I", 6, 7, 7, 8)
        st7_at = alloc_blob(f"aspect_st_{lit_site:x}", st7, f"state table {stock_st:#x} -> 7 entries")
        patch(lit_site, struct.pack("<I", st7_at), f"{lit_site:#x} state table")
        patch(cnt_site, bytes.fromhex("8507"), f"{cnt_site:#x} mov 5,d1 -> mov 7,d1")

    for lit_site, stock_st in ST_D45A_TABLES:
        row3_val = u32(stock_st + 12)  # use id=3 (16:9) state for id=6 & id=7
        st7 = at(stock_st, 5 * 8) + struct.pack("<4I", 6, row3_val, 7, row3_val)
        st7_at = alloc_blob(f"aspect_d45a_{lit_site:x}", st7, f"0x60a00e80 table {stock_st:#x} -> 7")
        patch(lit_site, struct.pack("<I", st7_at), f"{lit_site:#x} 7-entry table")
    patch(0x60A00F12, bytes.fromhex("8507"), "0x60a00f12 mov 5,d1 -> mov 7,d1")

    # 0x60a23f18 (LV #2)
    for lit_site, stock_tbl in LV2_TABLES:
        row3 = at(stock_tbl + 2 * 12, 12)
        t7 = at(stock_tbl, 5 * 12) + struct.pack("<I", 6) + row3[4:] + struct.pack("<I", 7) + row3[4:]
        t7_at = alloc_blob(f"aspect_lv2_{lit_site:x}", t7, f"LV2 table {stock_tbl:#x} -> 7")
        patch(lit_site, struct.pack("<I", t7_at), f"{lit_site:#x} LV2 7-entry table")
    patch(0x60A23F46, bytes.fromhex("b507"), "0x60a23f46 cmp 5,a1 -> cmp 7,a1")

    # Replace hardcoded 36B state->index switch at 0x609b55f8 & 0x609a1640 to include states 7->5, 8->6
    lv_sw_stock = bytes.fromhex("a002c822a004c810a006c810a005c810a003c810ca108a01ca0c8a02ca088a03ca048a04")
    lv_sw_at = alloc.allocate("aspect_lv_sel_sw", 96, align=4)
    lv_sw_src = (
        "    .text\n"
        "    .global _start\n"
        "    .global lv_sel_s0\n"
        "    .global lv_sel_s1\n"
        "_start:\n"
        "lv_sel_map:\n"
        "    cmp   2,d0\n"
        "    beq   .L0\n"
        "    cmp   4,d0\n"
        "    beq   .L1\n"
        "    cmp   6,d0\n"
        "    beq   .L2\n"
        "    cmp   5,d0\n"
        "    beq   .L3\n"
        "    cmp   3,d0\n"
        "    beq   .L4\n"
        "    cmp   7,d0\n"
        "    beq   .L5\n"
        "    cmp   8,d0\n"
        "    beq   .L6\n"
        ".L0: mov 0,d2\n"
        "    retf [],0\n"
        ".L1: mov 1,d2\n"
        "    retf [],0\n"
        ".L2: mov 2,d2\n"
        "    retf [],0\n"
        ".L3: mov 3,d2\n"
        "    retf [],0\n"
        ".L4: mov 4,d2\n"
        "    retf [],0\n"
        ".L5: mov 5,d2\n"
        "    retf [],0\n"
        ".L6: mov 6,d2\n"
        "    retf [],0\n"
        "lv_sel_s0:\n"
        "    call  lv_sel_map,[],0\n"
        "    jmp   EXIT0\n"
        "lv_sel_s1:\n"
        "    call  lv_sel_map,[],0\n"
        "    jmp   EXIT1\n"
    )
    lv_sw_secs, lv_sw_syms = helpers["assemble_multi_asm"](
        lv_sw_src,
        regions={".text": (lv_sw_at, lv_sw_at + 96)},
        syms={"EXIT0": 0x609B561C, "EXIT1": 0x609A1664},
        audit=True,
    )
    edits.append({
        "kind": "0x100",
        "addr": f"0x{lv_sw_at:08x}",
        "expect": "ff" * len(lv_sw_secs[".text"]),
        "new": lv_sw_secs[".text"].hex(),
        "why": f"feature_aspect_pano: SCP Grid 7-state switch mapper ({len(lv_sw_secs['.text'])} B)",
    })
    for idx, site in enumerate((0x609B55F8, 0x609A1640)):
        jmp_b = helpers["assemble_asm"](f"    .text\n    jmp TGT\n", site, syms={"TGT": lv_sw_syms[f"lv_sel_s{idx}"]}, audit=False)
        assert len(jmp_b) == 5
        patch(site, jmp_b + b"\xcb" * (36 - 5), f"SCP Grid aspect switch {site:#x} -> 7 states", expect=lv_sw_stock)

    # feature_precap, when it is in the build, has the next numbers (0x7E04..0x7E07: its drive mode)
    precap_ptrs = helpers["symbols"].get("precap_pictures")
    bmp_stub_at = alloc.allocate("aspect_bmp_stub", 64, align=4)
    bmp_src = (
        "    .text\n"
        "    .global _start\n"
        "_start:\n"
        "    exthu d0\n"
        "    cmp   0x7E00,d0\n"
        "    bcs   .Lstock\n"
        "    cmp   0x7E04,d0\n"
        f"    bcc   {'.Lprecap' if precap_ptrs else '.Lstock'}\n"
        "    add   -0x7E00,d0\n"
        "    asl2  d0\n"
        "    mov   PTRS_AT,a0\n"
        "    add   d0,a0\n"
        "    retf  [],0\n"
        + ("" if not precap_ptrs else
           ".Lprecap:\n"
           "    cmp   0x7E08,d0\n"
           "    bcc   .Lstock\n"
           "    add   -0x7E04,d0\n"
           "    asl2  d0\n"
           "    mov   PRECAP_PTRS,a0\n"
           "    add   d0,a0\n"
           "    retf  [],0\n")
        + ".Lstock:\n"
        "    jmp   AF_SYMBOL\n"
    )
    bmp_secs, _ = helpers["assemble_multi_asm"](
        bmp_src,
        regions={".text": (bmp_stub_at, bmp_stub_at + 64)},
        syms={"PTRS_AT": ptrs_at, "PRECAP_PTRS": int(str(precap_ptrs or 0), 0), "AF_SYMBOL": af_syms["af_symbol"]},
        audit=True,
    )
    edits.append({
        "kind": "0x100",
        "addr": f"0x{bmp_stub_at:08x}",
        "expect": "ff" * len(bmp_secs[".text"]),
        "new": bmp_secs[".text"].hex(),
        "why": f"feature_aspect_pano: osd_bitmap_get RID 0x7E00..0x7E03 resolver ({len(bmp_secs['.text'])} B)",
    })
    bmp_exp = bytes.fromhex("fca0143d5f61")
    bmp_jmp = helpers["assemble_asm"]("    .text\n    jmp TGT\n    nop\n", BITMAP_GET_SITE, syms={"TGT": bmp_stub_at}, audit=False)
    assert len(bmp_jmp) == 6
    patch(BITMAP_GET_SITE, bmp_jmp, "hook osd_bitmap_get for RID 0x7E00..0x7E03", expect=bmp_exp)

    # ---- 3) %dx%d readout table 0x60d8b264 / 0x60d8b26e + 0x60a76dc7 ----
    assert [u16(RD_IDS_STOCK + 2 * i) for i in range(5)] == [1, 3, 2, 4, 9]
    rd_ids_at = alloc_blob("aspect_rd_ids", struct.pack("<7H", 1, 3, 2, 4, 9, 6, 7), "Readout aspect IDs [1,3,2,4,9,6,7]")
    rd_rows = bytearray()
    for r in range(9):
        va = RD_ROWS_STOCK + r * 22
        key = u16(va)
        assert key == RD_SIZE_KEYS[r]
        ws = [u16(va + 2 + 2 * i) for i in range(5)]
        hs = [u16(va + 12 + 2 * i) for i in range(5)]
        w_use = max(ws[0], ws[1])  # max(4:3, 16:9)
        w6, h6 = _aspect_dims(w_use, 6)
        w7, h7 = _aspect_dims(w_use, 7)
        rd_rows += struct.pack("<15H", key, *ws, w6, w7, *hs, h6, h7)
    rd_rows_at = alloc_blob("aspect_rd_rows", bytes(rd_rows), "Readout 9 x 30B pixel size rows")

    patch(0x60A76DF9, struct.pack("<I", rd_rows_at), "readout RD_ROWS ptr")
    patch(0x60A76E08, struct.pack("<I", rd_ids_at), "readout RD_IDS ptr")
    patch(0x60A76E18, bytes.fromhex("2110"), "readout add 12,a1 -> add 16,a1")
    patch(0x60A76E27, bytes.fromhex("aa07"), "readout cmp 5,d2 -> cmp 7,d2")
    patch(0x60A76E2D, bytes.fromhex("211e"), "readout add 22,a1 -> add 30,a1")

    # ---- 4) Capture size tables (T32, T16_8B, ROW_6B_TABLE) & ratio/640 switches ----
    for off in range(T32_SCAN[0] - base, T32_SCAN[1] - base, 4):
        if off + 108 > len(main_dec):
            break
        rows = [struct.unpack_from("<III", main_dec, off + 12 * i) for i in range(9)]
        if [r[0] for r in rows] != [1, 2, 3, 4, 5, 6, 7, 8, 9]:
            continue
        if rows[1][1] == 0 or (rows[0][1:] == rows[2][1:] == rows[5][1:]):
            continue  # skip 3648x2736 zeroed stubs and uniform 1920x1080 table
        w_use = max(rows[0][1], rows[2][1])
        for aid in (6, 7):
            nw, nh = _aspect_dims(w_use, aid)
            patch(base + off + 12 * (aid - 1), struct.pack("<III", aid, nw, nh),
                  f"T32@{base+off:#x} id={aid} -> {nw}x{nh}")

    for off in range(T16_SCAN[0] - base, T16_SCAN[1] - base, 2):
        if off + 72 > len(main_dec):
            break
        rows = [struct.unpack_from("<HHHH", main_dec, off + 8 * i) for i in range(9)]
        if [r[0] for r in rows] != [1, 2, 3, 4, 5, 6, 7, 8, 9]:
            continue
        if rows[1][2] == 0 or (rows[0][2:] == rows[2][2:] == rows[5][2:]):
            continue
        w_use = max(rows[0][2], rows[2][2])
        for aid in (6, 7):
            nw, nh = _aspect_dims(w_use, aid)
            patch(base + off + 8 * (aid - 1), struct.pack("<HHHH", aid, 0, nw, nh),
                  f"T16@{base+off:#x} id={aid} -> {nw}x{nh}")

    # 0x605d46ec rows 6 & 7 ({u16 w, u16 h, u8 ratioW, u8 ratioH})
    for aid, rw, rh, r_pair in ((6, 4608, 1696, (65, 24)), (7, 4608, 1968, (21, 9))):
        exp = struct.pack("<HHBB", 4032 if aid == 6 else 4144, 3456, 7 if aid == 6 else 6, 6 if aid == 6 else 5)
        patch(ROW_6B_TABLE + 6 * aid, struct.pack("<HHBB", rw, rh, *r_pair),
              f"0x605d46ec[{aid}] -> {rw}x{rh} ({r_pair[0]}:{r_pair[1]})", expect=exp)

    # Secondary 6B u16whcode tables: 3328-width sensor crop (0x605f8f18) & 9216-width hi-res (0x605f90f0)
    for tbl, w_base, exp6, exp7 in (
        (0x605F8F18, 3328, bytes.fromhex("000d240b0706"), bytes.fromhex("000de2080605")),
        (0x605F90F0, 9216, bytes.fromhex("801f001b0706"), bytes.fromhex("6620001b0605")),
    ):
        for aid, r_pair, exp in ((6, (65, 24), exp6), (7, (21, 9), exp7)):
            nw, nh = _aspect_dims(w_base, aid)
            patch(tbl + 6 * aid, struct.pack("<HHBB", nw, nh, *r_pair),
                  f"{tbl:#x}[{aid}] -> {nw}x{nh} ({r_pair[0]}:{r_pair[1]})", expect=exp)

    # E120 Section 3 Split Capture W/H (0x60614a80 / 0x60614c0c, stride 44 B = 22 x u16, 0x604fcf5e/0x604fcf72)
    SPLIT_W_BASE = 0x60614A80
    SPLIT_H_BASE = 0x60614C0C
    w1_row = struct.unpack_from("<22H", main_dec, SPLIT_W_BASE - base)
    w3_row = struct.unpack_from("<22H", main_dec, SPLIT_W_BASE + 2 * 44 - base)
    for aid in (6, 7):
        w_off = SPLIT_W_BASE + (aid - 1) * 44
        h_off = SPLIT_H_BASE + (aid - 1) * 44
        ws_old = struct.unpack_from("<22H", main_dec, w_off - base)
        hs_old = struct.unpack_from("<22H", main_dec, h_off - base)
        assert ws_old[0] == (4032 if aid == 6 else 4144) and hs_old[0] == 3456
        ws_new, hs_new = list(ws_old), list(hs_old)
        for c in range(22):
            if ws_old[c] == 0:
                continue
            nw, nh = _aspect_dims(max(w1_row[c], w3_row[c]), aid)
            ws_new[c], hs_new[c] = nw, nh
        patch(w_off, struct.pack("<22H", *ws_new), f"SPLIT_W[{aid}] -> {ws_new[0]}w family")
        patch(h_off, struct.pack("<22H", *hs_new), f"SPLIT_H[{aid}] -> {hs_new[0]}x{hs_new[0] and hs_new[0]} family")

    # E120 2x Hi-Res W/H 9-entry tables (0x60614d98 / 0x60614daa, 0x604fcf86/0x604fcf96)
    w_hr6, h_hr6 = _aspect_dims(9216, 6)
    w_hr7, h_hr7 = _aspect_dims(9216, 7)
    patch(0x60614D98 + 10, struct.pack("<HH", w_hr6, w_hr7),
          f"HIRES_W[6,7] -> {w_hr6},{w_hr7}", expect=struct.pack("<HH", 8064, 8294))
    patch(0x60614DAA + 10, struct.pack("<HH", h_hr6, h_hr7),
          f"HIRES_H[6,7] -> {h_hr6},{h_hr7}", expect=struct.pack("<HH", 6912, 6912))

    # E120 RecView 640-class W/H tables (0x60614f32 / 0x60614f44, 0x604fd146/0x604fd156)
    patch(0x60614F32 + 10, struct.pack("<HH", 640, 640), "RECVIEW_W[6,7] -> 640,640", expect=struct.pack("<HH", 560, 576))
    patch(0x60614F44 + 10, struct.pack("<HH", 240, 272), "RECVIEW_H[6,7] -> 240,272", expect=struct.pack("<HH", 480, 480))

    # E120 ORF AspectFrame JT (0x606149ec, 0x604f9044): ids 6/7 height-limited 0x604f9077 -> width-limited 0x604f904e
    patch(0x606149EC + 20, struct.pack("<II", 0x604F904E, 0x604F904E),
          "ORF_JT[6,7] -> width-limited 0x604f904e", expect=struct.pack("<II", 0x604F9077, 0x604F9077))

    # E120 S6 fit group JT (0x60b80b1c inside 0x60b80af0 at 0x6089a5cd): entries 6/7 -> wide case 0x6089a5d7
    patch(0x60B80B1C + 24, struct.pack("<II", 0x6089A5D7, 0x6089A5D7),
          "S6_JT[6,7] -> 0x6089a5d7", expect=struct.pack("<II", 0x6089A5EE, 0x6089A5EE))

    # E120 Section 3 display/playback/crop tables: RECT16 (0x60615078), PAIR_U16 (0x606234e4),
    # PLAY_BOX_10B (0x6062350c, 0x6051c5af/0x6051c7b5), U16WH_SEC3 (0x606252c0, 0x60533965)
    patch(0x606150D8,
          struct.pack("<8H", 0, 120, 640, 240, 0, 120, 639, 359) + struct.pack("<8H", 0, 104, 640, 272, 0, 104, 639, 375),
          "RECT16[6,7] -> 640x240 & 640x272 centered",
          expect=struct.pack("<8H", 40, 0, 560, 480, 40, 34, 599, 445) + struct.pack("<8H", 32, 0, 576, 480, 32, 34, 607, 445))
    patch(0x606234FC, struct.pack("<4H", 16, 9, 16, 9),
          "PAIR_U16[6,7] -> 16:9", expect=struct.pack("<4H", 7, 6, 6, 5))
    patch(0x6062354A, struct.pack("<4H", 640, 240, 0, 120),
          "PLAY_BOX_10B[6] -> 640x240 @(0,120)", expect=struct.pack("<4H", 560, 480, 40, 0))
    patch(0x60623554, struct.pack("<4H", 640, 272, 0, 104),
          "PLAY_BOX_10B[7] -> 640x272 @(0,104)", expect=struct.pack("<4H", 576, 480, 32, 0))
    for g, dw, exp_wh in (
        (0, 320, (280, 240, 288, 240)),
        (1, 640, (560, 480, 576, 480)),
        (2, 800, (700, 600, 720, 600)),
        (3, 1024, (896, 768, 920, 768)),
        (4, 1280, (1120, 960, 1152, 960)),
    ):
        patch(0x606252C0 + g * 40 + 24,
              struct.pack("<4H", *_aspect_dims(dw, 6), *_aspect_dims(dw, 7)),
              f"U16WH_SEC3[disp={g} ({dw})][6,7]", expect=struct.pack("<4H", *exp_wh))

    # E120 Sec 1 TV/HDMI tables (0x601accf4..), Sec 1 .data PAIR_U8 (0x601d07ca), Sec 2 GRID320 (0x603b6ff2)
    for addr, w_tv, exp_wh in (
        (0x601ACD0C, 720, (560, 480, 576, 480)),
        (0x601ACD3C, 1008, (784, 672, 806, 672)),
        (0x601ACD6C, 1024, (896, 768, 920, 768)),
    ):
        patch(addr, struct.pack("<4H", *_aspect_dims(w_tv, 6), *_aspect_dims(w_tv, 7)),
              f"TV_GROUP@{addr:#x}[6,7] (w={w_tv})", expect=struct.pack("<4H", *exp_wh))
    patch(0x601D07D6, bytes.fromhex("10091009"), "PAIR_U8[6,7] -> 16:9", expect=bytes.fromhex("07060605"))
    patch(0x603B7022, struct.pack("<4H", 0, 320, 30, 210) * 2,
          "GRID320[6,7] -> 16:9 row (0,320,30,210)",
          expect=struct.pack("<8H", 20, 300, 0, 240, 16, 304, 0, 240))

    # Ratio switch 0x6074a2ec cases 6 & 7
    for addr, exp_h, new_h in (RATIO_ID6, RATIO_ID7):
        patch(addr, bytes.fromhex(new_h), f"ratio switch at {addr:#x}", expect=bytes.fromhex(exp_h))

    # 8 x 640-class switches via JT[6] / JT[7] -> compact Section 4 return stubs in boot1_cave
    sw_stub_at = alloc.allocate("aspect_640_stubs", 256, align=4)
    sw_src_lines = ["    .text", "    .global _start", "_start:"]
    sw_syms = {}
    for name, _jt, w_sp, w_reg, h_reg, join in SWITCHES_640:
        sw_syms[f"JOIN_{name}"] = join
        for aid, h_val in ((6, 240), (7, 272)):
            lbl = f"{name}_id{aid}"
            sw_src_lines.append(f"    .global {lbl}")
            sw_src_lines.append(f"{lbl}:")
            if w_sp is not None:
                sw_src_lines.extend([
                    f"    mov  640,{w_reg}",
                    f"    mov  {w_reg},({w_sp},sp)",
                    f"    mov  {h_val},{h_reg}",
                ])
            else:
                sw_src_lines.extend([
                    f"    mov  640,{w_reg}",
                    f"    mov  {h_val},{h_reg}",
                ])
            sw_src_lines.append(f"    jmp  JOIN_{name}")
    sw_secs, sw_out = helpers["assemble_multi_asm"](
        "\n".join(sw_src_lines) + "\n",
        regions={".text": (sw_stub_at, sw_stub_at + 256)},
        syms=sw_syms,
        audit=True,
    )
    edits.append({
        "kind": "0x100",
        "addr": f"0x{sw_stub_at:08x}",
        "expect": "ff" * len(sw_secs[".text"]),
        "new": sw_secs[".text"].hex(),
        "why": f"feature_aspect_pano: 8 x 640-class switch stubs ({len(sw_secs['.text'])} B)",
    })
    for name, jt, *_ in SWITCHES_640:
        for aid in (6, 7):
            patch(jt + 4 * aid, struct.pack("<I", sw_out[f"{name}_id{aid}"]), f"{name} JT[{aid}] -> {name}_id{aid}")

    # ---- 5) Section 3 aspect_table crop / framing hook (0x605022EC) ----
    # Separate boot1_cave block so reach_audit checks Sec 3 calls only against Sec 3 targets.
    code_at = alloc.allocate("aspect_pano_code", 256, align=4)
    rows_at = alloc.allocate("aspect_pano_rows", 32, align=4)
    crop_rows = struct.pack("<8H", 0, 120, 640, 240, 0, 120, 639, 359) + struct.pack("<8H", 0, 104, 640, 272, 0, 104, 639, 375)

    ap_src = (
        "    .text\n"
        "    .global _start\n"
        "    .global aspect_pano_hook\n"
        "    .global aspect_pano_select\n"
        "_start:\n"
        "aspect_pano_hook:\n"
        "    mov   d0,d1\n"
        "    call  aspect_pano_select,[d2,d3],12\n"
        "    movhu (a0),d1\n"
        "    mov   (44,sp),d2\n"
        "    add   8,d2\n"
        "    jmp   RESUME\n"
        "\n"
        "/* aspect_pano_select(a0 = stock_row, d1 = aspect_id) -> a0 = row */\n"
        "aspect_pano_select:\n"
        "    exthu d1\n"
        "    cmp  6,d1\n"
        "    beq  .Lret_6524\n"
        "    cmp  7,d1\n"
        "    beq  .Lret_219\n"
        "    mov  CAD_STATE,a1\n"
        "    mov  (28,a1),d1\n"
        "    cmp  E120_MAGIC,d1\n"
        "    bne  .Lap_ret\n"
        "    movbu (4,a1),d1\n"
        "    cmp  1,d1\n"
        "    bne  .Lap_ret\n"
        "    movbu (17,a1),d1\n"
        "    cmp  0,d1\n"
        "    beq  .Lap_ret\n"
        "    movbu (18,a1),d1\n"
        "    btst 4,d1\n"
        "    beq  .Lap_ret\n"
        ".Lret_219:\n"
        "    mov  ROW_219,a0\n"
        "    bra  .Lap_ret\n"
        ".Lret_6524:\n"
        "    mov  ROW_6524,a0\n"
        ".Lap_ret:\n"
        "    ret  [d2,d3],12\n"
    )
    ap_secs, out_syms = helpers["assemble_multi_asm"](
        ap_src,
        regions={".text": (code_at, code_at + 256)},
        syms={
            "CAD_STATE": 0xA005FF80,
            "E120_MAGIC": 0x30323145,
            "ROW_6524": rows_at,
            "ROW_219": rows_at + 16,
            "RESUME": RESUME_ADDR,
        },
        audit=True,
    )
    edits.append({
        "kind": "0x100",
        "addr": f"0x{rows_at:08x}",
        "expect": "ff" * len(crop_rows),
        "new": crop_rows.hex(),
        "why": "feature_aspect_pano: 65:24 (640x240) and 21:9 (640x272) aspect_table rows",
    })
    edits.append({
        "kind": "0x100",
        "addr": f"0x{code_at:08x}",
        "expect": "ff" * len(ap_secs[".text"]),
        "new": ap_secs[".text"].hex(),
        "why": f"feature_aspect_pano: aspect_pano_hook ({len(ap_secs['.text'])} B)",
    })
    hook_exp = bytes.fromhex("f0645a2c2a08")
    hook_jmp = helpers["assemble_asm"]("    .text\n    jmp TGT\n    nop\n", HOOK_SITE,
                                       syms={"TGT": out_syms["aspect_pano_hook"]}, audit=False)
    assert len(hook_jmp) == 6
    patch(HOOK_SITE, hook_jmp, "hook aspect_table reader 0x605022ec -> aspect_pano_hook", expect=hook_exp)

    # ---- AF point screen ----
    load_edits, load_sites, ext_ranges = af_points.sec4_ext.load("feature_aspect_pano", helpers)
    edits += af_edits + load_edits
    allow += load_sites

    return {
        "name": "feature_aspect_pano",
        "edits": edits,
        "allowlisted_sites": allow,
        "ext_ranges": ext_ranges,
        "symbols": {
            "aspect_pano_hook": hex(out_syms["aspect_pano_hook"]),
            "aspect_pano_select": hex(out_syms["aspect_pano_select"]),
            "aspect_xpan_row": hex(rows_at + 16),
            "aspect_6524_row": hex(rows_at),
            "aspect_bmp_ptrs": hex(ptrs_at),
            "aspect_bmp_stub": hex(bmp_stub_at),
            "aspect_vlist": hex(vlist_at),
            "aspect_menu_list": hex(menu_list_at),
            "aspect_rd_rows": hex(rd_rows_at),
            **{k: hex(v) for k, v in af_syms.items()},
        },
    }
