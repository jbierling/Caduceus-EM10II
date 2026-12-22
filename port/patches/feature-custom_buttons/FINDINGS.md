# E120 (E-M10 Mark II v1.4) Custom Delete-Button Mapping Under `B. Button/Dial -> Button Function` — Investigation Findings

**Conclusion:** **Feasible via firmware patching.** E120 (`OLY_E_120_1400`, decoded base `0x60021020`, `om-emu` Section 4 PC space `-0x10021020`) already contains **four unused, NVRAM-backed customizable button SIDs (`572`, `573`, `54`, `55`)** wired into the property store, validators, menu picker class, GUI key-assignment table, and `camapp` (`CmpSqp_*`) dispatchers, simply omitted from E120's 8-entry `Button Function` menu table (`0x60d7243c`).

Repurposing one of these unused slots (e.g., `SID 572` or `SID 54`) allows adding a Delete-button row under `Record Function` (`(O) Function`) in `Custom Menu -> B. Button/Dial -> Button Function` and routing non-Play `Delete` presses/holds (`0x02000084` / `0x02010084`) to that virtual button's `AppEvent`, so all standard customizable functions work without modifying every individual GUI and `camapp` feature handler.

---

## 1. Relevant Repository & Reference Files

| File | Role |
|---|---|
| `port/patches/feature_ir_swap/patch.py` | Existing `DEL_HOOK_SITE = 0x60180526` hook (`ui_in.forward`) |
| `port/patches/feature_ir_swap/ir_swap.s` | Non-Play `0x615E81D4` state check and `0x02000084` / `0x02010084` interception |
| `port/scripts/e120_sections.py` | E120 Section 1–8 bounds, extendable tails, and Section 4 gap (`0x60DA4E10..0x60E10000`) |
| `port/scripts/fw.py` | Disassembly helper and `SID_PROP_TABLE` / `VALIDATOR_TABLE` inspector against `tmp/fwcache/E120_0100.bin` |
| `port/scripts/test_em10ii_emu.mjs` | `om-emu` build & live emulator test harness |
| `refs_om_emu/emu/src/fw/ports.mjs` | E120 runtime addresses (`menu.caller = 0x615e81d4`, `ui_in.task = 0x5015d1fe`, `prop_store.objects = 0x61871804`, `recview.word = 0x615e07a0`) |

---

## 2. Stock E120 `Button Function` Menu UI & Tables

### 2.1 Live UI Layout & Observed SID Mapping
Observed in `om-emu` (`Custom Menu -> B. Button/Dial -> Button Function`) and verified by changing each row in the menu while diffing `setting:<sid>`:

| UI Row | Menu Label | Stock Default (Menu Display) | Stock `SID` Value | `SID` | Menu `strid` |
|---|---|---|---|---|---|
| Page 1, Row 1 | `[Fn1] Function` | `AEL/AFL` | `2247` | `47` | `1224` (`0x04c8`) |
| Page 1, Row 2 | `[Fn2] Function` | `Multi Function` | `437` | `49` | `380` (`0x017c`) |
| Page 1, Row 3 | `[Fn3] Function` | `LIVE GUIDE` | `15132` | `571` | `2607` (`0x0a2f`) |
| Page 1, Row 4 | `(O) Function` (Record) | `(O) REC` | `44` | `48` | `379` (`0x017b`) |
| Page 1, Row 5 | `[>] Function` | Flash icon *(grayed out in default P state)* | `16` | `53` | `381` (`0x017d`) |
| Page 1, Row 6 | `[v] Function` | Drive/Timer icon *(grayed out in default P state)* | `2075` | `51` | `382` (`0x017e`) |
| Page 1, Row 7 | `[<^v>] Function` | `[...]` (AF Area) | `1` | `158` | `1448` (`0x05a8`) |
| Page 2, Row 8 | `[L-Fn] Function` | `AF Stop` | `2009` | `56` | `1418` (`0x058a`) |

