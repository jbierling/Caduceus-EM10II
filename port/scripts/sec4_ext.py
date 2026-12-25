"""Who uses the unused gap after section 4 (0x60DA5000..0x60E10000). The gap is loaded with the section when its end address in
section_end is raised; the selected module with the highest region does that for all of them. Each region ends with a
signature word, which shows code of earlier sections that the region is there."""
from __future__ import annotations

import struct

STOCK_END, END_IMM = 0x60DA5000, 0x60042049
SIGN = 0x534E454C
REGIONS = {
    "feature_lens_info": (0x60DA5000, 0x60DA9000),
    "feature_still_fx": (0x60DA9000, 0x60DAE000),
    "feature_caduceus": (0x60DAE000, 0x60DAE800),
    "feature_look_icon": (0x60DAE800, 0x60DB2000),
    "feature_play_name": (0x60DB2000, 0x60DB2800),
    "feature_split": (0x60DB2800, 0x60DB3800),
    "feature_screenshot": (0x60DB3800, 0x60DB6800),
    "feature_lens_corr": (0x60DB6800, 0x60DB8000),
    "feature_look_page": (0x60DB8000, 0x60DBA000),
    "feature_movie_s2": (0x60DBA000, 0x60DBB000),
    "feature_aspect_pano": (0x60DBB000, 0x60E01000),
    "ir_swap_extra": (0x60E03C00, 0x60E04000),     # a menu table of feature_ir_swap, only with functions of its EXTRA_FUNCS
    "feature_precap": (0x60E04000, 0x60E08000),
    "feature_osd": (0x60E08000, 0x60E10000),
}

# u32, alone in its cache line, always used uncached: 1 while pre-capture has the camera plan its photo memory for a look as for Natural
PRECAP_PLAN = REGIONS["feature_precap"][1] - 0x140


def sign_at(module: str) -> int:
    return REGIONS[module][1] - 4


def load(module: str, helpers: dict) -> tuple[list[dict], list[tuple[int, int]], dict[int, tuple[int, int]]]:
    """(edits, allowlisted sites, ext_ranges) for the module's result; the first two are empty unless it raises the end."""
    top = max((m for m in REGIONS if m in helpers["selected_modules"]), key=lambda m: REGIONS[m][1])
    end = REGIONS[top][1]
    edits, sites = [], []
    if module == top:
        edits.append({"kind": "0x100", "addr": f"0x{END_IMM:08x}", "expect": struct.pack("<I", STOCK_END).hex(),
                      "new": struct.pack("<I", end).hex(), "is_data": True,
                      "why": f"Load section 4 up to {end:#x}: code and tables in the gap after it"})
        sites.append((END_IMM, END_IMM + 4))
    return edits, sites, {4: (STOCK_END, end)}
