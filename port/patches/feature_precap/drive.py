"""The drive mode "Pro Cap", right of "H Silent" in every list of drive modes. See port/docs/precap.md.

A drive mode is a row of settings. Ours is the row of H Silent with one more setting, 865, which has a place in the camera's saved
settings and which nothing in the firmware reads. The number of the mode is 36: the stock tables of pictures and names know it, but
no drive mode of this camera has it. Tables of sections 1 to 3 stay in memory that is loaded by then."""
from __future__ import annotations

import struct

VALUE, LIKE, SETTING, END = 36, 31, 865, 2000      # LIKE: H Silent; END closes a list of settings
PROP = 0x8DA1                                      # the property of SETTING, used in precap.c
SETTINGS = 0x6033A038                              # u16: 2075 (the drive mode), its settings, END
RECORD = 0x6038FF24                                # {id, rows, numbers, size of the rows and of one, ...}
ROWS_AT, ROWS_END = 0x6005FA00, 0x6005FE80         # boot1 cave: 18 rows of 64 bytes
TAIL_AT, TAIL_END = 0x603D7CD0, 0x603D7DA8         # end of section 2: the numbers, and two of the rule lists
RULES, N_RULES = 0x60344150, 28                    # lists of 17 u32, one after another: (mode that counts now) << 16 | mode chosen
TITLES, TITLE_REF, TITLE_COUNT = 0x60D450E0, 0x60A007D2, 0x60A007D7                # {u32 mode, u32 text}
PICKER, PICKER_CHOSEN = 0x60D41CE4, 0x60D41DB0     # {u32 mode, u16 3, u16 picture, u32 owner}
PICKER_REF = 0x60D44244                            # {number of this record, the two lists, their length, ...}
CAPTIONS, CAPTION_REF, CAPTION_INDEX = 0x60D41ED0, 0x60D44268, 18                  # {u32 place, u16 4, u16 text, u32 owner}
PICTURE, PICTURE_CHOSEN, PICTURE_PANEL, PICTURE_LIST = 0x7E04, 0x7E05, 0x7E06, 0x7E07   # numbers of our own, as is TEXT;
TEXT = 0x7E01                                      # feature_aspect_pano has the pictures 0x7E00..0x7E03
STOCK_PICTURE = 2069
PICTURE_LISTS = (0x60C6C228, 0x60C944D0, 0x60C99DA4, 0x60C9F0BC, 0x60CE2B5C)       # the last word: the picture of mode 36
PICKER_2 = ((0x60D4B07E, 0x815, PICTURE), (0x60D4B156, 0x7E0, PICTURE_CHOSEN),      # u16, the lists of the other menu
            (0x60D6ECB2, 0xEA2, PICTURE_LIST), (0x60D711E2, 0xEA2, PICTURE_LIST))
PANEL = 0x60CA2DCC                                 # u32, the control panel
TEXT_GET, TEXT_GET_STOCK = 0x60946559, bytes.fromhex("1e56f388df8008")             # d2 = number, a0 = the texts
NAME = "Pro Capture"                               # the full name in the picker and the control panel; the pictures say Pro Cap


