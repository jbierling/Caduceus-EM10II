# Caduceus for the Olympus OM-D E-M10 Mark II

**Film-style looks, built into your camera.**

Caduceus is a free, unofficial firmware mod that replaces the E-M10 II's Art Filters with film-inspired
looks: warm portrait tones, punchy slide colour, gritty black and white. You see the look's colours on the
screen as you compose, and your JPEG comes out of the camera finished. No editing, no presets, no phone app.

It is a port of [Caduceus for the E-M10 Mark IV](https://github.com/jbierling/Caduceus-EM10IV) to the older
Mark II.

<p align="center">
  <img src="docs/images/v0.2.0/01-picture-mode-looks.png" width="400" alt="Picture Mode menu listing film looks by name: Portra 400, Ektar 100, Gold 200, Velvia 50, Kodachrome 64">
  <img src="docs/images/v0.2.0/02-look-settings.png" width="400" alt="Settings page for Kodachrome 64 with Grain, Halation and Halo Color">
</p>
<p align="center"><sub>The camera's own menus, captured in an emulator.</sub></p>

> [!WARNING]
> **You are modifying your camera's firmware, at your own risk.** A failed or wrong update can leave the
> camera unusable, and you should assume it voids your warranty. It is for the **OM-D E-M10 Mark II with
> firmware 1.4 only**. Never install it on any other camera.

> [!NOTE]
> **Version 0.5.3 is experimental.** It runs on one real camera, where its main features have been tried, some of them
> with earlier versions and test builds. Much of the rest has only run in an emulator. See [what was checked](docs/RELEASE_NOTES.md#what-was-checked).

## Why?

The E-M10 II is a small, lovely camera to carry around, but its Art Filters are bold effects that are hard
to use every day. Caduceus turns those same slots into looks you might actually leave switched on, and lets
you make your own. It also adds a few things that owners of old manual lenses will like.

## What you get

- **30 looks to choose from**, under their own names: Portra 400, Ektar 100, Velvia 50, Kodachrome 64,
  CineStill 800T, Tri-X 400, HP5 Plus, Teal & Orange, Cyanotype and more. The first 14 are in the Art Filter
  places; all 30 are in Color Creator.
- **Fine-tuning on the camera:** film grain, halation (the red glow around bright lights) and the halo's colour,
  glow and clarity, shadow and highlight tints, sharpness, a white or black border, and noise filter.
- **Split toning:** separate colour tints for shadows and highlights, in the looks that use it.
- **Look names in your photos:** the look's name is saved in the photo's EXIF data and shown on the camera's
  playback information screen.
- **A list for your manual lenses:** store the name, focal length and aperture of up to ten lenses without
  electronic contacts. The one you mark is written into new photos.
- **Shutter in Video** *(since 0.4.0)*: in movie mode, half-press the shutter button to focus, press it fully to start
  recording and again to stop.
- **Pre-capture** *(since 0.5.0)*: hold the shutter button halfway, and when you press fully the camera also saves up to six
  photos from just before. For the moment you would have missed.
- **Battery percentage** *(since 0.5.0)* below the camera's battery sign.
- **Live Info** *(since 0.5.0)*: focus distance, depth of field and a focus meter in live view.
- **Screenshot button:** set a button to save the camera's screen to the card as a PNG file.
- **A job for the Delete button:** give it a function of its own while you are shooting.
- **65:24 and 21:9 photo formats:** ultra-wide aspect ratios. You choose among the focus points inside the picture.
- **Working aperture ring** on Panasonic lenses that have one.
- **Lens correction button:** turn the camera's distortion and color fringe
  correction off and on again, for every lens. A sign on the screen shows when it is off.
- **IR swap:** a button function that swaps red and blue, for infrared-converted cameras.
- **Your own looks:** design them in your web browser with the
  [Caduceus Control Panel](https://cakelesscoder.github.io/caduceus-ep7/), copy one file to the SD card, done.
- **RAW files keep their original image data.** Shoot RAW+JPEG and you always have the original.
- **You can go back.** Every build includes a file that restores the official firmware.

The looks are inspired by film stocks and tuned by hand. They are not exact scientific recreations.

## Install

You will type a few commands, but no programming is needed.

Caduceus cannot hand you a ready-made firmware file, because the camera's firmware belongs to OM Digital
Solutions. Instead, your computer downloads the official file from OM and adds the mod to it.

**You need:** an E-M10 II on firmware **1.4** (check *Setup → Firmware*), a fully charged battery, two SD cards,
and a computer with [Python 3.9 or newer](https://www.python.org/downloads/). The steps were tested on a Mac.
They should also work on Linux, and on Windows with [Git Bash](https://git-scm.com/downloads).

### 1. Download Caduceus

On this page, choose **Code → Download ZIP** and unzip it. Open a terminal (on Windows, Git Bash) in the
unzipped folder.

### 2. Download the official firmware

This asks OM's update server for the E-M10 II file and saves it where Caduceus expects it (about 70 MB):

```bash
mkdir -p firmware/stock && cd firmware/stock
curl -fsS -A Olympus -H 'Content-Type: text/xml' --data-binary '<?xml version="1.0"?><firmware_demand><revision>0001</revision><mac_address>00-00-00-00-80-D6</mac_address><time>20260101000000</time><language>ENU</language><application>FWUT</application><type>0000</type><version>00005000</version><os>WIN</os><country_code>0001</country_code><hardwares><firmup_mode>0</firmup_mode><hardware_info><hard_code>OLYE120000000000</hard_code><firmware_version>00001000</firmware_version><serial_no>V5PF30000</serial_no><default_languages><code>ENU</code></default_languages></hardware_info></hardwares></firmware_demand>' https://fw01.om-digitalsolutions.net/ww_inform/fcache.do | tr -d '\r\n' | sed -n 's:.*<url>\([^<]*\)</url>.*:\1:p' | sed 's/&amp;/\&/g' | xargs curl -f --progress-bar -o OLY_E_120_1400_0000_0000.BIN
cd ../..
```

The next step checks this file and refuses anything other than the official version 1.4.

### 3. Build your update

```bash
python3 port/scripts/build_em10ii.py --from-edits port/releases/v0.5.3/edits.json --dist dist/v0.5.3
```

This takes a minute or so and needs nothing but Python. On Windows, use `python` instead of `python3`.

Your files are now in `dist/v0.5.3/`. The last line printed should end with this checksum:

```text
sha256=4d20795385c786cc785172d80c69f28279415885981f3b3d948dd1b2d983934e
```

If it does not, do not install the file.

### 4. Put it on the camera

1. Make a clearly labelled **rescue card** first: copy the `DCOLYMP` folder from `dist/v0.5.3/restore/` to the
   top level of a spare SD card.
2. Copy the **`DCOLYMP`** and **`EM10MOD`** folders from `dist/v0.5.3/` to the top level of your shooting card.
3. With a **full battery** and the camera off, insert the shooting card.
4. **Hold OK while switching the camera on**, until the orange card light stays on.
5. **Wait about two minutes.** Do not switch off, open the battery door or remove the card while it writes.
6. When it has finished, switch the camera off and on again.
7. *Setup → Firmware* should read **CadOS 0.5.3**.
8. Delete the `DCOLYMP` folder from your shooting card. **Keep `EM10MOD`**, it holds your looks.

Formatting a card in the camera removes `EM10MOD`, so copy it back afterwards. Without it, the camera shows its own
Art Filters.

The [full install guide](docs/INSTALL.md) covers checks and what to do if something goes wrong.

## Using it

Looks can be used in two ways, in the same order.

| | **Art Filter places: the full look** | **Color Creator: colour only** |
|---|---|---|
| Looks you can choose | the first 14 | the first 30 |
| Colours, contrast, shadow/highlight tints | ✅ | ✅ |
| Grain, halation and the other settings on the look's page | ✅ | — |

**The full look**
- **Pick a look:** choose one under **Picture Mode**. Its two letters, such as `V5` for Velvia 50, take the place of
  the ART symbol.
- **Adjust it:** in *Shooting Menu 1 → Picture Mode*, press **right** on a look to set **Grain**, **Halation**,
  **Halo Color**, **Glow**, **Shadow** and **Highlight Tint** and **Amount**, **Sharpness**, **Border** and **Noise Filter**.
  Leave a setting on **Look** to use what the look was designed with. These settings are shared by all looks.

**Colour only**
- Choose **Color Creator** and turn the **Hue** wheel. Each step is the next look.

**Manual lenses**

<p align="center">
  <img src="docs/images/v0.2.0/03-lens-info-settings.png" width="400" alt="Lens Info. Settings screen with a Helios 44-2, 58mm F2.0 in the first place">
</p>

- Open **Lens Info. Settings**, the last row of *Custom Menu A*. Press **right** on a place to enter a lens, and
  **OK** on a lens to mark it. New photos get its data until you mark another one or take the mark away.
- The camera cannot tell which manual lens is mounted, so remember to change the mark.

**Screenshots**
- In *Custom Menu B → Button Function*, set a button to **Screenshot**. Pictures are saved as `SHOT0000.PNG`,
  `SHOT0001.PNG` and so on, in the top folder of the card. **SAVING** shows on the screen until the file is on the card.

**Pre-capture** *(since 0.5.0)*
- In *Custom Menu B → Button Function*, set a button to **Pre-capture**. Choose the drive mode **sequential H Silent** (the one
  with the heart) and S-AF or MF.
- Press the button: live view shows two small round arrows at the lower left. Green means ready, amber that a setting does
  not fit. Hold the shutter button halfway, and press fully when it happens. The
  camera saves up to six photos from before that moment and goes on until you let go. Let go without pressing fully, and
  nothing is saved.
- It is off again each time the camera starts. [More details](docs/USER_GUIDE.md#pre-capture).

**Live Info** *(since 0.5.0)*
- Switch it on in *Custom Menu A*, row **Live Info**, or set a button to **Live Info**.

**Shutter in Video** *(since 0.4.0)*
- In *Custom Menu B → Button Function*, last row, choose **Shutter records**. With the mode dial on the movie position,
  half-press to focus, press fully to start recording, and press fully again to stop.
- The movie button then does not record in movie mode. It shows **Off**, and pressing it focuses. The shutter button takes no
  photos in movie mode. The other modes should work as before.
- **Set it back to Stock before you install another firmware**, the official one too: the camera keeps the setting, and
  other versions have no menu row for it. [More details](port/docs/shutter_in_video.md).

**Lens correction**
- In *Custom Menu B → Button Function*, set a button to **Lens Corr. (On)**. Press the button while shooting to turn
  the correction off, and again to turn it back on.
- While it is off, live view shows a yellow **LENS CORR OFF** and the menu entry reads **Lens Corr. (Off)**. The sign is
  not in your photos, and it is not shown while a movie is recording.
- It affects live view and new JPEGs. RAW files keep the lens's correction data, so a RAW program may still correct the picture.
- The correction is on again each time the camera starts. [More details](port/docs/lens_correction.md).

**Your own looks**
- Make them in the [Control Panel](https://cakelesscoder.github.io/caduceus-ep7/), export for the **E-P7** (the
  same file works here), save it as `EM10MOD/LOOKS.BIN` on the card and restart the camera.

The [user guide](docs/USER_GUIDE.md) lists every look and explains every feature.

## Going back to normal

If you use **Shutter in Video**, set it to **Stock** first. Insert the rescue card and repeat the hold-**OK** update. *Setup → Firmware* returns to **1.4**.

## Good to know

- **Checked on a real camera:** flashing, the menus, Kodachrome 64 in live view and in a photo, the look's name in
  playback, lens data in a photo, and a screenshot. This was seen with 0.2.0 and the test builds before it. With test
  builds made after it, the lens correction button and its sign worked in live view, and photos with a border and with
  grain were saved. With 0.3.0 the glow could be seen in a photo.
  Shutter in Video worked with the test build that became 0.4.0: several movies in a row, with and without a half-press
  first, and with the movie button on Stock. The focus point in 65:24 and 21:9 and the F-number fix worked in test builds.
  With 0.5.0 a pre-capture burst worked, and with the last test build, the same except for the version text, a photo with glow. The faster glow, the battery percentage, Live Info and the SAVING sign were tried with test builds before it.
  The new pre-capture sign and the fix for 5 photos per second worked in the last test build before 0.5.1, which has
  the same code; only the version text and, by a few bytes, the place of some code differ.
  IR Swap switched itself back at once from 0.3.0 to 0.5.1; the fix, and the On or Off in
  its menu text since 0.5.3, worked in test builds.
  How border and grain look, the tints, sharpness, noise filter and halation, the other looks, the rest of the ultra-wide
  formats, pre-capture with RAW, how exact the Live Info numbers are, and Shutter in Video with manual focus have
  not been confirmed on a camera. With a Panasonic aperture ring, 0.4.0 showed the same numbers as the ring's marks.
- **Grain, halation, glow and border appear in the saved JPEG**, not in live view or in the review right after the shot.
  Bursts and brackets are taken without them, so pre-capture photos have the look's colors but no glow or grain.
- **Photos with these effects take longer to save.** A photo with glow takes 2 to 3 seconds. If the effects
  take more than about 8 seconds, the photo is saved without them. That may happen when glow is combined with grain or halation.
- **Update from any older version.** Up to 0.4.0, moving the focus point in 65:24 or 21:9 makes the camera restart, and the
  F-number shown can be one step too high with any lens. In 0.2.0, grain and halation may also make it restart while it saves a photo.
- **Not everything in a look is applied.** White balance shifts and a border stored in a look are ignored. Looks beyond the
  first 14, such as Glow Only and Clarity Pop, are in Color Creator only and get their colours but no glow or clarity.
- **If the camera freezes,** take the battery out, wait a few seconds and start again. If it keeps happening, use the
  rescue card.
- **If a file called `EM10MOD/CRASH.BIN` appears** on the card, keep it. It helps find the cause of a crash.

Found a problem? See [If something goes wrong](docs/INSTALL.md#if-something-goes-wrong) or
[open an issue](https://github.com/jbierling/Caduceus-EM10II/issues). Please never attach firmware files.

## Credits

Based on Caduceus for the Olympus PEN E-P7 by **cakelesscoder**
([github.com/cakelesscoder/caduceus-ep7](https://github.com/cakelesscoder/caduceus-ep7)) and on
[Caduceus for the E-M10 Mark IV](https://github.com/hessius/Caduceus-EM10IV), with research, code and tooling from
[`atx/fenykl`](https://github.com/atx/fenykl),
[`yogihybo/Olympus-EM5ii-Firmware`](https://github.com/yogihybo/Olympus-EM5ii-Firmware) and
[`flatpanda/om-emu`](https://github.com/flatpanda/om-emu). See [NOTICE](NOTICE).

Released under the [Apache License 2.0](LICENSE), without warranty. Not affiliated with OM Digital Solutions,
Olympus, Kodak, Fujifilm or CineStill. Product and film names are trademarks of their owners.

---

**Developers and tinkerers:** [development notes](docs/DEVELOPMENT.md) · [release notes](docs/RELEASE_NOTES.md)
· [camera test log](port/docs/test_logs/phase4_hardware.md)
