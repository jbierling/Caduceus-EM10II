# Release notes: Caduceus for the OM-D E-M10 Mark II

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
