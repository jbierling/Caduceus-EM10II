# Caduceus-EM10II

Port of [Caduceus-EM10IV](https://github.com/jbierling/Caduceus-EM10IV) custom film-simulation firmware to the **Olympus OM-D E-M10 Mark II (`E120`, v1.4, TruePic VII)** using **Option A (Pure Flash/ROM-Patch)**.

> **Status: v0.2.0 (2026-12-22).** Emulator-tested; partly checked on one camera. What was checked: [release notes](docs/RELEASE_NOTES.md). Experimental: prepare a restore card before flashing.

**Documentation:** [Release notes](docs/RELEASE_NOTES.md) · [Installation](docs/INSTALL.md) · [User guide](docs/USER_GUIDE.md) · technical notes in `port/docs/`

## Key Hardware Differences vs. E-M10 Mark IV (`E140`, TruePic VIII)

- **ISA:** MN103 / MN103S base ISA (`udfu01`, NO AM33-2 instructions). Audited by `build_em10ii.py`.
- **Container (`OLY_E_120_1400_0000_0000.BIN`):** Contains `0x0100` (`main-code-01`), `0x0101` (`main-lang`), `0x0106` (`main-b106`). **No `0x0102` / C3D block.**
- **Color Engine:** 3×3 colour matrix (`dev_stage1_ccm`) + the camera's own 12-sector colour stage + tone control + gamma curve. Compatible with canonical `EM10MOD/LOOKS.BIN` (`EP7B` v3/v4) via `port/control_panel/em10ii.ts`.
- **Section Layout:** `boot1` includes 18,496 B reset-loaded `0xFF` padding (`0x6005b7c0..0x60060000`); `sec4` (438 KiB), `sec5` (546 KiB), and `sec6` (57 KiB) have extendable `0xFF` gaps via `section_end` (`0x6004200D`); `section_loaded` byte is at `0xA1C18044`.

## Quick Commands

```bash
# Inspect E120 firmware
python3 port/scripts/fw.py info
python3 port/scripts/fw.py space

# Build an edited E120 package / edits JSON (without modifying stock binary)
python3 port/scripts/build_em10ii.py --module caduceus_both --emit-edits

# Before a new release: raise FW_VERSION in build_em10ii.py and update docs/RELEASE_NOTES.md
# Package a hardware-flashable release tree (dist/v0.2.0/) + manifest (port/releases/v0.2.0/)
python3 port/scripts/build_em10ii.py --release v0.2.0

# Toolchain-free reproducible rebuild from checked-in release edits.json
python3 port/scripts/build_em10ii.py --from-edits port/releases/v0.2.0/edits.json --dist tmp/from_edits_dist

# Build & audit all targets and emit port/docs/test_logs/binary_audit.md
python3 port/scripts/build_em10ii.py --package-all

# Verify SD release tree (and optionally stage to a mounted SD card)
python3 port/scripts/stage_sdcard.py --dist dist/v0.2.0 --verify-only

# Run emulator test suite against om-emu-main
node port/scripts/test_em10ii_emu.mjs
node port/scripts/test_lens_info_emu.mjs
node port/scripts/test_look_grain_emu.mjs
```
