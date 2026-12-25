# Displays on the screen (`feature_osd`)

Status: works on the camera (user, 2026-12-25, test build 0.4.R, with the menu row's list). Not reported one by one, so still `emulator-only`: the numbers against real distances, the percentage at full and at the camera's own warning, the viewfinder, the bar in manual focus. In the release since v0.5.0. Module `feature_osd`, target `precap_osd`, test `port/scripts/test_osd_emu.mjs`. After fovea (MIT, see NOTICE).

## Use
**Battery percentage:** below the camera's own battery sign, on the monitor and in the viewfinder. It shows and goes with that sign, on every screen that has it: live view, control panel, menus, playback. The camera itself takes the sign away after 10 s when the battery is full. Green above 50, orange from there down. Without a valid LOOKS.BIN there is no percentage.

**Live Info:** the other three displays, together, at the left of live view. Two ways to switch them, one setting: Custom Menu A (AF/MF), row "Live Info" above "Lens Info. Settings" (OK or RIGHT opens the list Off / On, as on the camera's own rows), or a button with the function "Live Info" (Custom Menu B, Button Function). The setting is kept when the camera is switched off. The picture-only information screen stays empty.

| Display | Meaning |
|---|---|
| `FD 1.23m` | Focus distance, as the lens reports it. ∞ = infinity |
| `DoF 41.4cm` | Depth of field: from the nearest to the farthest sharp point, for the focal length and the aperture the photo will use |
| Bar of ten boxes | Focus meter: the more boxes, the sharper the part at the AF point. Green = full; the yellow box is the best of the last 1.5 s |

**Manual focus:** the camera computes no sharpness numbers in MF, so the meter asks for them itself, with a copy of the settings the autofocus uses. It can take the copy only in S-AF or C-AF. So: with Live Info on, be in S-AF for a second, then change to MF.

## What the numbers are worth
- **Battery:** the voltage, put through fovea's curve for an E-PL3. It is not calibrated for this camera: an estimate.
- **Distance:** only lenses with electronics; many report coarse steps. Without a lens that reports it, FD and DoF are not shown.
- **Depth of field:** circle of confusion 0.015 mm, the value ExifTool uses for this sensor size.
- **Meter:** a logarithmic scale from fovea's camera runs. How many boxes a sharp subject gives depends on its contrast: compare, do not read it as an absolute value.

## How it works
- **Battery sign:** one panel lies over every screen (class 0x6005, vtable `0x60cf8fb8`); its item at +888 is the battery sign (8, 11, 35 x 16). One routine shows, hides and changes it: `0x609da0d9`. Its first six bytes jump to `osd_sign_hook`, which runs the stock routine and then `osd_sign()`: with a valid LOOKS.BIN that starts the task, makes our item in the same panel at (8, 33) and shows it when the sign is visible. The camera calls the routine at every change and screen switch. This panel's layer has 16 colors and wants run-length format 0x02.
- The camera's own charge level is `0xa1bf8406`: 100, 75, 50, then empty. The sign has only those steps; the percentage comes from the voltage.
- **Live Info** is button function 2396, action 87 (`EXTRA_FUNCS` in `feature_ir_swap`), and row 0xf4f of Custom Menu A, which `feature_lens_info` adds in builds with this module.
- **The row's list** is the stock one, with the stock texts of AF Targeting Pad (setting 867). A row needs three things for it: an entry in its tab's list of such rows (config +12, 12 bytes each), an entry in the table of the lists' looks (`0x60d3c774`, 80 entries of `u16 id, u16 look`, used only at `0x609f96be`; ours is a copy with one more), and a setting. 0xf4f is no setting. The menu asks the camera's settings object (`0x606f13ec`, table `0x60aed2e4`: +0 set, +8 get, +24 number of values, +28 value, +36 allowed); its six calls for that object, in the menu's list and row code only, go to `osd_settings`, which answers for 0xf4f and passes everything else on.
- **Kept setting:** two spare words in `feature_lens_info`'s block of the settings memory (the last word of the last two lenses' records, block offsets 508 and 460), written with that module's own functions. Deleting a lens clears its word; either one is enough. It is read when the task starts, so only with a valid LOOKS.BIN: without the card nothing of this runs until Live Info is switched on by hand.
- The task (CPU 0, priority 55) reads the numbers, draws them with letters of our own (`font.py`), packs the pictures in the camera's formats, and sends the screen event 0x7e47. With Live Info on it runs every 50 ms, otherwise once a second for the battery.
- Only the screen task touches the panels. The information panel's message entry (`0x60c981b4`, stock `0x609b44d4`) goes through `osd_panel_message`, which takes that one event, makes the three items when the panel has none, and gives them their pictures. The panel's destroy entry belongs to `feature_lens_corr`, which calls ours first.
- Pictures and the meter's data are used past the cache. The cache is emptied once, at the first press, with interrupts off.
- **Meter, S-AF and C-AF:** reads the autofocus's own results and changes nothing.
- **Meter, MF:** one request to the camera's contrast driver (`0x601c8954`), numbers into our own memory. It is let go in the next frame at a half-press, and in movies, menus, other focus modes and when switched off. After any failure (no frames, an error, no answer) it is not tried again until the camera is restarted, and the meter stays away in MF. The other displays go on.

**Camera values read:** focus distance `0xa1c0008c`, lens attached `0xa1bffdb4`, focal length `0x60171ae1`, aperture property 0xa03a, voltage `0xa1bf8414`, power source `0xa1bf8408`, information screen property 0x8321. Others: `osd.c`.

**Memory:** `0x60e08000..0x60e10000`, the last part of the gap after section 4, nearly full. A menu table of `feature_ir_swap` sits at `0x60e03c00..0x60e04000` in builds with an extra button function.

## What the emulator shows
The percentage shows and goes with the camera's sign at all its levels, in live view, control panel, menu and playback, monitor and viewfinder, and nothing else on those screens differs from stock. Without LOOKS.BIN and with Live Info off all screens equal stock. The row and the eight buttons switch Live Info, and it is kept over a power-off. With it on only its block differs, on every information screen but the picture-only one. Distances, depth of field, percentage and bar follow numbers written into the camera's memory; the manual focus part takes, uses and lets go of a stand-in for the driver.

It has no lens, battery, sensor or focusing. So it cannot show real numbers, that the camera's contrast driver accepts the request, or how it all runs next to real shooting.

The other suites have the expected values for this module since v0.5.0.
