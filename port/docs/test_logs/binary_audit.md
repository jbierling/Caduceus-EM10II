# E120 v1.4 Binary & Section-Tail Audit Report

- **Stock Input:** `firmware/stock/OLY_E_120_1400_0000_0000.BIN` (`69,599,232` B, SHA-256 `ff9d302318ecf6e06c0b31c181fc6a185e93623e819749db31cec7977fa92052`)
- **Component `0x100` Base / Size:** `0x60021020` / `21,364,672` B
- **Inter-Section Gap Rule:** **0 B permitted in uncopied inter-section gaps without explicit extension.**
- **ISA Rule:** **MN103 base ISA only (`0` AM33 extensions, `0` `clr aN`, `0` out-of-range branches).**
- **Bootloader / Lang (`0x0101`, `0x0106`):** verified strictly byte-identical to stock.

## Target `step3_text` (safety_step3_text)
- **Package:** `build/step3_text/E1209999.BIN` (`69,599,232` B, SHA-256 `202a153415244922091dfe3f25cb6b792723ca3fd98a2ad0ef197b43b104891f`)
- **0x0100 Modified:** `3` spans, `30` bytes modified, `0` B in inter-section gaps; `0x0101`/`0x0106` untouched.
- **Determinism / Base-ISA / OE Checksum Audits:** PASS.

## Target `step4_data` (safety_step4_data)
- **Package:** `build/step4_data/E1209999.BIN` (`69,599,232` B, SHA-256 `ea11dc0e2f035c0b7c0903f813bda53d4f292af222c70b920e50ac2279f35ed2`)
- **0x0100 Modified:** `1` spans, `64` bytes modified, `0` B in inter-section gaps; `0x0101`/`0x0106` untouched.
- **Determinism / Base-ISA / OE Checksum Audits:** PASS.

## Target `step5_noop` (safety_step5_noop)
- **Package:** `build/step5_noop/E1209999.BIN` (`69,599,232` B, SHA-256 `d1602f61a3998c5c44416d32bd72af70bc268b52e5d13271d15a7048eb618e80`)
- **0x0100 Modified:** `2` spans, `18` bytes modified, `0` B in inter-section gaps; `0x0101`/`0x0106` untouched.
- **Determinism / Base-ISA / OE Checksum Audits:** PASS.

## Target `sd_loader` (feature_sd_loader)
- **Package:** `build/sd_loader/E1209999.BIN` (`69,599,232` B, SHA-256 `af34ca9623d2ac3addd7e0f3a2b4b98bfb8d1a36111ef6e7b4ee877f349deb01`)
- **0x0100 Modified:** `4` spans, `1088` bytes modified, `0` B in inter-section gaps; `0x0101`/`0x0106` untouched.
- **Determinism / Base-ISA / OE Checksum Audits:** PASS.

## Target `caduceus_art` (safety_step3_text, feature_sd_loader, feature_caduceus)
- **Package:** `build/caduceus_art/E1209999.BIN` (`69,599,232` B, SHA-256 `bb59eca0cc902f84173b5155efad35db5cb6d22881951b86ad934b77e59dcc51`)
- **0x0100 Modified:** `21` spans, `5233` bytes modified, `0` B in inter-section gaps; `0x0101`/`0x0106` untouched.
- **Determinism / Base-ISA / OE Checksum Audits:** PASS.

## Target `caduceus_cc` (safety_step3_text, feature_sd_loader, feature_caduceus)
- **Package:** `build/caduceus_cc/E1209999.BIN` (`69,599,232` B, SHA-256 `73b8204796a5d6fed5ad89c62011efc5b14622c32fc517131e0408402cdb6c04`)
- **0x0100 Modified:** `16` spans, `5201` bytes modified, `0` B in inter-section gaps; `0x0101`/`0x0106` untouched.
- **Determinism / Base-ISA / OE Checksum Audits:** PASS.

## Target `caduceus_both` (safety_step3_text, feature_sd_loader, feature_caduceus)
- **Package:** `build/caduceus_both/E1209999.BIN` (`69,599,232` B, SHA-256 `a08219312f3b991febabc4e70f3b71006121b7f549b6d46dc97f92d3f50d2468`)
- **0x0100 Modified:** `21` spans, `5301` bytes modified, `0` B in inter-section gaps; `0x0101`/`0x0106` untouched.
- **Determinism / Base-ISA / OE Checksum Audits:** PASS.

## Target `panapring` (feature_panapring)
- **Package:** `build/panapring/E1209999.BIN` (`69,599,232` B, SHA-256 `99a764a7ae80f29c3cd34c0faad3386e3fd0c0113eba06c2df3b4c7b7e8374e6`)
- **0x0100 Modified:** `17` spans, `1523` bytes modified, `0` B in inter-section gaps; `0x0101`/`0x0106` untouched.
- **Determinism / Base-ISA / OE Checksum Audits:** PASS.

## Target `caduceus_both_full_ux` (safety_step3_text, feature_sd_loader, feature_caduceus, feature_gamma, feature_split, feature_art_ux_gpi, feature_look_icon, feature_exif_name, feature_play_name, feature_ir_swap, feature_custom_buttons, feature_screenshot, feature_sharp_off, feature_aspect_pano, feature_video_rot, feature_still_fx, feature_crash_log, feature_panapring)
- **Package:** `build/caduceus_both_full_ux/E1209999.BIN` (`69,599,232` B, SHA-256 `f783b8bf3b568399a678ecbdaa3e4fb539fb3e2a9e9b7f0c53c92c03909aa9cc`)
- **0x0100 Modified:** `441` spans, `64615` bytes modified, `0` B in inter-section gaps; `0x0101`/`0x0106` untouched.
- **Determinism / Base-ISA / OE Checksum Audits:** PASS.

## Target `lens_info` (safety_step3_text, feature_sd_loader, feature_caduceus, feature_gamma, feature_split, feature_art_ux_gpi, feature_look_icon, feature_exif_name, feature_play_name, feature_ir_swap, feature_custom_buttons, feature_screenshot, feature_sharp_off, feature_aspect_pano, feature_video_rot, feature_still_fx, feature_crash_log, feature_panapring, feature_lens_info, feature_look_page)
- **Package:** `build/lens_info/E1209999.BIN` (`69,599,232` B, SHA-256 `09252d43174c1f9fa41ec783b2b358c43b193d2624cc356653eafe77361d7d52`)
- **0x0100 Modified:** `493` spans, `89326` bytes modified, `0` B in inter-section gaps; `0x0101`/`0x0106` untouched.
- **Determinism / Base-ISA / OE Checksum Audits:** PASS.

