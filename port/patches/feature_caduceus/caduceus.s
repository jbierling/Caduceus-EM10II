/* Caduceus E120 (OM-D E-M10 Mark II v1.4, TruePic VII) Core Film Simulation Engine
 * Placed in boot1_cave (Section 0, always resident).
 * Hooks dev_stage_list (Section 3, after Sec 0..3 loaded):
 *   - 0x604BA7B2 (dev_stage1_ccm): v4 3x3 CCM composition -> output+88..104
 *   - 0x604BA814 (sector stage):   the look's 12 hue sectors -> the 12 colour records at output+676
 *   - 0x604BA829 (tint_stage):     Tone LUT Blacks/Whites + Monochrome + apply_count. After the stock
 *                                  tint stage, which clears the monochrome word on every rebuilt frame
 *
 * State: CAD_STATE @ 0xA005FF80 (populated by feature_sd_loader).
 * All MN103 base ISA (zero clr aN, zero -mam33, (0,sp) never stores locals). */

.equ ST_PTR,        0x00
.equ ST_STATE,      0x04
.equ ST_VER,        0x06
.equ ST_COUNT,      0x07
.equ ST_APPLY,      0x08
.equ ST_SLOT,       0x11
.equ ST_FLAGS,      0x12
.equ ST_REFRESH,    0x17    /* number of rebuilds that feature_look_page asked for */
.equ ST_MAGIC,      0x1C
.equ ST_NAME,       0x20

/* Frame offsets for cad_apply_ccm ([d2,d3,a2,a3],128) */
.equ F_CTX,     4
.equ F_N,       8
.equ F_VER,     12
.equ F_BUF,     16
.equ F_OUT,     20
.equ F_ST,      24
.equ F_IDX,     28
.equ F_REC,     32
.equ F_EXT,     36
.equ F_M,       40      /* 18 B + 2 pad = 20 B */
.equ F_N_MTX,   60      /* 20 B */
.equ F_P_MTX,   80      /* 20 B */

/* Frame offsets for cad_apply_tone_mono ([d2,d3,a2,a3],96) */
.equ T_ST,      4
.equ T_REC,     8
.equ T_OUT,     12
.equ T_LO,      16
.equ T_CB,      20
.equ T_CW,      24
.equ T_K,       28
.equ T_CTX,     32
.equ T_IN,      36      /* 5 s16: 0, 0, highlights, midtones, shadows */
.equ T_KNOTS,   48      /* 8 s16 */
.equ T_BW,      64

.equ LV_PICMODE, 63
.equ REC_LOOK,  19175   /* shot record: look + 1 (byte never referenced by stock) */
.equ OUT_CCM,   88      /* develop output block: colour matrix */
.equ OUT_REC,   676     /* ... 12 colour records of 24 B, see port/scripts/sector_curves.py */
.equ OUT_MASK,  964     /* ... which of them are on; 0 = the stage is off for this request */
.equ OUT_CURVES, 5172   /* ... ten pointers to the records' brightness curves */
.equ OUT_LOOK,  5583    /* develop output block: look + 1 it was last built with */

.text
.global _start
.global cad_ccm_hook
.global cad_sect_hook
.global cad_tone_hook
.global resolve_look
.global lk_from_pm
.global cad_pm_get
.global cad_pm_get_rec
.global cad_pm_sv
.global cad_lv_hook
.global cad_sync_look
.global cad_lut_fresh
.global cad_look_word

_start:
/* Hook @ 0x604BA7B2: call dev_stage1_ccm,[d2,d3,a2,a3],84 */
cad_ccm_hook:
    call E120_STAGE1_CCM,[d2,d3,a2,a3],84
    mov  d3,a0
    call cad_sync_look,[d2,d3,a2,a3],32
    mov  d3,a0
    call cad_apply_ccm,[d2,d3,a2,a3],128
    jmp  E120_CCM_RESUME

/* Hook @ 0x604BA814: call sector_stage,[d2,a2,a3],16 */
cad_sect_hook:
    call E120_SECT_STAGE,[d2,a2,a3],16
    mov  d3,a0
    call cad_apply_sectors,[d2,d3,a2,a3],64
    jmp  E120_SECT_RESUME

/* Hook @ 0x604BA829: call tint_stage,[d2,a2,a3],20 */
cad_tone_hook:
    call E120_TINT_STAGE,[d2,a2,a3],20
    mov  d3,a0
    call cad_apply_tone_mono,[d2,d3,a2,a3],96
    jmp  E120_TONE_RESUME

