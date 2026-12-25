# Effects of a look, and the looks' settings page (E120 v1.4)

Status: grain, halation and halo color are in the v0.2.0 release; glow, tint and amount settings, sharpness, border and noise filter came with v0.3.0 (before it test builds 1 and 2, 2026-12-23). `emulator-only`, apart from the longer section 4, which a camera has loaded (2026-12-22), photos with glow, border and grain, which save with test build 2 (user, 2026-12-23; section 7), and the glow of v0.3.0, which can be seen in a photo (user, 2026-12-23; section 8). Evidence: [S] static analysis, [E] seen in the emulator, [C] proven on a camera by fenykl, not by this project.

## 1. What it does

- **Photos** taken with a look that has grain (LOOKS.BIN record byte 24: 0 none, 1 low, 2 medium, 3 strong) get film grain. Only brightness changes.
- **Halation:** a soft coloured glow around bright spots, before the grain. Black-and-white looks get a brightness glow without colour.
- **Settings page:** Shooting Menu 1 > Picture Mode, RIGHT on a look. It replaces the ART filter's "Filter Type / Add Effects" page for places that hold a look. RIGHT or OK on a row opens the list of its values; `*` marks the present one, OK or RIGHT takes the selected one, MENU goes back.
  - **Grain** and **Halation:** Look (its own level), Off, Low, Med, High. **Halo Color:** Look, Red, Amber, Warm, Blue. One setting for all looks. In the release; the build target `caduceus_both_full_ux` has no page and uses each look's own levels.
  - The other eight rows: section 6.
- Grain, halation, glow and border are not shown in live view or in the review image right after the shot; the saved JPEG has them.

## 2. Photos: `feature_still_fx`

The camera normally goes from raw to JPEG in one hardware pass. Its e-Portrait mode takes two, with the full-size picture (4:2:2, Y0 Cb Y1 Cr) in memory between them. The route, its checks and its memory layout come from fenykl (`sdk/docs/still.md`, `sdk/lib/still_em10ii.c`, MIT License, Copyright (c) 2026 Josef Gajdusek) [C].

| Hook | Place | What ours does |
|---|---|---|
| `0x604f8d84` | in `rec_jpeg_exec` | decides whether this photo gets grain |
| `0x604fa222` | entry of `rec_yc_route` | answers "two passes" for it, the same at all five callers |
| `0x604f07d4` | the face detection call | after it: adds the grain, says "found" so that the second pass runs |
| `0x604f07fe` | the beauty effect call | leaves the effect out for our photo |

A photo stays completely stock (one pass) unless **all** of these hold: a new JPEG; grain or halation to add; picture mode Natural in its record (looks in ART places); no burst, bracket or special sequence; the block's heap is planned and usable; no other raw picture in memory, and its own not in a block the heap is about to claim. The heap check matters: without the heap the block would be at address 0 and the camera would freeze. If the face detection fails or the picture is not as expected after the first pass, "not found" makes the camera develop the untouched raw in one pass.

- **Memory planning:** `rec_plan` (`0x604f9b9d`) sets the heap aside for ART modes. It reads the picture mode at `0x604f9f03`, which `feature_caduceus` therefore leaves alone, except while pre-capture is ready ([precap.md](precap.md)).
- **Color Creator looks** (picture mode 9) get no grain: fenykl has shown the route on a camera for Natural only.
- **Raw files** never have grain. In RAW+JPEG the JPEG can have it.

**The grain:** 8 noise tiles of 128 x 128 pixels, new for every photo, blurred to grains about two pixels wide, placed at random. All tiles share their first four rows and columns, so there are no seams. Standard deviation in the middle tones: 3.4, 6.0 and 10.0 of 255; less towards white and black; never past either end. On smaller image sizes it looks coarser. A full-size photo takes 193 million instructions [E]; fenykl measured 1.9 s for changing every pixel this way [C]. **The time on the camera is not measured.**

**The halation:** the numbers of Caduceus-EM10IV's `feature_halation_cpu`. Every 4th row is read into 64 x 64 cells: brightness above 224 counts, full at 248. Two passes of a 1-2-1 filter in both directions; gain 112, 176 or 240. Cb/Cr/Y weights: red 48/-24/72, amber 56/-48/48, warm 56/-36/30, blue 48/48/-20. Nothing is done when no cell is bright or more than a third are. A look's own level: effect 2, or effect 1 with a tint; strength 1-2 Low, 3-4 Med, 5 High. About 56 million instructions for a full-size photo [E].

