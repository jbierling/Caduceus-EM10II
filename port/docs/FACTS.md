# Verified E120 v1.4 Facts (Olympus OM-D E-M10 Mark II)

All addresses are runtime addresses in `0x0100` (`main-code-01`, base `0x60021020`, length `21,364,672` B, decoded SHA-256 `309682c05a96d3079ebcae598169d487fea7f8b2531d8ae99445d63e80ea7a39`) unpacked from `OLY_E_120_1400_0000_0000.BIN` (SHA-256 `ff9d302318ecf6e06c0b31c181fc6a185e93623e819749db31cec7977fa92052`).

## Architecture & Container

- **CPU:** MN103 / MN103S base ISA (`udfu01` native prefix in stock ROM; NO AM33-2 instructions). 3 MN103 cores (`core_id` word at `0x8050`).
- **OE Container:** 3 blocks (`0x0100` main code @ `0x40300000`, `0x0101` lang/GUI @ `0x41760000`, `0x0106` @ `0x43160000`). **No `0x0102` / C3D block.**
- **Section Loader:** `boot0` (`0x600211bf`) copies `0x60030000..0x60128800` at reset. Async DMA loads sections `1..8` in strict linear order (`1 -> 2 -> 3 -> 4 -> 5 -> 6 -> 7 -> 8`), setting bit `n - 1` in `u8 @ 0xA1C18044` (`section_wait` `0x6004206f`).
- **Section End & Descriptors:** `section_desc_table` `0x60026cd0` (`8 x 12 B`), `section_end` `0x6004200d` (`case 1..8` imm32s at `0x60042031..0x60042069`).

## Core Kernel, Allocator & Property Registry

- `malloc` `0x600233df` (`[], 4`, `d0 size -> a0 ptr`), `free` `0x6002341e` (`[], 4`, `a0 ptr`).
- `get_tid` `0x60031be2` (`-> d0`), `dcache_flush_all` `0x6007f577` (`[d2], 8`; call it only inside `irq_lock`: it switches the cache off, writes it back and empties it), `irq_lock` `0x60088483` (`[d2], 8`), `irq_unlock` `0x600884cc` (`[d2], 8`).
- `appevent_post` `0x60042428` (`[d2,d3,a2], 16`).
- `prop_getter` `0x60076b84` (`[d2,d3], 12`, `d0 prop, d1 elem, a0 override -> d0`), `prop_obj_get` `0x60076b5a`, `prop_table` `0xA1BE81F4` (`8 * (prop >> 4) + 4`).
- `setting_map` `0x603AA9E0` (`0x404 x {u16 prop, u16 elem}`):
  - `sid 28`: `0x8321` (LV info mode)
  - `sid 111`: `0x9481` (Picture Mode)
  - `sid 270`: `0x3081` (Aspect Ratio: `4:3=1, 16:9=2, 3:2=3, 1:1=4, 3:4=9`)
  - `sid 461/462`: `0xdd61[0/1]` (Sharpness / Contrast)
  - `sid 463/464`: `0xdd71[0/1]` (Saturation / Gradation)
  - `sid 472/473`: `0xddd1[0/1]` (Color Creator Hue / Vividness)
  - `sid 897`: `0x84b1` (Picture Mode sub-member / Color Creator / ART variant)
  - `0xC082`: Body firmware version (`u32`, `0x01040000` or similar)
- `validator_table` `0x6038FF24` (`753 x 20 B`, `{u16 sid, u16 vflags, u32 p1, u32 p2, u32 flag, s32 step}`).

## SD / Card I/O (`sec 3`)

