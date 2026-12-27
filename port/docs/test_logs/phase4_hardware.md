# Hardware log, v0.2.0

**Camera:** one Olympus OM-D E-M10 Mark II (`E120`), run by the user, 2026-12-22.
**Status:** partly checked. Gates A, B and C of the [checklist](../hardware_release_checklist.md) are not complete.

## Release files (`dist/v0.2.0/`)

| File | SHA-256 |
| --- | --- |
| `DCOLYMP/E1209999.BIN` | `09252d43174c1f9fa41ec783b2b358c43b193d2624cc356653eafe77361d7d52` |
| `restore/DCOLYMP/E1209999.BIN` (stock) | `ff9d302318ecf6e06c0b31c181fc6a185e93623e819749db31cec7977fa92052` |
| `EM10MOD/LOOKS.BIN` | `4f467e041699aef4467c88ad9684cbf8163ec4aaf15cf3cc01de4af5f6e38c0e` |
| `port/releases/v0.2.0/edits.json` (493 edits, 89326 bytes) | `c326d1e804979f1107fdc9c9089179565c4d96bc8315ea88a8144cdda9ef5515` |

Rebuilding from `edits.json` gives the same `E1209999.BIN`, byte for byte.

## Builds that ran on the camera

| Build | SHA-256 | Against the release |
| --- | --- | --- |
| A | `bda2c489ff997a97631a45a083c1501a307bef4aae9e7a654a6e1ae9cd47b688` | same, except `feature_exif_name` and the version text |
| B | `6220950fa1bd106181bcddd91a12a259491fb05cefe44a24b96abfe57c3c854a` | version digit, and the storage-test marker check removed from `feature_lens_info` |

The release file itself was flashed after build B (reported by the user, 2026-12-22). Emulator results: [v0.2.0_emu.md](v0.2.0_emu.md).

## What was seen

| Point | Build | Evidence |
| --- | --- | --- |
| Flashing, starting, menus | A, B | user |
| Kodachrome 64 photo is in color | A | `PC221794.JPG` |
| Lens HELIOS-44-2, 58 mm, F2.0 from the list in the photo and in playback | A | `PC221794.JPG`, `SHOT0001.PNG` |
| Screenshot of the playback information screen, 720 x 480, complete | A | `SHOT0001.PNG` |
| Look name **missing** in the photo ("Natural" in playback) | A | `PC221794.JPG`; fixed in B |
| Look name shown in playback | B | user: "that looks good" |
| Kodachrome 64 color in live view | B | user: "looks right too" |
| Firmware screen shows `CadOS : 0.2.0` | release | user |
| Lens list still there, HELIOS-44-2 still marked | release | user |
| Nothing looks wrong since flashing | release | user; no particular tests reported |

Not seen or not reported: everything else in the checklist. Live view was reported on for Kodachrome 64 only.

## After the release: lens correction button (target `lens_corr`)

| Test build | SHA-256 | Seen (user) |
| --- | --- | --- |
| 1 | `ebb378624074bf73a718cc1b2f456867c2366f045cdc29a6437a46514b6b8c42` | with the DJI 15mm F1.7, no live view while off; fixed in 2 |
| 2 | `8e5cc6fdb0b4913bdabc441625e76d2944c585aef7dfb7b75cc0469541c941b7` | 2026-12-23: the button turns the correction on and off |
| 3 | `869ff81e811d1a22b21308ba1024a25fb827c9bafcab48823817704dcf95a45f` | 2026-12-23: the sign, "looks good" |

Not reported: photos, movies, the menu text, and whether the sign was seen on the monitor or in the viewfinder.

## After the release: eight more look settings (target `lens_corr`)

