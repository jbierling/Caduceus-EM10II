# User guide (v0.5.4)

Which parts have been checked on a real camera is listed in [RELEASE_NOTES.md](RELEASE_NOTES.md).

## Looks

Looks come from `EM10MOD/LOOKS.BIN` on the card. There are two ways to choose one:

- **ART:** the 14 ART places in Picture Mode hold the first 14 looks. They have the look's name and two letters in place of the ART symbol. Color, split toning, grain, halation, glow and clarity are applied.
- **Color Creator:** Hue 0 to 29 hold the first 30 looks: Hue 0 is Portra 400. No grain, halation, glow or clarity.

| Place | Look | Place | Look |
| ---: | --- | ---: | --- |
| 1 | Portra 400 | 8 | Tri-X 400 |
| 2 | Ektar 100 | 9 | HP5 Plus |
| 3 | Gold 200 | 10 | Split Only |
| 4 | Velvia 50 | 11 | Golden Hour |
| 5 | Kodachrome 64 | 12 | Teal & Orange |
| 6 | CineStill 800T | 13 | Neon Night |
| 7 | Split Glow | 14 | Nordic Cool |

The other 18 starter looks: Faded Film, Silver Fade, Cross Process, Bleach Bypass, Infrared, Cyanotype, Sepia, Lomochrome, Glow Only, Halo Red, Clarity Pop, Sunset Glow, Rose Gold, Graphite, Duotone Teal, HSL Shift (Color Creator, Hue 14 to 29, in this order), and Vintage Chrome and Prism, which cannot be selected because there is no place 31 or 32.

*Infrared* also swaps red and blue, for cameras converted to infrared. Glow Only and Clarity Pop show little or no effect, because Color Creator applies no glow or clarity.

### The settings page

Shooting Menu 1 > Picture Mode, press **right** on a look. Press right or OK on a row to open its values. `*` marks the present one; OK takes the selected one; MENU goes back.

| Row | Values |
| --- | --- |
| Grain | Look, Off, Low, Med, High |
| Halation | Look, Off, Low, Med, High |
| Halo Color | Look, Red, Amber, Warm, Blue |

*Look* uses what the look itself asks for. The settings are the same for all looks and stay when the camera is off. You see the effect in the saved JPEG, not in live view. Black-and-white looks get a halo without color. Bursts and brackets are taken without grain and halation.

**Since 0.3.0:** eight more rows.

| Row | Values | Seen in |
| --- | --- | --- |
| Glow | Look, Off, Bloom, Bloom+, Clarity | photos |
| Shadow Tint, Highlight Tint | Look, Off, Orange, Green, Blue | live view and photos |
| Shadow Amount, Highlight Amount | Look, Off, Low, Med, High | live view and photos |
| Sharpness | Look, Off, Low, Med, Camera | live view and photos |
| Border | Off, White +1 to +5, Black -1 to -5 | photos |
| Noise Filter | Look, Off, Low, Std, Camera | photos |

- *Camera* uses the camera's own setting.
- **Tint and Amount** work together: a tint without an amount keeps the look's strength, or is medium if the look has none. An amount without a tint keeps the look's color, and does nothing if the look has no color. Off in either one turns it off.
- **Border** covers the edges of the photo (1.5 to 7.5 percent of the short side); the photo keeps its size.
- **Noise Filter** on *Look*: many looks ask for less noise reduction than the camera's Standard, mostly the ones with grain.
- **Saving takes longer** with grain, halation, glow or border. A photo with glow takes 2 to 3 seconds. If the effects take more than about 8 seconds, the photo is saved without them; that may happen when glow is combined with grain or halation.
- Glow and Border, like grain, are left out of bursts, brackets and raw files. All eight are for looks in ART places, not for Color Creator.

### Look name in photos

The name is saved in the photo: in the Image Description, and as `Caduceus <name>` in the User Comment. The playback information screen shows it in place of the picture mode. Photos taken with an earlier build, and movies, show the camera's own picture mode.

## Lens Info. Settings

Custom Menu A, last row. For lenses without electronic contacts.

- **Right** on a lens, or OK on an empty place, opens it. Enter the name with the camera's keyboard, and the focal length (up to 2000.0 mm) and aperture with the digit boxes.
- **OK** on a lens in the list marks it with `*`. New photos get its data until you take the mark away or mark another lens.
- To empty a place, press OK twice on Delete.

The camera cannot tell which manual lens is mounted, so remember to change the mark. An electronic lens always keeps its own data. Switch the camera off normally after a change: the list is written to memory then.

## Lens correction

Custom Menu B > Button Function: set a button to **Lens Corr. (On)**. Each press while shooting turns the camera's distortion and color fringe correction off or on again, for every lens. While it is off, live view shows a yellow **LENS CORR OFF**. The sign is never in a photo. The correction is on again at every start. Raw files keep the lens's correction data.

## Shutter in Video