### 2.2 Menu Node & Item Descriptor Tables
- **Menu Category Entry (`0x60d73c88`, Menu ID `18` / `0x12`, referenced from `0x60a5dbe8` via `0x60d73b30`):**
  ```
  0x60d73c88 (+0x00): 0x60d7243c   /* pointer to Button Function items table */
  0x60d73c8c (+0x04): 0x00000008   /* item count = 8 */
  0x60d73c90 (+0x08): 0x60d732a0   /* header/icon table */
  0x60d73c94 (+0x0c): 0x60d736b0   /* parent/breadcrumb metadata */
  0x60d73c98 (+0x10): 0x00000012   /* menu id = 18 */
  ```
- **8 × 36-byte Item Descriptor Table (`0x60d7243c`..`0x60d7255c`):**
  ```
  [0] @ 0x60d7243c: 0000002f 04c80004 60d6d86c 60d70174 00000026 00000000 60d6d86c 00000000 00000000  (sid= 47, strid=1224, cnt=38)
  [1] @ 0x60d72460: 00000031 017c0004 60d6d86c 60d70174 00000026 00000000 60d6d86c 00000000 00000000  (sid= 49, strid= 380, cnt=38)
  [2] @ 0x60d72484: 00000030 017b0004 60d6d86c 60d70174 00000026 00000000 60d6d86c 00000000 00000000  (sid= 48, strid= 379, cnt=38)
  [3] @ 0x60d724a8: 0000023b 0a2f0004 60d6d86c 60d70174 00000026 00000000 60d6d86c 00000000 00000000  (sid=571, strid=2607, cnt=38)
  [4] @ 0x60d724cc: 00000035 017d0004 60d6d86c 60d70174 00000026 00000000 60d6d86c 00000000 00000000  (sid= 53, strid= 381, cnt=38)
  [5] @ 0x60d724f0: 00000033 017e0004 60d6d86c 60d70174 00000026 00000000 60d6d86c 00000000 00000000  (sid= 51, strid= 382, cnt=38)
  [6] @ 0x60d72514: 0000009e 05a80004 60d6d86c 60d7033c 00000003 00000000 60d6d86c 00000000 00000000  (sid=158, strid=1448, cnt= 3)
  [7] @ 0x60d72538: 00000038 058a0004 60d6d86c 60d70174 00000026 00000000 60d6d86c 00000000 00000000  (sid= 56, strid=1418, cnt=38)
  ```
  - Word `+0x04` packs `(strid << 16) | 0x0004` (type `4` = string ID).
  - Word `+0x0c` points to the 38-entry shared option-rendering table `0x60d70174` (12 B/entry: `{ u32 value; u16 kind(3=icon,4=strid), label_or_icon_id; u32 0x60d6d86c; }`).
  - **Note on ordering:** `SID 48` is at index `[2]` and `SID 571` is at index `[3]` in `0x60d7243c`, whereas the live menu renders `571` (`[Fn3]`) on row 3 and `48` (`(O)`) on row 4. Verify runtime ordering in `om-emu` when placing the Delete item immediately below `(O) Function`.

### 2.3 Menu Option Picker (`0x609ee672`) & Related Section 4 Tables
- Generic menu picker constructor **`0x609ee32d`** looks up `sid` in the 108-entry table **`0x60d3435c`**, where all 11 button SIDs (`47, 49, 48, 571, 572, 573, 53, 51, 54, 55, 56`) already point to **`0x609ee672`** (verified in `om-emu` at `0x509cd652`).
- **`0x609ee672`** queries the target SID's validator options (`calls *(28, a2)` and `(36, a1)`), copies the 9-element `u16` array at **`0x60d34d8c`** (`[47, 49, 48, 571, 572, 573, 54, 55, 56]`), and prevents assigning **`44` (`AEL/AFL`)** if another button in that list already holds `44`.
- Additional Section 4 label/icon/panel tables (used by SCP / Live Control / panel `0x4d` at `0x609e814b`, `0x60a00667`, `0x60a0164b`, `0x60a064d9`):
  - `0x60d44f20` (16 × `{u32 sid, u32 strid}`): includes `(47,1224), (48,379), (49,380), (573,2606), (571,2607), (572,2608), (50,1531), (51,382), (52,1532), (53,381), (54,1465), (55,1466), (56,1418), (158,1448), (529,379), (579,380)`.
  - `0x60d462d8` / `0x60d488a4` (16 entries) and `0x60d46358` / `0x60d48924` (37 option label/icon entries).