| Test build | SHA-256 | Seen (user) |
| --- | --- | --- |
| 1 | `236424034d395d8aeb4829ce0f764af29a010a06ca9f4eafb68b857772ec6866` | 2026-12-23: with Velvia 50 and Glow not Off, taking a picture reboots the camera, with any Border setting; with Glow off photos work. No `CRASH.BIN` |
| 2 | `135aebb43223f79f1c25bdd6987a7fa0dafb545e0db9f3697ae813c6a8245806` | 2026-12-23: "Build 2 works", in reply to a request for three photos with Velvia 50: Border White +3 alone, Grain Low alone, Glow Bloom alone. A photo with Glow took about 8 seconds to save; whether the glow was visible was not reported. What was changed: [look_grain.md](../look_grain.md), section 7 |

First trial of 0.3.0 (`bd2589c1be364509733ab56a418177231dc106ca6462d40655c1207b930afeb7`), 2026-12-23, user: a photo with Glow took about 4 seconds; Off, Bloom and Bloom+ looked the same. v0.3.0 (`0160ca461a9d6cccbbe785164859f40fea7054ba53e6d2de98c757c690a31f3d`) has a wider and stronger glow (section 8 there). 2026-12-23, user: with it the difference can be seen in a photo, and saving takes about 6 seconds. The request was for a lamp in a dark room with Bloom+ and Border White +5 against both Off; the border was not mentioned.

Not reported: how border and grain look, tints and amounts, Sharpness, Noise Filter, halation, the other Glow and Border values.

## After v0.3.0: Shutter in Video (target `movie_s2`)

| Test build | SHA-256 | Seen (user, 2026-12-23) |
| --- | --- | --- |
| A | `3ffe503bedd9d51accf67954138a97b75f1d6b595550d47b9e1ce0e1a2d009bd` | half-press focuses and a full press starts a movie, but a second press does not stop it. Switching off stopped it twice; the third time the camera stayed on until the battery was taken out |
| C | `d20ef9aea9921bd1d3452c4c6c5f449df643f7fa0d847627f48735ec9cbad9ce` | a full press takes a photo, no movie |
| D | `29ee987d2982bb6e8b5998cf16d07af073f6fd931c2c1b13e102ee52fba1e7f3` | the first movie starts and stops; during the second the screen goes black and the camera stops responding |
| E | `13977cf841bee81eae0b3ceb6ca7dfb51beca011d0166e1334d2732b03cb4223` | "That works", in reply to a request for movies with REC on Stock, with full presses, and with a half-press first |

Test build B was not tried. v0.4.0 (`37bd7fca82466b3f99e275239b6c3036f838f08f485fbeec2aec98d05dd952fa`) is build E with another version text; the release file itself has not been reported on yet. What was changed: [shutter_in_video.md](../shutter_in_video.md).

Not reported: manual focus, a half-press during a movie, P, A, S and M, and whether the choice is kept after switching off.

## After v0.4.0: AF point in 65:24 and 21:9 (target `movie_s2`)

Test build 0.4.A (`0875b198f07a3bfd2351e0daf2e8903628f02b9e02ff02f6021593fd60a0f023`), 2026-12-24, user: "That fixes the crash and the camera focuses on the correct point." The grid still showed the rows outside the picture; test build 0.4.C changes that. What was changed: [aspect_af.md](../aspect_af.md).

Test build 0.4.C (`b1f580d428d6af19c0536ebe7d053411628b208fd4c54518361a77e5e51e2337`), 2026-12-24, user, in reply to the request to test it: "Looks good." No details were given.

Not reported: the grid in the viewfinder, a delay when the grid first appears, whether settings are kept after switching off, and whether there was a new `CRASH.BIN`.

## After v0.4.0: F-number steps (feature_panapring)

Test build 0.4.B (`641e2531653643ab0940a8734388c19263f898e303249bb64624e63fe3377fe2`), 2026-12-24, user: "Everything looks good." On v0.4.0 the ring lens showed the same numbers as its marks. Exposure before and after the fix "seemed the same within the limits of my testing", so the fault was probably only in the number shown.

Not reported: individual test steps, and custom modes.

v0.4.1 (`5336ff3bd22b2a6a11747cf917ad88bea7bf71fb58fd95f23ca6a51cacc3dbe7`) has this fix and the one of 0.4.C together. That file has not been on a camera yet.