/* Called from section 2: this block may only call resident boot1 code. */
.section .early,"ax"
/* =========================================================================
 * Look selection.
 *
 * With an ART-slot look active the camera must run its plain Natural pipeline: the look replaces
 * the ART effect, as on the E-M10 IV. So every place that copies the picture mode (prop 0x9481)
 * into a live-view parameter block, a shot record or an exposure request reads it through one of
 * the wrappers below, which report 2 (Natural) instead of 100..122 while a look owns that slot.
 * The property itself is untouched, so menus, dial state and saved settings stay stock.
 *
 * lk_from_pm(d0 = picture mode) -> d0 = look index + 1, or 0 for stock.  Frame [d2,d3],12
 * ========================================================================= */
lk_from_pm:
.if ENABLE_ART
    mov  d0,d2
    cmp  100,d2
    bcs  lk_none
    cmp  109,d2
    bls  1f
    cmp  119,d2
    bcs  lk_none
    cmp  122,d2
    bhi  lk_none
    add  -9,d2               /* 119..122 -> slots 10..13 */
1:
    add  -99,d2              /* slot + 1 */
    mov  E120_CAD_STATE,a0
    mov  (ST_MAGIC,a0),d0
    cmp  E120_MAGIC,d0
    bne  lk_none
    movbu (ST_STATE,a0),d0
    cmp  1,d0
    bne  lk_none
    mov  (ST_PTR,a0),d0
    cmp  0,d0
    beq  lk_none
    movbu (ST_COUNT,a0),d0
    cmp  d0,d2
    bhi  lk_none             /* no look for this slot -> stock ART effect */
    /* ART bracketing shoots several stock effects from one press: leave it stock */
    mov  E120_PROP_ART_BKT,d0
    clr  d1
    mov  0,a0
    call E120_PROP_GETTER,[d2,d3],12
    extbu d0
    cmp  0,d0
    bne  lk_none
    mov  d2,d0
    ret  [d2,d3],12
lk_none:
.endif
    clr  d0
    ret  [d2,d3],12

/* cad_look_word() -> d0 = word 1 of the look settings page (feature_still_fx/look_settings.h), 0 = never set or not valid.
 * Frame [d2],8 */
cad_look_word:
    mov  (E120_SETTINGS),d0
    cmp  E120_SETTINGS_MAGIC0,d0
    bne  1f
    mov  (E120_SETTINGS + 4),d0
    cmp  E120_SETTINGS_MAGIC1,d0
    bne  1f
    mov  (E120_SETTINGS + 28),d2
    mov  d2,d0
    and  0x01ffffff,d0
    mov  d0,d1
    lsr  7,d1
    xor  d1,d0
    mov  d0,d1
    lsr  14,d1
    xor  d1,d0
    and  0x7f,d0
    mov  d2,d1
    lsr  25,d1
    cmp  d0,d1
    bne  1f
    mov  d2,d0
    ret  [d2],8
1:
    clr  d0
    ret  [d2],8

/* Drop-in for `call prop_getter,[d2,d3],12` with d0 = 0x9481 */
cad_pm_get:
    call E120_PROP_GETTER,[d2,d3],12
    extbu d0
    mov  d0,d2
    call lk_from_pm,[d2,d3],12
    cmp  0,d0
    beq  1f
    mov  2,d2
1:
    mov  d2,d0
    ret  [d2,d3],12

.if ENABLE_PRECAP
/* The same for the photo memory planner at 0x604f9f03, but only while feature_precap asks for it: the camera sets 8 of its 12 raw
 * picture blocks aside for ART modes, 3 for Natural. The word is in section 4, which loads after the planner's section. */
cad_pm_plan:
    movbu (E120_SECTION_LOADED),d1
    and  8,d1
    beq  1f
    mov  (E120_PRECAP_PLAN),d1
    cmp  1,d1
    bne  1f
    clr  d1
    jmp  cad_pm_get
1:
    clr  d1
    jmp  E120_PROP_GETTER
.endif

/* Same, for the shot-record fill at 0x60237dc1. The caller keeps the record pointer at (16,sp),
 * i.e. (28,sp) here. Stores look+1 in the unused record byte 19175 and clears the stock ART
 * add-effect / mono-filter bytes that were read for this filter just before. */
cad_pm_get_rec:
    call E120_PROP_GETTER,[d2,d3],12
    extbu d0
    mov  d0,d2
