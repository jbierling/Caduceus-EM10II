"""AF point screen for 65:24 (id 6) and 21:9 (id 7).

The point picker looks the photo's shape up in four lists that hold the five stock ids only. Without a match its map of allowed
points stays unset and the first arrow key reads through a bad pointer: the camera reboots (GitHub issue 1). The lists get rows
for 6 and 7; the drawing code, which has many tables with the same five ids, is given 16:9 instead. The dashed grid and
the green one for "all points" are pictures, one per shape: 6 and 7 use the middle five rows of the 16:9 ones, so the grid ends
with the photo as it does in 1:1.
"""
from __future__ import annotations

import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
import sec4_ext  # noqa: E402

START, END = sec4_ext.REGIONS["feature_aspect_pano"]
ROOM = START + 0x1000           # tables and code before it, the cut grid pictures after it
STOCK_IDS = [1, 3, 2, 4, 9]
WIDE_IDS = (6, 7)
WIDE, HIGH, POINTS = 9, 9, 81
ROWS = range(2, 7)              # the rows inside both pictures: 240 and 272 of 480 lines, a row is 42 lines high

# header {u32 key, u32 rows, u16 count}; row {u16 id, u16 0, u32 column of the move-to table, u32 map, u32 points}
# the first two are the 81-point lists, the others the 25-point ones, whose 16:9 maps lie inside ROWS already
HEADS = (0x60D2A754, 0x60D2A760, 0x60D2A76C, 0x60D2A778)
# where a point that is not allowed moves to: 81 x {u16 point, u16 to[8]}, points counted from 1, read at 0x609e508b
MOVE, MOVE_COLS = 0x60D2A874, 8
MOVE_STRIDE_AT, MOVE_PTR_AT = 0x609E508B, 0x609E5090


# The pictures that 16:9 can use, cut to the rows that are allowed. A picture's lines are stored one after the other as runs of a
# colour, so whole lines are a piece of its data: (symbol, width, lines, bytes, lines kept, first piece at, bytes, second piece at,
# bytes). As much is cut above as below, because the camera centres the picture; two of them need an empty line for that, taken from
# the picture itself.
# Dashed: the shape's state (tables from 0x60d5aff8 on) picks from the symbol lists 0x60c6b470 and 0x60c6b620; one-byte runs.
GRIDS = [
    (0xE21, 516, 336, 16719, 188, 4, 33, 3711, 9353),
    (0xE14, 485, 327, 17440, 177, 3951, 9542, 0, 0),
    (0xE1B, 578, 380, 19088, 212, 4212, 10686, 0, 0),
    (0xE17, 544, 368, 22020, 200, 4972, 12080, 0, 0),
    (0xC7A, 402, 262, 9558, 186, 1243, 7051, 0, 0),
    (0xC7C, 370, 250, 9290, 176, 1176, 6942, 0, 0),
    (0xC72, 450, 296, 10992, 212, 1424, 8154, 0, 0),
    (0xC75, 416, 284, 11738, 200, 1450, 8842, 0, 0),
    (0xFA8, 580, 444, 22581, 248, 4975, 12608, 22544, 37),
    (0xF9D, 544, 428, 23655, 232, 5358, 12943, 0, 0),
]
# Green, all points: symbol lists 0x60d8149c, 0x60d814bc and 0x60d814ec. Six runs in eight bytes, so a piece starts at a multiple of
# eight (+4); where all rows look the same it is simply the first ones.
ALL_POINTS = [
    (0xC31, 517, 337, 60793, 189, 4, 34080, 0, 0),
    (0xC51, 580, 382, 73857, 214, 4, 41376, 0, 0),
    (0xC44, 403, 263, 36817, 189, 5124, 26576, 0, 0),
    (0xC62, 452, 298, 44903, 214, 6332, 32248, 0, 0),
    (0xF86, 580, 445, 86038, 249, 4, 48144, 0, 0),
]
PICTURES = [(4, 2, g) for g in GRIDS] + [(8, 3, g) for g in ALL_POINTS]         # bits per pixel, kind of runs
GRID_ENTRY = 72                 # {symbol, made, header pointer, stock header words 0, 1, 3, piece 1, piece 2, data, data word, header}
FORMAT = 14


def _uncached(addr: int) -> int:
    return 0xA0000000 | (addr & 0x3FFFFFFF)


def _grids(put, room: int) -> tuple[dict[str, int], bytes]:
    """The list af_symbol works from. The cut pictures are made in the camera from its own ones, each at its first use."""
    at = put("aspect_af_grids", b"\0" * (GRID_ENTRY * len(PICTURES)))
    flag = put("aspect_af_wide", b"\0" * 4)
    blob = bytearray()
    for i, (depth, runs, (symbol, w, h, size, kept, *pieces)) in enumerate(PICTURES):
        data, length = _uncached(room), 4 + pieces[1] + pieces[3]
        entry = struct.pack("<12I", symbol, 0, at + GRID_ENTRY * i + 48, FORMAT | w << 16, h | depth << 16, size, *pieces, data,
                            (kept - 1) | (w - 1) << 12 | runs << 24)
        entry += struct.pack("<HHHHHHIII", FORMAT, w, kept, depth, 0, 0, length, data, 0)
        assert len(entry) == GRID_ENTRY
        blob += entry
        room += (length + 7) & ~7
    assert room <= END - 4
    return {"aspect_af_grids": at, "aspect_af_wide": flag}, bytes(blob)


