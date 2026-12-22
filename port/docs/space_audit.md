# E120 v1.4 Free Space & Section Load-Order Audit (`0x100`)

Verified from stock `OLY_E_120_1400_0000_0000.BIN` (SHA-256 `ff9d302318ecf6e06c0b31c181fc6a185e93623e819749db31cec7977fa92052`):

- **Runtime Base:** `0x60021020` (`21,364,672` B, ends at `0x61480FE0`)
- **Reset Copy (`boot0` at `0x600211BF`):** Copies flash `0x4030F000` -> SDRAM `0x60030000..0x60128800` before OS tasks start.
- **Section Descriptor Table (`0x60026CD0`):** 8 × 12-byte `{dst, flash, dst}` entries.
- **`section_end` (`0x6004200D`):** Switch over sections `1..8` (`imm32` cases at `0x60042031..0x60042069`).
- **`section_loaded` Flag (`u8 @ 0xA1C18044`):** `section_wait` (`0x6004206F`) sets `1 << (sec - 1)` after DMA completion.
- **Verified Load Order:** `boot0+1 (0)` -> `sec1 (0x01)` -> `sec2 (0x02)` -> `sec3 (0x04)` -> `sec4 (0x08)` -> `sec5 (0x10)` -> `sec6 (0x20)` -> `sec7 (0x40)` -> `sec8 (0x80)`.

## Safe `0xFF` Patch Regions

| Region | Range | Capacity | Loaded By | Notes |
| --- | --- | ---: | --- | --- |
| `boot1_cave` | `0x6005B7C0..0x60060000` | 18,496 B | `boot0` (`0x600211BF`) | Primary resident code/gates/trampolines |
| `boot1_tail` | `0x60128070..0x60128800` | 1,936 B | `boot0` (`0x600211BF`) | Ends before `0x60128800..0x60130000` gap |
| `section_1_tail` | `0x601C8F40..0x601C9000` | 192 B | `sec 1` (`0x01`) | Small early hooks |
| `section_2_tail` | `0x603D7B10..0x603D8000` | 1,264 B | `sec 2` (`0x02`) | Dial / pmode / validator hooks |
| `section_3_tail` | `0x60661FD0..0x60662000` | 48 B | `sec 3` (`0x04`) | Trampoline-only |
| `section_4_tail` | `0x60DA4E10..0x60DA5000` | 496 B | `sec 4` (`0x08`) | `+438,272 B` extendable gap to `0x60E10000` |
| `section_5_tail` | `0x60F8A3E0..0x60F8A800` | 1,056 B | `sec 5` (`0x10`) | `+546,816 B` extendable gap to `0x61010000` |
| `section_6_tail` | `0x610F1E80..0x610F2000` | 384 B | `sec 6` (`0x20`) | `+57,344 B` extendable gap to `0x61100000` |
| `section_7_gap` | `0x61100000..0x61104000` | 0 B (16 KiB gap) | `sec 7` (`0x40`) | Stock loaded_end = `0x61100000` (unloaded unless extended) |