def build(base: int, main_dec: bytes, put, picker_text_owner: int = 0) -> tuple[list[dict], list[tuple[int, int]], int]:
    """(edits, allowlisted sites, place of the name). put(data) stores data in the module's region and returns its place."""
    edits, sites = [], []

    def stock(at: int, n: int) -> bytes:
        return main_dec[at - base : at - base + n]

    def words(at: int, n: int) -> tuple[int, ...]:
        return struct.unpack(f"<{n}I", stock(at, 4 * n))

    def edit(at: int, new: bytes, why: str, expect: bytes | None = None) -> None:
        old = stock(at, len(new))
        if expect is not None and old != expect:
            raise RuntimeError(f"feature_precap: {why}: unexpected bytes at {at:#x}")
        edits.append({"kind": "0x100", "addr": f"0x{at:08x}", "expect": old.hex(), "new": new.hex(), "is_data": True,
                      "why": f"Pro Cap drive mode: {why}"})
        if old != b"\xff" * len(old):
            sites.append((at, at + len(new)))

    def free(at: int, new: bytes, end: int, why: str) -> None:
        if at + len(new) > end:
            raise RuntimeError(f"feature_precap: {why} does not fit")
        edit(at, new, why, b"\xff" * len(new))

    # the settings of a drive mode, and the rows
    if struct.unpack("<3H", stock(SETTINGS, 2) + stock(SETTINGS + 18, 4)) != (2075, 768, END):
        raise RuntimeError("feature_precap: the settings of a drive mode are not as studied")
    edit(SETTINGS + 20, struct.pack("<2H", SETTING, END), "one more setting", struct.pack("<2H", END, 0))
    ident, rows_at, numbers_at, size, _ = words(RECORD, 5)
    numbers = words(numbers_at, 17)
    if ident != 0x80081B or size != 0x400000 | 17 * 64 or VALUE in numbers:
        raise RuntimeError("feature_precap: the rows of the drive modes are not as studied")
    i = numbers.index(LIKE) + 1
    rows = stock(rows_at, 17 * 64)
    ours = bytearray(rows[64 * (i - 1) : 64 * i])
    struct.pack_into("<I", ours, 4 * 9, 1)
    free(ROWS_AT, rows[: 64 * i] + bytes(ours) + rows[64 * i :], ROWS_END, "rows")
    free(TAIL_AT, struct.pack("<18I", *numbers[:i], VALUE, *numbers[i:]), TAIL_END, "numbers")
    edit(RECORD + 4, struct.pack("<3I", ROWS_AT, TAIL_AT, 0x400000 | 18 * 64), "record")

    # the rules: where H Silent is allowed, Pro Cap is; where it becomes another mode, Pro Cap becomes the same
    end, n_here = RULES + 68 * N_RULES, 68 * N_RULES // 72
    lists, place = bytearray(stock(RULES, end - RULES)), {}
    for k in range(N_RULES):
        old = words(RULES + 68 * k, 17)
        counts = next(v >> 16 for v in old if v & 0xFFFF == LIKE)
        if counts == LIKE and len({v >> 16 for v in old}) > 1:
            counts = VALUE
        new = struct.pack("<18I", *old, counts << 16 | VALUE)
        if k < n_here:
            place[RULES + 68 * k] = RULES + 72 * k
            lists[72 * k : 72 * k + 72] = new
        else:
            place[RULES + 68 * k] = at = TAIL_AT + 72 * (1 + k - n_here)
            free(at, new, TAIL_END, "rule list")
    edit(RULES, bytes(lists), "rule lists")
    seen, at = set(), end
    lo, hi = end - base, end - base + 0x600            # their users follow: {list, 17, conditions, number of conditions}
    for off in range(lo, hi, 4):
        at_list, n = struct.unpack_from("<2I", main_dec, off)
        if at_list in place and n == 17:
            edit(base + off, struct.pack("<2I", place[at_list], 18), "rule")
            seen.add(at_list)
    if seen != set(place) or any(main_dec.count(struct.pack("<I", a)) != sum(e["expect"] == struct.pack("<2I", a, 17).hex() for e in edits)
                                 for a in place):
        raise RuntimeError("feature_precap: the users of the drive mode rules are not as studied")

    # names and pictures
    name = put(NAME.encode("utf-16le") + b"\0\0")
    titles = put(stock(TITLES, 17 * 8) + struct.pack("<2I", VALUE, TEXT))
    edit(TITLE_REF, struct.pack("<I", titles), "names", struct.pack("<I", TITLES))
    edit(TITLE_COUNT, b"\x12", "number of names", b"\x11")
    captions = stock(CAPTIONS, 17 * 12)
    captions = put(captions + struct.pack("<I2HI", CAPTION_INDEX, 4, TEXT, *struct.unpack("<I", captions[-4:])))
    edit(CAPTION_REF, struct.pack("<2I", captions, 18), "names in the picker", struct.pack("<2I", CAPTIONS, 17))
    pictures = []
    for at, picture in ((PICKER, PICTURE), (PICKER_CHOSEN, PICTURE_CHOSEN)):
        old = stock(at, 17 * 12)
        pictures.append(put(old + struct.pack("<I2HI", VALUE, 3, picture, *struct.unpack("<I", old[-4:]))))
    edit(PICKER_REF, struct.pack("<4I", 17, *pictures, 18), "pictures in the picker", struct.pack("<4I", 17, PICKER, PICKER_CHOSEN, 17))
    for at, old, new in PICKER_2:
        edit(at, struct.pack("<H", new), "picture in the other menus", struct.pack("<H", old))
    for at in PICTURE_LISTS:
        edit(at, struct.pack("<I", PICTURE), "picture on the screens", struct.pack("<I", STOCK_PICTURE))
    edit(PANEL, struct.pack("<I", PICTURE_PANEL), "picture in the control panel", struct.pack("<I", 0xEA9))
    return edits, sites, name
