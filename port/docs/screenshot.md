# Screenshot button

Saves what the camera's screen shows as a PNG file on the card. Status: in the v0.2.0 release. On one camera (2026-12-22) a screenshot of the playback information screen was correct; the SAVING sign works on the camera (user, 2026-12-25, test build 0.4.W: "looks good"; the screens, the viewfinder and the seconds it stays were not reported one by one). Everything else is `emulator-only`.

## Use

1. MENU, Custom Menu (gears), B. Button/Dial, Button Function.
2. Choose a button: Fn1, Fn2, Fn3, the movie button, Delete, or L-Fn on lenses that have it. Press right.
3. In the list, **Screenshot** is just before Off. Press OK.
4. Press the button. **SAVING** shows, normally in the top right corner. When it is gone the file is closed: now the camera can be turned off or the card taken out. (Up to v0.4.1 there is no sign: wait about two seconds.)

The files are in the top folder of the card: `SHOT0000.PNG`, `SHOT0001.PNG` and so on. A number that is already there is never overwritten. The size is 720 x 480 from the rear screen and 1024 x 768 from the viewfinder.

- It works in live view, in the menus and in playback. While a button is set to Screenshot it does nothing else, on any screen.
- **Only in the emulator (2026-12-27):** in playback without information, a 4:3 photo on the monitor has a window of 640 of 720 (`0x9c0000a4` = `0x00460280`); `layers()` takes that for another display: result 12, no file. On the camera the same screenshot is saved (user, 2026-12-27), so the window must be another one there.
- **Delete** takes screenshots in live view only. In playback it still deletes, and in the menus it keeps its normal job.
- The movie button no longer starts a movie while it is set to Screenshot. In movie mode the button keeps its normal job, and there are no screenshots.
- The arrow buttons cannot be chosen: the menus need them.
- **Read the card with a card reader.** Once a USB cable was connected, no screenshot is saved until the camera was off and on again. The camera's idea of the card can be out of date after a computer changed it.
- Nothing is saved without a card, with HDMI output, or while an earlier screenshot is being written.
- The sign is not in the file. It also goes away when a file could not be finished. If it never shows, nothing is being saved, see above. (On a screen with no plain spot for it, it would stay away too; none was found.)
- There is no sound.
- Focus frames and face frames can be missing: the camera draws them on a layer of their own that is not read.

## How it works

`port/patches/feature_screenshot`. The menu entries are made by `feature_ir_swap`, which owns the longer copies of the lists.

| Step | Where |
| --- | --- |
| Key events | `0x6018052b`: press and release of a button set to `0x3bf` are taken out |
| Work | own task `CADSHOT`, priority 55, made at the first press (16 KB buffer and 8 KB stack from the camera's memory pool) |
| Sign | drawn at once into the memory of the uppermost menu layer, at a place of one color, looked for from the top right corner on. So it can be taken out of the copy, and off the screen, exactly |
| Copy | first block of the picture memory (`0xa33e8c00`), borrowed with the camera's own calls and only if it and the 13 pools over it are free; given back afterwards |
| No copy | in playback, or when the block is in use: the layers are read straight from the display's memory |
| File | PNG without compression, 5 to 7 lines at a time |

Order: sign, copy, look for a free number on the card, write, close, take the sign away. The camera has two buffers for the menu layer and changes between them. While it writes, the task looks after every few lines whether the sign still stands in the one that is shown, and draws it again if not: so it also shows on a screen that is opened meanwhile. Only points that still have the sign's colors are put back. The method is the one of Caduceus for the E-M10 Mark IV, where it works on the camera.

A file that could not be finished is removed. The PNG has a comment with the display's settings, to help find out about a wrong picture.

## Checks

`node port/scripts/test_look_grain_emu.mjs screenshot shot_rules shot_sign shot_sign_finder shot_sign_moves shot_sign_card`: the function is chosen in the menu; the files are compared with the emulator's screen; the colors of a made-up live picture, the second picture layer, the viewfinder size, the numbering and the cases where nothing may be written. The sign: seen on eight kinds of screens and in the viewfinder, not in the files, both buffers as before afterwards, there again after a change of screen, and the whole file on the card at the moment it goes. The emulator's own pictures leave the sign out; the test reads it from the layer's memory.

The emulator has no live picture and its display registers cannot be written, so the picture layers are tested with a copy of those registers. **Not checked yet:** a real live picture, the time a screenshot takes, and the borrowed block on a real camera.

## Sources

Addresses, layer formats and the rules for the borrowed block: fenykl (`sdk/lib/shot.c`), MIT License, Copyright (c) 2026 Josef Gajdusek. The button function and the second picture layer in its own window: Olympus-EM5ii-Firmware (yogihybo), Apache License 2.0.
