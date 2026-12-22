# Agent Safety & Verification Rules — Caduceus-EM10II (Olympus E-M10 Mark II, E120 v1.4)

This port targets the Olympus OM-D **E-M10 Mark II** (`E120`, v1.4 / `0x1400`, TruePic VII, MN103/MN103S base ISA).

## Non-Negotiable Hardware Safety Rules

1. **Stock firmware integrity:** `firmware/stock/OLY_E_120_1400_0000_0000.BIN` MUST match size `69599232` B and SHA-256 `ff9d302318ecf6e06c0b31c181fc6a185e93623e819749db31cec7977fa92052`. Refuse any build on mismatch. Never commit `.BIN` files.
2. **Never patch bootloader, vectors, or FIRMUP:** Only patch `0x100` (`main-code-01`) in explicitly allowlisted hook/data sites or proven `0xFF` loaded tails / `boot1` internal cave / audited `section_end` extensions. Never modify `boot0` startup, reset vectors, or the `OK + Power` SD updater (`FIRMUP`).
3. **MN103 Base ISA Only (No AM33-2):** E120 TruePic VII runs MN103/MN103S base ISA (`udfu01`, NO `-mam33-2` instructions). Every assembled code range MUST pass opcode audit rejecting `0xF9`, `0xFB`, `0xFD` AM33-2 forms, `clr aN`, and non-allowlisted `udf` instructions.
4. **Zero Gap Bytes & Section Load-Order Gate (`section_gate.py`):**
   - Zero bytes written in uncopied inter-section `0xFF` gaps unless explicitly covered by a verified `section_end` extension (`0x6004200D`).
   - Every branch or callback from `boot1` or an earlier section into `sec1..sec6` MUST pass through a gate checking `section_loaded` (`u8 @ 0xA1C18044`, bit `sec - 1`) and `reach_audit` transitive closure.
5. **Dual-Core / 3-Core Cache Coherency:** Cross-core shared control structures or DMA buffers accessed between cores must use uncached addresses (`0xA0000000 | (addr & 0x3FFFFFFF)`) and flush D-cache (`dcache_flush_all`, `0x6007F577`) under `irq_lock` (`0x60088483`) where required.
6. **Verify Every Hook Before Claiming:** Every E120 address and ABI offset must be checked via `fw.py dis|func|xref|sid`, cross-checked against `fenykl` E120 facts and `om-emu-main` `E120` state, and confirmed non-clobbered with `e120_gapprobe.mjs` / `test_em10ii_emu.mjs`.
7. **Honest Status Labeling:** Never claim `camera-tested` for an `E120` build unless an actual user test on hardware confirmed it. All emulator-verified results must be labeled `emulator-only` (or `analysis/guess` if only static).
8. **Fail-Safe SD Loader:** If `EM10MOD/LOOKS.BIN` is missing, unreadable, truncated, or fails magic/version/checksum checks, behave 100% identically to stock firmware.
