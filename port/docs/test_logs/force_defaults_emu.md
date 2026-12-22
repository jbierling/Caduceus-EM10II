# Recovery build `force_defaults`: emulator results

**Status: emulator-only.** Run 21 December 2026 with `node port/scripts/test_force_defaults_emu.mjs`.
Build: `build/force_defaults/E1209999.BIN`, SHA-256 `9b53692c7d88533673e7a03c9762cde0326d64c163fa04ee7f5fb3a9efb45530`, 6 bytes different from stock.

The staged settings image has every record byte scrambled, a marker in the spare area and a valid checksum.

| Check | Stock | Recovery build |
| --- | --- | --- |
| Scrambled image | accepted, every scrambled record loaded | refused |
| Image in memory after the load step | the scrambled one | identical to the output of stock's default builder, all `0x20000` bytes; marker gone |
| State the next save needs | set | set, same value |
| Start-up reset step `0x6029b9b3` | save only | full reset, then save |

Not covered, because the emulator's session skips the early settings load and refuses flash writes: a whole start from bad settings, the flash write, the choice of flash slot, and the updater. The routines were called directly instead.

A first version removed only the branch after the load. The test showed that it left bytes of the bad image in memory, so the copy itself is now skipped.

The ten other build targets checked were rebuilt and are byte-identical to before.
