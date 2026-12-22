# Screenshot button

Saves what the camera's screen shows as a PNG file on the card. Status: in the v0.2.0 release. On one camera (2026-12-22) a screenshot of the playback information screen was correct; everything else is `emulator-only`.

## Use

1. MENU, Custom Menu (gears), B. Button/Dial, Button Function.
2. Choose a button: Fn1, Fn2, Fn3, the movie button, Delete, or L-Fn on lenses that have it. Press right.
3. In the list, **Screenshot** is just before Off. Press OK.
4. Press the button. Wait about two seconds before you turn the camera off or take the card out.

The files are in the top folder of the card: `SHOT0000.PNG`, `SHOT0001.PNG` and so on. A number that is already there is never overwritten. The size is 720 x 480 from the rear screen and 1024 x 768 from the viewfinder.

- It works in live view, in the menus and in playback. While a button is set to Screenshot it does nothing else, on any screen.
- **Delete** takes screenshots in live view only. In playback it still deletes, and in the menus it keeps its normal job.
- The movie button no longer starts a movie while it is set to Screenshot. In movie mode the button keeps its normal job, and there are no screenshots.
- The arrow buttons cannot be chosen: the menus need them.
- **Read the card with a card reader.** Once a USB cable was connected, no screenshot is saved until the camera was off and on again. The camera's idea of the card can be out of date after a computer changed it.
- Nothing is saved without a card, with HDMI output, or while an earlier screenshot is being written.
- There is no sound or message.
- Focus frames and face frames can be missing: the camera draws them on a layer of their own that is not read.

## How it works

`port/patches/feature_screenshot`. The menu entries are made by `feature_ir_swap`, which owns the longer copies of the lists.

| Step | Where |
| --- | --- |
| Key events | `0x6018052b`: press and release of a button set to `0x3bf` are taken out |
| Work | own task `CADSHOT`, priority 55, made at the first press (16 KB buffer and 8 KB stack from the camera's memory pool) |
| Copy | first block of the picture memory (`0xa33e8c00`), borrowed with the camera's own calls and only if it and the 13 pools over it are free; given back afterwards |
| No copy | in playback, or when the block is in use: the layers are read straight from the display's memory |
| File | PNG without compression, 5 to 7 lines at a time |

A file that could not be finished is removed. The PNG has a comment with the display's settings, to help find out about a wrong picture.

## Checks

`node port/scripts/test_look_grain_emu.mjs screenshot shot_rules`: the function is chosen in the menu; the files are compared with the emulator's screen; the colors of a made-up live picture, the second picture layer, the viewfinder size, the numbering and the cases where nothing may be written.

The emulator has no live picture and its display registers cannot be written, so the picture layers are tested with a copy of those registers. **Not checked yet:** a real live picture, the time a screenshot takes, and the borrowed block on a real camera.

## Sources

Addresses, layer formats and the rules for the borrowed block: fenykl (`sdk/lib/shot.c`), MIT License, Copyright (c) 2026 Josef Gajdusek. The button function and the second picture layer in its own window: Olympus-EM5ii-Firmware (yogihybo), Apache License 2.0.
