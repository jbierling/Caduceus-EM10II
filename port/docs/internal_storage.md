# E120 Internal Settings Storage (E-M10 Mark II, v1.4)

**Goal:** keep our own data (first use: the Lens Info list) in the camera, so it works with any card.
**Method:** use bytes at the end of the camera's settings image that no stock record occupies. The camera's own save and load carry them along.
**Decision (user, 21 December 2026):** the lens list goes in the camera's memory. A start that fails is expected to be recoverable with a known good firmware; the open question in section 4 is accepted, and no power-on button to skip the settings is built first.
**Status:** mapping done; the read-only probe ran on a real E-M10 II and every condition passed (section 6). The marker build (section 8) writes 16 bytes to the spare area; on the user's camera they survived power-off, battery removal, a full settings reset and firmware flashing (section 8). The recovery build (section 7) makes stock reset the settings.

Evidence labels: **[S]** read from the stock code or data · **[E]** observed in om-emu · **[I]** inference · **[C]** seen on a camera. [C] results are in section 6, "Camera results".

## 1. The spare area

| Item | Value | Evidence |
| --- | --- | --- |
| Settings image ("MODE" bank, id `0x2c`) | RAM `0x61b3cac0` (uncached `0xa1b3cac0`), size `0x20000` | [S] [E] |
| Copy read back from flash ("shadow") | `0xa1e92c00` | [S] [E] |
| Flash slots | `0x400c0000` and `0x400e0000`, used in turn | [S] |
| Stock records | 801 records, packed end at image offset `0x15a43`; last key `0xf331` at `0x15a42` | [S] [E] |
| Spare | `0x15a44..0x1fff4`: 42,416 bytes. The last 12 bytes are left alone: the default builder's limit is size - 12, and the save comparison ignores the last 4 | [S] |
| **Proposed reserve** | **`0x1c000..0x1d000` (4 KB)**: 26,044 bytes clear of the stock records, 12,276 bytes clear of the end | design |
| Needed for ten lenses | about 400 bytes: 10 x (32-byte name + focal + aperture), selection, header, CRC | design |

Image header: `u16 id, u16 checksum, u32 generation`. The 16-bit sum of the whole image is 0.

The E-M10 IV has no equivalent page: its lens list uses official settings records (`0xf951`, `0xf9b1`, `0xf9c2`, `0xf9d2`), which E120 lacks. The spare-tail method comes from `caduceus-ep7/docs/INTERNAL_STORAGE.md`; the E-M5 III entry in `om-firmware-atlas` reports it working on a physical camera.

## 2. Why the bytes should survive

| Step | Routine | What it does with the spare area | Evidence |
| --- | --- | --- | --- |
| Save | `bank_save 0x60074ead` | Compares RAM with the shadow over almost the whole image, spare included. If different: generation + 1, checksum over the whole image, whole image written. If equal: no write | [S]; marker included in a valid checksum [E] |
| Flash write | `0x60072e18` | Switches slot (`u8 0x61151185`), erases and programs `0x20000` bytes, reads the slot back into the shadow | [S] |
| Start | `0x60073101` | Picks the newer slot. If its checksum is wrong, falls back to the other slot | [S] |
| Load | `bank_load 0x60074e13` | Copies the whole image into RAM | [S]; marker restored [E] |
| Defaults | `0x60076458(7)` -> `0x60076729` | Rewrites the records only | [S]; marker unchanged [E] |
| Erase | `bank_erase 0x60074f18`, op 3 of `prm_ctl` | Erases both slots, our bytes included | [S] |

The [E] results used the stock routines on the emulated image with a 24-byte marker at `0x1c000`. The flash write itself was **not** run: the emulator refuses it, so the test stopped just before the write and copied the image into the shadow by hand.

**Does stock use the area?** A scan of the main component for addresses inside it, cached and uncached, gave 33 byte patterns. All were misaligned views of other data; none is an instruction operand or aligned pointer [S]. In the emulator the area stayed zero after start-up, menu use and a capture [E]. A pointer computed at run time cannot be excluded this way.

**Other users of the shadow.** The `mcon` debug log dump (`0x6029ae66`) refers to its first 16 KB. That is below the spare area [S].

## 3. Who saves

`prm_ctl 0x600770b5(a0)` takes half-words `{op, BKRAM, FLASH, EEROM, MODE}`; op 0 load, 1 save, 2 CSV, 3 erase.

