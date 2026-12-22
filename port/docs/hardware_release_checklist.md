# Caduceus-EM10II Hardware Release Checklist (`E120`, v0.2.0)

> **Verification Status:** `emulator-only` — gates A, B and C are **not complete**. Single points have been seen on a camera: see the v0.2.0 section of the log. Do NOT mark any release `camera-tested` until every gate below has a real hardware log entry in [phase4_hardware.md](test_logs/phase4_hardware.md).

---

## 0. Mandatory Pre-Flight (Before Touching the Camera)

1. **Confirm camera identity & stock baseline:**
   - Camera MUST be **Olympus OM-D E-M10 Mark II (`E120`)** currently on stock firmware **v1.4** (`Setup -> Firmware` shows `1.4`).
   - Do **not** flash `E1209999.BIN` on any other body (`E140`, `E107`, `E134`, etc.).
2. **Verify release hashes & OE container locally:**
   ```bash
   python3 port/scripts/stage_sdcard.py --dist dist/v0.2.0 --verify-only
   (cd dist/v0.2.0 && shasum -a 256 -c SHA256SUMS.txt)
   ```
   - The expected checksums are in `SHA256SUMS.txt` of the release and in [phase4_hardware.md](test_logs/phase4_hardware.md).
3. **Prepare TWO separate FAT32 SD cards FIRST:**
   - **Card R (Stock Restore Card — Mandatory Backup):**
     ```bash
     python3 port/scripts/stage_sdcard.py --dist dist/v0.2.0 --stage-restore --sd-root /Volumes/<RESTORE_SD>
     ```
     Label it clearly (`E120 STOCK 1.4 RESTORE`). Verify `DCOLYMP/E1209999.BIN` on Card R matches `ff9d302318ecf6e06c0b31c181fc6a185e93623e819749db31cec7977fa92052`.
   - **Card F (Caduceus Flash & Runtime Card):**
     ```bash
     python3 port/scripts/stage_sdcard.py --dist dist/v0.2.0 --sd-root /Volumes/<FLASH_SD> --confirm-restore-card-ready
     ```
     Verify `DCOLYMP/E1209999.BIN` and `EM10MOD/LOOKS.BIN` on Card F match `SHA256SUMS.txt`.
4. **Power & battery discipline:**
   - Use a **freshly charged BLS-50 battery (100%)** or AC adapter.
   - Never pull battery, flip power switch, or eject the SD card during the solid/blinking LED flash cycle.

---

## 1. Flashing Procedure (`E120` SD Bootloader Update)

1. Turn camera **OFF**. Insert **Card F** (`DCOLYMP/E1209999.BIN` + `EM10MOD/LOOKS.BIN`).
2. Hold **`OK`** button down while turning power **ON** (`OK + Power` — standard Olympus `E120` SD flasher trigger).
3. Wait undisturbed while status LEDs indicate flash write + verification (~60–90 seconds) until the display prompts completion or powers down cleanly.
4. Power **OFF**, remove Card F on your computer if you want to remove `DCOLYMP/E1209999.BIN` later, OR leave Card F out/rename `DCOLYMP` after confirming boot so accidental `OK + Power` does not re-flash.

### Emergency Recovery (`Card R`)

If anything misbehaves after flashing:
1. Power **OFF** (remove/reinsert battery only if unresponsive after flash finished).
2. Insert **Card R** (containing stock `v1.4` `DCOLYMP/E1209999.BIN`).
3. Hold **`OK`** + turn power **ON** to restore stock Olympus `v1.4` (`0x0100`, `0x0101`, `0x0106`).

---

## 2. Hardware Verification Gates

### Gate A — Safety & Core Boot (`PENDING`)

- [ ] **Power-on & viewfinder live view:** Camera boots cleanly in P/A/S/M and AUTO within normal boot time; EVF and rear LCD display live view with zero artifacts.
- [ ] **Version banner (`Setup -> Firmware`):** Body line displays `CadOS : 0.2.0` cleanly without truncation or UI corruption.
- [ ] **No-card safety boot:** Boot camera **without an SD card**; confirm clean boot, normal shutter capture, and zero hang/crash.
- [ ] **SD loader diagnostics (`EM10MOD/DEBUG.TXT`):** Boot with **Card F** containing `EM10MOD/LOOKS.BIN`; confirm `EM10MOD/DEBUG.TXT` (or `CRASH.BIN` check) shows successful `LOOKS.BIN` `EP7B` v4 load (`count=32`) and clean idle behavior.
- [ ] **Recovery test:** Flash **Card R** via `OK + Power`, verify `Setup -> Firmware` returns cleanly to stock `1.4`, then re-flash **Card F**.

### Gate B — Image Pipeline & Film Simulation Capture (`PENDING`)

E-M10 Mark II (`E120`) uses **Color Creator (`0..29`)** and **14 ART modes** (`0x18..0x25` via Super Control Panel / menu):

- [ ] **Color Creator baseline vs patched (`0..29`):** Cycle Color Creator through hues (`0..29`, neutral vs saturated); confirm smooth color rendering and `gamma` tone/shadow LUT stability across RAW+JPEG captures.
- [ ] **All 32 starter film looks (`EM10MOD/LOOKS.BIN`):**
  - Capture JPEG + ORF pairs across `LOOKS.BIN` slots (1..30) via both **ART modes (`14` ART slots)** and **Color Creator (`0..29`)** entry points (`caduceus_both`).
  - Confirm **EXIF `ImageDescription`** records active look name (`feature_exif_name`) in real JPEG output (`exiftool` / `strings`).
- [ ] **Detail & Special Modes:**
  - Verify **Sharpness-Off (`sharp_off`)** disables excessive edge sharpening when enabled in `LOOKS.BIN`.
  - Verify **Aspect Ratio / XPan crop (`aspect_pano`)** writes clean 65:24 / panoramic framing without viewfinder lockups.
  - Verify **Video `24p` Rotation / Still FX (`video_rot` / `still_fx`)** record valid MOV/JPEG files on SD card without dropped frames or corrupted headers.
- [ ] **Extended Art UX (`art_ux_gpi`) & IR Swap (`ir_swap`):**
  - Verify extended ART menu cycling (`0..13`) and IR channel swap mode render cleanly in EVF/LCD and captured JPEGs.
- [ ] **Clean Stock Passthrough:** Capture with film simulation disabled / neutral slot; confirm JPEG tone and color match unpatched stock `v1.4` JPEG within normal compression variance.

### Gate C — Stability & Real-World Soak (`PENDING`)

- [ ] **Continuous shooting & card write soak:** Shoot bursts (RAW+JPEG), play back, zoom, delete, and format card (re-staging `EM10MOD/LOOKS.BIN` afterward).
- [ ] **Sleep / wake & battery swap:** Test auto-sleep wake, EVF eye-sensor switch, and power-cycle reliability (>= 20 cycles).
- [ ] **Crash log verification (`feature_crash_log`):** Confirm zero unexpected `EM10MOD/CRASH.BIN` dumps created during normal operation.
- [ ] **Video recording soak:** Record >= 2 minutes 1080p video under custom look + playback on camera.
- [ ] **Signed sign-off:** Copy verified observations into [phase4_hardware.md](test_logs/phase4_hardware.md) with real sample EXIF/checksums before changing release status from `emulator-only` to `camera-tested`.