---

## 3. Existing Unused Button SIDs, Validators, & Persistence

From `SID_PROP_TABLE` (`0x603AA9E0`), `VALIDATOR_TABLE` (`0x6038FF24`), and `0x60111bf0..0x60111c20`:

- **Property backing:**
  - `0xecc2` (`0x60111bf0`, 12 elements): `47(0), 48(1), 49(2), 573(3), 571(4), 572(5), 50(6), 51(7), 52(8), 53(9), 529(10), 579(11)`
  - `0xecd2` (`0x60111c0c`, 2 elements): `54(0), 55(1)`
  - `0xece2` (`0x60111c14`, 1 element): `56(0)`
  All of `0xecc2`, `0xecd2`, `0xece2` are integrated with `prop_store` and `db_save` (`0x602abefe`, `0x602a6ff2`).
- **Four unused customizable button SIDs on E120:**
  - **`SID 572`** (`0xecc2` elem `5`, validator `rec=567` at `0x6038fb78`, `flag=0x20038`, 28 `u16`s, stock boot value `473`)
  - **`SID 573`** (`0xecc2` elem `3`, validator `rec=565` at `0x6038fb08`, `flag=0x20038`, 28 `u16`s, stock boot value `106`)
  - **`SID 54`** (`0xecd2` elem `0`, validator `rec=164` at `0x6038efba`, `flag=0x20038`, 28 `u16`s, stock boot value `2247`)
  - **`SID 55`** (`0xecd2` elem `1`, validator `rec=165` at `0x6038eff2`, `flag=0x20038`, 28 `u16`s, stock boot value `85`)
- **Validator option list comparison (`u16[28]`):**
  - `47, 48, 49, 571`: `[2247, 44, 106, 84, 85, 2134, 88, 22, 2111, 2264, 2265, 2266, 2267, 15130, 2255, 15132, 34, 684, 2268, 473, 605, 2346, 2347, 437, 568, 2351, 774, 2000]`
  - `572, 573, 54, 55`: identical list, except index `[26]` is `453` instead of `774` (`Live Guide`).
  - *(Note default stock values at boot: `572=473`, `573=106`, `54=2247`, `55=85`. If Delete is mapped to one of these SIDs, either initialize its default to `2000` (`Off`) or clear the `del -> virtual` remap unless changed / initialized so stock NVRAM defaults do not unexpectedly trigger `473` or `2247` on Delete.)*

---

## 4. End-to-End Button Press & Execution Architecture

### 4.1 Stage 1: Hardware Key -> `ui_in` -> `AppEvent`
- Hardware key table around `0x60afdcc0..`:
  - `0x60afdd08`: `hw 0x004d -> AppEvent 0x02000084` (**Delete press**)
  - `0x60afdd10`: `hw 0x0054 -> AppEvent 0x02010084` (**Delete release**)
  - `0x60afdd28`: `hw 0x0059 -> 0x0200000b` (`AFON`)
  - `0x60afdd38`: `hw 0x005d -> 0x02001209` (`exp`)
  - `0x60afdd48`: `hw 0x0061 -> 0x0200120a` (`REC`)
  - `0x60afdd68`: `hw 0x0069 -> 0x02001224` (`CUSTOM7` / shortcut)
  - `0x60afdd78`: `hw 0x0075 -> 0x02001225` (`CUSTOM8` — unused slot for `SID 572`)
  - `0x60afdd88`: `hw 0x0079 -> 0x02001226` (`CUSTOM9`)
  - `0x60afdd98`: `hw 0x007d -> 0x02001227` (`CUSTOM10` — unused slot for `SID 573`)
  - `0x60afde70`: `hw 0x00b6 -> 0x02002004` (`BFn1` — unused slot for `SID 54`)
  - `0x60afde80`: `hw 0x008d -> 0x02002005` (`BFn2` — unused slot for `SID 55`)
  - `0x60afde90`: `hw 0x0091 -> 0x02002202` (`L-Fn` — `SID 56`)
