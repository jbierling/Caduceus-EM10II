# Shutter in Video (`feature_movie_s2`)

Status: in the release since v0.4.0 (target `movie_s2`). Starting, stopping and focusing with the shutter button work on the camera (user, 2026-12-23, test build E); the rest is `emulator-only`. Test builds A, C and D failed on a camera; see the end.

Custom Menu B, Button Function, last row: "Shutter in Video".

| Value | In Video mode |
|---|---|
| Stock (default) | As the original: REC records, half-press focuses, a full press takes a photo |
| Shutter records | Half-press focuses, a full press starts the movie, the next one stops it. The REC button does not record; it can be given another function. No photos with the shutter |

P, A, S and M do not change.

The REC button is stock behaviour: with setting 793 = 1 its row is no longer greyed out in Video, shows Off, and has no REC choice. With 0 the row shows REC again. Off is not quite off in Video: the stock table 0x60b991b4 turns Off (2000) into function 69, which locks the focus, for Fn3 as well. So the button focuses.

## How it works
- Setting 793 (0 / 1, default 0) is in the stock firmware as "Shutter Function", with a finished choice page (picker state 244, page 57), but no menu row leads to it. On the E-M10 Mark IV it is setting 789; 789 is something else here.
- In Video mode the stock routine 0x60914496 gives the camera three keys: half-press, full press, movie key. Stock (2, 3, 11): S1, S2, REC. With 793 = 1 the stock code gives (0, 0, 3): S2 is the movie key and half-press is dropped.
- `movie_s2` leaves those keys alone, so the camera's own half gets a full press exactly as it gets the REC button in Stock. Nothing in that half is changed.
- The screens still get the half-press as an event (0x01000002, let go 0x01000003) and do nothing with it in this mode. The module takes the place of their event routine (0x609282fa, table word 0x60bb8474) and, in Video with 793 = 1 and only in live view (state 0x5300), passes it on as the REC button's events (0x0100002e and 0x0100002f, button codes 0x01000022 and 0x01000023). A hook in the lookup of a button's function (0x6090d7c6) then answers function 9, lock the focus, whatever the REC row says. So a half-press does what REC does on Off.
- While the half-press is down, a full press reaches the screens as "let go" (0x0100002f instead of 0x01000004). The camera's own half gets the full press by another way, as its movie key. This matters: with the focus lock held (state 0x590c) the screens do not know the camera's "movie started" events (0x03000019) and never enter the recording state (0x5301).
- `movie_s2_noaf` makes neither change: it is the stock (0, 0, 3), without focusing on half-press.
- The row takes the place of two key records of setting 54, a button that this camera does not have. The page's ten-row table, the texts and the code are at 0x60DBA000, after section 4.

## What the emulator shows
`node port/scripts/test_movie_s2_emu.mjs`: the keys given to the camera in P and Video for the stock firmware, Stock and Shutter records; with real key presses, that a half-press runs function 9 and that letting go or a full press ends it, and that Stock and P behave as the stock firmware; the menu row and its choice page.

The camera's own half, which focuses, takes photos and records, never runs in the emulator, with the stock firmware either: the keys are sent and nothing receives them. That is why builds A, C and D passed there and failed on a camera. om-emu has a stand-in that answers REC with the "movie started" and "movie stopped" events. With a private copy of it changed to answer the full press too, four movies in a row, with and without a pause at the half-press, go live view, recording, live view with build E, as `movie_s2_noaf` does and as REC does in Stock. It cannot show: recording (the stock firmware does not record there either), focusing, A, S and M (the emulator does not finish the change of mode), and that the choice is kept after switching off (it does not save settings for this camera).

## Seen on a camera
- Test build A, 2026-12-23: half-press focused and the shutter started a movie, but a second press did not stop it. It was stopped by switching off; the third time the camera did not switch off either, and started normally after the battery had been out. Build A set the ReleaseMovie field to 1, which turns on a movie sequence of its own that the stock firmware never uses on this camera. That this sequence cannot end is the likely cause, not proven. The same change did work on an E-M10 Mark IV, with now and then a first press that took a photo or did nothing.
- Test build C, 2026-12-23: a full press took a photo and did not record. C kept S1 and S2 as photo keys and changed the full press into the events of letting go and pressing REC. The likely cause, from reading the code only: back in standby the camera asks which photo keys are still down (0x607d27c0), finds S2, and takes a photo.
- Test build D, 2026-12-23: the first movie started and stopped with the shutter. During the second the screen went black and the camera stopped responding. In D the focus lock was still held when the movie started, so the screens stayed in live view while the camera recorded, and the next half-press sent a focus lock during the movie. That is a real fault, seen in the emulator with the stand-in above; that it caused the hang is likely, not proven.
- Test build E, 2026-12-23: works ("That works", in reply to a request for three movies with REC on Stock, four with Shutter records started by one full press, and three with a half-press first). It lets the lock go before the movie starts. v0.4.0 differs from it only in the version text. Not reported: manual focus, a half-press during a movie, P, A, S and M, and whether the choice is kept after switching off. Open: a full press that comes while the camera is still busy focusing may be ignored, since the stock code starts a movie only from standby (0x607d3fc6).
- `movie_s2_noaf` (test build B, 0.3.B) is E without focusing on half-press. Not tried on a camera.
