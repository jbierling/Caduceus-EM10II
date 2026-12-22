/* feature_look_icon - the hook in the camera's symbol drawing and the stock call that look_icon.c makes. */

/* In the boot1 cave, which is always there. look_icon.c is in the gap after section 4: without its signature word (the camera
 * did not load that far) every symbol is drawn by the stock code. a2 is free: the routine saved it. */
.section .stubs,"ax"
/* First instructions of the routine, after it saved d2, d3, a2, a3 (frame 40): a0 = canvas, a1 = table entry, d0 = x, d1 = y,
 * clip width and height at (44,sp), (48,sp). */
.global ic_hook
ic_hook:
    mov  a0,a3
    mov  d1,d2
    mov  d0,d3
    cmp  0,a1
    beq  1f
    mov  (IC_SIGN_AT),a2
    cmp  IC_SIGN,a2
    bne  2f
    add  -32,sp
    mov  a1,(28,sp)
    exth d0
    mov  d0,(12,sp)
    exth d1
    mov  d1,(16,sp)
    movhu (76,sp),d0
    exth d0
    mov  d0,(20,sp)
    movhu (80,sp),d0
    exth d0
    mov  d0,(24,sp)
    mov  a1,d0
    mov  a3,d1
    calls _ic_draw
    mov  (28,sp),a1
    add  32,sp
    cmp  0,d0
    bne  1f
2:  jmp  E120_SYMBOL_RESUME
1:  ret  [d2,d3,a2,a3],40

.text
/* u32 fw_blit(canvas, pic, x, y, data, cw, ch) */
.global _fw_blit
_fw_blit:
    add  -16,sp
    mov  d0,a0
    mov  d1,a1
    mov  (36,sp),d0
    mov  d0,(4,sp)
    mov  (40,sp),d0
    mov  d0,(8,sp)
    mov  (44,sp),d0
    mov  d0,(12,sp)
    mov  (28,sp),d0
    mov  (32,sp),d1
    call E120_BLIT,[d2,d3,a2,a3],92
    ret  [],16