---

## After v0.4.1: pre-capture (target `precap`)

Test build 0.4.J (`248540dd495ad8b8c820d7a7e3f7b8bff3ac636d7cc87b5cd462ce06ff3dc0cf`), 2026-12-24, user: "Looks good.", and "Yes" to the question whether it was flashed and the steps were done, whether a full press saved about six photos from before it, and whether letting go at half-press saved nothing. The steps are JPEG, S-AF, mode P. Not reported: RAW, manual focus, the exact number of early photos, the settings it must stay out of.

## After v0.4.1: glow on three processors

| Test build | SHA-256 | Seen (user) |
| --- | --- | --- |
| 0.4.D | `6f8ca9316bbe57cac6b60168b317d7c050a398235cbb1de10446fc86069b6a33` | 2026-12-24: "That works well, and finishes in 2-3 seconds" (about 6 seconds before). What was changed: [look_grain.md](../look_grain.md), section 9 |

Not reported: which Glow settings, Clarity, several photos in a row, Glow with Grain, Wi-Fi afterwards.

---

## After v0.4.1: battery percentage and Live Info (target `osd`)

Test build 0.4.Q (`10f943be9bf948bed4eb54041790ff8ccf00ec45cada32a9d8e73d1aa9045c71`), 2026-12-24, user: "Works well". Not reported one by one: the percentage with a full battery and when the camera's own warning starts, the viewfinder, focus distance and depth of field against real distances, the bar in manual focus, the setting after a power-off. Changed after it, at the user's wish: the menu row opens a list of Off and On.

Test build 0.4.R (`f77342acb07ca120b8028ba2fc2d6073e32e2569ea861b9a572334d4a9d1d65f`), 2026-12-25, user: "Looks good.", and "Yes, works on camera." to the question whether the Off/On list was seen on the camera.

---

## After v0.4.1: the three together (target `precap_osd`)

Test build 0.4.V (`ec78337feeaa0f2170b13ee646163b4e9e80fe4857e7f7ab8bc5ded2238398f9`, the same file was on the card), 2026-12-25, user: "As far as I can tell, everything worked as it should." Not reported step by step.

Seen in the 45 photos and the movie on the card (JPEG, S-AF, lens 15 mm):

- All 45 photos open, none has stripes or blocks. No `CRASH.BIN`. The movie's header reads normally (4.3 s, 1920x1080, 50 fps); it was not played.
- 12 single photos. The glow is plain in the two that show the same scene as a burst (darkest tenth of the picture at 25 of 255, 3 in the burst).
- Four pre-capture bursts. The camera's own frame numbers start at 13, 21, 13 and 5, so earlier frames were let go as intended. No number is missing inside a burst.
- Files per burst: 14, 8, 6 and 5. **Open:** by the code, a burst whose first frames were let go saves at least 7 (six held and the one that commits). Why two have fewer is not known.

Later the same day, user:

- "I just tested pre-capture in MF. It captured 6 photos. Seems to work." On the card: `PC251849` to `PC251854`, all MF, frame numbers 13 to 18, so one fewer than the code should give, as above.
- A burst while a glow photo is being saved: "You can't change to H mode while a file is saving, so this is hard/impossible to test." A glow photo while a burst is being saved: "Same."

- After one more burst with a quick tap, the menu text: "Still says "Pre-capture (On)"." So the module's own checks found nothing wrong in that burst; the number of files was not reported.

Test build 0.4.X (`66bac1f319cd252587a9489bc3975644dd95161132a97ff88e5254a1115e2ff5`, 0.4.W plus counts in the menu), 2026-12-25, user: "I didn't see any text like "Held 6" under the Pre-capture text. It looks like the first quick burst saved four photos, 2nd six photos, 3rd seven photos." On the card: five bursts of 4, 6, 6, 11 and 5 files that begin with frame 1, 5, 5, 9 and 5, look Velvia 50.

Not reported: RAW. **Short bursts:** cause found by reading the code, see [precap.md](../precap.md), "With a look only the last one to three photos were held".