| Call | Banks | Role |
| --- | --- | --- |
| `0x600763e1` | load, all | start-up [S] |
| `0x6018a752` | save MODE | runs a callback, saves, then on request locks interrupts and stops: power-off [I] |
| `0x60594066` | save MODE | saves, then locks interrupts and stops: power-off or restart path [I] |
| `0x601c753e` | save MODE | second power-state path [I] |
| `0x60078342` | save BKRAM | [S] |
| `0x6007f48f` | save the bank holding property `0xa011` | [S] |
| `0x602cc0ce`, `0x602cc2e8`, `0x602d9c79`, `0x60075e45` | BKRAM, FLASH, EEROM, any | service/debug commands [I] |
| `0x60e4a2ee` / `0x60e4a30f` | save, then reload EEROM + MODE | command handler in section 5 [I] |
| `0x60e49773`, `0x60e4999a`, `0x60e5c1b5`, `0x60e5d103` | save, selected banks | command handlers in section 5 [I] |
| `0x602cc0a1` | save EEROM + MODE | last step of the start-up reset routine `0x6029b9b3`, at every start [S]; also service commands [I] |
| `0x6054c29c` | op 2 | settings CSV from the card [I] |

Every settings save found goes through `bank_save`, so all of them carry the spare area.

## 4. Firmware update and reset

### Does the updater need good settings?

**Not directly, but it runs late, so it needs a start-up that works.**

- The updater's own code (`0x60eb8000..0x60ebc000`) has no direct settings call or reference to the settings image [S].
- The saved settings are loaded first (`0x60076189`, called at `0x60027642`), before the start-up task that later creates the updater's tasks [S].
- The updater's server task is started near the end of that start-up task (`0x6018df8a`), after most of the camera's other tasks [S].
- The firmware check is called from the camera's high-level component layer (`0x6084df3e`), not from low-level start-up code [S].
- Not found: where `OK` + power is detected, and which settings are read before that point.

**Worst case (hypothetical: no such setting is known).** If wrong settings with a valid checksum stop the camera during start-up, the update screen may not appear. Then neither the stock restore card nor the recovery build in section 7 can be installed. Removing the battery does not help: the settings are in flash. A wrong setting that only affects the camera after start-up can be repaired with a menu reset or the recovery build.

A damaged image with a **wrong** checksum is not this case: the camera refuses it and uses the older copy or factory defaults.

Our own bytes would sit where no stock code was found to look. The danger is a bug that writes outside them.

### What an update does

- The updater's blocks are at `0x40300000`, `0x41760000` and `0x43160000`. The MODE slots end at `0x40100000`, below all of them, so an update does not overwrite them [S].
- The power-off/restart routine `0x601c74e7` saves the MODE image from memory [S]; that it runs after an update is likely [I].
- So flashing firmware keeps the settings, good or bad. The marker survived two flashes on a camera [C].

### What a reset does

- The full reset is `0x602a45d7`. It sets each setting to its default through the normal setter [S]. It does not erase the image or rebuild it, so **our bytes stay**; the marker survived the menu's full reset on a camera [C].
- It is called by `OlyHfwResetFactorySetting.cpp` (`0x606ad5e3`), two other high-level places (`0x60714ff4`, `0x608f8bf5`), a section 5 command (`0x60e4826c`), a debug command, and start-up after a refused image (`0x6029b9c1`) [S]. Which of them is the menu's Reset is not confirmed.
- No caller of the erase operation was found outside service and debug code [I].
- `caduceus-ep7` found the same design on the E-P7.

## 5. Risks of a later build that writes

| Risk | Effect | Guard |
| --- | --- | --- |
| A store lands in stock records | Wrong settings saved with a valid checksum, to both slots after two saves. Restoring stock firmware does not undo it, and in the worst case the camera does not start far enough to install anything (section 4). **The main risk** | Constant addresses, bank check first, every store traced in a test |
| A write overlaps a running save | That slot's checksum is wrong; the camera falls back to the older slot | Compare generations under `irq_lock`; write cached and uncached |
| Stock does use the area on a camera | Conflict | Probe first; stop on any non-zero word |

## 6. The read-only probe (step S0): done, removed