- **`ui_in.forward` Hook Point (`0x60180526`):**
  ```asm
  60180526: f1 dd          mov   a3,d1
  60180528: 90 00          mov   0,a0
  6018052a: 88             mov   d2,d0
  6018052b: dd fd 1e ec ff call  0x60042428,[d2,d3,a2],16   ; appevent_post
  60180532: df f0 14       ret   [d2,d3,a2,a3],20
  ```
  `d2` holds the `AppEvent` word before `appevent_post`.

### 4.2 Stage 2A: GUI Dispatch (`0x60678f6c` -> `0x60a9eeec` -> `0x601e98d8` -> `0x60d5ef68`)
- `0x60678f6c` (called by `0x606ab0f2` and `0x6071977c`) translates `AppEvent` via **`0x60a9ef5c..`** into `gui_idx`:
  - `0x02000084` / `0x02010084` -> `gui_idx = 0x0e (14)` -> `0x601e9910` -> `0x60d5ef30` (`[0xffffffff, 0]`, fixed `EVT_KEY_DELETE_ON = 0x9016`).
  - `0x02001224..0x02001227` -> `gui_idx = 0x15..0x18 (21..24)` -> `0x601e9928..0x601e9938` -> **`0x60d5ef68`**.
- **`0x60d5ef68`** dispatches each customizable button SID via `0x60a34bff..0x60a34de2` -> `0x60a9bd85` -> `0x60a34afc`:
  - `0x9057` (`0x60a34bff`) -> `SID 47`
  - `0x9012` (`0x60a34c3b`) -> `SID 48`
  - `0x9059` (`0x60a34c77`) -> `SID 49`
  - `0x9069` (`0x60a34cb3`) -> **`SID 573`**
  - `0x9063` (`0x60a34cf0`) -> `SID 571`
  - `0x9065` (`0x60a34d2d`) -> **`SID 572`**
  - `0x9046` (`0x60a34d6a`) -> **`SID 54`**
  - `0x9049` (`0x60a34da6`) -> **`SID 55`**
  - `0x904c` (`0x60a34de2`) -> `SID 56`

### 4.3 Stage 2B: `camapp` (`CmpSqp_*`) & Held-Key Matrix Polling
- **`0x02000084` does not exist in `camapp` (`0x60700000..0x60900000`).**
- Instead, `CmpSqp` handlers call `0x607d0915` (`~487` call sites, e.g., `0x607d7a00`, `0x607db6d9`, `0x607dc126`, `0x607dc54d`), reading `SID 47..56, 571..573` via `sid_get` (`0x602cb5f2`), and also check held key states in **`0x607d049c`** (`checkMovieKeyOnExec`) and **`0x607e7ae0`** (logging format at `0x60b423d1`: `"Fn1:%d Fn2:%d Mov:%d AEL:%d OWB:%d Prv:%d BFn1:%d BFn2:%d LFn:%d"`):
  - `Fn1` = `47` -> `0x0200000b`
  - `Fn2` = `49`/`579` -> `0x02001209`
  - `Mov` = `48`/`529` -> `0x0200120a`
  - `AEL` = `571` -> **`0x02001224`**
  - `OWB` = **`572`** -> **`0x02001225`**
  - `Prv` = **`573`** -> **`0x02001227`**
  - `BFn1` = **`54`** -> **`0x02002004`**
  - `BFn2` = **`55`** -> **`0x02002005`**
  - `LFn` = `56` -> `0x02002202`
