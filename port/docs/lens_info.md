# Lens Info. Settings (E-M10 Mark II, v1.4)

A stored list of up to ten lenses that have no electronic contacts, each with a name, a focal length and an aperture value, and a mark on the one in use. New photos taken without an electronic lens carry the marked lens's data. Modelled on the E-M10 Mark IV's screen of the same name, which this camera's firmware does not have.

**Status:** in the v0.2.0 release (build target `lens_info`). On one camera (2026-12-22): the list works and a marked lens (HELIOS-44-2, 58 mm, F2.0) is in the photo. Everything else is emulator-only.

Evidence labels: **[S]** read from the stock code or data · **[E]** observed in om-emu · **[I]** inference · **[C]** seen on a camera.

## 1. Use

Custom Menu A (AF/MF), last row: **Lens Info. Settings**. Pictures: [lens_info_screens.png](lens_info_screens.png).

| Where | Key | What it does |
|---|---|---|
| List | OK on a lens | Marks it with `*` as the lens in use, or takes the mark away |
| List | RIGHT on a lens, OK or RIGHT on an empty place | Opens it for editing |
| Lens | OK or RIGHT on Lens Name | Opens the camera's own keyboard; END stores, MENU cancels |
| Lens | OK or RIGHT on Focal Length or Aperture Value | Opens a screen of digit boxes: UP and DOWN change the digit, LEFT and RIGHT move, OK stores, MENU cancels |
| Lens | OK twice on Delete | Empties the place |

- Name: up to 31 characters. The list and the lens page show a long name shortened.
- Focal length 0.1 to 2000.0 mm in tenths, aperture value 0.01 to 99.99 in hundredths; all zeros = not set. A focal length above 2000.0 is stored as 2000.0.
- The dials work as on the camera's other digit screens: one changes the digit, the other one moves, and the camera's dial setting says which.
- The marked lens goes into every photo taken without an electronic lens, until the mark is moved or taken away. The camera cannot tell which lens without contacts is mounted, or whether one is.
- Every change is put in the settings memory at once; the camera writes that to flash when it is switched off. Taking the battery out before that loses the changes since the last power-off [I].

Differences from the E-M10 Mark IV: ten fixed places instead of a "create" entry, `*` instead of a tick, Delete is a row instead of the trash button, focal length up to 2000.0 mm instead of 1000.0 mm. Texts are English only.

## 2. Storage

512 bytes at image offset `0x1c000`, the reserve described in [internal_storage.md](internal_storage.md).

| Offset | Content |
|---|---|
| 0 | `CADLENS1` |
| 8 | u16 version 1, u16 size 512, u16 count 10, u16 lens in use (1 to 10, 0 = none) |
| 16 | u32 number of changes, u32 CRC-32 of the block with this word 0, 8 bytes zero |
| 32 | 10 × 48 bytes: name (32, zero-terminated), u32 focal length and u32 aperture value in 1/100 (0 = not set), 8 bytes zero |

- Anything that is not a whole, undamaged block counts as an empty list.
- `put_block()` in `lens_info.c` is the only code that writes settings memory. It writes with interrupts locked, cached and uncached, as the marker build did on the camera.
- Nothing is written when a check fails. The title then says NOT SAVED; the list shows the reason:

| Reason | Meaning |
|---|---|
| 1, 2 | The settings bank is not where the map says |
| 3 | Wrong image id, or no saved image loaded |
| 4 | The camera refused its saved settings at this start |
| 5 | A save is under way; the next change tries again |
| 6 | Other data is in the reserve |

A full reset in the menu will not empty the list: the marker survived it on the camera [C]. Use Delete.

## 3. How the screens work

The stock menu code draws everything from tables. The module supplies new tables and callbacks; no stock instruction of the menus is replaced by a jump.

| Part | Stock item used |
|---|---|
| Row in Custom Menu A | Copies of tab `0x846`'s rows (`0x60d3b570`), row ids and key records, one longer |
| List page | Page state `0x28`, config `0x28`, row list `0x2f`, page `0x18` (Accessory Port sub-page) |
| Lens page | Page state `0x32`, config `0x48`, row list `0x33`, page `0x21` (no stock record opens it) |
| Keyboard | Controller state `0x57`, keyboard slot 3 (Accessory Port device name) |
| Digit screen | Controller state `0x54` (was keyboard slot 2, Accessory Port pass code), controller class `0xe` slot 42, GUI class `0x20`, screen 248 with widget group `0x60e6` and data id 99 |

- The Accessory Port menus never show on this camera (the fenykl project, `ui_em10ii.c`, found this on a real E-M10 II) and no other stock record opens these pages [S]. Artist Name and Copyright Name use keyboard slots 0 and 1 and are unchanged [E].
- Page states: `0x60d27a78`, 24 B: state, `0x16`, config, `0x30`, page. Configs: `0x60d30dcc`, 36 B. Row lists: `0x60d33b30`, 12 B. Pages: `0x60d73b30`, 20 B [S].
- Key record, 24 B: 1, row id, callback, group (`0xe` page, `8` controller), state, 0. The callback returns 4 to open the state, 1 for "handled" (the page is redrawn) [S][E].
- Keyboard text object `0x619a5de0`: +20 UTF-16 buffer, +24 length, +28 maximum. Load and store functions per slot are set at start-up by `0x60a039e2`; the module changes the two for slot 3 at `0x60a03a4d` and `0x60a03ad1` [S][E].

