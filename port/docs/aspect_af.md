# AF points in 65:24 and 21:9

Status: on a camera, test build 0.4.A (2026-12-24): no crash, and it focuses on the chosen point. Not reported: settings after power-off, `CRASH.BIN`. In the release since v0.4.1. Test build 0.4.C adds the five-row grid: the user reported "Looks good" (2026-12-24), without details on the viewfinder or a first-time delay. Source: `port/patches/feature_aspect_pano/af_points.py`. Test: `port/scripts/test_aspect_af_emu.mjs`.

- **Fault (GitHub issue 1, v0.3.0 and v0.4.0):** `0x609e4d09` looks setting 270 up in four lists of the five stock shapes. For ids 6 and 7 nothing matched, the picker's map of allowed points (+60) stayed unset, and an arrow key read through it. The user's `CRASH.BIN` has PC `0x609e546e`, right after that read.
- **Lists:** headers `0x60d2a754`, `0x60d2a760` (81 points), `0x60d2a76c`, `0x60d2a778` (25 points) now point to seven rows. In a map, 0 means allowed. Both new shapes allow the middle five rows of nine.
- **Move-to table:** `0x60d2a874`, 81 rows, says where a point goes that is not allowed. The copy has two more columns (stride 22 instead of 18).
- **Drawing:** the AF box, the grid and the marks around them take ids 6 and 7 as 16:9, at `0x609fa6aa`, `0x609fa3d7`, `0x60a2a1d6` and `0x60a24745`.
- **Grid:** the dashed grid and the green one for "all points" are pictures from the camera's resources, one per shape (state 0 to 41, tables from `0x60d5aff8` on). For 6 and 7 the symbol lookup `0x6094650c` returns the 16:9 picture cut to the middle five rows. The camera cuts each picture out of its own one at the first use, if size and length are as expected; otherwise the whole grid stays. The word `AF_WIDE` says that the last shape read for the screen was 6 or 7, so Video keeps its full grid.
- **Edge:** one more key past the last allowed point selects all points, and the next one a point on the other side. The original does the same in 1:1.
- **Memory:** the region is now `0x60dbb000` to `0x60e01000`; from `0x60dbc000` on it is room for the 15 cut pictures. 60 KB of the gap are left.
- **Crash log:** the `mdr` in `CRASH.BIN` (+16) was the logger's own return address. It is now read before the logger's first call. In files from v0.4.0 and older it says nothing.
- **Not shown by the emulator:** focusing, and how long the first drawing of a cut picture takes on the camera (up to 48 KB are copied once per picture).
- **To release:** add the new sites to `release_sites` in `e120.json`.
