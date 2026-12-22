# Lens list: emulator tests

`node port/scripts/test_lens_info_emu.mjs`, 21 December 2026. Emulator-only.
Build `lens_info`: `build/lens_info/E1209999.BIN`, SHA-256 `a8ccf68a533b271a7767f5877a7da06dd72017adc8af2fc6f122a2ecb6aaf762`.

- **delete**: needs two presses, removes only that lens and its mark
- **cancel**: MENU on the keyboard keeps the old name and writes nothing
- **reload**: a saved list comes back, OK marks and unmarks, a 31-character name is kept and cannot grow
- **digits**: digits turn both ways and wrap, the cursor stops at the ends, no other characters, MENU and the shutter button leave without storing
- **create**: typed with the camera's keys, stored in both views as designed, no store of ours outside the block, and the camera's own save then makes a valid image
- **damaged**: a list with a wrong checksum counts as empty
- **foreign**: other data in the place: nothing written, the screen says so
- **save_running**: save counters differ: nothing written, the screen says so
- **stock_digits**: the camera's digit screens 0x4c, 0xa2, 0x105 look and work as in the stock firmware
- **refused_image**: camera refused its saved settings at this start: nothing written, the screen says so
- **not_loaded**: no saved image in the camera: nothing written, the screen says so
- **numbers**: 15 values set with the keys, stored, shown and shown again as digits
- **artist**: Artist Name still loads and stores its own text (63 characters), the lens list is not touched
- **raw**: 3 kinds of file header from the camera's own writer, ORF included, carry the lens
- **shooting**: two photos and playback work; nothing writes to the module's memory meanwhile; the list works afterwards
- **record**: 47 records: an electronic lens's values stay, lists that are damaged or have no mark change nothing, numbers are right, only the lens bytes change
- **section**: section 4's end, which the camera's loader asks for, now includes the new code
- **photo**: marking a lens puts name, focal length and aperture into the next photo, taking the mark away stops it; the other tags stay the same
- **photo_same**: no mark, damaged list, section 4 or our code not loaded: the photo is byte for byte the same as without the feature's part

Also checked: `caduceus_both_full_ux`, `force_defaults` and `sd_loader` rebuild byte for byte as before. `lens_info` holds every change of `caduceus_both_full_ux` unchanged, plus 29 of its own. exiftool reads the lens data from the photos and gives the same warnings as for a photo without it.

The emulator never sets the camera's "section loaded" flags, so the tests set them. It models the capture itself: the camera's own lens code does not run, and with quality set to RAW it still writes a JPEG. The ORF header was therefore made by calling the camera's EXIF writer directly.

The emulator cannot turn a dial in the menus (not on the stock firmware either), so the dial handler was called directly.

Not covered: the camera's loader copying the longer section 4, a real flash save of the block, a real ORF file, a photo with a real electronic lens, any language but English, the viewfinder display.