- `rpc_fopen` `0x60564829` (`[], 4`, `a0 path, a1 mode -> a0 FILE*`, `0` on error). Note `0x60564240` / `"C:\\..."` DOS paths (`8.3` names like `C:\EM10MOD\LOOKS.BIN`).
- `rpc_fclose` `0x60564832` (`[d2,a2,a3], 16`).
- `rpc_fwrite` `0x605648af` (`[d2,d3,a2,a3], 24`, `a0 buf, d0 size, d1 n, a1 fp`).
- `rpc_fread` `0x605649bb` (`[d2,d3,a2,a3], 24`, `a0 buf, d0 size, d1 n, a1 fp`).
- `fileif_fseek` `0x60564ab4` (`a0 fp, d0 off, d1 whence`; **whence `2 = SET, 0 = CUR, 1 = END`**).
- `fileif_stat` `0x60564e3e` (`a0 path, a1 statbuf`) & `fileif_is_mounted` `0x60565604` (`a0 "C:\\"` -> `d0 = 1` when card mounted & bit `0x10` set).
- `fileif_mkdir` `0x60564c8d` (`a0 path, d0 attr`).

## Image Development Pipeline (`sec 3`, TruePic VII)

- `dev_stage_list` `0x604ba774` (`[d2,d3,a2,a3], 40`, `a0 = dev_ctx`; callers at `0x604bab27`, `0x604bab43`).
  - `dev_ctx+4` = `input`, `dev_ctx+12` = `output`, `dev_ctx+48` = effect key `{class, variation, mode}` (`0x00000002` Natural, `0x00000009` Color Creator, `0x01vvmm..` stock ART: low byte = picture mode 100..122, `0x0101006b`/`0x0102006b` = **Cross Process**, high byte 2 = scene mode), `dev_ctx+56` = `dirty_flags` (bit `2` = effect key changed). [S] *Corrected: earlier notes called 0x0101006b Color Creator.*
- `dev_stage1_ccm` `0x604b6acd` (`[d2,d3,a2,a3], 84`): builds 3×3 CCM via `0x604b6a22` (`0x80` = `1.0` fixed-point) and writes it as nine `s16` to `output+88..104`. *Corrected: earlier notes said `output+0..16`, where a matrix has no effect.* The E-M5 II port (Apache-2.0) found the same place on that camera.
- `color_selector` `0x604b7aff` (`[d2,d3,a2,a3], 100`):
  - ART/Picture Mode branch hashes `(48, dev_ctx)` against `0x60601844`, calls `0x604b7a8d(output, tbl1_6x_u16, tbl2_6x_u16)` storing 6 pairs (`12 x u16`) into `output+108..128`.
  - Cross Process branch (`0x604b7ec8`, `cmd == 0x0101006b` / `0x0102006b`) calls `0x6046b81a`/`0x6046b82c` (`0x6046b6f0`) and writes `output+108..128` at `0x604b7fdc`.
- `sharpness_stage` `0x604b8e7a` -> `0x604b8de7`: packs `(H | (V << 16))` into `output+132` (`u32`) and clears bit 29 of `output+136`.
- **12-sector colour stage** `0x604b974d` -> `0x604b93d8` / `0x604b922d`, called at `0x604ba814`: 12 records of 24 B at `output+676`, `u32` mask at `output+964`, ten curve pointers at `output+5172..5208`. Upload `0x604790a2`, curves `0x60479960`, when bit 4 of `(100, ctx)` is set. *Corrected: earlier notes called it `tone_lut_build` and said this camera has no 12-sector engine.* Looks write it (`cad_sect_hook`) for live view and photos alike; `color_selector` stays stock. [S][E]
- Highlights, midtones and shadows of a look go through the stock tone control: make `0x60481ed8`, apply `0x60482199`. The look's tone hook runs after the tint stage. [S][E]
- `gamma_stage` `0x604b9ebf` -> `0x604b9e61` (`0x604b986b`, single 256×`u16` curve buffer at `output+4660`, pointer at `output+4656`) + `0x60482199` curve modifier.
- `chroma_stage` `0x604b9f81` + `effect_key_map` `0x604bdc9e` + `0x604ba622`: monochrome/desaturation & tint handling (`output+76`).
- `wb_base` `0x60211800..0x60211860` (`0xAA6A`, `0xAA4A`, `0xAA5A`) & `wb_lv_cmx` `0xA1C180F8`.

## EXIF, Aspect Ratio, Movie `tkhd`, Still YC, Firmware UI & NMI

