# Release notes: Caduceus for the OM-D E-M10 Mark II

## v0.5.4 (2026-12-27)

For the Olympus OM-D E-M10 Mark II with firmware 1.4 only. Setup > Firmware shows `CadOS 0.5.4`. Still experimental: prepare a second card with the original firmware first ([INSTALL.md](INSTALL.md)). Pre-capture became a drive mode.

### Changed since v0.5.3

- **Pre-capture is now Pro Cap, a drive mode** right of sequential H Silent. Its full name on the screen is Pro Capture. The button function is gone: if a button was set to Pre-capture, give it another function.
- **The arrows are green, larger and around the green focus sign** at the upper right. They show while you hold the shutter button, until the camera starts taking photos and clears all signs from the screen. The amber and red ones are gone: no arrows means that a setting does not fit or that Pro Cap stopped itself.

### What was checked

**On one E-M10 Mark II**, with the last test build: the green focus sign is inside the arrows, and the full name is Pro Capture. Not reported: each step of the test, such as the viewfinder and whether Pro Cap is still chosen after switching off and on. That build has the same code as this release; the version text is one letter shorter here, which moves some code by four bytes. The release file itself has run only in the emulator so far.

### Known limits

- In playback without the information page, a screenshot of a 4:3 photo is not saved (found in the emulator). Press INFO first. The function has not changed since it was made.
- The limits of v0.5.1 and v0.5.0 still apply.

`LOOKS.BIN` has not changed.

## v0.5.3 (2026-12-26)

For the Olympus OM-D E-M10 Mark II with firmware 1.4 only. Setup > Firmware shows `CadOS 0.5.3`. Still experimental: prepare a second card with the original firmware first ([INSTALL.md](INSTALL.md)). One small change, no new functions.

### Changed since v0.5.2

- **The menu shows whether IR Swap is on:** in Custom Menu B > Button Function it now says **IR Swap (On)** or **IR Swap (Off)**. The text shows the button. The look Infrared swaps red and blue itself, so with that look (On) gives the normal colors.

### What was checked

**On one E-M10 Mark II**, with the last test build. The user's answer: "Looks good in camera." Not reported: each step of the test. That build has the same code as this release; the version text is one letter shorter here, which moves some code by four bytes. The release file itself has run only in the emulator so far.

### Known limits

- The limits of v0.5.1 and v0.5.0 still apply.

`LOOKS.BIN` has not changed.

## v0.5.2 (2026-12-26)

For the Olympus OM-D E-M10 Mark II with firmware 1.4 only. Setup > Firmware shows `CadOS 0.5.2`. Still experimental: prepare a second card with the original firmware first ([INSTALL.md](INSTALL.md)). One fix, no new functions.

### Changed since v0.5.1

- **Fixed: IR Swap switched itself back at once.** Red and blue changed places for a moment and then went back. This was so in 0.3.0 to 0.5.1. Now they stay swapped until you press the button again or switch the camera off.

### What was checked

**On one E-M10 Mark II**, with the last test build: IR Swap works again. Not reported: each step of the test. That build has the same code as this release; the version text is one letter shorter here, which moves some code by four bytes. The release file itself has run only in the emulator so far.

### Known limits

- The limits of v0.5.1 and v0.5.0 still apply.

`LOOKS.BIN` has not changed.

## v0.5.1 (2026-12-26)

For the Olympus OM-D E-M10 Mark II with firmware 1.4 only. Setup > Firmware shows `CadOS 0.5.1`. Still experimental: prepare a second card with the original firmware first ([INSTALL.md](INSTALL.md)). One fix and a new sign for pre-capture, no new functions.

### Changed since v0.5.0

- **Fixed: pre-capture stopped itself with the burst speed set to 5** (Custom Menu C, heart H fps). At that speed the camera waits between photos in a way that pre-capture did not know.
- **New sign for pre-capture:** two small round arrows at the lower left in place of the yellow text. Green is ready, amber means that a setting does not fit, red that pre-capture stopped itself. The color now changes by itself when you change a setting.

### What was checked

**On one E-M10 Mark II**, with the last test build. It has the same code as this release; the version text is one letter shorter here, which moves some code by four bytes. The release file itself has run only in the emulator so far. The user's answer: "Looks good." Not reported: each step of the test, the red sign in this build, and the viewfinder.