## 3. Settings page: `feature_look_page`

- Key records of the Picture Mode list (config 3), RIGHT: `0x60d2d1b4`, 24 B for each of the 14 ART places. Word +20 is a function that chooses the page to open [S][E]. Ours opens page state `0x2a` for a place with a look and the stock state (9 + place) otherwise.
- State `0x2a` ("Menu Display") is opened by no key record, table or code of this camera [S]. It uses the lens page's row list `0x33` (three rows, ids `0xf50..`), which freed its own list `0x36`. Since the eight new rows it uses `0x36` itself (eleven rows, ids `0xf60..`).
- Value lists: state `0x29`, opened only by the Accessory Port page that the lens list replaced; list `0x32` (eleven rows, ids `0xf70..`; `lp_open` writes 5 or 11 into its count before the page opens); page id `0x40`, which is new: the stock lookup jumps to `lp_page_missed` when an id is not in its table. Why not a "free" stock id: `FACTS.md`, Menu Pages.
- The other way to pick an ART filter, the Super Control Panel, has no link to this page yet.

**Storage:** bytes 24..27 of the lens list's block ([lens_info.md](lens_info.md)). Byte 0: grain, 0 Look, 1 Off, 2 Low, 3 Med, 4 High; byte 1: the same inverted. Byte 2: halation (the same values) in bits 0-3, halo colour (0 Look, 1 Red, 2 Amber, 3 Warm, 4 Blue) in bits 4-7; byte 3: byte 2 inverted. A pair that does not match counts as Look, so a word stored by an earlier build stays valid. Only `feature_lens_info` writes the block, with all its checks; if it refuses, the title says NOT SAVED.

## 4. Memory

`port/scripts/sec4_ext.py` divides the gap after section 4: lens list `0x60da5000`, photos `0x60da9000`, colour code of `feature_caduceus` `0x60dae000`, look letters `0x60dae800` (to `0x60db2000`), and after other modules the settings page `0x60db8000` to `0x60dba000`. In v0.2.0 the photos' part ended at `0x60dac000` and the settings page followed there. The section is loaded up to the last part that is built in, in v0.2.0 to `0x60db6800`. The photo hooks and the symbol hook go through stubs in the boot1 cave that check a signature word at the end of their part, so without the gap photos and symbols stay stock. The settings page has no such check: its key records would point at missing code.

## 5. Tests

`node port/scripts/test_look_grain_emu.mjs` runs the camera's own job code with stand-ins for the hardware steps (develop, encode, face detection, beauty effect).

Only a camera can show: that the photo is developed and encoded correctly with the look's colours, how the grain looks, and how long saving takes. First test: one Tri-X photo in single-shot mode with Grain at High, then one with Grain at Off for comparison.

## 6. The eight rows added after v0.2.0

Values and strengths are those of the E-M10 Mark IV port, except the strengths of glow (section 8). All apply to looks in ART places only; Color Creator (develop key 9, picture mode 9) and stock modes ignore them.

**Storage:** bytes 28..31 of the lens list's block, zero in every earlier build. Bits 0-2 glow, 3-5 shadow tint, 6-8 shadow amount, 9-11 highlight tint, 12-14 highlight amount, 15-17 sharpness, 18-20 noise filter, 21-24 border, 25-31 check: `w ^ w>>7 ^ w>>14 ^ w>>21` of bits 0-24. Zero is valid and means Look for all and no border. A wrong check counts as zero.

| Setting | Where | How |
|---|---|---|
| Glow | `feature_still_fx`, before halation | `Y = blur + share * (Y - blur) / 1024`, for glow only where that is brighter. Bloom 768, Bloom+ 563, Clarity 1260; a look's own effect 1 with strength 1-5: 870, 768, 666, 563, 461; effect 3: 1100, 1180, 1260, 1340, 1420. The blur is the mean of cells of 32 x 32 pixels (16, 8 for pictures up to 2400 and 1200 wide), four rows of each, interpolated with a new value for every 4 pixels. Before that, clarity spreads the cells with 1-2-1 twice both ways; glow takes their squares, spreads them with three means of 9 cells both ways (standard deviation about 143 pixels of 4608) and takes the root. The Mark IV uses its Soft Focus hardware, so the blur is not the same |
| Shadow and Highlight Tint, Amount | `feature_split` | Orange, Green, Blue are colors 1, 10, 6 of the wheel; Low, Med, High strengths 1, 3, 5. Off in either row: none. Unlike the Mark IV, a tint with Amount on Look works: the look's strength, or 3 |
| Sharpness | `feature_sharp_off` | Off: gain zero, like the look's own flag. Low and Med: the stock stage runs with -3 and -1 at `+1061` of its parameters, then the old value is put back. EXIF keeps the camera's setting |
| Border | `feature_still_fx`, last | width `983, 1966, 2949, 3932, 4915` / 65536 of the short side; `80 ff 80 ff` or `80 00 80 00` |
| Noise Filter | `feature_nf_look` | Off, Low, Std write -2, -1, 0 to the shot record. Look: record byte 24 says 1 Low, 2-5 Off, 6 Std, else the camera's. Since this byte is also the grain level, looks with grain get less noise reduction than before. EXIF shows the value used |