.if ENABLE_CC
    cmp  9,d2
    bne  1f
    mov  E120_PROP_CC_HUE,d0
    clr  d1
    mov  0,a0
    call E120_PROP_GETTER,[d2,d3],12
    extbu d0
    inc  d0
    mov  (28,sp),a0
    movbu d0,(REC_LOOK,a0)
    mov  d2,d0
    ret  [d2,d3],12
1:
.endif
    call lk_from_pm,[d2,d3],12
    mov  (28,sp),a0
    movbu d0,(REC_LOOK,a0)
    cmp  0,d0
    beq  3f
    mov  2,d2
    clr  d0
    movbu d0,(18476,a0)
    movbu d0,(18477,a0)
    mov  a0,a1
    add  19160,a1
    mov  10,d1
2:
    movbu d0,(a1)
    inc  a1
    add  -1,d1
    bne  2b
3:
    mov  d2,d0
    ret  [d2,d3],12

.text
/* Hook @ 0x6051F3F1, the last of the bulk property reads that fill the live-view settings block
 * (a2 = block, its caller restores only a2/a3 on return). Those reads copy the picture mode from a
 * property table, so no wrapper above ever sees them, and this block is what the live-view effect is
 * chosen from. Block +63 = picture mode, +24..32 and +34 = the ten stock ART add effects. */
cad_lv_hook:
    call E120_LV_BULK,[],4
    movbu (LV_PICMODE,a2),d0
    call lk_from_pm,[d2,d3],12
    cmp  0,d0
    beq  2f
    mov  2,d0
    movbu d0,(LV_PICMODE,a2)
    clr  d0
    movbu d0,(34,a2)
    mov  a2,a0
    add  24,a0
    mov  9,d1
1:
    movbu d0,(a0)
    inc  a0
    add  -1,d1
    bne  1b
2:
    jmp  E120_LV_BULK_RESUME

/* Drop-in for `call sv_read,[d2,a2],12` whose request is prop 0x9481 as a byte at +24 */
cad_pm_sv:
    call E120_SV_READ,[d2,a2],12
    mov  d0,d2
    movbu (24,a2),d0
    call lk_from_pm,[d2,d3],12
    cmp  0,d0
    beq  1f
    mov  2,d0
    movbu d0,(24,a2)
1:
    mov  d2,d0
    ret  [d2,a2],12

/* =========================================================================
 * resolve_look(a0 = dev_ctx, or 0 = "what is selected now") ->
 *   active: a0 = CAD_STATE, a1 = rec, d0 = idx (0..n-1), d1 = (ver<<16)|n
 *   stock:  a0 = 0
 * With a dev_ctx only the plain effect keys can carry a look: 0x00000002 (Natural, which is what
 * a look shot runs as) and 0x00000009 (Color Creator). Scene modes (class 2) and stock ART
 * effects (class 1, incl. Cross Process 0x0101006b) never do. A photo job uses the look stored in
 * its own shot record; live view uses the current selection.
 * Frame: [d2,d3,a2,a3],32 -> locals (4,sp)=key or 0, (12,sp)=scratch
 * ========================================================================= */
resolve_look:
    mov  a0,a1
    mov  E120_CAD_STATE,a2
    mov  (ST_MAGIC,a2),d0
    cmp  E120_MAGIC,d0
    bne  rl_none
    movbu (ST_STATE,a2),d0
    cmp  1,d0
    bne  rl_none
    mov  (ST_PTR,a2),a3
    cmp  0,a3
    beq  rl_none
    movbu (ST_COUNT,a2),d2
    cmp  1,d2
    bcs  rl_none
    cmp  32,d2
    bhi  rl_none
    movbu (ST_VER,a2),d3
    asl  16,d3
    or   d2,d3               /* d3 = (ver << 16) | n */

    clr  d0
    mov  d0,(4,sp)
    cmp  0,a1
    beq  rl_selected
    mov  (48,a1),d0
    mov  d0,(4,sp)
    cmp  2,d0
    beq  rl_key_ok
    cmp  9,d0
    bne  rl_clear_and_none
rl_key_ok:
    /* Photo job? input+0 = its completion callback, +4 = job, job+188 = shot record */
    mov  (4,a1),a0
    cmp  0,a0
    beq  rl_selected
    mov  (0,a0),d0
    cmp  E120_SHOT_CB,d0
    bne  rl_selected
    mov  (4,a0),a0
    cmp  0,a0
    beq  rl_selected
    mov  (188,a0),a0
    cmp  0,a0
    beq  rl_selected
    movbu (REC_LOOK,a0),d0
    bra  rl_index

rl_selected:
    mov  E120_PROP_PICMODE,d0
    clr  d1
    mov  0,a0
    call E120_PROP_GETTER,[d2,d3],12
    extbu d0
