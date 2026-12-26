# Development notes

For people who want to change the firmware. To install it, see the [README](../README.md). Safety rules for every change: [AGENTS.md](../AGENTS.md).

## How the E-M10 II differs from the E-M10 IV (`E140`, TruePic VIII)

- **Approach:** changes to the official firmware file only ("Option A", pure flash/ROM patch).
- **ISA:** MN103 / MN103S base ISA (`udfu01`, no AM33-2 instructions). Audited by `build_em10ii.py`.
- **Container (`OLY_E_120_1400_0000_0000.BIN`):** contains `0x0100` (`main-code-01`), `0x0101` (`main-lang`) and `0x0106` (`main-b106`). There is no `0x0102` / C3D block.
- **Color engine:** 3×3 color matrix (`dev_stage1_ccm`), the camera's own 12-sector color stage, tone control and gamma curve. Compatible with the canonical `EM10MOD/LOOKS.BIN` (`EP7B` v3/v4) through `port/control_panel/em10ii.ts`.
- **Section layout:** `boot1` includes 18,496 B of reset-loaded `0xFF` padding (`0x6005b7c0..0x60060000`); `sec4` (438 KiB), `sec5` (546 KiB) and `sec6` (57 KiB) have `0xFF` gaps that can be used through `section_end` (`0x6004200D`); the `section_loaded` byte is at `0xA1C18044`.

Technical notes for each area are in [`port/docs/`](../port/docs/); start with [FACTS.md](../port/docs/FACTS.md).

## What you need

- The official firmware in `firmware/stock/` ([README, step 2](../README.md#2-download-the-official-firmware)).
- To rebuild a release from its recipe (`--from-edits`): Python 3.9 or newer, nothing else.
- To build from the patch sources: the `mn10300-elf` binutils, on the `PATH` or in `~/ep7fw-toolchains/mn10300/bin`.
- For the emulator tests: Node.js, and [om-emu](https://github.com/flatpanda/om-emu) in this folder as `refs_om_emu` (a link to it works too).

## Commands

```bash
# Inspect the E120 firmware
python3 port/scripts/fw.py info
python3 port/scripts/fw.py space

# Build an edit list from the sources
python3 port/scripts/build_em10ii.py --module precap_osd --emit-edits

# Rebuild a release from its recipe, without the toolchain
python3 port/scripts/build_em10ii.py --from-edits port/releases/v0.5.1/edits.json --dist dist/v0.5.1

# Build and audit all targets, and write port/docs/test_logs/binary_audit.md
python3 port/scripts/build_em10ii.py --package-all

# Check a release folder
python3 port/scripts/stage_sdcard.py --dist dist/v0.5.1 --verify-only

# Emulator tests
node port/scripts/test_em10ii_emu.mjs
node port/scripts/test_lens_info_emu.mjs
node port/scripts/test_lens_corr_emu.mjs
node port/scripts/test_look_grain_emu.mjs
node port/scripts/test_movie_s2_emu.mjs
node port/scripts/test_aspect_af_emu.mjs
node port/scripts/test_ring_steps_emu.mjs
node port/scripts/test_precap_emu.mjs
node port/scripts/test_osd_emu.mjs
```

## New release

Raise `FW_VERSION` in `build_em10ii.py`, update [RELEASE_NOTES.md](RELEASE_NOTES.md), the version numbers and checksum in the README, then:

```bash
python3 port/scripts/build_em10ii.py --release vX.Y.Z
```

This writes `dist/vX.Y.Z/` (not committed) and `port/releases/vX.Y.Z/`. It needs the toolchain. Then add the new hook sites to `release_sites` in `port/config/e120.json` and check that `--from-edits` builds the same file.