| Checked on the camera, test build before it | Result |
| --- | --- |
| The arrows in live view | Shown; since moved to the right, clear of the sign for a Myset |
| Burst speed 11, 7 and 6 with pre-capture | Works; no difference seen in live view between 11 and 7 |

### Known limits

- Live view is slower while pre-capture keeps photos, because the camera is taking a burst.
- The limits of v0.5.0 still apply.

`LOOKS.BIN` has not changed.

## v0.5.0 (2026-12-25)

For the Olympus OM-D E-M10 Mark II with firmware 1.4 only. Setup > Firmware shows `CadOS 0.5.0`. Still experimental: prepare a second card with the original firmware first ([INSTALL.md](INSTALL.md)).

### New since v0.4.1

- **Pre-capture**, a button function: in sequential H Silent, hold the shutter button halfway and the camera keeps the last six photos in memory. Press fully and they are saved, followed by the burst. Off at every start.
- **Battery percentage** below the camera's battery sign.
- **Live Info**, a row in Custom Menu A and a button function: focus distance, depth of field and a focus meter at the left of live view.
- **SAVING** shows on the screen while a screenshot is written.
- **Glow is faster:** a photo with glow is saved in 2 to 3 seconds instead of about 6. The picture is the same.

### What was checked

**On one E-M10 Mark II**, with this release and test builds before it. The last test build differs from the release only in the version text.

| Checked on the camera | Result |
| --- | --- |
| Pre-capture with a look (Velvia 50), this release | A burst of 10 photos |
| The same, last test build | Bursts of 10 and 11 photos |
| A single photo with the same look, last test build | Has the glow and the look's name |
| Pre-capture without a look, and letting go without a full press, earlier test builds | About 10 photos; nothing saved |
| Pre-capture in manual focus, earlier test build | Six photos |
| Faster glow, battery percentage, Live Info and the SAVING sign, earlier test builds | Work; not reported screen by screen |

**Only in the emulator so far:** pre-capture with RAW, and that it stays out of the way in other drive modes. Not reported: how exact the battery percentage, focus distance and depth of field are, the focus meter in manual focus, and the viewfinder.

### Known limits

- Pre-capture needs sequential H Silent, S-AF or MF, flash off and Noise Reduct. off. Its photos have the look's colors, but no glow, grain, halation or border, as in every burst.
- In one earlier test build, pre-capture bursts with a look had only 4 or 5 photos. This has not been seen in the builds after it, but the cause was not found.
- The battery percentage is worked out from the voltage and is not calibrated for this camera. It needs a valid `LOOKS.BIN`.
- Live Info needs a lens with electronics for focus distance and depth of field.
- If a button is set to Pre-capture or Live Info, give it another function before you flash another version, the original firmware too: other versions do not know these functions. What they do with them has not been tried.
- The limits of v0.4.1 still apply.

`LOOKS.BIN` has not changed.

## v0.4.1 (2026-12-24)

For the Olympus OM-D E-M10 Mark II with firmware 1.4 only. Setup > Firmware shows `CadOS 0.4.1`. Still experimental: prepare a second card with the original firmware first ([INSTALL.md](INSTALL.md)). Two fixes, no new functions.

### Fixed since v0.4.0