.if ENABLE_CC
    cmp  9,d0
    bne  rl_sel_art
    mov  (4,sp),d0
    cmp  2,d0
    beq  rl_clear_and_none   /* Natural frame while Color Creator is selected */
    mov  E120_PROP_CC_HUE,d0
    clr  d1
    mov  0,a0
    call E120_PROP_GETTER,[d2,d3],12
    extbu d0
    inc  d0
    bra  rl_index
rl_sel_art:
.endif
    mov  (4,sp),d1
    cmp  9,d1
    beq  rl_clear_and_none
    call lk_from_pm,[d2,d3],12

rl_index:                    /* d0 = look + 1, 0 = none */
    cmp  1,d0
    bcs  rl_clear_and_none
    cmp  d2,d0
    bhi  rl_clear_and_none
    add  -1,d0
    bra  rl_found

rl_clear_and_none:
    clr  d0
    movbu d0,(ST_SLOT,a2)
    movbu d0,(ST_FLAGS,a2)
    movbu d0,(ST_NAME,a2)
rl_none:
    mov  0,a0
    ret  [d2,d3,a2,a3],32

/* d0 = idx (0..n-1), a2 = CAD_STATE, a3 = buf, d3 = (ver<<16)|n */
rl_found:
    mov  d0,d1
    asl  6,d1
    add  64,d1
    mov  a3,a1
    add  d1,a1               /* a1 = rec */

    /* Update CAD_STATE active metadata */
    mov  d0,d1
    inc  d1
    movbu d1,(ST_SLOT,a2)    /* active_slot = idx + 1 */

    clr  d1
    mov  d3,d2
    lsr  16,d2
    cmp  4,d2
    bne  1f
    mov  d3,d2
    exthu d2
    asl  6,d2
    add  64,d2
    mov  d0,d1
    asl  4,d1
    add  d1,d2
    mov  a3,a0
    add  d2,a0
    movbu (9,a0),d1          /* ext[9] flags */
1:
    movbu d1,(ST_FLAGS,a2)

    /* Copy ASCII name rec[48..63] -> ST_NAME[0..15] */
    mov  a1,a0
    add  48,a0
    mov  a2,d1
    add  ST_NAME,d1
    mov  0,d2
    mov  a3,(12,sp)
    mov  d1,a3
2:
    movbu (a0),d1
    movbu d1,(a3)
    inc  a0
    inc  a3
    inc  d2
    cmp  16,d2
    bne  2b
    clr  d1
    movbu d1,(a3)
    mov  (12,sp),a3

    mov  a2,a0
    mov  d3,d1
    ret  [d2,d3,a2,a3],32

/* =========================================================================
 * cad_sync_look(a0 = dev_ctx): live view keeps one output block per stream and stock stages only
 * rebuild what changed (dirty word, dev_ctx+56). Changing look changes no stock parameter, so mark
 * the "effect key changed" bit ourselves when the block was last built with another look; every
 * stock stage then rewrites its values once and the hooks below start from clean ones.
 * output+5583 is alignment padding between stock bytes 5582 and word 5584.
 * Frame [d2,d3,a2,a3],32: (4,sp) = dev_ctx
 * ========================================================================= */
cad_sync_look:
    cmp  0,a0
    beq  sy_ret
    mov  (12,a0),d0
    cmp  0,d0
    beq  sy_ret
    mov  a0,(4,sp)
    call resolve_look,[d2,d3,a2,a3],32
    clr  d1
    cmp  0,a0
    beq  1f
    mov  d0,d1
    inc  d1
1:
    mov  (4,sp),a0
    mov  (12,a0),a1
    movbu (OUT_LOOK,a1),d0
    cmp  d1,d0
    bne  2f
    mov  E120_CAD_STATE,a2       /* the settings page asks for some rebuilds after a change */
    movbu (ST_REFRESH,a2),d0
    cmp  0,d0
    beq  sy_ret
    add  -1,d0
    movbu d0,(ST_REFRESH,a2)
2:
    movbu d1,(OUT_LOOK,a1)
    mov  (56,a0),d0
    or   2,d0
    mov  d0,(56,a0)
sy_ret:
    ret  [d2,d3,a2,a3],32

/* cad_lut_fresh(a0 = dev_ctx) -> d0 != 0 when stock gamma_stage rewrote the Y curve this frame.
 * Same test as 0x604b9ebf. Without it the live-view curve would be remapped again every frame. */
