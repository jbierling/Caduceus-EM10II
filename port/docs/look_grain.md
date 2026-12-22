# Grain and halation in photos, and the looks' settings page (E120 v1.4)

Status: in the v0.2.0 release; `emulator-only`, apart from the longer section 4, which a camera has loaded (2026-12-22). Evidence: [S] static analysis, [E] seen in the emulator, [C] proven on a camera by fenykl, not by this project.

## 1. What it does

- **Photos** taken with a look that has grain (LOOKS.BIN record byte 24: 0 none, 1 low, 2 medium, 3 strong) get film grain. Only brightness changes.
- **Halation:** a soft coloured glow around bright spots, before the grain. Black-and-white looks get a brightness glow without colour.
- **Settings page:** Shooting Menu 1 > Picture Mode, RIGHT on a look. It replaces the ART filter's "Filter Type / Add Effects" page for places that hold a look. RIGHT or OK on a row opens the list of its values; `*` marks the present one, OK or RIGHT takes the selected one, MENU goes back.
  - **Grain** and **Halation:** Look (its own level), Off, Low, Med, High. **Halo Color:** Look, Red, Amber, Warm, Blue. One setting for all looks. In the release; the build target `caduceus_both_full_ux` has no page and uses each look's own levels.
- Not shown in live view or in the review image right after the shot; the saved JPEG has it.

## 2. Photos: `feature_still_fx`

The camera normally goes from raw to JPEG in one hardware pass. Its e-Portrait mode takes two, with the full-size picture (4:2:2, Y0 Cb Y1 Cr) in memory between them. The route, its checks and its memory layout come from fenykl (`sdk/docs/still.md`, `sdk/lib/still_em10ii.c`, MIT License, Copyright (c) 2026 Josef Gajdusek) [C].

| Hook | Place | What ours does |
|---|---|---|
| `0x604f8d84` | in `rec_jpeg_exec` | decides whether this photo gets grain |
| `0x604fa222` | entry of `rec_yc_route` | answers "two passes" for it, the same at all five callers |
| `0x604f07d4` | the face detection call | after it: adds the grain, says "found" so that the second pass runs |
| `0x604f07fe` | the beauty effect call | leaves the effect out for our photo |

A photo stays completely stock (one pass) unless **all** of these hold: a new JPEG; grain or halation to add; picture mode Natural in its record (looks in ART places); no burst, bracket or special sequence; the block's heap is planned and usable; no other raw picture in memory, and its own not in a block the heap is about to claim. The heap check matters: without the heap the block would be at address 0 and the camera would freeze. If the face detection fails or the picture is not as expected after the first pass, "not found" makes the camera develop the untouched raw in one pass.

- **Memory planning:** `rec_plan` (`0x604f9b9d`) sets the heap aside for ART modes. It reads the picture mode at `0x604f9f03`, which `feature_caduceus` therefore leaves alone.
- **Color Creator looks** (picture mode 9) get no grain: fenykl has shown the route on a camera for Natural only.
- **Raw files** never have grain. In RAW+JPEG the JPEG can have it.

**The grain:** 8 noise tiles of 128 x 128 pixels, new for every photo, blurred to grains about two pixels wide, placed at random. All tiles share their first four rows and columns, so there are no seams. Standard deviation in the middle tones: 3.4, 6.0 and 10.0 of 255; less towards white and black; never past either end. On smaller image sizes it looks coarser. A full-size photo takes 193 million instructions [E]; fenykl measured 1.9 s for changing every pixel this way [C]. **The time on the camera is not measured.**

**The halation:** the numbers of Caduceus-EM10IV's `feature_halation_cpu`. Every 4th row is read into 64 x 64 cells: brightness above 224 counts, full at 248. Two passes of a 1-2-1 filter in both directions; gain 112, 176 or 240. Cb/Cr/Y weights: red 48/-24/72, amber 56/-48/48, warm 56/-36/30, blue 48/48/-20. Nothing is done when no cell is bright or more than a third are. A look's own level: effect 2, or effect 1 with a tint; strength 1-2 Low, 3-4 Med, 5 High. About 56 million instructions for a full-size photo [E].

## 3. Settings page: `feature_look_page`

- Key records of the Picture Mode list (config 3), RIGHT: `0x60d2d1b4`, 24 B for each of the 14 ART places. Word +20 is a function that chooses the page to open [S][E]. Ours opens page state `0x2a` for a place with a look and the stock state (9 + place) otherwise.
- State `0x2a` ("Menu Display") is opened by no key record, table or code of this camera [S]. It uses the lens page's row list `0x33` (three rows, ids `0xf50..`), which frees its own list `0x36` for the five values.
- Value lists: state `0x29`, opened only by the Accessory Port page that the lens list replaced; list `0x36`; page id `0x40`, which is new: the stock lookup jumps to `lp_page_missed` when an id is not in its table. Why not a "free" stock id: `FACTS.md`, Menu Pages.
- The other way to pick an ART filter, the Super Control Panel, has no link to this page yet.

**Storage:** bytes 24..27 of the lens list's block ([lens_info.md](lens_info.md)). Byte 0: grain, 0 Look, 1 Off, 2 Low, 3 Med, 4 High; byte 1: the same inverted. Byte 2: halation (the same values) in bits 0-3, halo colour (0 Look, 1 Red, 2 Amber, 3 Warm, 4 Blue) in bits 4-7; byte 3: byte 2 inverted. A pair that does not match counts as Look, so a word stored by an earlier build stays valid. Only `feature_lens_info` writes the block, with all its checks; if it refuses, the title says NOT SAVED.

## 4. Memory

`port/scripts/sec4_ext.py` divides the gap after section 4: lens list `0x60da5000`, photos `0x60da9000`, settings page `0x60dac000`, colour code of `feature_caduceus` `0x60dae000`, look letters `0x60dae800`, end `0x60db2000`. The section is loaded up to the last part that is built in, in v0.2.0 to `0x60db6800`. The photo hooks and the symbol hook go through stubs in the boot1 cave that check a signature word at the end of their part, so without the gap photos and symbols stay stock. The settings page has no such check: its key records would point at missing code.

## 5. Tests

`node port/scripts/test_look_grain_emu.mjs` runs the camera's own job code with stand-ins for the hardware steps (develop, encode, face detection, beauty effect).

Only a camera can show: that the photo is developed and encoded correctly with the look's colours, how the grain looks, and how long saving takes. First test: one Tri-X photo in single-shot mode with Grain at High, then one with Grain at Off for comparison.
