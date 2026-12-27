# Pro Cap: photos from just before the full shutter press

Until 0.5.3 this was the button function Pre-capture. As a drive mode with the new arrows it is in v0.5.4; on the camera (user, 2026-12-27, test build 0.5.3B) the arrows and the names are right. The part that takes the photos has not changed; its status: on a camera, test build 0.4.J (2026-12-24, the user's answer, see `test_logs/phase4_hardware.md`): a full press saves about six earlier photos, letting go saves nothing. JPEG with S-AF, and with MF in test build 0.4.V; the rest is emulator-only. In the release since v0.5.0. Module `feature_precap`, target `precap_osd`, test `port/scripts/test_precap_emu.mjs`. The method is from fovea (`sdk/lib/precap_em10ii.c`, MIT, see NOTICE); its author reports 7 bursts with a prototype on an E-M10 II, none of them with this build.

## Use

1. Choose the drive mode "Pro Cap", right of H Silent. Focus S-AF or MF. Long-exposure noise reduction (Noise Reduct.) Off.
2. Hold the shutter button halfway: two green arrows show around the camera's green focus sign. 0.3 s after focus the camera starts taking frames and keeps the last six in memory.
3. Press fully: those six are saved, then the burst goes on until you let go. Let go without a full press: nothing is saved. Once photos are taken the camera clears all signs, the arrows too, and with a button let go earlier they go at once.

A full press within the first 0.3 s gives the camera's own burst. No arrows while the button is held: a setting does not fit, or the module stopped itself (choosing another drive mode and Pro Cap again clears that).

It stays out of the way with: C-AF, flash, noise reduction On or Auto, any bracketing, interval shooting, Live Bulb, Live Composite, multiple exposure and the other special sequences, and Video mode (where "Shutter in Video" makes a full press record). After such a sequence the camera remembers its kind; one normal photo makes pre-capture ready again.

Glow, grain, halation and border are not added to bursts, so these photos have none. The look itself is in them.

## How it works

- **Drive mode** (`drive.py`). A drive mode is a row of settings (list `0x6033a038` of setting 2075, record `0x6038ff24`). Ours is H Silent's row plus setting 865 = 1 (property `0x8da1`), which has a place among the saved settings and which nothing in the firmware reads. Its number is 36: the stock tables of names and pictures know it, no drive mode of this camera has it. Another firmware on the camera sees H Silent. The 28 lists of modes that are allowed or replaced (`0x60344150`) treat it like H Silent. Its full name, "Pro Capture", is text number 0x7e01, taken by `pc_text` at the end of the camera's look-up `0x60946559`. Pictures (`icons.py`): 0x7e04 to 0x7e07, served by `feature_aspect_pano`.
- **Start.** The live view panel starts a task (CPU 0, priority 60, every 10 ms) when it is made or gets a message and the drive mode is Pro Cap (`pc_notice`). Before that nothing of the module runs but this check, and no shooting code or table differs from the original.
- **Table words.** While Pro Cap is chosen, three words of the Base sequence's table point to our wrappers: `0x60b4a720` frame done (stock `0x607e1cb0`), `0x60b4a74c` take fail (`0x607e2083`), `0x60b4aa90` take end (`0x607e646c`). They change only while no take, frame or press is under way.
- **Hold.** The task gives the camera a full press through the stock key routine `0x6017f37b`, so its own burst starts. Frame done runs with bit 0x200 of the flag word `0x615e451c`, which skips only the saving. The oldest frame above six is let go with the stock routine `0x607ede90`.
- **Save.** At a real full press the next frame done hands the held frames, oldest first, to the stock saving routine `0x607eacb5`.
- **Cancel.** The task gives a release; the frames are let go, and `0x607e4c7c` unblocks the screen, because no photo follows.
- **Fail-safe.** Each step checks what the stock routine did. If something is not as expected, held frames are let go, our press is released, the stock words go back, and nothing starts until the user chooses another drive mode and Pro Cap again. The numbers are in `precap.c`, `enum precap_fail`.

Changed from fovea: no log, a number for each failure, never in Video mode, our own switch, sign and table code. Addresses: fovea's `sdk/arch/em10ii/firmware.toml`.

**Sign** (`sign.py`): 40 x 40, at 589, 5 in the viewfinder (640 wide) and 669, 5 on the monitor (720 wide), around the camera's focus sign (item 0x8c, 24 x 24 at 597, 13; the camera moves it by 80 on the monitor); the arcs are those of Caduceus-EM10IV. Color of the live view palette: 0x07 green. It shows from a half-press with settings that fit until the button is let go or the module stops itself (`pc_arrows`). Only the camera's screen task may change it: the task compares every 0.03 s and sends the panel the event 0x7e48 (`pc_watch`), which `pc_panel_message` takes. `feature_osd` owns the panel's message word and calls ours through `panel_message_next`; without it the word is ours. The emulator does not show the focus sign. Its place on the monitor (middle at 690, 25) was worked out from the user's photo of 0.5.3A (2026-12-27), where the arrows were 80 too far left.

**While photos are taken** the camera replaces the information panel (class `0x60c9801c`) with an empty one (`0x60cb192c`), so the arrows go with all other signs, from about 0.3 s after focus. Tried in the emulator: our item on that panel is made and gets its image, but nothing of it shows. Not used.

**Memory:** `0x60e04000..0x60e08000` in the gap after section 4 (pictures and texts, code, state). Tables that must be there early: 1152 bytes at `0x6005fa00` (boot1), 216 bytes at `0x603d7cd0` (section 2).

**Shared parts:** `feature_lens_corr` owns the live view panel's two table words and calls the next module through `panel_create_next` and `panel_destroy_next`. `feature_aspect_pano` owns the look-up of pictures. Both are built after this module. The button value 2397 of 0.5.x is no longer in any list: such a button does nothing.

## Emulator

The emulator does not run the camera's own half: no focus, no burst. The test runs the real task, wrappers and key routine, and plays the camera itself: it writes the take states, makes frames, and puts stand-ins in place of the stock routines that save or free one. So it shows that the right frames are held, saved and freed in the right order. It cannot show that the camera takes them, how many frames a second there are, or what a stock routine does beyond that.

## Not checked on a camera

- RAW and RAW+JPEG, and the settings it must stay out of. fovea tried only JPEG with S-AF.
- After a save with RAW the burst may slow down sooner than usual.

## Together with the faster glow and the displays (target `precap_osd`)

Test build 0.4.V (`ec78337feeaa0f2170b13ee646163b4e9e80fe4857e7f7ab8bc5ded2238398f9`): works on the camera (user, 2026-12-25, not step by step; JPEG with S-AF and MF). With a look fewer than six earlier photos were saved, see below. The code of the three is the same as in the test builds 0.4.D, 0.4.J and 0.4.R that worked on the camera one by one, apart from addresses. Build order: `feature_precap`, `feature_osd`, `feature_lens_corr`, `feature_ir_swap`.

Test build 0.4.W (`d8cf442be46a9cb67b316d3891738e453815aa7d71042160a97f99e9a8d9da3b`) is 0.4.V plus the SAVING sign for screenshots (`screenshot.md`). All suites pass; the user tried the sign on the camera (2026-12-25, "looks good").

Test build 0.4.X (`66bac1f319cd252587a9489bc3975644dd95161132a97ff88e5254a1115e2ff5`) is 0.4.W plus counts of the last pre-capture burst in the help line of the button function, to find out why bursts are short. `emulator-only`, all suites pass; the change is kept out of the source (`tmp/counts/precap_counts.patch`). On the camera (user, 2026-12-25) the numbers did not show; why is not known. The files gave the answer instead, see the next section.

### With a look only the last one to three photos are held (open; the change in 0.4.Y did not cure it)

**Seen on the camera (user, 2026-12-25).** All 12 pre-capture bursts with a look (0.4.V to 0.4.X) begin with frame 1, 5, 9, 13 or 21 of the camera's own count: held frames were dropped together every four frames, so a full press saved those since then, not six. Three bursts with Natural on 0.4.X begin with frame 12, 12 and 4 and have 10, 11 and 11 files: nothing dropped.

**Why.** Looks sit in the ART places. For those the stock planner `rec_plan` (`0x604f9b9d`) sets 8 of the 12 raw picture blocks aside for ART development (plan 1). Natural gets plan 2 (3 blocks) or none, by ISO, noise reduction and other settings; in the emulator none in silent sequential H. Blocks per plan: table `0x60618580`, 0, 8, 3. With four blocks left, no request is under way once four frames are held, and `precap_frame_done_cpu0` then drops everything, because nothing would end the burst otherwise. The plans are read from the code and seen in the emulator; that the free blocks run out is concluded from the bursts.

**Repair.**
- While the table words are ours (on, silent sequential H, nothing under way), the word `precap_plan` (`0x60e07ec0`, used uncached) is 1. The task sets it and runs `rec_plan`, which the camera also runs after a change of a setting.
- `feature_caduceus` `cad_pm_plan` replaces the planner's read of the picture mode at `0x604f9f03`. While the word is 1 a look counts as Natural, so it gets exactly the plan of Natural; its photos are developed as Natural anyway. ART places without a look, ART bracketing and a missing LOOKS.BIN keep plan 1. The site is changed only in builds with `feature_precap`.
- When the drive changes, pre-capture is switched off or it stops itself, the task clears the word and runs `rec_plan` again.
- Glow and the other photo effects need the block of plan 1. `still_fx.c` `heap_ready` now asks for plan 1, not for any plan: in the smaller one they would write past the end. If the plan is not back in time, a photo is developed without them.

Test build 0.4.Y (`5b2d71bd37c9dfd142bfbcd66026d6e9646fce43cc49e65cd4b5639cfca6e92a`): 0.4.W plus this, without the counts of 0.4.X. The target now makes this one. All suites pass, with the new case `plan`.

**0.4.Y did not cure it (user, 2026-12-25: "Done, 4-5 photos per burst.").** Four bursts with a look on the camera: 5, 5, 4 and 4 files that begin with frame 13, 13, 17 and 13, so held frames are still dropped together every four frames. Natural on the same build: 9, 11, 10 and 11 files. The cause above is therefore wrong or not the whole of it, and what the camera runs out of has not been measured.

**0.4.Z (`emulator-only`).**
- `precap_frame_done_cpu0` no longer waits until nothing is under way. When the last request is out and the camera's own check before a request (`0x6022e4ed`, frames it could still take) says 0, the oldest held frame goes, so that the camera can ask for the next one. If nothing is under way all the same, all frames go as before. New case `few` in `test_precap_emu`.
- Only in the test build `dist/combined_test_build_Z` (`1e254ea587bdb8dc7ae765d50baf57f8eb990870e42843ead48990637fd2337e`): numbers of the last burst in each photo's UserComment, 40 characters in. The code is not in the repo.

**Camera, 0.4.Z (user, 2026-12-25): 10, 10 and 11 files per burst with Velvia 50, 10 with Natural.** The new rule never had to act: the camera always had at least 2 frames to spare and the memory plan was 0. So it does not explain the improvement over 0.4.Y, whose plan code is the same. What differed is not known; the 0.4.Y bursts came after bursts with Natural, but Natural followed by two Velvia 50 bursts on 0.4.Z gave 10 files each. The short bursts have not come back on 0.4.Z.

Test build 0.5.A (`b780030c49a277dc101a6f938e7bb28ddf5493ef9f6d10f34f19fe2b0c950088`, `dist/combined_test_build_5A`): 0.4.Z without the numbers, built from the repo's own source. All suites pass (`emulator-only`); with LOOKS.BIN missing or cut short 9 screens equal stock.

Test build 0.5.B (`05c570165faf4f1452afe1ad2f219d0dbc198823c34a9659e003c0f3f8ad9a7e`, `dist/precap_sign_test_build_5B`): v0.5.0 with the arrows as the sign. On the camera (user, 2026-12-26) the sign works; it covered the Myset sign, and with ♥H fps 5 pre-capture stopped itself with the red sign.

**♥H fps 5 (repaired in 0.5.0C).** Take state 25, HsContTake2, was missing in `precap_state_ok` (as in fovea), so the first one while frames were held stopped pre-capture. The camera goes there (`0x60232084`) when a frame is done before timer 49 (flag 0x80000020) has run out. That timer grows with the time between frames, 200 ms at 5 fps, so faster settings pass 26 and 27 instead. All three go on to HsContWait. Read from the code; the emulator case `slow` gave failure 6 before the repair. The number on the camera was not reported.

Test build 0.5.0C (`c4f7445eb2080addcc21ea27d4685ab77d816f66460f5cd08cc82e5da7db93e1`, `dist/precap_sign_test_build_0.5.0C`): 0.5.B with this repair and the sign further right. On the camera (user, 2026-12-26): "Looks good", not step by step. In the emulator all suites pass; with LOOKS.BIN missing or cut short 9 screens equal stock. v0.5.1 is the same code with a shorter version text, which moves the parts in boot1 by four bytes.

Test build 0.5.3A (`7e7680790db37f2ec531bb4679734d4bb0c6bdc24969a5a78ee8826a047d2fd6`, `dist/procap_test_build_0.5.3A`): v0.5.3 with the drive mode Pro Cap and the new arrows. `emulator-only`. With LOOKS.BIN missing or cut short 9 screens equal stock, apart from the new picture in the list of drive modes. On the camera (user, 2026-12-27): the arrows show at the half-press, but left of the green dot, and they go once photos are taken.

Test build 0.5.3B (`7d2339d441ff1b4a3129e6b1d47cb57386d5d8ee8baabdb6c8a40b4430405029`, `dist/procap_test_build_0.5.3B`): the arrows 80 further right on the monitor, full name "Pro Capture". On the camera (user, 2026-12-27): both are right. Not reported: each step of the test. v0.5.4 is the same code with a shorter version text.

- **Memory:** a glow photo uses a block that takes 8 of the camera's 12 places for raw pictures while it is developed. Pre-capture holds up to six. If it starts while such a photo is still being saved, it may find no free place; after 2 s without one it stops itself (`E5`) and frees its frames. The other way round, a photo taken while a burst is still being saved is developed without glow. Neither can be tried in the emulator. On the camera the user could not bring either about: the drive mode cannot be changed while a file is being saved.
- **Focus meter in manual focus:** it lets go at the half-press, 0.3 s before pre-capture starts taking frames.
- **Signs:** all fit next to each other in live view.
- **Emulator:** all suites pass on this build. The bursts played by `test_precap_emu` also pass with Live Info on. With LOOKS.BIN missing or cut short, 9 screens equal stock. Expected values that differ from v0.4.1: lens list 13 steps down and section end `0x60e10000`; ring state `0xa005f398`; order of button functions Lens Correction, Live Info, Pre-capture (until 0.5.3), Screenshot; 10 button rows.

## Speed of live view while it holds frames

Read from the code, not measured on a camera.

- While frames are held, the camera's own silent burst runs. It starts live view again after each frame is read out, and live view gets only the time that is left until the next one.
- The burst runs at the camera's limit, 11 frames a second. There is no wait in it to take out, so the module cannot speed live view up at that rate. Caduceus-EM10IV's module has nothing for it either.
- With a lower ♥H fps (Custom Menu C, 5 to 11) the camera waits between frames (timer 47, `0x6023551c`) and live view should get that time. The drive stays silent sequential H, which is what pre-capture asks for. Six held frames then go back further: about 1.2 s at 5 fps, 0.55 s at 11 fps.
- On the camera (user, 2026-12-26): no difference seen in live view between 11 and 7 fps; 5 fps could not be judged because of the failure above.