Same build, picture mode Natural without a look, user: "Done, it 10-11 pictures per burst." On the card: 10, 11 and 11 files that begin with frame 12, 12 and 4. So nothing is dropped without a look. The repair for looks is in test build 0.4.Y.

Test build 0.4.Y (`5b2d71bd37c9dfd142bfbcd66026d6e9646fce43cc49e65cd4b5639cfca6e92a`, the same file was on the card), 2026-12-25, user: "Done, files are on the card. 9-11 photos per burst." On the card: bursts of 9, 11, 10 and 11 files that begin with frame 13, 12, 16 and 8, and three single photos. **All of them have picture mode Natural and no look name**, so they show that Natural still works on this build, not that the repair for looks does. Bursts with a look, and glow after them: still to be tested.

Same build with a look (Velvia 50), 2026-12-25, user: "Done, 4-5 photos per burst." On the card: bursts of 5, 5, 4 and 4 files that begin with frame 13, 13, 17 and 13. Not cured. One single photo with the look taken after them, with Pre-capture on, was opened and has the glow.

Test build 0.4.Z (`1e254ea587bdb8dc7ae765d50baf57f8eb990870e42843ead48990637fd2337e`), 2026-12-25, user: "10 photos during the first burst." On the card: Velvia 50 bursts of 10, 10 and 11 files that begin with frame 18, 11 and 10, one Natural burst of 10. The numbers in the photos are the same for the look and Natural: six held at the full press, memory plan 0, never fewer than 2 frames to spare, nothing dropped early (D 0, Z 0).

Same build, a Natural burst and then two with Velvia 50, 2026-12-25, user: "looks like 10 per burst." On the card: 10, 10 and 10 files, six held each time, D 0, Z 0.

Test build 0.5.A (`b780030c49a277dc101a6f938e7bb28ddf5493ef9f6d10f34f19fe2b0c950088`), 2026-12-25, user: "Tested in camera. 10 the first burst, 11 the second." On the card: 10 and 11 files with Velvia 50 and one single photo with it; no test numbers in the comments, no CRASH.BIN.

v0.5.0 (`74dda9f6c6be160d3a47ee646c21b8cdf7013b006a6ca9bf7ee7acfe547b4d68`) is 0.5.A with another version text; no other byte of the edits differs. 2026-12-25, user: "Test on camera and 10 picture burst." On the card: this file, 10 files in one pre-capture burst with Velvia 50 and one single photo, no CRASH.BIN.

## After v0.5.0: arrows as the pre-capture sign (target `precap_osd`)

Test build 0.5.B (`05c570165faf4f1452afe1ad2f219d0dbc198823c34a9659e003c0f3f8ad9a7e`), 2026-12-26, user: "Move the pre-capture indicator slightly to the right so it doesn't overlap Myset. I couldn't tell a difference in LV by changing the ♥H fps from 11 to 7. ♥H fps at 5 causes the pre-capture LV to fail with a red indicator (bug). 6 still works."

Test build 0.5.0C (`c4f7445eb2080addcc21ea27d4685ab77d816f66460f5cd08cc82e5da7db93e1`, both repaired), 2026-12-26, user: "Tested on camera. Looks good." Not reported: the individual test steps. See [precap.md](../precap.md).

v0.5.1 (`bb74e6dc2952992c30067032f6221bf75f800092f834a3662f5fe7ac84ab2354`) is built from the same code as 0.5.0C. Its version text is one letter shorter, so the parts after it in boot1 sit four bytes lower, and the addresses that point to them differ. 2026-12-26, user: "I flashed, it looks good." Not reported: the individual steps.

## After v0.5.1: IR Swap went back by itself (target `precap_osd`)

2026-12-26, user, on the day v0.5.1 was flashed: IR Swap "no longer seems to work"; live view seems to flash briefly as if it changes, then goes back.