def _nearest(allowed: list[bool], p: int) -> int:
    r, c = divmod(p, WIDE)
    return min((q for q in range(POINTS) if allowed[q]),
               key=lambda q: ((q // WIDE - r) ** 2 + (q % WIDE - c) ** 2, q))


def _tables(at, u16, u32, put, patch) -> dict[str, int]:
    move = [[u16(MOVE + 18 * p + 2 * i) for i in range(1 + MOVE_COLS)] for p in range(POINTS)]
    assert [r[0] for r in move] == list(range(1, POINTS + 1))
    out, cols = {}, {}
    for n, head in enumerate(HEADS):
        rows_at = u32(head + 4)
        rows = [struct.unpack("<HHIII", at(rows_at + 16 * i, 16)) for i in range(5)]
        assert u16(head + 8) == 5 and [r[0] for r in rows] == STOCK_IDS and all(r[4] == POINTS for r in rows)
        _, _, col, map_at, _ = rows[1]                                          # 16:9
        stock = [u16(map_at + 2 * p) for p in range(POINTS)]                    # 0 = allowed
        allowed = [not stock[p] and p // WIDE in ROWS for p in range(POINTS)]
        if n < 2:
            assert allowed != [not v for v in stock]
            col = MOVE_COLS + n
            cols[n] = [_nearest(allowed, p) + 1 for p in range(POINTS)]
            map_at = out[f"aspect_af_map_{n}"] = put(
                f"aspect_af_map_{n}", struct.pack(f"<{POINTS}H", *(0 if a else 1 for a in allowed)))
        else:
            assert allowed == [not v for v in stock]
        new = at(rows_at, 80) + b"".join(struct.pack("<HHIII", i, 0, col, map_at, POINTS) for i in WIDE_IDS)
        new_at = out[f"aspect_af_rows_{n}"] = put(f"aspect_af_rows_{n}", new)
        patch(head + 4, struct.pack("<I", new_at), f"AF point list {n} rows")
        patch(head + 8, b"\x07", f"AF point list {n} count 5 -> 7")
    wide = b"".join(struct.pack(f"<{3 + MOVE_COLS}H", *move[p], cols[0][p], cols[1][p]) for p in range(POINTS))
    out["aspect_af_move"] = move_at = put("aspect_af_move", wide)
    patch(MOVE_STRIDE_AT, b"\xf9\x15" + bytes([2 * (3 + MOVE_COLS)]), "AF move-to stride 18 -> 22",
          expect=b"\xf9\x15\x12")
    patch(MOVE_PTR_AT, struct.pack("<I", move_at), "AF move-to table", expect=struct.pack("<I", MOVE))
    return out


# Drawing: 6 and 7 become 16:9 where the shape has been read for the point's box, the grid, and the marks around them
SRC = """
    .text
    .global _start
    .macro wide_to_16_9 reg
    cmp  6,\\reg
    beq  7f
    cmp  7,\\reg
    bne  8f
7:  mov  3,\\reg
8:
    .endm
    .macro note_wide reg, tmp       /* the same, and AF_WIDE says it for af_symbol */
    clr  \\tmp
    cmp  6,\\reg
    beq  7f
    cmp  7,\\reg
    bne  8f
7:  mov  3,\\reg
    mov  1,\\tmp
8:  mov  \\tmp,(AF_WIDE)
    .endm
    .macro piece at
    mov  a3,a0
    mov  (\\at,a2),d1
    add  d1,a0
    mov  (\\at+4,a2),d1
    cmp  0,d1
    beq  8f
7:  movbu (a0),d3
    movbu d3,(a1)
    inc  a0
    inc  a1
    add  -1,d1
    bne  7b
8:
    .endm
_start:
af_box:                         /* 0x609fa6aa: the screen's field 164 has the shape, in Video that of the movie */
    mov  d3,a0
    mov  (164,a0),d0
    note_wide d0, d1
    mov  d0,(164,a0)
    call AF_SETTINGS,[],4
    jmp  AF_BOX_BACK
af_mark:                        /* 0x609fa3d7: the shape is at (24,sp) */
    mov  (24,sp),d1
    wide_to_16_9 d1
    mov  d1,(24,sp)
    mov  (12,sp),d1
    cmp  9,d1
    beq  1f
    jmp  AF_MARK_BACK
1:  jmp  AF_MARK_NINE
af_grid:                        /* 0x60a2a1d6: the shape is at (4,a1) */
    mov  (4,sp),a1
    mov  (4,a1),d2
    note_wide d2, d0
    clr  d1
    jmp  AF_GRID_BACK
af_symbol:                      /* from the symbol lookup 0x6094650c, for numbers that are not ours: d0 = symbol */
    mov  (AF_WIDE),d1
    cmp  0,d1
    bne  2f
1:  mov  (SYMBOLS),a0
    jmp  AF_SYMBOL_BACK
2:  movm [d2,d3,a2,a3],(sp)
    add  -4,sp
    mov  a1,(sp)
    mov  AF_GRIDS,a2
    mov  AF_GRID_COUNT,d1
3:  mov  (a2),d2
    cmp  d0,d2
    beq  5f
    add  AF_GRID_ENTRY,a2
    add  -1,d1
    bne  3b
4:  mov  (sp),a1
    add  4,sp
    movm (sp),[d2,d3,a2,a3]
    bra  1b
5:  mov  (4,a2),d1
    cmp  0,d1
    bne  6f
    mov  (SYMBOLS),a0           /* make it, if the camera's picture is the one we know */
    mov  d0,d1
    asl2 d1
    add  d1,a0
    mov  (a0),a0
    mov  (a0),d1
    mov  (12,a2),d2
    cmp  d1,d2
    bne  4b
    mov  (4,a0),d1
    mov  (16,a2),d2
    cmp  d1,d2
    bne  4b
    mov  (12,a0),d1
    mov  (20,a2),d2
    cmp  d1,d2
    bne  4b
    mov  (16,a0),a3
    mov  (40,a2),a1
    mov  (44,a2),d1
    mov  d1,(a1)
    inc4 a1
    piece 24
    piece 32
    mov  1,d1
    mov  d1,(4,a2)
6:  mov  a2,d0
    add  8,d0
    mov  (sp),a1
    add  4,sp
    movm (sp),[d2,d3,a2,a3]
    mov  d0,a0
    retf [],0
af_state:                       /* 0x60a24745: the shape is at (20,sp) */
    mov  d0,(4,sp)
    mov  (8,sp),a0
    mov  (20,sp),d0
    note_wide d0, d1
    mov  5,d1                   /* the rows of the list it goes on with */
    jmp  AF_STATE_BACK
    .global af_box
    .global af_mark
    .global af_grid
    .global af_state
    .global af_symbol
"""
HOOKS = {"af_box": (0x609FA6AA, "dd426dcfff0004"), "af_mark": (0x609FA3D7, "590ca509c805"),
         "af_grid": (0x60A2A1D6, "5d0404f80904"), "af_state": (0x60A24745, "42045c085814")}
BACK = {"AF_BOX_BACK": 0x609FA6B1, "AF_SETTINGS": 0x606F13EC, "AF_MARK_BACK": 0x609FA3DD, "AF_MARK_NINE": 0x609FA3E0,
        "AF_GRID_BACK": 0x60A2A1DC, "AF_STATE_BACK": 0x60A2474B, "AF_SYMBOL_BACK": 0x6094651C, "SYMBOLS": 0x615F3D14}
CODE_MAX = 320


def _drawing(code_at, grids, helpers, patch) -> tuple[bytes, dict[str, int]]:
    secs, syms = helpers["assemble_multi_asm"](
        SRC, regions={".text": (code_at, code_at + CODE_MAX)}, audit=True,
        syms=BACK | {"AF_GRIDS": grids["aspect_af_grids"], "AF_GRID_COUNT": len(PICTURES), "AF_GRID_ENTRY": GRID_ENTRY,
                     "AF_WIDE": grids["aspect_af_wide"]})
    for name, (site, stock) in HOOKS.items():
        jmp = helpers["assemble_asm"]("    .text\n    jmp TGT\n", site, syms={"TGT": syms[name]}, audit=False)
        assert len(jmp) == 5
        patch(site, jmp.ljust(len(stock) // 2, b"\xcb"), f"AF screen shape at {site:#x}", expect=bytes.fromhex(stock))
    return secs[".text"], {name: syms[name] for name in (*HOOKS, "af_symbol")}


def build(at, u16, u32, patch, helpers) -> tuple[dict[str, int], list[dict]]:
    """(symbols, edits in the gap after section 4); the stock sites go through patch."""
    data = bytearray()

    def put(_name: str, blob: bytes) -> int:
        where = START + len(data)
        data.extend(blob + b"\0" * (-len(blob) % 4))
        return where

    syms = _tables(at, u16, u32, put, patch)
    grids, blob = _grids(put, ROOM)
    at_ = grids["aspect_af_grids"] - START
    data[at_ : at_ + len(blob)] = blob
    code, code_syms = _drawing(START + len(data), grids, helpers, patch)
    assert START + len(data) + len(code) <= ROOM
    parts = ((START, bytes(data), "AF point tables"), (START + len(data), code, "AF screen draws both shapes as 16:9, grid cut to them"),
             (END - 4, struct.pack("<I", sec4_ext.SIGN), "signature"))
    edits = [{"kind": "0x100", "addr": f"0x{a:08x}", "expect": "ff" * len(p), "new": p.hex(), "is_data": p is not code,
              "why": f"feature_aspect_pano: {why} ({len(p)} B)"} for a, p, why in parts]
    return syms | grids | code_syms, edits