- **Live view** follows a change at once: the page writes 8 to `CAD_STATE + 0x17`, and `cad_sync_look` then forces that many full rebuilds.
- **A look with effect 1 and a tint** now gets both its glow and its halation, as on the Mark IV.
- **Work:** section 8. All effects together save clearly slower.

## 7. Test build 1: reboot with Glow (camera, 2026-12-23)

Reported by the user: with the look Velvia 50 and Glow on anything but Off, taking a picture rebooted the camera; with Glow off photos were fine, and Border made no difference to the reboot. No `CRASH.BIN` was written. Whether Border alone worked was not reported. Velvia 50 has no grain, so Glow was what sent the photo down the two-pass route.

**Test build 2 (below): the user reports that it works** (2026-12-23). Several things changed at once, so which of them cured it is not known.

**Fault found by reading the code, the likely cause:** `fw_flush` called `dcache_flush_all` (`0x6007f577`) with interrupts on. That routine switches the data cache off, writes it back and then empties it, so whatever an interrupt or another task stores meanwhile can be lost or overwritten. Stock code and fenykl hold `irq_lock` around it. The emulator has no cache and cannot show this. v0.2.0 has the same fault for grain and halation.

Changed for test build 2:
- `fw_flush` holds `irq_lock`, like the one in `feature_screenshot`.
- All effects sleep one tick every few rows, so that tasks of any priority run, the watchdog's among them.
- Effects that take longer than 8 seconds are dropped (`W_SLOW`) and the camera develops the untouched raw in one pass.
- The glow used tables instead of two multiplications per pair of pixels.
- The route answers only for jobs of kind `0x1001`: all jobs of the task share one address.

Only a camera can show how the effects look, how long saving takes, and that Sharpness and the tints follow in live view.

## 8. Speed and look of the glow (v0.3.0)

With test build 2 a photo with Glow took about 8 seconds to save on the camera (user, 2026-12-23). How much of that was the glow, and whether it was visible in the photo, is not known: effects that pass the limit of 8 seconds are dropped.

| Full-size photo, whole job [E] | Test build 2 | v0.3.0 |
|---|---:|---:|
| Glow | 193 million instructions | 131 million |
| Clarity | 193 million | 142 million |

- The hot loop looks each pixel up in one small table and adds the blur's part, which is new for every second pair; it handles whole rows. Before, each pixel took two tables and each pair its own blur value.
- The blur's part is carried from row to row by additions.
- Four rows of each cell are read for the blur, not eight.
- Even areas stay exactly as they are.

Reading and writing all pixels alone took fenykl 1.9 s on this camera model [C], so the time does not halve with the instructions. The limit stays at 8 seconds: the camera's watchdog waits 10.

**First trial of 0.3.0 (camera, user, 2026-12-23,** `bd2589c1be364509733ab56a418177231dc106ca6462d40655c1207b930afeb7`**):** a photo with glow took about 4 seconds. Off, Bloom and Bloom+ looked the same. That build's glow (109 million instructions) spread light by only about 40 pixels (standard deviation) of 4608 and with the Mark IV's strengths, 14 and 27 percent: too little to see on the camera's screen. A simulation showed the same. Changed since: wider, on squares, only brighter, 25 and 45 percent. **The new glow (v0.3.0) was tried on the camera the same day:** the user sees the difference in a photo, and saving takes about 6 seconds. The user finds it good enough for now and may refine it later.

How much of those 6 seconds is the effect is not measured. Glow together with grain or halation may pass the limit of 8 seconds; the photo is then developed without effects. Not tried on a camera.

