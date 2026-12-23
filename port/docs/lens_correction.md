# Lens Correction button function (`feature_lens_corr`)

Status: switching the correction on and off in live view with the button works on the camera (user, 2026-12-23, test build 2, DJI 15mm F1.7), and the sign was seen there (user, 2026-12-23, test build 3). Everything else, with photos, movies and the menu text, is **emulator-only**. Build target `lens_corr` (the release plus this); not in a release yet.

Custom Menu B > Button Function > a button > **Lens Corr. (On)** (after IR Swap). Each press in the shooting screen turns the corrections off or on again, for every lens. They are on at every start.

While they are off, a yellow sign **LENS CORR OFF** stands at the top left of live view, on the monitor and in the viewfinder, on every information screen. It is not shown while recording a movie, in menus or in playback, and it is never part of a photo. The menu entry reads **Lens Corr. (Off)** while they are off; the longer "Lens Correction (Off)" does not fit in the list.

Off means: no distortion correction in live view, no distortion or color fringe correction in photos and in-camera raw development. Not changed: lens-dependent sharpening, Shading Comp. (it has its own menu setting), and the correction data in the EXIF and in raw files, so a raw program may still correct the picture. The EXIF of a JPEG made with corrections off still says that correction data was valid.

## Where the corrections come from [static analysis]

| What | Where |
| --- | --- |
| Lens record of the mounted lens | `0x6014d92a(0)`, pointer at `0xa1c0004c`; LensProperties at `+560`, lens id at `+564` |
| Distortion | `0x6015c1ee` and `0x6015c846`, both for lenses with bit `0x100` in LensProperties; answer: 3 + 3 coefficients and a scale (floats), valid byte `+28`, exception byte `+29` |
| Live view and coordinates | `0x6015bde4`, `0x6015be22`, `0x6015be6d`, `0x6015becd` fetch it |
| Live view blanked | `0x6051ef23`: when the lens wants its correction (frame `+172`) and the answer (frame `+472`, valid `+500`) is not valid |
| Shot record | `+6162` flags (bits 0-2 = 3: distortion, bit 5: color fringe), `+6236` distortion, `+6256` fringe, `+6308` sharpness |
| Photo, raw development | `0x604f8077` and the code from `0x604e38d5` copy these to the developer's input: on/off bytes `+108` distortion, `+109` fringe, `+110` sharpness |

The camera's own tables (chosen by `0x6014ed4e`) hold fringe and sharpness data for Olympus lenses, Sigma, and Panasonic models up to 20; distortion data only for old Four Thirds lenses. Micro Four Thirds lenses send their distortion data themselves.

DJI 15mm F1.7 (LensType 8 01 10, LensProperties 0x4180) and Panasonic Leica 15mm F1.7 (LensType 2 22 10): **neither is in these tables**. The camera has no optical data for the Panasonic that could be given to the DJI. Seen on a camera (2026-12-22): with the first test build, which reported "not valid" when switched off, live view went blank with the DJI and came back with the next press. The camera only does that when valid distortion data was there before, so the DJI's own distortion data is most likely in use already. Its color fringe data is not checked yet: Olympus tags `0x1502` and `0x150c` of a photo would show it.

## How the switch works

One byte in the tail of section 1 (`0x601c8f40`, used uncached): 0 = stock, 1 = off. While it is 1, a valid answer of the four live view routines is changed to "no change" (coefficients 0, scale 1.0) and stays valid, so live view is not blanked. Four hooks in the photo code skip copying the distortion and fringe data. Button and menu entries are in `feature_ir_swap`: function value 2395, action 86.

## The sign

`sign.s`, `sign.py`; the part `0x60db6800`..`0x60db8000` of the gap after section 4. After the HUD library of fenykl (MIT): one more stock image item (type `0x8003`, a copy of the ISO item's record with its own id `0xf0`) on the live view information panel (class table `0x60c9801c`). Two entries of that table are replaced: "create" (`+0x1a8`) runs the stock code and then adds the item; "destroy" (`+0x98`) forgets it, the panel deletes it. The button gives the item one of two images: empty or the sign. Movies use another panel. The button also rewrites the end of the menu text in memory.

## Checked

`node port/scripts/test_lens_corr_emu.mjs`: menu entry, 8 button settings, four buttons pressed, live view routines, photo and raw development input with made-up records (on = the same as stock). The sign on the monitor and in the viewfinder: four information screens, after the menu and after playback; with corrections on every screen is the same as with the stock firmware (the ISO value is left out, it blinks).

To check on a camera: the sign on both the monitor and the viewfinder (the report does not say which), the menu text, a straight line near the edge of the frame in live view, a JPEG with and without, a movie, autofocus points near the edges.