- **Held-key polling (`0x602e31c8` -> `0x6017f252` -> `0x60180da6`):**
  ```asm
  6017f252: 3c             mov   sp,a0
  6017f253: 42 04          mov   d0,(4,sp)
  6017f255: 50             inc4  a0
  6017f256: cd 2b 2a 00 00 call  0x60181c81,[],0
  ...
  6017f2a9: cd fd 1a b0 14 call  0x60180da6,[d2,a2,a3],20
  ```
  `0x607e8442` (`0x02001225`), `0x607e8476` (`0x02001227`), `0x607e7836` (`0x02002004`), and `0x607e7850` (`0x02002005`) call `0x602e31c8(AppEvent)` -> `0x6017f252(key_id)` to check whether the physical button bit in `0x601a90ec` (`0xa1c18024..30`) is currently held down (`0` = pressed in `0x607e84xx` wrapper -> returns `1`).

---

## 5. Non-Play `Delete` Uses & State Gating

Searching for `0x02000084` (`8` u32 hits) and `EVT_KEY_DELETE_ON = 0x9016` (`21` u32 hits + `86` u16 hits) shows where `Delete` already has meaning outside Playback:

- **`menu.caller` (`*(u8*)(*(u32*)0x615E81D4)`):**
  - `0x01`: `SS_COMMON` (Live View idle)
  - `0x02`: `SS_REC` (Active shooting / Live View states)
  - `0x04`: `SS_MENU_LV` (Super Control Panel / Live Control / LV Guide)
  - `0x1102`: `SS_MENU` (Main Menu, where Delete/Info can act as Reset/Help)
- **Other non-Play GUI `0x9016` handlers (`0x60d5f9a0`, `0x60d5fe44`, `0x60d61304`, `0x60d62ad0`, `0x60d63cfc`, `0x60d64b40`, `0x60d67838`):**
  - Quick Erase during **RecView** (`recview.word` at `0x615e07a0`, `standby = 1`)
  - Reset-to-default in SCP / Live Control (`SS_MENU_LV`) and AF-target home reset
- **Conflict with `feature_ir_swap`:**
  - `port/patches/feature_ir_swap/patch.py` already hooks `DEL_HOOK_SITE = 0x60180526` and consumes `0x02000084`/`0x02010084` when `menu.caller` is in `{1, 2, 4}`. Both patches cannot independently own `0x60180526`; they must either be mutually exclusive or share one dispatcher at `0x60180526`.

---

## 6. Recommended Implementation Design & Code Snippets

Assuming **`SID 572`** (`AppEvent 0x02001225` / `0x02011225`) is repurposed for the new Delete-button slot:

### Step A — Expand `Button Function` Menu Table (Section 4 Cave/Gap)
1. Relocate `0x60d7243c` (expanded from `8` to `9` × 36-byte entries) to Section 4's extendable gap (`0x60DA4E10..0x60E10000` per `port/scripts/e120_sections.py`).
2. Update `0x60d73c88` pointer (`0x60d7243c -> relocated_tbl`) and `0x60d73c8c` count (`8 -> 9`).
3. New 36-byte row placed right after `(O) Function` (adjusted if needed for the `48`/`571` display ordering):
   ```text
   word[0] = 0x0000023c  /* SID 572 (0xecc2 elem 5) */
   word[1] = (STRID << 16) | 0x0004  /* e.g. Trash/Delete label strid, type 4 */
   word[2] = 0x60d6d86c
   word[3] = 0x60d70174  /* 38-entry button function labels/icons */
   word[4] = 0x00000026  /* 38 entries */
   word[5] = 0x00000000
   word[6] = 0x60d6d86c
   word[7] = 0x00000000
   word[8] = 0x00000000
   ```
4. *(Optional)* Patch `VALIDATOR_TABLE` entry `rec=567` (`0x6038fb78 + 26*2`) from `0x01c5` (`453`) to `0x0306` (`774`, Live Guide) so the selectable list matches `Fn1`/`Fn2`/`Fn3`/`REC` identically, and set default in RAM/init (or skip translation when `SID 572 == 2000` / factory `Off`).