- `EXIF`: `0x6050f87c` copies `32 B` `ImageDescription` (`0x010E`) to `exif_buf + 1448` (`0x5A8`); `0x6050f907` fills `117 B` spaces for `UserComment` (`0x9286`) at `exif_buf + 2196` (`0x894`). Both are in `0x6050f811`, which only builds the power-on template (called once, from `0x6050e74b`); hooking there never reached a photo (`camera-tested`: `PC221794.JPG` had no name). `0x6050e774` copies the template into each shot record, and `0x6051000e` (record at `(8,sp)`) then fills it for every photo. The emulator's own photo files come from the template and skip `0x6051000e`, so its test passed while the camera wrote nothing. `feature_exif_name` hooks the copyright read there, `0x60510fc7`, and takes the look from the record's own `+19175`. In-camera edits have 0 there and keep the original's text. [S][E]
- `EXIF` writer `0x6050e78f` (`[d2,d3,a2,a3], 40`, `a0` = record, `a1` = output; record `+0x47c4` = 0 or 1 JPEG, 2 ORF): called at `0x604f93fe` (new JPEG), `0x604fec6b` (new ORF), `0x60e8cd66` (playback edits). Blank record `0x618943fc`, 20004 B, copied for each shot by `0x6050e774`. Tag table `0x606190f8`, 509 x {u16 tag, u16 type, u32 size, u32 offset}. Lens values: `0x6016260c`, no-lens branch `0x60162634`. Lens fields and the hook (emulator-only): [lens_info.md](lens_info.md), section 5.
- `Aspect Ratio`: `0x60615078` (`16 B` rows `{x, y, w, h, crop_rect}`) read by `0x605022a3`, `0x605025e2`, `0x6050dc10`; validator `sid 270` at `0x6038f65a` (`01 03 02 04 09`).
- `Movie tkhd`: `0x6103c69e` copies 9 `u32` identity matrix words from `0x610b5388` to `tkhd + 48`.
- `Still YC / Grain`: `rec_jpeg_exec` `0x604f8d3d`, `rec_yc_route` `0x604fa222`, `rec_beauty` `0x604f0a33`, `0x8001` grain `0x6045af80`.
- `UI / Setup Version`: `startVersionCheckMenuSubAppStateMisc` (`0x60926078`, state `0x09000006`); `0x609884f0` / `0x60989d20` call `gui_widget_set_text` (`0x60974f9c`); `pmode` / `SCP` panel refresh in `0x609bdd4e` / `0x609be075`.
- `NMI Vector`: `0x60030008` -> `0x6006d990` -> saves `PSW/PC` to `0x60000008/0x6000000c`, calls `0x6008859d`.

## Menu Pages and Keyboard

- Page states `0x60d27a78`, configs `0x60d30dcc`, row lists `0x60d33b30`, pages `0x60d73b30`; text keyboard object `0x619a5de0`, slots 2 and 3 are Accessory Port only. Screen 248 (GUI class `0x20`) is a digit screen no state opens. Used by the lens list (emulator-only): [lens_info.md](lens_info.md).

- **Free ids cannot be found from the tables alone.** Page `0x1b` is named by no state record, but the page constructor (`0x60a5db67`) turns `0x1a` (Slideshow, playback) into `0x1b` in one mode. Row lists `0x19`, `0x23..0x2b`, `0x37`, `0x56..0x5a` are named by no config, but by a second table (`0x60d31d64`, 16 x 12 B: key, list, n, records). Pages `0x2e` and `0x2f` are opened by state tables of other groups (`0x60d29470`, `0x60d27a54`). Page state `0x22` is Live Composite. An early build of the look settings used `0x1b` and `0x19`; it was never released. [S]
- A new page id needs no free one: page lookup, loop from `0x60a5dbe1`; the check at `0x60a5dc00` is made to run only for ids that are not in the table, and jumps to our code (`feature_look_page`). [S][E]
- Row lists: loop at `0x609ed8a3`, 70 records of 12 B; the list class copies the row ids when a page opens, so a count changed before that takes effect. List `0x32` (stock: one row, `0x236`) is named by no config, not by the second table and not by the table of special lists `0x60d34020` (37 x 8 B); the look settings' value page uses it. [S][E]

