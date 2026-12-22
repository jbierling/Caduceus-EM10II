# E120 v1.4 Hook & RAM Address Map

| Symbol / Hook | Section | Address | Size / ABI | Status |
| --- | --- | --- | --- | --- |
| `boot1_cave` | 0 | `0x6005b7c0..0x60060000` | 18,496 B `0xFF` | verified |
| `boot1_tail` | 0 | `0x60128070..0x60128800` | 1,936 B `0xFF` | verified |
| `section_loaded` | RAM | `0xA1C18044` | `u8` bit `n-1` | verified |
| `nmi_vector` | 0 | `0x60030008` | `jmp (a0)` -> `0x6006d990` | verified |
| `prop_getter` | 0 | `0x60076b84` | `[d2,d3],12` | verified |
| `rpc_fopen` / `fread` / `fwrite` / `fclose` / `fseek` | 3 | `0x60564829/9bb/8af/832/ab4` | `fileif_fseek`: `2=SET,1=END` | verified |
| `fileif_is_mounted` / `mkdir` | 3 | `0x60565604` / `0x60564c8d` | `"C:\\"` / `"C:\\EM10MOD"` | verified |
| `dev_stage_list` | 3 | `0x604ba774` | `[d2,d3,a2,a3],40` | verified |
| `dev_stage1_ccm` pack | 3 | `0x604b6b80..0x604b6bc5` | colour matrix: nine `s16` at `output+88..104`, `0x80` = 1.0 (not `output+0..16`, as noted before) | emulator-only |
| `color_selector` (`6-axis` & `CC`) | 3 | `0x604b7aff` (`0x604b7a8d`) | writes `output+108..128`; left stock by the looks | verified |
| `sharpness_pack` | 3 | `0x604b8e20..0x604b8e33` | writes `output+132..136` | verified |
| 12-sector colour stage (was listed as `tone_lut_build`) | 3 | `0x604b974d`, called at `0x604ba814` | 12 records x 24 B at `output+676`, mask `output+964`, ten curve pointers `output+5172..5208` | emulator-only |
| 12-sector upload / curves | 3 | `0x604790a2` / `0x60479960` | sent when bit 4 of `(100,ctx)` is set | emulator-only |
| Tone control: make / apply | 3 | `0x60481ed8` / `0x60482199` | highlights, midtones, shadows on the gamma curve | emulator-only |
| Tint stage | 3 | `0x604ba622`, called at `0x604ba829` | rewrites the mono word `output+76` | emulator-only |
| Live view settings copy | 3 | `0x6051f3ac`, hook `0x6051f3f1`, table `0x606238b0` | picture mode at block `+63` | emulator-only |
| Red, green, blue tone curves | 3 | `0x604b85af`, selector call `0x604b85c9` | pointers at `(64/68/72,sp)`, 256 x `u16` | emulator-only |
| Photo information: parse / answer / record / text | 2, 4 | `0x602d6596` / `0x608a3dd4` / `0x60686957` / `0x60958e0a` | look's name | emulator-only |
| Key event post | 1 | `0x6018052b` | `d0` event, 7 B call | emulator-only |
| Symbol drawing / id to entry | 4 | `0x609406a5` / `0x6094650c` | see `FACTS.md`, Symbols | emulator-only |
| Menu page lookup | 4 | `0x60a5db67`, table at `0x60a5dbe8` | id not found: `0x60a5dc00` | emulator-only |
| `gamma_stage` | 3 | `0x604b9ebf` (`0x604b9e61`) | `output+4656/+4660` (`256 x u16`) | verified |
| `chroma_stage` | 3 | `0x604b9f81` | mono/tint bypass | verified |
| `exif_img_desc` / `exif_user_comment` (power-on template; per photo: `0x6051000e`, hook `0x60510fc7`) | 3 | `0x6050f87c` / `0x6050f907` | `+1448` (`32 B`) / `+2196` (`117 B`) | verified |
| `aspect_table` / `sid 270` | 2 / 3 | `0x60615078` / `0x6038f65a` | `0x605022e6`, `0x605025e2` | verified |
| `tkhd_matrix_copy` | 6 | `0x6103c6bc..0x6103c75e` | `9 x u32` -> `tkhd+48` | verified |
| `still_yc_route` / `rec_beauty` | 3 | `0x604fa222` / `0x604f0a33` | `rec_jpeg_exec` `0x604f8d3d` | verified |
| `wb_base` / `wb_lv_cmx` | 2 / RAM | `0x60211800` / `0xA1C180F8` | `0xAA6A/4A/5A` | verified |
