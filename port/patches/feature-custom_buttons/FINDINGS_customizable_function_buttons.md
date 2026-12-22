# E120 (E-M10 Mark II v1.4) Adding `feature_ir_swap` as a Selectable Button Function — Investigation Findings

**Conclusion:** **Feasible via firmware patching.** E120 (`OLY_E_120_1400`, decoded base `0x60021020`, `om-emu` Section 4 runtime address `-0x10021020`) dispatches **all** customizable function buttons through a unified table-driven pipeline (`AppEvent -> key_idx -> SID -> func_val -> act -> jump table`), while [`ir_swap_hook`](../feature_ir_swap/ir_swap.s) in `dev_stage1_ccm` already switches behavior dynamically via bit 0 of `*(u8*)(0xA005FF80 + 0x17)`.

Adding one new function option ID (e.g., `2357` / `0x0935`, unused across button/menu/validator tables) and wiring it into:
1. Button validator lists (`VALIDATOR_TABLE` @ `0x6038FF24`, Section 2),
2. `Button Function` menu & UI label/help/overlay tables (Section 4), and
3. The button-action dispatch pipeline (`0x60b991b4`, `0x6090d7ff`, `0x6091a70f`, Section 4)

makes `IR Swap` selectable and toggleable across **all** customizable function buttons (`Fn1`, `Fn2`, `Fn3`, `(O) REC`, `>`, `v`, `L-Fn`, plus any virtual Delete button added via [`FINDINGS.md`](FINDINGS.md)).

---

## 1. Relevant Repository & Reference Files

| File | Role |
| :--- | :--- |
| [`port/patches/feature_ir_swap/patch.py`](../feature_ir_swap/patch.py) | `CCM_HOOK_SITE = 0x604B6B80`, `DEL_HOOK_SITE = 0x60180526`, `CAD_STATE = 0xA005FF80` |
| [`port/patches/feature_ir_swap/ir_swap.s`](../feature_ir_swap/ir_swap.s) | `ir_swap_apply` CCM column `0<->2` swap + `CAD_STATE + 0x17` toggle bit |
| [`port/patches/feature-custom_buttons/FINDINGS.md`](FINDINGS.md) | E120 `Button Function` UI table map (`0x60d7243c`) and unused `SIDs` (`572, 573, 54, 55`) |
| [`port/patches/feature_aspect_pano/patch.py`](../feature_aspect_pano/patch.py) | Reference pattern for `kind = 5` inline ASCII menu strings and `BITMAP_GET_SITE = 0x60946516` |
| [`port/scripts/e120_sections.py`](../../scripts/e120_sections.py) | Section 2 tail (`0x603D7B10..0x603F0000`) & Section 4 extendable gap (`0x60DA4E10..0x60E10000`) |
| [`port/scripts/fw.py`](../../scripts/fw.py) | `mn10300` disassembly helper and `SID_PROP_TABLE` / `VALIDATOR_TABLE` index |

---

## 2. End-to-End Runtime Button Dispatch Pipeline (Section 4)

Every customizable function button press is decoded and executed by a single central dispatcher in Section 4:

```text
AppEvent (ev)
  │
  ├─► 0x60910305(ev)          scans 0x60b9a1d0 (120 × 20 B) ──► key_idx
  │
  ├─► 0x6090d81b(ev)          scans 0x60b990e8 ( 17 × 12 B) ──► SID (47, 48, 49, 51, 53, 56, 571, ...)
  │
  ├─► 0x6090d92f(SID)         resolves effective SID/func (Movie override on 48/49 or calls 0x60912dc2(SID))
  │                           ──► func_val (e.g. 568, 2351, 44, 2000)
  │
  ├─► 0x6090d83e / 0x6090da89 optional LV override (0x615e5ed0) via 0x60b991b4+8
  │
  └─► 0x6090d85c(func_val)    scans 0x60b991b4 ( 50 × 12 B) ──► act (0..84)
        │
        ├─► 0x6090d7ff(act)   scans 0x60b98c9c (85 × 12 B)  ──► cat (0=none, 1=SELECT_MODE_*, 2=direct action)
        │
        └─► 0x6091a663 (32 CmpSqp shooting state tables)
              └─► [cat == 2] 0x6091a70f(act, obj, ev)
                    ├─ 0x609104f8(ev)    event filter
                    ├─ 0x60911a9a(act)   permission check against 0x60b9d9c8 (75 × 24 B)
                    ├─ 0x6090ffef(ev)    key press state (d3 = 1)
                    └─ 0x60ba2aa4[(act - 1) * 4] jump table (act = 1..84)
```