Cause, found in the code and repeated in the emulator: since v0.3.0 the button's switch and the counter of forced live view rebuilds (see [look_grain.md](../look_grain.md)) shared the byte `CAD_STATE + 0x17`. The first frame after the press was swapped, then `cad_sync_look` counted the switch down to 0. The switch is now at `CAD_STATE + 0x31`. Test: `test_look_grain_emu.mjs ir_swap`.

Test build 0.5.1A (`15f02c0ec1cc7c9c6a4ee978b336c7cfe0b25ce02fa1097b2a296156ebb2f387`): 0.5.0C's code with three bytes changed and the version text. All ten emulator suites pass, and the packaged file itself was started in the emulator. On the camera, 2026-12-26, user: it "fixes that bug". Not reported: the individual steps.

v0.5.2 (`b21b00bcdc1eaaea68de460110ae8ba940c0173771a5b0bad789b8ae675e3fc1`) is built from the same code as 0.5.1A, with a version text one letter shorter, which moves the parts after it in boot1 by four bytes. The release file itself has not been reported from the camera yet.

## After v0.5.2: IR Swap (On) and (Off) in the menu (target `precap_osd`)

Asked for by the user, 2026-12-26. The menu text stands next to the switch, at `CAD_STATE + 0x32`, and the button rewrites its end. It shows the button, not the picture: the look Infrared swaps red and blue itself, so there (On) gives normal colors.

Test build 0.5.2A (`ba2e9df47feabb1823fe49f6287746cc24f2f21cf85d31a80667c329c9bcd101`): v0.5.2 with this change and the version text. All ten emulator suites pass, and the packaged file itself was started in the emulator. On the camera, 2026-12-26, user: "Looks good in camera". Not reported: the individual steps.

v0.5.3 (`4d20795385c786cc785172d80c69f28279415885981f3b3d948dd1b2d983934e`) is built from the same code as 0.5.2A, with a version text one letter shorter, which moves the parts after it in boot1 by four bytes. The release file itself has not been reported from the camera yet.

## After v0.5.3: the drive mode Pro Cap (target `precap_osd`)

Asked for by the user, 2026-12-27: Pre-capture becomes a drive mode right of H Silent, with green arrows around the green focus sign.

Test build 0.5.3A (`7e7680790db37f2ec531bb4679734d4bb0c6bdc24969a5a78ee8826a047d2fd6`): on the camera the arrows were left of the focus sign, and they went when the photos started. Test build 0.5.3B (`7d2339d441ff1b4a3129e6b1d47cb57386d5d8ee8baabdb6c8a40b4430405029`): the arrows moved on the monitor, full name Pro Capture. On the camera, 2026-12-27, user: "they fixed both issues". Not reported: the individual steps. The arrows still go when the photos start, with all other signs.

v0.5.4 (`b624e7aa611c7465d89cd04e77ae720fe50f7ed189dcbf98e1eb9ea2c82736c7`) is built from the same code as 0.5.3B, with a version text one letter shorter, which moves the parts after it in boot1 by four bytes. The release file itself has not been reported from the camera yet.

## After v0.4.1: SAVING while a screenshot is written (target `precap_osd`)

Test build 0.4.W (`d8cf442be46a9cb67b316d3891738e453815aa7d71042160a97f99e9a8d9da3b`, 0.4.V plus the sign), 2026-12-25, user, in reply to the request to test it: "Tested on camera, looks good."

Not reported: the individual test steps, how many seconds the sign stays. See [screenshot.md](../screenshot.md).

---

# Earlier: hardware log, v0.1.0 (never completed)

**Camera Target:** Olympus OM-D E-M10 Mark II (`E120`, Stock Firmware `v1.4`)  
**Release Tag:** `v0.1.0` (`caduceus_both_full_ux`)  
**Current Verification Status:** `emulator-only` — **Hardware Gates A, B, and C are `PENDING` (no physical E-M10 Mark II body connected in this environment)**

---

## 1. Packaged Release Artifact Audit (`dist/v0.1.0/`)

