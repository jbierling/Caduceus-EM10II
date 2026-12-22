/* ============================================================================
 * Caduceus-EM10II (E120 v1.4) — Customizable Delete button via SID 572 (CUSTOM8)
 *
 * 1) del_fn_hook @ 0x60180526 (Sec 1 -> boot1_alloc, 5 B jmp):
 *    When parent GUI state (*(u8*)(*(u32*)0x615E81D4)) is in {0x01 SS_COMMON,
 *    0x02 SS_REC}, translates Delete press/release (0x02000084 / 0x02010084)
 *    to CUSTOM8 (0x02001225 / 0x02011225, backed by NVRAM-persisted SID 572).
 *    In Playback, Erase, SCP/Live Control reset, and Main Menu, stock Delete
 *    events pass through untouched.
 *
 * 2) key_pressed_hook @ 0x602E32B9 (Sec 2 -> sec2_alloc, 7 B jmp + 2*nop):
 *    Mirrors physical Delete held state (0x0084) whenever camapp / CmpSqp
 *    polls CUSTOM8 held state (0x1225) in SS_COMMON / SS_REC.
 * ============================================================================ */

    .equ EV_DEL_PRESS,   0x02000084
    .equ EV_DEL_RELEASE, 0x02010084
    .equ EV_C8_PRESS,    0x02001225
    .equ EV_C8_RELEASE,  0x02011225
    .equ KEY_C8,         0x1225
    .equ KEY_DEL,        0x0084
    .equ GUI_STATE_PTR,  0x615E81D4

    .text
    .global _start
    .global del_fn_hook
    .global key_pressed_hook

_start:
del_fn_hook:
    mov   EV_DEL_PRESS,d0
    cmp   d0,d2
    beq   .Lchk_state
    mov   EV_DEL_RELEASE,d0
    cmp   d0,d2
    bne   .Lstock
.Lchk_state:
    mov   (GUI_STATE_PTR),a0
    cmp   0,a0
    beq   .Lstock
    movbu (a0),d0
    cmp   1,d0
    beq   .Lremap
    cmp   2,d0
    bne   .Lstock
.Lremap:
    mov   EV_DEL_PRESS,d0
    cmp   d0,d2
    bne   .Lrel
    mov   EV_C8_PRESS,d2
    bra   .Lstock
.Lrel:
    mov   EV_C8_RELEASE,d2
.Lstock:
    mov   a3,d1
    mov   0,a0
    mov   d2,d0
    jmp   DEL_POST

    .section .text_hold,"ax",@progbits
key_pressed_hook:
    mov   KEY_C8,d1
    cmp   d1,d0
    bne   .Lcall_orig
    mov   (GUI_STATE_PTR),a0
    cmp   0,a0
    beq   .Lcall_orig
    movbu (a0),d1
    cmp   1,d1
    beq   .Lmap_del
    cmp   2,d1
    bne   .Lcall_orig
.Lmap_del:
    mov   KEY_DEL,d0
.Lcall_orig:
    call  KEY_POLL_FN,[d2,d3,a2],24
    jmp   KEY_POLL_RESUME