### 2.1 Verified Dispatch Tables & Disassembly

- **`0x60b990e8` (`17 × 12 B` `{ u32 key_idx, u32 sid, u32 flag }`):**
  Maps physical keys to customizable button `SID`s (`flag=1` for front/top/lens buttons, `flag=0` for D-pad `< ^ v >`):
  ```text
  [ 0] idx=15 -> sid= 47 (flag=1)   [Fn1]
  [ 1] idx=16 -> sid= 49 (flag=1)   [Fn2]
  [ 2] idx=18 -> sid= 49 (flag=1)
  [ 3] idx=19 -> sid= 47 (flag=1)
  [ 4] idx=20 -> sid=571 (flag=1)   [Fn3]
  [ 5] idx=21 -> sid=571 (flag=1)
  [ 6] idx=22 -> sid=572 (flag=1)   [unused / Delete virtual candidate]
  [ 7] idx=23 -> sid=572 (flag=1)
  [ 8] idx=24 -> sid=573 (flag=1)   [unused]
  [ 9] idx=28 -> sid= 54 (flag=1)   [unused]
  [10] idx=29 -> sid= 55 (flag=1)   [unused]
  [11] idx=30 -> sid= 56 (flag=1)   [L-Fn]
  [12] idx=11 -> sid= 48 (flag=1)   [(O) REC]
  [13] idx= 4 -> sid= 50 (flag=0)   [< Left — not customizable in Menu]
  [14] idx= 5 -> sid= 51 (flag=0)   [v Down]
  [15] idx= 6 -> sid= 52 (flag=0)   [^ Up   — not customizable in Menu]
  [16] idx= 7 -> sid= 53 (flag=0)   [> Right]
  ```

- **`0x60b991b4` (`50 × 12 B` `{ u32 func_val, u32 act, u32 ovr }`):**
  Translates assigned `func_val` -> `act`. Sample entries:
  ```text
  [ 0] func= 2000 -> act= 0 (NONE)                    ovr=  69
  [ 1] func= 2247 -> act= 7 (AEL_AFL)                 ovr=  69
  ...
  [10] func=   88 -> act=12 (MF_CHANGE)               ovr=  69
  [26] func=  568 -> act=30 (PEAKING)                 ovr= 568
  [27] func= 2351 -> act=31 (FINDER_WATER_LEVEL)      ovr=  69
  [28] func=  437 -> act=18 (EVF_FN)                  ovr=2000
  [49] func=  774 -> act=84 (SELECT_MODE_NATURAL_VIEW)ovr=2000
  ```
  Two loop-bound checks (`cmp 50`) read `0x60b991b4`:
  ```asm
  ; 0x6090d85c(func_val) -> act
  6090d85f: mov  0x60b991b4, a0
  6090d865: setlb
  6090d866: mov  (a0), d1
  6090d867: cmp  d3, d1
  6090d868: bne  0x6090d86f
  6090d86a: mov  (4,a0), d0
  6090d86d: bra  0x6090d875
  6090d86f: inc  d2
  6090d870: add  12, a0
  6090d872: cmp  50, d2        ; <-- bump to 51 if relocated 0x60b991b4 has 51 entries
  6090d874: lcs

  ; 0x6090da89 (LV override when 0x615e5ed0 == 1)
  6090dac1: mov  0x60b991b4, a0
  ...
  6090dad4: cmp  50, d1        ; <-- bump to 51
  ```

- **`0x6090d7ff(act)` (`0x60b98c9c`, `85 × 12 B` `{ u32 act, u32 cat, u32 name_ptr }`):**
  Returns `cat = 2` for direct toggle actions (`act 1..37, 84`), `cat = 1` for popup selectors (`act 38..64`), `cat = 0` for `NONE`/`65..83`.
  ```asm
  6090d802: mov  0x60b98c9c, a0
  6090d815: cmp  85, d2        ; entries 0..84
  ```