cad_lut_fresh:
    mov  (4,a0),a1
    cmp  0,a1
    beq  1f
    mov  (960,a1),d0
    cmp  0,d0
    bne  2f
1:
    mov  (56,a0),d0
    and  0x02e8063e,d0
2:
    ret  [],0

/* =========================================================================
 * cad_apply_ccm(a0 = dev_ctx): v4 3x3 CCM composition onto output+88..104 (nine s16, 0x80 = 1.0,
 * where 0x604ba7ad passes output+88 to the stock matrix stage)
 * Frame: [d2,d3,a2,a3],128
 * ========================================================================= */
cad_apply_ccm:
    cmp  0,a0
    beq  ccm_ret
    mov  (12,a0),a3
    cmp  0,a3
    beq  ccm_ret
    mov  a0,(F_CTX,sp)
    add  OUT_CCM,a3
    mov  a3,(F_OUT,sp)

    call resolve_look,[d2,d3,a2,a3],32
    cmp  0,a0
    beq  ccm_ret

    mov  a0,(F_ST,sp)
    mov  a1,(F_REC,sp)
    mov  d0,(F_IDX,sp)
    mov  (ST_PTR,a0),a2
    mov  a2,(F_BUF,sp)
    mov  d1,d0
    exthu d1
    lsr  16,d0
    mov  d1,(F_N,sp)
    mov  d0,(F_VER,sp)
    cmp  4,d0
    bne  ccm_ret

    /* ext = buf + 64 + 64*n + 16*idx */
    mov  (F_N,sp),d0
    asl  6,d0
    add  64,d0
    mov  (F_IDX,sp),d1
    asl  4,d1
    add  d1,d0
    mov  (F_BUF,sp),a1
    add  d0,a1
    mov  a1,(F_EXT,sp)

    add  1,a1
    mov  6,d2
    clr  d3
ccm_chk:
    movbu (a1),d0
    extb d0
    or   d0,d3
    add  64,d0
    cmp  129,d0
    bcc  ccm_ret
    inc  a1
    add  -1,d2
    bne  ccm_chk
    cmp  0,d3
    beq  ccm_ret

    /* Unpack stock 9 x s16 from output+88..104 -> F_M */
    mov  (F_OUT,sp),a1
    mov  (a1),d0
    movhu d0,(F_M+0,sp)
    lsr  16,d0
    movhu d0,(F_M+2,sp)
    mov  (4,a1),d0
    movhu d0,(F_M+4,sp)
    lsr  16,d0
    movhu d0,(F_M+6,sp)
    mov  (8,a1),d0
    movhu d0,(F_M+8,sp)
    lsr  16,d0
    movhu d0,(F_M+10,sp)
    mov  (12,a1),d0
    movhu d0,(F_M+12,sp)
    lsr  16,d0
    movhu d0,(F_M+14,sp)
    mov  (16,a1),d0
    movhu d0,(F_M+16,sp)

    /* Each row of M must sum to 128 within 4: the white-balance product (0x60216efc) truncates, so a
     * row can be a unit or two short depending on the light. CCM_PACK below restores 128 exactly. */
    mov  sp,a0
    add  F_M,a0
    mov  3,d2
ccm_row:
    movhu (a0),d0
    movhu (2,a0),d1
    add  d1,d0
    movhu (4,a0),d1
    add  d1,d0
    add  -124,d0
    exthu d0
    cmp  8,d0
    bhi  ccm_ret
    add  6,a0
    add  -1,d2
    bne  ccm_row

    /* N_ij = M_ij + ((l_ia*(M_aj-M_ij) + l_ib*(M_bj-M_ij) + 64) >> 7) */
    mov  (F_EXT,sp),a1
    mov  nij_tbl,a0
    mov  nij_tbl_end,a3
    mov  sp,a2
    add  F_M,a2