## Symbols (E120 v1.4, `emulator-only`)

- Drawing routine `0x609406a5` (after the registers are saved; `a0` canvas, `a1` pointer to the table entry, `d0` x, `d1` y, clip width and height at `(44,sp)`, `(48,sp)`). Table pointer at `0x615f3d14`; id to entry `0x6094650c`; blitter `0x60940748`. Formats: 10 = 8 bit run-length, drawn in software; 14 = compressed, drawn by hardware. Colours: 4 white, 16 black, 0 clear. [S][E]
- Symbols of ART 1..14: menu 44x32 `5e3..5ec, a41, 63e, 9f, a0`; live view and panels 50x38 `238..241, 971, 2b0, 254, 255`; large 64x48 `227..230, 96e, 2b1, 7b, 7c`; mode badge 54x54 `4a4..4ab, 4a3, 515, 93b, 6c4, 259, 25a`. [E]
- `feature_look_icon` draws two letters in their place for a slot that holds a look: the first character, then the first of the second word, else the second character (Velvia 50 = V5, HP5 Plus = HP). Without LOOKS.BIN, and for slots without a look, the stock symbol is drawn. [E]

## Settings Memory

- MODE bank: RAM `0x61b3cac0`, `0x20000` B, id `0x2c`; stock records end at image offset `0x15a43`. Save, load and spare area: [internal_storage.md](internal_storage.md).
- Settings load before the updater's tasks exist; the updater itself does not read them. Full reset `0x602a45d7` sets values one by one. Start-up reset after a refused image: `0x6029b9b3`, flag `0xa1bf83f4`. Recovery build `force_defaults` (emulator-only): same document, section 7. A marker (test build since removed; 16 bytes at image offset `0x1c000`): survived power-off, battery removal, settings reset and flashing on one camera: section 8.