- **`0x60911a9a(act)` (`0x60b9d9c8`, `75 × 24 B` permission table):**
  Scans `0x60b9d9c8` via `0x60911c48` (`cmp 75, d2` at `0x60911c62`). Note that `(4, sp)` initializes to **`1`** (`0x60911a9b: mov 1, d0; mov d0, (4, sp)`), so any `act` omitted from `0x60b9d9c8` (e.g., `act = 85`) is **automatically permitted** (`returns 1`) without editing `0x60b9d9c8`.

- **`0x6091a70f` Action Dispatch & Consume Convention:**
  ```asm
  6091a73f: cmp  1, d2
  6091a741: bge  0x6091a746
  6091a743: ret  [d2,d3,a2,a3],56
  6091a746: cmp  84, d2        ; <-- hook site to handle act == 85 (IR Swap toggle)
  6091a748: ble  0x6091a74d
  6091a74a: ret  [d2,d3,a2,a3],56
  6091a74d: mov  -1, d1
  6091a74f: add  d2, d1
  6091a750: asl2 d1
  6091a751: mov  0x60ba2aa4, a0
  6091a757: mov  (d1,a0), a0
  6091a759: jmp  (a0)
  ```
  Toggle handlers that stay in the current shooting state (e.g., `0x6091d0c0` `PEAKING`, `0x6091bf14` `FINDER_WATER_LEVEL`, `0x6091b389`) mark the event consumed via:
  ```asm
  mov  174, d0
  mov  d0, (32, a2)   ; a2 = obj
  mov  2, d0
  mov  d0, (112, a2)  ; optional handled flag (seen in 0x6091a8b5 / 0x6091b3a4)
  ```

### 2.2 Live `om-emu` Runtime Verification

Verified on stock `E120` in `om-emu` (at `SS_COMMON/ID_ST_CA_REQ_DISP`, tracing `0x508ec7a5` [`0x6090d7c5`], `0x508f9643` [`0x6091a663`], `0x508f96ef` [`0x6091a70f`], `0x508fc0a0` [`0x6091d0c0`]):

```text
init setting:47  = 2247 (AEL/AFL)     init setting:48 = 44   (REC)
init setting:49  = 437  (Multi Fn)    init setting:51 = 2075 (Direct/Drive)
init setting:53  = 16   (Flash)       init setting:56 = 2009 (AF Stop)
init setting:571 = 15132 (Live Guide) init setting:529 = 9   init setting:579 = 6

SET:48=568 (Peaking) -> true
  rec   -> gui=SS_COMMON/ID_ST_CA_REQ_DISP hits={"0x508ec7a5":7,  "0x508f9643":1, "0x508f96ef":1, "0x508fc0a0":1}
SET:53=88 (MF_CHANGE) -> true
  right -> gui=SS_COMMON/ID_ST_CA_REQ_DISP hits={"0x508ec7a5":26, "0x508f9643":1, "0x508f96ef":1}
SET:51=88 (MF_CHANGE) -> true
  down  -> gui=SS_COMMON/ID_ST_CA_REQ_DISP hits={"0x508ec7a5":26, "0x508f9643":1, "0x508f96ef":1}

SET:53=568 -> false  (rejected by 9-item validator at 0x6038ef6e)
SET:51=568 -> false  (rejected by 9-item validator at 0x6038ef5c)
```

---

## 3. Selectability (`VALIDATOR_TABLE` @ `0x6038FF24`, Section 2)

Every customizable button's `VALIDATOR_TABLE` record (`20 B`: `{ u16 sid, u16 vflags, u32 lo_tbl, u32 hi_tbl, u32 flag, s32 step }`) packs `(2 << 16) | (count * 2)` in `flag`. Expanding selectable functions requires relocating each `u16` list into Section 2 cave (`0x603D7B10..0x603F0000`) and updating `lo_tbl` and `flag`:

| Button(s) | `SID` (Rec) | Stock `lo_tbl` | Stock `flag` | Required Update |
| :--- | :--- | :--- | :--- | :--- |
| `[Fn1]`, `(O)`, `[Fn2]`, `[Fn3]` | `47` (`158`), `48` (`159`), `49` (`160`), `571` (`566`) | `0x6038eeb4`, `0x6038eeec`, `0x6038ef24`, `0x6038fb40` | `0x00020038` (`28` u16s) | `29`-u16 list + `flag = 0x0002003a` |
| `[L-Fn]` | `56` (`163`) | `0x6038ef80` | `0x0002003a` (`29` u16s: `2009` + 28) | `30`-u16 list + `flag = 0x0002003c` |
| `[v] Down`, `[>] Right` | `51` (`161`), `53` (`162`) | `0x6038ef5c`, `0x6038ef6e` | `0x00020012` (`9` u16s) | `10`-u16 list + `flag = 0x00020014` |
| Virtual / Unused (`Delete` via `feature-custom_buttons`) | `573` (`565`), `572` (`567`), `54` (`164`), `55` (`165`) | `0x6038fb08`, `0x6038fb78`, `0x6038efba`, `0x6038eff2` | `0x00020038` (`28` u16s) | `29`-u16 list + `flag = 0x0002003a` |

- `SID 158` (`[<^v>] Function`) is the 3-state arrow-pad mode selector (`AF Area` / `Direct`), not a function key slot.
- `SID 50` (`< Left`) and `SID 52` (`^ Up`) have no validator records and are omitted from `0x60d7243c`.

---

## 4. UI Rendering Tables & String/Icon Support (Section 4)

A new `func_val` (e.g., `2357`) touches four Section 4 UI table sets:

### 4.1 `Button Function` Menu List & Row Labels (`0x60d70174` & `0x60d7243c`)
- `0x60d70174` (`38 × 12 B`: `{ u32 func_val; u16 kind, id; u32 0x60d6d86c; }`) is pointed to by 7 of the 8 rows in `0x60d7243c` (`0x60d72448..0x60d72544`, row `+0x0c`), each with `cnt = 38` (`0x26`) at row `+0x10`.
- As verified in `0x609f6aa1..0x609f6b17` and [`feature_aspect_pano/patch.py`](../feature_aspect_pano/patch.py), **`kind = 5`** renders an inline ASCII `char*`:
  ```python
  # 12-byte option row for "IR Swap"
  row = struct.pack("<IHHI", NEW_FUNC_VAL, 5, 0, sptr["IR Swap"])
  ```
- Expand `0x60d70174` to `39` entries in the Section 4 gap (`0x60DA4E10..0x60E10000`) and update row `+0x0c` (`new_list_ptr`) and `+0x10` (`39`) across `[0..5, 7]` of `0x60d7243c` (plus any custom row).

### 4.2 Button Help / Diagram Screens (`0x60d78eb8..0x60d79040`, used at `0x60a6489f`)
- Fifteen `28`-byte descriptors (`0x60d78eb8..0x60d79040`) all share three `37`-entry (`0x25 × 12 B`, `cond_ptr = 0x60d789a4`) tables:
  - `0x60d78a10`: option labels (`kind=4, strid` -> expandable with `kind=5` `"IR Swap"`)
  - `0x60d78bcc`: option icon RIDs (`kind=3, id=bmp_rid` -> stock icon RID or custom RID via `BITMAP_GET_SITE = 0x60946516`)
  - `0x60d78cc8`: option help descriptions (`kind=4, strid` -> expandable with `kind=5` `"Toggle IR channel swap (R<->B)."`)
- Relocating those three tables to `38` entries updates `+0x00` high halfword `0x0025 -> 0x0026` (`38`) and `+0x08/+0x0c/+0x10` pointers across `0x60d78eb8..0x60d79040`.

### 4.3 SCP / LV Info Button Guide (`0x60d46358/480` & `0x60d48924/a4c`)
- Read by `0x60a016cd` (`0x60a01721..0x60a0173b`) and `0x60a06580` (`0x60a065a1..0x60a065ba`):
  - `0x60d46358` / `0x60d48924` (`37 × 8 B`): `{ u32 func_val, u32 id }` read via `0x609f69c7` (`u16 id` -> icon index `0..21` or `strid`).
  - `0x60d46480` / `0x60d48a4c` (`37 × 8 B`): `{ u32 func_val, u32 is_strid }` (`0` = icon `0..21`, `1` = `strid`) read via `0x609f69e1`.
  - Both callers pass immediate `mov 37, d1` (`85 25` at `0x60a01727`, `0x60a0173b`, `0x60a065a7`, `0x60a065ba`).
