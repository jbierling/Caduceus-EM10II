/* feature_split - the hook in the camera's tone curve stage and the call that split.c makes. */

/* In the boot1 cave: split.c is in the gap after section 4, and without its signature word the camera did not load that far.
 * 0x604b85c9: (56,sp) = development context, (64,sp), (68,sp), (72,sp) = the three curves. */
.section .stubs,"ax"
.global st_hook
st_hook:
    call E120_CURVES,[d2,d3,a2,a3],28
    cmp  1,d0
    bne  1f
    mov  (ST_SIGN_AT),a0
    cmp  ST_SIGN,a0
    bne  1f
    mov  (56,sp),d0
    mov  sp,a0
    add  64,a0
    mov  a0,d1
    mov  _split_tone,a0
    add  -12,sp
    calls (a0)
    add  12,sp
    mov  1,d0
1:  jmp  E120_CURVES_RESUME

.text
/* int fw_look(u32 ctx): resolve_look gives a0 = 0 for none, else d0 = number */
.global _fw_look
_fw_look:
    mov  d0,a0
    add  -4,sp
    call E120_RESOLVE_LOOK,[d2,d3,a2,a3],32
    cmp  0,a0
    bne  1f
    mov  -1,d0
1:  ret  [],4