## Film looks: how a look replaces an ART effect (2026-12, `emulator-only`)
- A look in an ART slot must run the plain Natural pipeline. Picture mode (prop `0x9481`, 100..122) is copied at six sites. Five go through a wrapper that reports 2 while a look owns the slot: `0x605b4880` live view, `0x60237dc1` shot record, `0x6023b8ce` / `0x6052a69e` / `0x6052ba23` exposure. The sixth, `0x604f9f03`, is the photo memory planner (`rec_plan` `0x604f9b9d`), not exposure as noted here before; it stays stock, because for ART modes it sets aside the memory that grain needs. The property itself is not changed. [S][E]
- **Live view has a seventh copy of the picture mode, and it is the one that chooses the effect.** The frame fill `0x6051f3ac` copies about 80 settings in one go through a table (`{u32 id, type, offset}`, 27 rows at `0x606238b0`; picture mode at `+63`, ART add effects `+24..+34` of the block at frame `+328`; five frames of 608 B from `0xa1c2bee0`). It used to see 105 for Kodachrome 64 and ran the slot's own effect (Grainy Film, black and white) in live view only. `cad_lv_hook` at `0x6051f3f1` puts 2 (Natural) there when a look owns the slot. The user saw the fault on the camera and, with the fix, the right color (Kodachrome 64, 2026-12-22). A second table (`0x606242a8`) belongs to the time-lapse movie maker and stays stock. [S][E]
- Shot record: `+18475` picture mode, `+18476/18477` and `+19160..19169` ART effect options, `+19175` unused by stock, now look index + 1. The fill is `0x602370a5` (options) then `0x60237ce2` (mode). `0x604ef0b6` reloads the record per ART-bracketing frame. [S]
- ART bracketing (prop `0xd191`) keeps every ART effect stock. [S]
- Live view keeps one develop output block per stream; a stock stage rewrites its part only when its dirty bits are set. Anything that remaps a value in place must run only on frames where stock rewrote it. The earlier build remapped the tone curve every frame, so contrast crept up until a half-press rebuilt it. Measured in the stock routine `0x604ba774`, entry 40 went 146, 131, 116, 100, 83, 65 over six frames; now constant. [E]
- **Sharpness:** `0x604b8e7a` works only when `(56,ctx) & 0x02000806` or an override (`+960` of the parameters) is set. It takes gain `clamp(base[class] + s8 at +1061 of the parameters + 5, 0, 10)` from the pointers at `0x615dff78` into output `+132`. `+1061` is -2..2 from the menu; -3 also works. [S][E]
- **Noise Filter:** property `0x9719` (-2 Off, -1 Low, 0 Standard, 1 High) is copied to shot record `+18462` at `0x602371f9` in the fill `0x602370a5`; the job (`0x604f2b46`) and the EXIF record (`0x605101e6`) read it there. The fill runs in the emulator when called, not when a photo is taken. [S][E]
- **Photo picture size:** tables `0x60614a80` (width) and `0x60614c0c` (height), 44 B for each aspect id 1..9, u16 per image size. The picture of the two-pass route is already cut to the aspect. [S]
- Develop output `+5583` is padding; it holds look index + 1 so a look change forces one rebuild. [S]
- Photos: the normal route (`rec_yc_route` `0x604fa222` = 0, develop `0x604f8ea9`) goes from raw to JPEG in one hardware pass, so there is no picture in memory to change. The e-Portrait route `0x604f0733` develops a full-size 4:2:2 picture into a 0x3d5b851-byte block and encodes it in a second pass. fenykl uses it on a real E-M10 II [C, theirs]; how this port uses it for grain: `look_grain.md`.
- **Grain** from LOOKS.BIN is applied to photos (`feature_still_fx`, `emulator-only`). **Halation** and its colour too (same module). **Split toning** is applied in live view and photos (`feature_split`, `emulator-only`): stage `0x604b85af` takes three curves for red, green and blue (256 x `u16`, 0..1023) from the selector `0x604b8098`, normally the same one three times; the hook at `0x604b85c9` puts bent copies in their place. The camera keeps what it made from a curve as long as the address stays the same, so two sets are used in turn. 19 of the 32 starter looks ask for it (not six, as noted here before; Bleach Bypass does not). Glow/clarity and border are applied to photos (`feature_still_fx`), sharpness in live view and photos (`feature_sharp_off`), noise filter to photos (`feature_nf_look`): `look_grain.md`. **Not applied:** white balance shift (no shipped look uses it), and the border bit in a look's flags (the page's Border setting decides, as on the E-M10 IV).
- Tri-X and HP5 are black and white because the three rows of their matrix are the same, not because of their class byte. [S]
- **Name on the playback information screen** (`feature_play_name`, seen on the camera 2026-12-22 for a Kodachrome 64 photo): the screen shows the photo's picture mode, which is Natural or another stock one for a look. The look's name is read from the photo's UserComment while the camera parses the file (`0x602d6596`), travels in an unused half word next to the picture mode (`0x608a3dd4`, `0x60686957`) and replaces the text number at `0x60958e0a`. Photos only: movies (`0x60958313`) keep the stock text. [S][E]
- Not covered: in-camera RAW edit with a look selected.

## Button functions and the display (2026-12, `emulator-only`)
- Function id `0x3bf` is allowed by the stock mode rules wherever Preview is, and no other code knows it, so the camera treats it as Off. [C, fenykl][E]
- Every key event is posted from `0x6018052b`; press `0x0200cccc`, release `0x0201cccc`. Codes: Fn1 `000b`, Fn2 `1209`, Fn3 `1224`, movie `120a`, L-Fn `2202`, Delete as CUSTOM8 `1225`. [S][E]
- Icons: three layers of 896 x 600 bytes, shown addresses at `0xa1c1a070`, palettes at `0x619ae019` (`R G B`, opacity 0..32, 31 is opaque). Picture layers: `0x9c001c38` shown address, `0x9c0000a4` window, YCbCr 4:2:2. Details: [screenshot.md](screenshot.md). [C, fenykl][E for the icon layers]