Since 0.4.0. Custom Menu B > Button Function, last row. It works with the mode dial on the movie position; the other modes stay as they are.

| Value | In movie mode |
| --- | --- |
| Stock | The movie button records and the shutter button takes photos, as in the original firmware |
| Shutter records | Half-press focuses. A full press starts the movie, the next one stops it |

With **Shutter records**:

- The movie button does not record in movie mode. Its row shows Off, and pressing it focuses; that is how the original firmware treats Off there. Set to Stock again, it records as before.
- The shutter button takes no photos in movie mode.
- If you press fully while the camera is still focusing, the movie may not start. Press again.

**Set it to Stock before you flash another version**, the original firmware too. The camera keeps the setting, and other versions have no menu row for it.

## Pro Cap

A drive mode since 0.5.4. In 0.5.0 to 0.5.3 it was the button function Pre-capture. Saves up to six photos from just before you press the shutter button fully.

1. Choose the drive mode **Pro Cap** (full name on the screen: Pro Capture), right of sequential H Silent (heart).
2. Use S-AF or MF. Noise Reduct. must be Off, and the flash off.
3. Hold the shutter button halfway. Two green arrows show around the green focus sign at the upper right. From 0.3 seconds after focusing, the camera keeps the last six photos in memory.
4. Press fully: those are saved, and the burst goes on until you let go. Let go without a full press: nothing is saved. Once the camera takes photos it clears all signs from the screen, the arrows too.

- No arrows while you hold the button: a setting does not fit, or Pro Cap stopped itself. If the settings are right, choose another drive mode and then Pro Cap again.
- If a button was set to Pre-capture before, it now does nothing. Give it another function.
- The six photos cover about half a second at 11 photos per second, and more than a second at 5 (Custom Menu C, heart H fps).
- Live view is slower while the camera keeps photos, because it is taking a burst.
- A full press right away gives the camera's own burst.
- It does nothing with C-AF, bracketing, interval shooting, Live Bulb, Live Composite, multiple exposure or in movie mode. After one of these, take one normal photo to make it ready again.
- The photos have the look's colors, but no glow, grain, halation or border.

## Battery percentage and Live Info

Since 0.5.0. The **battery percentage** is below the camera's battery sign and shows and goes with it: with a full battery the camera takes the sign away after 10 seconds. It is worked out from the voltage, so take it as a guide. It needs `LOOKS.BIN` on the card.

**Live Info** shows three things at the left of live view. Switch it in Custom Menu A, row **Live Info**, or set a button to **Live Info**. The setting is kept when the camera is off.

| Display | Meaning |
| --- | --- |
| FD | Focus distance, as the lens reports it |
| DoF | Depth of field: from the nearest to the farthest sharp point |
| Bar of ten boxes | Focus meter: the more boxes, the sharper the part at the focus point. The yellow box is the best of the last 1.5 seconds |

- FD and DoF need a lens that reports the distance. Many report it in coarse steps.
- For the focus meter in manual focus, be in S-AF for a second with Live Info on, then change to MF.

## Screenshots

Custom Menu B > Button Function: choose Fn1, Fn2, Fn3, the movie button, Delete or L-Fn, press right, choose **Screenshot** (just before Off).

Press the button. **SAVING** shows, normally in the top right corner, until the file is on the card; it is not in the picture. There is no sound. The pictures are `SHOT0000.PNG`, `SHOT0001.PNG` and so on in the top folder of the card.

- Use a **card reader**. After a USB cable was connected, screenshots stay off until the camera was switched off and on.
- In playback without the information page, a screenshot of a 4:3 photo is not saved (found in the emulator). Press INFO first.
- Delete takes screenshots in live view only; in playback it still deletes.
- The movie button does not start movies while it is set to Screenshot.
- No screenshots in movie mode, with HDMI, or without a card.

## Other functions

These are also in the firmware. Moving the focus point in 65:24 and 21:9, the aperture ring and IR Swap have been tried on a camera; the rest has been tested in the emulator only.

- **Delete Function** in Custom Menu B > Button Function: gives the Delete button a job in live view.
- **IR Swap**, a button function: swaps red and blue for infrared photos. Press again to swap back. The menu text shows (On) or (Off) since 0.5.3. The look Infrared swaps the colors itself, so with it (On) gives the normal ones. Off at every start. From 0.3.0 to 0.5.1 it switched itself back at once.
- **65:24 and 21:9** as extra image aspect ratios. The focus point grid shows only the points inside the picture. One press past its edge selects all points.
- **Panasonic aperture ring:** on lenses that have one, the ring sets the aperture in A and M. At its A position the camera sets it as usual. Other lenses work as in the original firmware.

## Your own looks

Any `LOOKS.BIN` in the Caduceus format (EP7B version 3 or 4, up to 32 looks) works. Replace the file in `EM10MOD` and switch the camera off and on. A damaged file is ignored and the camera behaves as original.