nij_loop:
    movbu (0,a0),d0
    movhu (d0,a2),d0
    exth d0
    movbu (1,a0),d1
    movhu (d1,a2),d1
    exth d1
    sub  d0,d1
    movbu (3,a0),d2
    movbu (d2,a1),d2
    extb d2
    mul  d2,d1
    movbu (2,a0),d3
    movhu (d3,a2),d3
    exth d3
    sub  d0,d3
    movbu (4,a0),d2
    movbu (d2,a1),d2
    extb d2
    mul  d2,d3
    add  d3,d1
    add  64,d1
    asr  7,d1
    add  d1,d0
    movbu (0,a0),d1
    add  20,d1               /* F_N_MTX - F_M = 20 */
    movhu d0,(d1,a2)
    add  5,a0
    cmp  a3,a0
    bne  nij_loop

    mov  sp,a0
    add  F_P_MTX,a0
    mov  sp,a1
    add  F_N_MTX,a1
    call E120_CCM_PACK,[d2,a2,a3],12

    mov  (F_OUT,sp),a1
    movhu (F_P_MTX+0,sp),d0
    movhu (F_P_MTX+2,sp),d1
    asl  16,d1
    or   d1,d0
    mov  d0,(a1)
    movhu (F_P_MTX+4,sp),d0
    movhu (F_P_MTX+6,sp),d1
    asl  16,d1
    or   d1,d0
    mov  d0,(4,a1)
    movhu (F_P_MTX+8,sp),d0
    movhu (F_P_MTX+10,sp),d1
    asl  16,d1
    or   d1,d0
    mov  d0,(8,a1)
    movhu (F_P_MTX+12,sp),d0
    movhu (F_P_MTX+14,sp),d1
    asl  16,d1
    or   d1,d0
    mov  d0,(12,a1)
    movhu (F_P_MTX+16,sp),d0
    mov  d0,(16,a1)
ccm_ret:
    ret  [d2,d3,a2,a3],128

/* =========================================================================
 * cad_apply_sectors(a0 = dev_ctx): the look's hue, saturation and lightness steps for 12 hue sectors, as the 12 colour
 * records at output+676, in place of the few that Natural uses. Same values as on the E-P7, E-M5 II and E-M10 IV.
 *
 * Stock writes its records and curve pointers on dirty frames only, and only then uploads the curves. So when the pointers
 * are still ours the records are too, and there is nothing to do.
 * Frame: [d2,d3,a2,a3],64
 * ========================================================================= */
.equ H_OUT,     4
.equ H_REC,     8
.equ H_I,       12
.equ H_S,       16      /* 12 B */
.equ H_CTX,     28

cad_apply_sectors:
    cmp  0,a0
    beq  sec_ret
    mov  (12,a0),a3
    cmp  0,a3
    beq  sec_ret
    mov  a3,(H_OUT,sp)
    mov  (OUT_MASK,a3),d0
    cmp  0,d0
    beq  sec_ret
    mov  (OUT_CURVES,a3),d0
    cmp  E120_CURVE_0,d0
    beq  sec_ret
    movbu (0xA1C18044),d0    /* the curves are behind section 4, which loads after this code's callers */
    btst 8,d0
    beq  sec_ret
    mov  (E120_CURVES_SIGN),d0
    cmp  E120_SIGN,d0
    bne  sec_ret
    mov  a0,(H_CTX,sp)
    call resolve_look,[d2,d3,a2,a3],32
    cmp  0,a0
    beq  sec_ret
    mov  a1,(H_REC,sp)

    /* Saturation steps s[0..11], -5..5: nibbles at rec[38..43] next to a tone block (valid when
     * rec[44] == 1), else bytes rec[33..44] */
    mov  sp,a2
    add  H_S,a2
    clr  d2
sec_s:
    movbu (32,a1),d0
    cmp  1,d0
    bne  sec_s_raw
    movbu (44,a1),d0
    cmp  1,d0
    bne  sec_s_zero
    mov  d2,d1
    lsr  1,d1
    add  38,d1
    movbu (d1,a1),d0
    btst 1,d2
    beq  1f
    lsr  4,d0
1:
    and  15,d0
    asl  28,d0
    asr  28,d0
    bra  sec_s_clamp
sec_s_zero:
    clr  d0
    bra  sec_s_put
sec_s_raw:
    mov  d2,d1
    add  33,d1
    movbu (d1,a1),d0
    extb d0
sec_s_clamp:
    cmp  5,d0
    ble  1f
    mov  5,d0
1:
    cmp  -5,d0
    bge  sec_s_put
    mov  -5,d0
sec_s_put:
    movbu d0,(a2)
    inc  a2
    inc  d2
    cmp  12,d2
    bne  sec_s

    mov  (H_OUT,sp),a3
    add  OUT_REC,a3
    mov  sect_tbl,a2
    mov  12,d0
    mov  d0,(H_I,sp)
