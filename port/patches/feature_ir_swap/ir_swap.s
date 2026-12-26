/* ============================================================================
 * Caduceus-EM10II (E120 v1.4) — IR R<->B channel swap + Button Function (2357)
 *
 * 1) dev_stage1_ccm pack hook @ 0x604b6b80 (Sec 3, 5 B jmp -> ir_swap_hook):
 *    Calls ir_swap_apply(a0 = 9 x s16 CCM matrix @ sp+48) before packing.
 *    Active when (LOOKS.BIN ir_swap_flag ^ CAD_STATE.ir_del_toggle) & 1 != 0.
 *
 * 2) Customizable button function option (val 2357 -> act 85, "IR Swap"):
 *    Assigning any customizable button (including Delete via feature_custom_buttons)
 *    to "IR Swap" toggles CAD_STATE+0x31 bit 0 when pressed in shooting state.
 * ============================================================================ */

    .equ E120_MAGIC,     0x30323145
    .equ ST_IR_TOGGLE,   0x31        /* not 0x17: feature_caduceus counts live view rebuilds down there */
    .equ ST_IR_TEXT,     0x3a        /* "(Off)" at the end of the menu text at 0x32 */
    .equ IR_BTN_ACT,     85
    .equ IR_FUNC_VAL,    2357
    .equ STOCK_CAT_TBL,  0x60B98C9C

    .text
    .global _start
    .global ir_swap_hook
    .global ir_swap_apply
    .global ir_btn_cat_hook
    .global ir_btn_exec_hook
    .global ir_rule_allow_hook

_start:
ir_swap_hook:
    mov   sp,a0
    add   48,a0
    call  ir_swap_apply,[d2,d3],12
    mov   (4,sp),a0
    movhu (48,sp),d1
    jmp   RESUME_CCM

/* ir_swap_apply(a0 = 9 x s16 matrix): swap column 0 with column 2 in each row (matching EM10IV) */
ir_swap_apply:
    mov   CAD_STATE,a1
    mov   (28,a1),d0
    cmp   E120_MAGIC,d0
    bne   ir_ret
    clr   d0                        /* d0 = look_ir (0 or 1) */
    movbu (4,a1),d1                 /* sd_state */
    cmp   1,d1
    bne   ir_chk_del
    movbu (17,a1),d1                /* active_slot */
    cmp   0,d1
    beq   ir_chk_del
    movbu (18,a1),d1                /* active_flags bit 0 = ir_swap */
    btst  1,d1
    beq   ir_chk_del
    mov   1,d0
ir_chk_del:
    movbu (ST_IR_TOGGLE,a1),d1      /* Delete-button toggle bit 0 */
    and   1,d1
    cmp   d0,d1                     /* equal => (look_ir ^ del_toggle) == 0 */
    beq   ir_ret
    mov   a0,a1
    mov   3,a0
isw_loop:
    movhu (a1),d0
    movhu (4,a1),d1
    movhu d1,(a1)
    movhu d0,(4,a1)
    add   6,a1
    add   -1,a0
    bne   isw_loop
ir_ret:
    ret   [d2,d3],12

/* ---- Section 4 customizable-function hooks (.text_btn) ----
 * Triggered when any Fn/REC/L-Fn/Arrow/Delete button mapped to val 2357 (act=85) is pressed.
 * Toggles ST_IR_TOGGLE (0xA005FFB1) bit 0. */
    .section .text_btn,"ax",@progbits

ir_btn_cat_hook:
    cmp   IR_BTN_ACT,d0
    beq   .Lcat_ir
.ifdef ENABLE_LENS_CORR
    cmp   LENS_BTN_ACT,d0
    beq   .Lcat_ir
.endif
/* EXTRA_CAT */
    mov   d0,d3
    clr   d0
    clr   d2
    mov   STOCK_CAT_TBL,a0
    jmp   RESUME_BTN_CAT
.Lcat_ir:
    mov   2,d0
    retf  [d2,d3],8

ir_btn_exec_hook:
    cmp   IR_BTN_ACT,d2
    beq   .Lexec_ir
.ifdef ENABLE_LENS_CORR
    cmp   LENS_BTN_ACT,d2
    beq   .Lexec_lens
.endif
/* EXTRA_EXEC */
    cmp   84,d2
    bgt   .Lexec_done
    jmp   RESUME_BTN_EXEC
.ifdef ENABLE_LENS_CORR
.Lexec_lens:                        /* feature_lens_corr: 0 = stock, 1 = corrections off */
    movbu (LENS_CORR_OFF),d0
    add   1,d0
    and   1,d0
    movbu d0,(LENS_CORR_OFF)
    calls LENS_CORR_CHANGED         /* the sign in live view and the menu text */
    bra   .Lexec_done
.endif
/* EXTRA_CALLS */
.Lexec_ir:
    mov   CAD_STATE,a0
    mov   (28,a0),d0
    cmp   E120_MAGIC,d0
    bne   .Lexec_done
    movbu (ST_IR_TOGGLE,a0),d0
    add   1,d0
    and   1,d0
    movbu d0,(ST_IR_TOGGLE,a0)
    cmp   0,d0                      /* the menu text ends with "(On)" or "(Off)"; "(O" stays */
    beq   1f
    mov   0x296e,d1                 /* "n)" */
    clr   d0
    bra   2f
1:  mov   0x6666,d1                 /* "ff" */
    mov   0x29,d0                   /* ")" */
2:  movhu d1,(ST_IR_TEXT + 2,a0)
    movhu d0,(ST_IR_TEXT + 4,a0)
.Lexec_done:
    ret   [d2,d3,a2,a3],56

/* ---- Section 2 prohibition/UI-visibility rule hook (.text_rule) ----
 * Hooked at 0x6029e62a inside 0x6029e28b (mode==0 UI option visibility filter).
 * Allows IR_FUNC_VAL (2357) for customizable button SIDs whenever the active rule's
 * pairs allow S-OVF (774) or ISO (88), keeping Movie/Arrow-Off locks intact. */
    .section .text_rule,"ax",@progbits

ir_rule_allow_hook:
    movhu (a1),d0
    cmp   d0,d2
    blt   .Lrule_allow
    movhu (68,sp),d0
.ifdef ENABLE_LENS_CORR
    cmp   LENS_FUNC_VAL,d0
    beq   .Lrule_ours
.endif
/* EXTRA_RULE */
    cmp   IR_FUNC_VAL,d0
    bne   .Lrule_deny
.Lrule_ours:
    mov   (24,sp),a0
    movhu (a0),d0
    cmp   47,d0
    beq   .Lrule_chk_pairs
    cmp   48,d0
    beq   .Lrule_chk_pairs
    cmp   49,d0
    beq   .Lrule_chk_pairs
    cmp   51,d0
    beq   .Lrule_chk_pairs
    cmp   53,d0
    beq   .Lrule_chk_pairs
    cmp   56,d0
    beq   .Lrule_chk_pairs
    cmp   571,d0
    beq   .Lrule_chk_pairs
    cmp   572,d0
    bne   .Lrule_deny
.Lrule_chk_pairs:
    movhu (a1),d1
    cmp   0,d1
    ble   .Lrule_deny
    mov   (-4,a1),a0
    clr   d2
.Lrule_scan:
    movhu (2,a0),d0
    cmp   774,d0
    beq   .Lrule_allow
    cmp   88,d0
    beq   .Lrule_allow
    add   4,a0
    inc   d2
    cmp   d1,d2
    blt   .Lrule_scan
.Lrule_deny:
    jmp   RULE_DENY
.Lrule_allow:
    jmp   RULE_ALLOW