| Artifact | Size | SHA-256 | Notes |
| --- | ---: | --- | --- |
| `DCOLYMP/E1209999.BIN` | `69,599,232 B` | `8dcacc8d7a1bebce8afac26de4c8c75f986e4c9227c5c2b1dd7ec2f06dadb3e2` | Full 3-block OE updater (`0x0100` patched + `0x0101` & `0x0106` stock-identical) |
| `restore/DCOLYMP/E1209999.BIN` | `69,599,232 B` | `ff9d302318ecf6e06c0b31c181fc6a185e93623e819749db31cec7977fa92052` | Untouched stock `OLY_E_120_1400_0000_0000.BIN` |
| `EM10MOD/LOOKS.BIN` | `2,624 B` | `869b9643f9533a7d7b8aa783e8aa85e20a470435fb14f7c8055ba8a0087fa902` | Starter `EP7B` v4 film pack (`32` looks) |
| `BUILD_INFO.txt` | — | `5194647444b7915c7b3cbb611833a3c7e837bf65b3be9bcbd3f60ee52d1cb0e1` | Build metadata (`217` edits, `10,873 B` modified in `0x0100`, `10,508 B` `boot1_cave`) |
| `README.txt` | — | `de3bac7cb78bf3f2425390e8134db3c5699c1954a29e5bd82fbf115baf220a78` | On-card release instructions |
| `port/releases/v0.1.0/edits.json` | — | `7c9cef081419499f9fd88c0ec403f8d945f4dc56e69a5863a7f25d5909268074` | Checked-in declarative patch recipe (verified toolchain-free rebuild byte-identical via `cmp`) |

---

## 2. Pre-Flight Emulator & Packaging Checks

- **OE Container Packing & Checksum Audit (`build_em10ii.py`):**
  - Confirmed `emit_pkg()` packs full 3-block container (`0x0100`, `0x0101`, `0x0106`, `69,599,232 B`).
  - Re-parses packed `.BIN` with `oe_parse`, asserts OE block checksums `== 0`, asserts `0x0101` & `0x0106` byte-identical to stock, and asserts `0x0100` diff count `== 10873`.
- **Toolchain-Free Reproducible Build (`--from-edits`):**
  - Rebuilt from `port/releases/v0.1.0/edits.json` against stock firmware and `e120.json` hook allowlist (`217 edits, 10873 bytes changed`).
  - `cmp dist/v0.1.0/DCOLYMP/E1209999.BIN tmp/from_edits_dist/DCOLYMP/E1209999.BIN` -> **exact byte match (`CMP_OK`)**.
- **Packaged `.BIN` Direct Emulator Boot (`test_em10ii_emu.mjs` -> `testPackagedFirmwareBoot`):**
  - See [v0.1.0_emu.md](v0.1.0_emu.md) for the live post-packaging `om-emu` boot transcript of `dist/v0.1.0/DCOLYMP/E1209999.BIN` (`emulator-only`).

---

## 3. Real Hardware Gate Status (`PENDING`)

Execute each gate using [hardware_release_checklist.md](../hardware_release_checklist.md) and replace `PENDING` with `PASS` / `FAIL`, camera serial/date, `DEBUG.TXT`, and sample EXIF verification.

| Gate | Scope | Status | Date / Operator | Notes |
| --- | --- | --- | --- | --- |
| Pre-Flight | Card R + Card F checksums & OE header check (`stage_sdcard.py`) | `READY` (host) / `PENDING` (SD card) | — | Host artifacts verified; awaiting physical FAT32 SD media |
| Gate A | `OK + Power` flash, live view, `CadOS : 0.1.0` banner, no-card boot, Card R restore | `PENDING` | — | Requires physical `E120` hardware |
| Gate B | Color Creator `0..29`, 14 ART modes, `LOOKS.BIN` (32 looks), EXIF name, `sharp_off`, `aspect_pano`, `video_rot`, `still_fx`, `ir_swap` | `PENDING` | — | Requires physical `E120` hardware |
| Gate C | Bursts, sleep/wake >= 20 cycles, 2+ min 1080p soak, zero `CRASH.BIN` | `PENDING` | — | Requires physical `E120` hardware |