## 9. Glow on three processors (test build 0.4.D) [E]

**Tried on the camera (user, 2026-12-24):** test build 0.4.D "works well", and saving finishes in 2-3 seconds; v0.3.0 took about 6. Which Glow settings were used was not reported, and neither were the other points of the test (Clarity, several photos in a row, Glow with Grain, Wi-Fi). Those are emulator-only. The rule for the pixels has not changed: the picture is the same in every byte.

**Why:** the glow's work is per pixel, and processors 1 (Wi-Fi) and 2 (live view) have little to do while a photo is saved. fenykl's grain does the same on this camera model: 14.6 s on CPU 0 alone, now shared [C, their note]. Idea and rules for the caches are from fovea (`sdk/projects/main/main_grain_em10ii.c`, MIT, see NOTICE); the code is our own.

**How** (`feature_still_fx/still_fx.c`)
- Two rounds: measure the cells (parts of 8 rows of cells), then change the picture (parts of 64 rows). The blur of the cells in between is small and stays on CPU 0.
- CPU 0 gives each helper up to two parts ahead with the stock `cpucall_post` (`0x60071b71`: a0 function, a1 argument, d0 processor). The stock tasks `CPUCALL_CPU1` and `CPUCALL_CPU2` run them (priority 51, 1024 bytes of stack; ours uses about 250). CPU 0 does parts itself meanwhile, and at the end those nobody has begun. So a busy or sleeping helper costs time, never pixels.
- Parts are short, so other requests of the camera to those tasks wait for two parts at most.
- **Taken or cancelled:** the helper writes `taken`, then reads `cancel`; CPU 0 writes `cancel`, then reads `taken`. If both happened, the helper answers `left` and CPU 0 does the part.
- **Caches** are separate for each processor. Requests and the module's state are in uncached memory, the cells are written uncached, a helper empties its cache before and after each part. Parts must not share a cache line: if the picture's address or row length is not a multiple of 64, CPU 0 works alone.
- **Time limit:** still 8 seconds. When it is over, helpers stop at the next row; CPU 0 waits up to one more second for them, then the photo is developed without effects.
- Grain, halation and border still run on CPU 0 alone.

**Fault corrected on the way:** the module's state was meant to be uncached, but its address was made with `| 0x40000000`, which changes nothing for `0x60......` addresses. It did no harm while only CPU 0 used it. Uncached is `(address & 0x3fffffff) | 0xa0000000`.

**Time:** 2-3 seconds instead of about 6 for saving a photo, counted by the user. How much of it is the glow is not measured.

**Emulator:** it runs CPU 0 only. Case `helpers` puts these stand-ins in place of `cpucall_post` (`now`, `queue`, `leave`, `no`) and of our sleep (`sleep`):

```
.equ CORE,0x8050
.equ HEAD,0xa0e0f800
.equ TAIL,0xa0e0f804
now:   # run at once as that core
 mov d0,(CORE)
 mov a0,d1
 mov a1,a0
 mov d1,a1
 calls (a1)
 clr d0
 mov d0,(CORE)
 ret [d2,d3,a2,a3],40
.balign 128
queue:
 mov a1,d1
 mov (TAIL),a1
 mov a0,(a1)
 mov d1,(4,a1)
 mov d0,(8,a1)
 add 12,a1
 mov a1,(TAIL)
 clr d0
 ret [d2,d3,a2,a3],40
.balign 128
sleep:   # core 0: the oldest request runs, twice
 mov (CORE),d0
 cmp 0,d0
 bne 1f
 mov (HEAD),d0
 mov (TAIL),d1
 cmp d0,d1
 beq 1f
 mov d0,a0
 add 12,d0
 mov d0,(HEAD)
 mov (8,a0),d0
 mov d0,(CORE)
 add -16,sp
 mov a0,(12,sp)
 mov (a0),a1
 mov (4,a0),a0
 calls (a1)
 mov (12,sp),a0
 mov (a0),a1
 mov (4,a0),a0
 calls (a1)
 add 16,sp
 clr d0
 mov d0,(CORE)
1: clr d0
 ret [],0
.balign 128
leave:   # says that it left every part
 mov (a1),d0
 mov d0,(16,a1)
 mov d0,(20,a1)
 mov d0,(24,a1)
 clr d0
 ret [d2,d3,a2,a3],40
.balign 128
no:
 mov -1,d0
 ret [d2,d3,a2,a3],40
```