### Step B — Translate Non-Play `Delete` `AppEvent` at `0x60180526` (Section 1 Hook)
```asm
/* Hooked @ 0x60180526 (replaces: mov a3,d1; mov 0,a0; mov d2,d0; 5 B jmp) */
del_fn_hook:
    mov   0x02000084,d0         /* EV_DEL_PRESS */
    cmp   d0,d2
    beq   .Lchk_state
    mov   0x02010084,d0         /* EV_DEL_RELEASE */
    cmp   d0,d2
    bne   .Lstock

.Lchk_state:
    mov   (0x615E81D4),a0       /* menu.caller */
    cmp   0,a0
    beq   .Lstock
    movbu (a0),d0
    cmp   1,d0                  /* SS_COMMON (Live View) */
    beq   .Lchk_recview
    cmp   2,d0                  /* SS_REC (Shooting) */
    bne   .Lstock               /* Keep stock Delete in Play, Main Menu, and optionally SS_MENU_LV (4) */

.Lchk_recview:
    /* Optional: read *(u32*)0x615E07A0 (recview.word) if preserving quick-erase during RecView */
    /* Replace Delete event -> CUSTOM8 (0x02001225 / 0x02011225, mapped to SID 572) */
    mov   0x02000084,d0
    cmp   d0,d2
    bne   .Lrel
    mov   0x02001225,d2
    bra   .Lstock
.Lrel:
    mov   0x02011225,d2

.Lstock:
    mov   a3,d1
    mov   0,a0
    mov   d2,d0
    jmp   0x6018052B            /* -> call 0x60042428 (appevent_post) */
```

### Step C — Mirror Held-Key State in `0x602e32b9` / `0x6017f252` (For Hold Functions like `AEL/AFL`)
Because `camapp` hold-checks call `0x602e31c8(0x02001225)` -> `0x6017f252(0x1225)`, note that `0x6017f252`'s prologue (`3c 42 04 50`) is only 4 bytes before `0x6017f256: cd 2b 2a 00 00 call 0x60181c81`, whereas the `0x602e32b9` call site (`dd 99 bf e9 ff e0 18 call 0x6017f252,[d2,d3,a2],24`) is 7 bytes. Either hook `0x602e32b9` directly (preserving `0x6017f252`'s `call` target), or overwrite 9 bytes at `0x6017f252` and replicate `call 0x60181c81` before jumping to `0x6017f25b`:
```asm
/* Hooked at call site 0x602e32b9 (7 B: dd 99 bf e9 ff e0 18 -> jmp + 2 x nop):
 * Before calling 0x6017f252(d0 = key_id), rewrite 0x1225 -> 0x0084 outside Play mode. */
key_pressed_hook:
    mov   0x1225,d1
    cmp   d1,d0
    bne   .Lcall_orig
    mov   (0x615E81D4),a0
    cmp   0,a0
    beq   .Lcall_orig
    movbu (a0),d1
    cmp   1,d1
    beq   .Lmap_del
    cmp   2,d1
    bne   .Lcall_orig
.Lmap_del:
    mov   0x0084,d0             /* poll physical Delete bit instead of CUSTOM8 */
.Lcall_orig:
    call  0x6017f252,[d2,d3,a2],24
    jmp   0x602e32c0
```

---

## 7. Next Steps for Implementation & Verification in `om-emu`

1. Resolve whether the new `Button Function` feature replaces, merges with, or yields to `feature_ir_swap` on `0x60180526`.
2. Verify whether the default boot value of the chosen unused SID (`572` starts at `473` in stock) needs a default-table override (`2000` = `Off`) in `prop_store` init (`0x602cb509`) / reset tables.
3. Verify visual placement in `om-emu` (`Menu -> B. Button/Dial -> Button Function`), test assigning Peaking (`568`), Magnify (`34`), AEL/AFL (`44` hold + toggle), and `Off` (`2000`) to the new Delete row, and verify Playback mode still deletes images normally.