sec_rec:
    mov  (a2),d0             /* centre, width */
    mov  d0,(a3)
    mov  E120_RAMP_WORD,d0   /* ramp from grey */
    mov  d0,(4,a3)
    clr  d0
    mov  d0,(8,a3)
    movhu (4,a2),d0          /* slopes */
    mov  E120_RAMP_SLOPE,d1
    or   d1,d0
    mov  d0,(12,a3)

    movhu (10,a2),d3         /* the look's sector */
    mov  (H_REC,sp),a1
    clr  d2
    movbu (31,a1),d0
    btst 2,d0                /* hue and lightness off in this look: 0 */
    beq  sec_hl
    mov  d3,d0
    call sec_step,[],0
    mov  1000,d1
    mul  d1,d0
    asl  16,d0
    mov  d0,(16,a3)
    mov  d3,d0
    add  12,d0
    call sec_step,[],0
    mov  d0,d2
    cmp  0,d0
    bge  1f
    not  d0
    inc  d0
1:
    add  d0,d0
    mov  light_tbl,a0
    movhu (d0,a0),d0
    cmp  0,d2
    bge  1f
    not  d0
    inc  d0
1:
    mov  d0,d2
    asl  16,d2
    bra  sec_sat
sec_hl:
    mov  d2,(16,a3)
sec_sat:
    mov  sp,a0
    add  H_S,a0
    add  d3,a0
    movbu (a0),d0
    extb d0
    movhu (6,a2),d1
    cmp  0,d0
    bge  1f
    movhu (8,a2),d1
1:
    mul  d1,d0
    ext  d0
    mov  5,d1
    div  d1,d0
    exthu d0
    or   d2,d0
    mov  d0,(20,a3)

    add  12,a2
    add  24,a3
    mov  (H_I,sp),d0
    add  -1,d0
    mov  d0,(H_I,sp)
    cmp  0,d0
    bne  sec_rec

    mov  (H_OUT,sp),a3
    mov  0xfff,d0
    mov  d0,(OUT_MASK,a3)
    add  OUT_CURVES,a3
    mov  curve_tbl,a2
    mov  10,d1
1:
    movhu (a2),d0
    add  E120_CURVES,d0
    mov  d0,(a3)
    add  2,a2
    add  4,a3
    add  -1,d1
    cmp  0,d1
    bne  1b
    mov  (H_CTX,sp),a0
    mov  (100,a0),d0
    or   4,d0                /* upload the curves */
    mov  d0,(100,a0)
sec_ret:
    ret  [d2,d3,a2,a3],64

/* sec_step(a1 = record, d0 = offset) -> d0 = the step there, -7..7 */
sec_step:
    movbu (d0,a1),d0
    extb d0
    cmp  7,d0
    ble  1f
    mov  7,d0
1:
    cmp  -7,d0
    bge  1f
    mov  -7,d0
1:
    ret  [],0

/* =========================================================================
 * cad_apply_tone_mono(a0 = dev_ctx): highlights, midtones, shadows, blacks, whites in the curve; monochrome; counter
 * Frame: [d2,d3,a2,a3],96
 * ========================================================================= */
cad_apply_tone_mono:
    cmp  0,a0
    beq  tm_ret
    mov  (12,a0),a3
    cmp  0,a3
    beq  tm_ret
    mov  a3,(T_OUT,sp)
    mov  a0,(T_CTX,sp)

    call resolve_look,[d2,d3,a2,a3],32
    cmp  0,a0
    beq  tm_ret

    mov  a0,(T_ST,sp)
    mov  a1,(T_REC,sp)
    mov  (ST_APPLY,a0),d0
    inc  d0
    mov  d0,(ST_APPLY,a0)

    mov  (T_OUT,sp),a3

    /* Class == 1 -> Monochrome output+76 flag 0x00808001 */
    movbu (45,a1),d0
    cmp  1,d0
    bne  tm_tone_chk
    mov  0x00808001,d0
    mov  d0,(76,a3)

tm_tone_chk:
    movbu (32,a1),d0
    cmp  1,d0
    bne  tm_ret
    mov  (T_CTX,sp),a0
    call cad_lut_fresh,[],0
    cmp  0,d0
    beq  tm_ret
    mov  (T_REC,sp),a1

    mov  4656,d0
    mov  (d0,a3),d1
    cmp  0,d1
    beq  tm_ret

    clr  d2
    mov  d2,(T_IN,sp)
    mov  35,d0               /* highlights, midtones, shadows, -7..7 */
    mov  7,d1
    call tm_step,[],0
    movhu d0,(T_IN+4,sp)
    or   d0,d2
    mov  36,d0
    mov  7,d1
    call tm_step,[],0
    movhu d0,(T_IN+6,sp)
    or   d0,d2
    mov  37,d0
    mov  7,d1
    call tm_step,[],0
    movhu d0,(T_IN+8,sp)
    or   d0,d2
    mov  33,d0               /* blacks, whites, -5..5 */
    mov  5,d1
    call tm_step,[],0
    mov  d0,d3
    mov  34,d0
    mov  5,d1
    call tm_step,[],0
    or   d3,d0
    mov  d0,(T_BW,sp)
    or   d2,d0
    beq  tm_ret

    /* Copy *(output+4656) -> output+4660 if not already pointing there */
    mov  a3,a0
    add  4660,a0
    mov  a3,a2
    add  4656,a2
    mov  (a2),a1
    cmp  a0,a1
    beq  tm_nocopy
    clr  d1