**Digit screen.** Screen 248 is a stock digit screen that no controller state opens [S]. The stock classes stay; these pointers and numbers change:

| Address | What | New |
|---|---|---|
| State `0x54` in `0x60d26350` | Controller class, slot, GUI class | `0xe`, 42, `0x20` |
| `0x60d536b0`, entry of slot 42 | Open function | Our key handlers (+44 to +68 of the controller) and the present value; cell count (+82) 0, because the digits are in our own memory |
| `0x60d6b2f4`, `0x60d6b2e8` | GUI class `0x20`: draw method, title | Ours |
| `0x60960f18`, `0x60990fe7`, `0x60991046` | Widget group: size, number of widgets (twice) | 988 bytes, 30 |
| `0x60c2ac8c` +`0x16c`, +`0x190`, +`0x1a8` | Widget group methods: first draw, data changed, make widgets | Ours |

- The widgets are copies of the stock "dpi Settings" screen's records (list `0x615e978c`), with a fifth digit and the texts F, point and mm.
- Widget record: u16 type, u16 id, pointer to **two** rectangles (x, y, width, height; u16 each): one for a 640-wide screen, one 40 further right for a 720-wide one [S][E].
- Dial setting: camera setting 170; at 22 (the emulator's value) the main dial changes the digit [S][E].

## 4. Place in the firmware

Code at `0x60da5000`, tables at `0x60da6800`, working memory at `0x60da8000`, end `0x60da9000`. This is the unused gap after section 4. The end of section 4 that `section_end` returns (`0x60042049`, stock `0x60da5000`) is raised to the last part built in (`port/scripts/sec4_ext.py`; `0x60db6800` in v0.2.0), so the camera's loader copies it from flash with the rest. Bytes 24..27 of the stored block belong to the looks' settings page ([look_grain.md](look_grain.md)).

- The loader takes the length from `section_end`, and the flash image is laid out in one piece, gap included [S].
- **The camera loads the longer section** [C, 2026-12-22: the lens list, which lives there, works]. The emulator loads the whole firmware at once, so it cannot show that the camera's loader does it; it only shows that `section_end` returns the new value [E].
- If the gap were not loaded, photos would be written as usual (section 5), but the row in Custom Menu A would point at memory without our tables, and opening Custom Menu A or the row could stop the camera. The camera would start as usual, because no start-up code uses the new memory [I]. The one start-up change stores two addresses without calling them [S].

## 5. Lens data in photos

`li_exif()` in `lens_info.c` fills the lens fields of a photo's EXIF record just before the camera writes the record to the file.

| Field | Record offset | Written from |
|---|---|---|
| LensModel `0xA434`, Olympus LensModel `0x203` | +2480, +2844 | Name |
| FocalLength `0x920A` | +2388 | Focal length, exact |
| Olympus Min/MaxFocalLength `0x207`, `0x208` | +2884, +2886 | Focal length in whole mm |
| FNumber `0x829D` | +2396 | Aperture value |
| MaxApertureValue `0x9205`; Olympus `0x205`, `0x206`, `0x20A` | +2372; +2880, +2882, +2890 | Aperture value as 256 × APEX; 0 below F1.0, which these fields cannot hold |
| LensSpecification `0xA432` | +2448 | Focal length and aperture value |

- FNumber is the value from the list, not the aperture set on the lens: the camera cannot know that.
- A field that is not set in the list stays as the camera left it. Olympus LensType stays "None".
- **When:** only if the record has no focal length, no Olympus lens type and no lens name. The camera's own lens code fills these for an electronic lens and leaves them empty without one (`0x6016260c`, no-lens branch `0x60162634`) [S]. An electronic lens that does not report to the camera counts as no lens.
- **Only new photos:** the hook is on the two writer calls of the shooting code, `0x604f93fe` (JPEG) and `0x604fec6b` (ORF), not on the writer `0x6050e78f`. Copies edited in playback are written by `play_exif_build_header` with a call of its own (`0x60e8cd66`) [S], so an old photo never gets today's lens. Movies are not changed.
- Each shot starts with a fresh copy of the blank record (`0x6050e774`) [S][E], so nothing carries over to the next one.
- The list is read straight from settings memory (uncached), with all checks of section 2; the hook shares no variables with the screens.
- **Gate** at `0x60661fd0` (free end of section 3, 35 of 48 bytes): goes to our code only if the camera's flag for section 4 is set (`0xa1c18044` bit 3, set by the loader at `0x6004211d` [S]) and the last word of our own memory is there (`0x60da8ffc`). Otherwise the photo is written the stock way.

## 6. Files and tests

- `port/patches/feature_lens_info/`: `lens_info.c` (all logic), `glue.s` (calling-convention adapters and the photo hook), `layout.py` (addresses and limits), `patch.py` (tables, gate), `regen.sh` (compiles the C file to `lens_info.gen.s` with the gcc in `fovea/toolchain`; the builder itself needs only the assembler).
- `node port/scripts/test_lens_info_emu.mjs`: 20 cases, results in [test_logs/lens_info_emu.md](test_logs/lens_info_emu.md).

## 7. Still to check on the camera

All values of the digit boxes; a photo with an electronic lens keeps that lens's own data; the same for a raw file.