- Unlike the `0x609f69fb` `12 B` rows, these `8 B` lookup pairs take either a compact icon index (`type=0`) or a `strid` (`type=1`), so either map `NEW_FUNC_VAL` to a stock icon index (`type=0`) or resolve a custom `strid` (`0x7F00`) in resource string fetch (`0x6049cc26`/`0x6049c5a6`).

---

## 5. Implementation Sketch (`feature_ir_swap` Toggle Action `act = 85`)

### 5.1 Proposed Hook Behavior (Section 4)

```asm
/* Hook 1: 0x6090d7ff category check (0x6090d815: `cmp 85, d2` or entry hook)
 * For act == 85 (0x55), return d0 = 2 (direct action / toggle). */

/* Hook 2: 0x6091a746 inside 0x6091a70f action switch
 * Replaces `cmp 84, d2; ble 0x6091a74d; ret [d2,d3,a2,a3],56` (aa54c305dff038, 7 B)
 * Note d2 = act, a2 = event target obj. */
ir_btn_dispatch_hook:
    cmp   85,d2
    beq   .Lir_btn_toggle
    cmp   84,d2
    ble   0x6091a74d
    ret   [d2,d3,a2,a3],56

.Lir_btn_toggle:
    mov   0xA005FF80,a0
    mov   (28,a0),d0
    cmp   0x30323145,d0             /* "E120" magic check */
    bne   .Lir_btn_consume
    movbu (0x17,a0),d0              /* ST_IR_TOGGLE byte used by ir_swap_apply */
    add   1,d0
    and   1,d0
    movbu d0,(0x17,a0)
.Lir_btn_consume:
    mov   174,d0                    /* Mark AppEvent consumed without leaving shooting state */
    mov   d0,(32,a2)
    mov   2,d0
    mov   d0,(112,a2)
    ret   [d2,d3,a2,a3],56
```

### 5.2 CCM & `CAD_STATE + 0x17` Interaction
- [`ir_swap_hook`](../feature_ir_swap/ir_swap.s) at `0x604B6B80` runs inside `dev_stage1_ccm` (`0x604B6ACD`), called at `0x604BA7B2` and `0x604BACEA`, XORing `LOOKS.BIN` `ir_swap_flag` (`CAD_STATE+18` bit 0 when `sd_state==1` and `active_slot!=0`) with `*(u8*)(0xA005FF97) & 1`.
- Because both the button-function toggle and [`ir_del_hook`](../feature_ir_swap/ir_swap.s) (`0x60180526`) operate on the exact same `0xA005FF97` bit 0, the behavior is identical regardless of which button triggers it (or if Delete itself is moved to a virtual slot under [`feature-custom_buttons/FINDINGS.md`](FINDINGS.md)).

---

## 6. Caveats & Edge Cases

1. **Movie Mode Overrides (`0x6090d92f`):** When `SID 535` is in Movie states (`3`, `5`, `6`) and `0x6092da98(0x60b9947e)->vtable[236]` returns `1`, `0x6090d92f` overrides `SID 48` (`(O) REC`) and `SID 49` (`Fn2`) to fixed functions (`6`, `9`, or `44` `RECORDING_MOVIE`). `Fn1` (`47`), `Fn3` (`571`), `L-Fn` (`56`), `>` (`53`), and `v` (`51`) are unaffected.
2. **Sub-Overlay Dispatcher (`0x6091aa39`):** Seven state tables (`0x60bab2a4..0x60bad7f4`, used in sub-overlays such as Magnify/EVF modes) dispatch via `0x6091aa39` (`0x60ba2bf4`), which checks `7 <= act <= 36` (`0x6091aa74..0x6091aa7d`). Like `PEAKING` (`act=30`) or `FINDER_WATER_LEVEL` (`act=31`), `act=85` is inactive in those sub-overlays unless `0x6091aa7b` is also hooked.
3. **Visual / UI Verification Pending Implementation:** No patched firmware was built in this read-only investigation; Menu Picker (`0x609ee93f`), Help Guide (`0x60d78eb8`), and SCP/LV button-guide (`0x60d46358`) rendering of the new entry should be verified via `om-emu` screenshots upon implementation.
