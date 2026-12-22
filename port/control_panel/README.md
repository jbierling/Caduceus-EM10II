# Control Panel Integration (`em10ii.ts`)

Drop-in export target for the upstream Caduceus Control Panel (`caduceus-ep7/webapp/src/targets/`).

- Exports canonical `EP7B` v3/v4 binary as `EM10MOD/LOOKS.BIN` (same format & `pk1_` share codes as E-P7 / E-M10 IV).
- The E-M10 II has the 12-sector colour stage; `feature_caduceus` writes the look's 12 sectors to it, together with the 3×3 colour matrix, highlights/midtones/shadows and the gamma curve. `feature_split` adds split toning in live view and photos, `feature_still_fx` adds grain and halation to photos. Not applied yet: glow, clarity, border, white balance shift (`emulator-only`).
- No `0x102` / C3D assets exist on `E120`.