- **Moving the focus point in 65:24 or 21:9 made the camera restart** ([issue 1](https://github.com/jbierling/Caduceus-EM10II/issues/1)). The camera's list of focus points did not know these two formats. Now the point can be moved, and the grid shows only the five rows inside the picture. All earlier versions have this fault.
- **F-numbers.** In v0.1.0 to v0.4.0 the camera could show an F-number one step too high, on the screen and in the photo's info, with any lens (for example F5.6 instead of F5.0). F-numbers are now worked out as in the original firmware. Only while a Panasonic aperture ring sets the aperture, in A and M, does the camera go to the nearest step, as before.
- The crash file `CRASH.BIN` holds the correct value for one of the processor's registers.

### What was checked

**On one E-M10 Mark II**, with test builds: two for the focus point and one for the F-number. **This release has both, and has only run in the emulator so far.**

| Checked on the camera | Result |
| --- | --- |
| Moving the focus point in the ultra-wide formats, first test build | No restart, and the camera focuses on the chosen point |
| The five-row grid, second test build | Looks good |
| The F-number fix, its own test build | "Everything looks good." Exposure seemed the same before and after, so the fault was probably only in the number shown |

Not reported: the grid in the viewfinder, whether settings are kept after switching off, and the ring in custom modes.

### Known limits

- One press past the edge of the focus point grid selects all points, as the original firmware does in 1:1.
- The limits of v0.4.0 still apply. Set Shutter in Video to *Stock* before you flash another version without that function, the original firmware too.

The files are the same as for v0.4.0, and `LOOKS.BIN` has not changed.

## v0.4.0 (2026-12-23)

For the Olympus OM-D E-M10 Mark II with firmware 1.4 only. Setup > Firmware shows `CadOS 0.4.0`. Still experimental: prepare a second card with the original firmware first ([INSTALL.md](INSTALL.md)).

### New since v0.3.0

- **Shutter in Video** (Custom Menu B > Button Function, last row): with *Shutter records*, in movie mode a half-press focuses, a full press starts the movie and the next one stops it. The default is *Stock*, as the original.

### What was checked

**On one E-M10 Mark II**, with the last test build. This release differs from it only in the version text.

| Checked on the camera | Result |
| --- | --- |
| Shutter in Video on Stock: movies with the movie button | Works |
| Shutter records: several movies in a row, started and stopped with full presses | Works |
| Shutter records: the same with a half-press to focus first | Works |

Not reported: manual focus, a half-press during a movie, the P, A, S and M modes, and whether the choice is kept after switching off.

**Only in the emulator so far:** the menu row and its choice page, and that in P the shutter button behaves as in the original.

### Known limits

- With *Shutter records* the movie button does not record in movie mode, and the shutter button takes no photos there.
- A full press while the camera is still focusing may not start the movie.
- Set Shutter in Video to *Stock* before you flash another version, the original firmware too. The camera keeps the setting, and other versions have no menu row for it.
- The other limits of v0.3.0 still apply.

The files are the same as for v0.3.0, and `LOOKS.BIN` has not changed.

## v0.3.0 (2026-12-23)

For the Olympus OM-D E-M10 Mark II with firmware 1.4 only. Setup > Firmware shows `CadOS 0.3.0`. Still experimental: prepare a second card with the original firmware first ([INSTALL.md](INSTALL.md)).

### New since v0.2.0

- **Eight more settings for looks** (Picture Mode, press right on a look): Glow, Shadow Tint, Shadow Amount, Highlight Tint, Highlight Amount, Sharpness, Border and Noise Filter.
- **Glow and clarity stored in a look** are applied in photos, for looks in ART places.
- **Lens correction button:** turns the camera's distortion and color fringe correction off and on. A yellow sign in live view shows when it is off.
- Noise Filter on *Look* uses less noise reduction for looks that ask for it, mostly the ones with grain.

### Fixed since v0.2.0

- **Photos with grain or halation may make the camera restart.** The firmware emptied the processor's cache without holding off interrupts. A test build with the same fault restarted a camera when Glow was on; after this and other changes it no longer did. **If you use v0.2.0, update.**
- Effects that take longer than about 8 seconds are dropped and the photo is saved without them.

### What was checked

**On one E-M10 Mark II.** The last row was checked with this release, the others with test builds.

| Checked on the camera | Result |
| --- | --- |
| Lens correction button in live view, and its sign | Works |
| Photos with Velvia 50 and one effect: Border White +3, Grain Low, Glow Bloom | Saved, no restart |
| Photo with Glow, v0.3.0 | The glow can be seen; saving takes about 6 seconds |

Not reported: how border and grain look in a photo.

**Only in the emulator so far:** the tints and amounts, Sharpness, Noise Filter, Halation, the other values of Glow and Border, lens correction in photos and movies, and what is listed for v0.2.0 below.

### Known limits

- Photos with Glow together with grain or halation may pass the limit of about 8 seconds and be saved without the effects. This has not been tried on a camera.
- White balance shifts and a border stored in a look are not applied.
- The settings are the same for all looks, and work for looks in ART places only, not for Color Creator.
- Grain, halation, glow and border show in the saved JPEG only, not in live view or in the review picture right after the shot. Bursts, brackets and raw files get none.
- The other limits of v0.2.0 still apply.

The files are the same as for v0.2.0, and `LOOKS.BIN` has not changed.

## v0.2.0 (2026-12-22)

For the Olympus OM-D E-M10 Mark II with firmware 1.4 only. Setup > Firmware shows `CadOS 0.2.0`.

This is the first version used on a real camera. It is still experimental. Before you flash it, prepare a second card with the original firmware ([INSTALL.md](INSTALL.md)).

### New since v0.1.0

- **Lens Info. Settings** (Custom Menu A, last row): a list of up to ten lenses without electronic contacts, with name, focal length and aperture. The marked lens is written into new photos. The list is kept in the camera.
- **Settings page for looks:** in Picture Mode, press right on a look to set Grain, Halation and Halo Color.
- **Grain and halation** in JPEG photos.
- **Split toning** in live view and photos, for the looks that ask for it (19 of the 32 starter looks).
- **Look names and letters:** each look shows its own name in the menus and two letters in place of the ART symbol, for example V5 for Velvia 50.
- **Look name in the photo and in playback:** the name is saved in the photo and shown on the playback information screen.
- **Screenshot button:** a button can be set to save the camera's screen to the card.

### Fixed since v0.1.0

- Looks did not match their names. Kodachrome 64, for example, came out black and white.
- Colors and contrast in live view changed when the shutter button was half pressed.
- Live view still ran the ART effect that belonged to the look's place.
- Pressing right on a look opened the old ART filter page.
- The look's name was never saved in photos. Photos taken with an earlier build do not have the name and keep showing the camera's own picture mode, such as Natural.

### What was checked

**On one E-M10 Mark II, 2026-12-22.** The camera ran two test builds and then this release. The release differs from the last test build only in the version text, and in the lens list no longer knowing a marker that was used while testing the storage. The last two rows of the table were checked with the release itself, the others with the test builds.

| Checked on the camera | Result |
| --- | --- |
| Flashing, starting, menus | Works |
| A Kodachrome 64 photo | In color |
| Kodachrome 64 in live view | Color looks right |
| Look name on the playback information screen | Shown |
| Marked lens in a photo (HELIOS-44-2, 58 mm, F2.0) | Written, and shown in playback |
| Screenshot of a playback screen | Correct |
| Firmware screen | Shows `CadOS : 0.2.0` |
| Lens list and its mark after updating to the release | Still there |

The user has seen nothing wrong since installing the release.

**Only in the emulator so far:** everything else. In particular:

- live view colors of the other looks
- how grain, halation and split toning look, and how long saving a photo takes
- screenshots of live view, the menus and the viewfinder
- 65:24 and 21:9 photos, IR Swap, the Panasonic aperture ring and the crash log
- long use: bursts, sleep and wake, long videos

### Known limits

- Glow, clarity, borders and white balance shifts stored in a look are not applied. Of the sharpness settings, only "sharpness off" is.
- The turning mark for upright videos is prepared in the firmware, but nothing switches it on yet.
- Grain and halation do not show in live view or in the review picture right after the shot. The saved JPEG has them.
- Bursts, brackets and Color Creator looks get no grain or halation. Raw files never do.
- Grain, Halation and Halo Color are one setting for all looks.
- The settings page opens from Picture Mode, not from the Super Control Panel.
- Movies show the camera's own picture mode in playback.
- New texts are in English only.

### Files

| File | Use |
| --- | --- |
| `DCOLYMP/E1209999.BIN` | the firmware |
| `EM10MOD/LOOKS.BIN` | the 32 starter looks; different from the v0.1.0 file, so copy it too |
| `restore/DCOLYMP/E1209999.BIN` | the original Olympus firmware 1.4 |
| `SHA256SUMS.txt` | checksums of all files |

## v0.1.0 (2026-12-18)

First package: looks from `LOOKS.BIN` in ART and Color Creator, IR Swap, Delete button function, 65:24 and 21:9 photos, Panasonic aperture ring, crash log. Tested in the emulator only.