A test build that only read the settings image and its saved copy, checked them against this map and wrote the result to the card. After the lens list worked on the camera, the build, its decoder and its tests were removed (2026-12-22). The files from the camera, `NVP1.BIN` to `NVP3.BIN`, were deleted too; the table below records what they showed.

### Camera results (December 2026, one camera, run by the user)

| File | Save counter | MODE slot byte | EEROM slot byte | Result |
| --- | ---: | ---: | ---: | --- |
| `NVP1.BIN` (first start) | 648 | 1 | 0 | all conditions pass |
| `NVP2.BIN` (after a setting change and a photo) | 650 | 1 | 1 | all conditions pass |
| `NVP3.BIN` (after battery removal) | 650 | 1 | 0 | all conditions pass |

What this shows [C]:

- The bank object, both flash slot addresses, the image id and the last record are where the map says.
- The whole-image checksum is right, and the camera accepted its saved settings at each of the three starts.
- All 42,416 spare bytes were zero in RAM (cached and uncached) and in the copy read from flash, at a save counter of 650.
- The counter rose by 2 with settings in use and did not move over the last start, so an unchanged image is not rewritten. The slot byte is the same after an even number of saves, as expected from two alternating slots.
- Settings survived battery removal.

What it does not show: whether the updater works when the saved settings are bad. That our bytes survive was shown later, with the marker build (section 8).

## 7. Recovery build: force default settings

`port/patches/recovery_force_defaults`, target `force_defaults`. **Emulator-only; never flashed.** Stock firmware with one change (6 bytes differ, at `0x60077387`). It is not part of any release target and cannot be combined with other modules.

**It erases your camera settings. That is its purpose.** At every start it treats the saved MODE image as refused, so stock's own path for that case runs: factory defaults in memory, then every setting set to its default and saved.

- It works only if the camera can still reach the update screen (section 4).
- The saved image is checked but never copied into memory, so our bytes are dropped too.
- The factory adjustment bank (FLASH) is not saved by this path [S].

To use it, only if the settings are damaged:

1. Charge the battery fully. Copy `build/force_defaults/E1209999.BIN` to the card's `DCOLYMP` folder and flash with `OK` + power.
2. Start the camera normally, check that it works, switch it off.
3. Flash the known good build or stock. With the recovery build installed, settings go back to defaults at every start.
4. The settings may reset once more at the next start: the new image's save counter starts again at 1, does not follow the old slot's, and stock then erases both slots and starts from defaults [S].

```bash
python3 port/scripts/build_em10ii.py --module force_defaults --emit-edits --verify-determinism --package
node port/scripts/test_force_defaults_emu.mjs
```

Test results: [test_logs/force_defaults_emu.md](test_logs/force_defaults_emu.md).

## 8. Marker build (step S1): done, removed

A test build that wrote 16 fixed bytes at image offset `0x1c000` once, after checking everything the probe checked, and left the saving to the camera. Removed together with the probe. The files from the camera, `MK1.BIN` to `MK5.BIN`, were deleted too; the table below records what they showed.

### Camera results (one camera, run by the user)

| File | Step | Save counter | Result |
| --- | --- | ---: | --- |
| `MK1.BIN` | write | 651 | all conditions pass; marker in memory (cached and uncached), nothing else in the spare area; not yet in the saved copy, as expected |
| `MK2.BIN` | after power-off | 652 | all pass; marker in memory and in the copy read from flash |
| `MK3.BIN` | after battery removal, a setting change and a photo | 653 | same |
| `MK4.BIN` | after a full settings reset from the menu | 656 | same |
| `MK5.BIN` | after flashing the known good build and the marker build again | 657 | same |

The files show the marker, the counters and the checksum; which step came before each file is the user's report.

What this shows [C]:

- The camera saves and reloads bytes in the spare area. Both flash slots carried them (slot byte 1, 0, 1, 0 from `MK2` to `MK5`).
- The menu's full reset and a firmware flash leave them in place.
- Nothing else appeared in the spare area, and the camera accepted its settings with a right checksum at every start.

Not shown: a larger block, repeated rewriting, other cameras, sleep and wake, or a start with damaged settings.

The first change of the lens list replaced the marker. The firmware no longer knows it: on a camera that still holds only the marker, the list would say NOT SAVED (reason 6). Only the camera of these tests ever had it, and its list is stored.

## 9. In use

The lens list and the look settings use the reserve since v0.2.0: [lens_info.md](lens_info.md).