tm_copy:
    movhu (d1,a1),d0
    movhu d0,(d1,a0)
    add  2,d1
    cmp  512,d1
    bne  tm_copy
    mov  a0,(a2)
tm_nocopy:

    /* The camera's own tone control, with the look's steps */
    cmp  0,d2
    beq  tm_bw
    mov  sp,a0
    add  T_IN,a0
    mov  sp,a1
    add  T_KNOTS,a1
    call E120_TONE_GEN,[],16
    mov  a3,a0
    add  4660,a0
    mov  sp,a1
    add  T_KNOTS,a1
    call E120_TONE_APPLY,[d2,d3,a2,a3],16
tm_bw:
    mov  (T_BW,sp),d0
    cmp  0,d0
    beq  tm_ret
    mov  (T_REC,sp),a1
    mov  34,d0
    mov  5,d1
    call tm_step,[],0
    mov  d0,d2
    mov  33,d0
    mov  5,d1
    call tm_step,[],0
    mov  d2,d1

    clr  d2
    clr  d3
    cmp  0,d0
    blt  5f
    mov  d0,d2
    asl  3,d2
    bra  6f
5:
    mov  -12,d3
    mul  d0,d3
6:
    mov  d2,(T_LO,sp)
    mov  d3,(T_CB,sp)

    mov  1023,d3
    clr  d2
    cmp  0,d1
    blt  7f
    mov  12,d2
    mul  d1,d2
    bra  8f
7:
    mov  10,d0
    mul  d1,d0
    add  d0,d3
8:
    mov  d2,(T_CW,sp)
    mov  (T_LO,sp),d0
    sub  d0,d3
    mov  1025,d0
    mul  d0,d3
    mov  d3,(T_K,sp)

    mov  a3,a0
    add  4660,a0
    mov  a0,a1
    add  512,a1
    clr  d3
tm_loop:
    movhu (a0),d0
    cmp  1023,d0
    bls  1f
    mov  1023,d0
1:
    mov  1023,d1
    sub  d0,d1
    mov  d1,d2
    mul  d1,d2
    lsr  10,d2
    mul  d1,d2
    lsr  10,d2
    mov  (T_CB,sp),d1
    mul  d1,d2
    lsr  10,d2
    sub  d2,d0
    bge  2f
    clr  d0
2:
    mov  d0,d2
    mul  d0,d2
    lsr  10,d2
    mul  d0,d2
    lsr  10,d2
    mov  (T_CW,sp),d1
    mul  d1,d2
    lsr  10,d2
    add  d2,d0
    cmp  1023,d0
    bls  3f
    mov  1023,d0
3:
    mov  (T_K,sp),d1
    mul  d1,d0
    add  1048575,d0
    lsr  20,d0
    mov  (T_LO,sp),d1
    add  d1,d0
    cmp  d3,d0
    bcc  4f
    mov  d3,d0
4:
    mov  d0,d3
    movhu d0,(a0)
    add  2,a0
    cmp  a1,a0
    bne  tm_loop

tm_ret:
    ret  [d2,d3,a2,a3],96

/* tm_step(a1 = record, d0 = offset, d1 = limit) -> d0 = the step there, limited */
tm_step:
    movbu (d0,a1),d0
    extb d0
    cmp  d1,d0
    ble  1f
    mov  d1,d0
1:
    not  d1
    inc  d1
    cmp  d1,d0
    bge  1f
    mov  d1,d0
1:
    ret  [],0

.section .rodata
.balign 4
nij_tbl:
    .byte  2,  8, 14, 1, 2
    .byte  4, 10, 16, 1, 2
    .byte  6,  0, 12, 3, 4
    .byte 10,  4, 16, 3, 4
    .byte 12,  0,  6, 5, 6
    .byte 14,  2,  8, 5, 6
nij_tbl_end:
/* filled in by patch.py from port/scripts/sector_curves.py */
light_tbl:
    .short LIGHT_VALUES
.balign 4
sect_tbl:
    .short SECT_VALUES
curve_tbl:
    .short CURVE_VALUES
.balign 4
