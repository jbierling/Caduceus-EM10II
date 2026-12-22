/* feature_gamma: Per-look base curve (v4 ext[0] == 1..7) on TruePic VII 10-bit Y LUT.
 * Hook site: 0x604BA81B in dev_stage_list (call gamma_stage,[d2,d3,a2,a3],28).
 * After stock gamma_stage(dev_ctx), resolves active look; if ver == 4 and
 * ext[0] in 2..7 (auto, pale, light, pop, flat, log), copies *(output+4656) into
 * output+4660 and applies 9-knot piecewise linear curve over 0..1023. */

.equ ST_PTR, 0x00

.text
.global _start
.global gm_hook
.global apply_base_curve

_start:
gm_hook:
    call E120_GAMMA_STAGE,[d2,d3,a2,a3],28
    mov  d3,a0
    call apply_base_curve,[d2,d3,a2,a3],48
    jmp  E120_GAMMA_RESUME

/* apply_base_curve(a0 = dev_ctx); frame [d2,d3,a2,a3],48 -> (4,sp)=out, (8,sp)=knots */
apply_base_curve:
    cmp  0,a0
    beq  gm_ret
    mov  (12,a0),a3
    cmp  0,a3
    beq  gm_ret
    mov  a3,(4,sp)

    /* Only when stock rebuilt the curve this frame (live view reuses the block) */
    mov  a0,(12,sp)
    call E120_LUT_FRESH,[],0
    cmp  0,d0
    beq  gm_ret
    mov  (12,sp),a0

    call E120_RESOLVE_LOOK,[d2,d3,a2,a3],32
    cmp  0,a0
    beq  gm_ret

    /* Require ver == 4 */
    mov  d1,d3
    lsr  16,d3
    cmp  4,d3
    bne  gm_ret

    /* ext = buf + 64 + 64*n + 16*idx */
    mov  d1,d2
    exthu d2
    asl  6,d2
    add  64,d2
    mov  d0,d1
    asl  4,d1
    add  d1,d2
    mov  (ST_PTR,a0),a1
    add  d2,a1               /* a1 = v4 ext */

    movbu (a1),d0            /* curve = ext[0] (1=standard -> identity, 2..7 -> curved) */
    cmp  2,d0
    blt  gm_ret
    cmp  7,d0
    bgt  gm_ret

    /* Select 9-knot table: row = (curve - 2) * 18 */
    add  -2,d0
    mov  18,d1
    mul  d0,d1
    mov  curve_knots,a2
    add  d1,a2
    mov  a2,(8,sp)

    /* Copy *(output+4656) -> output+4660 if not already pointing there */
    mov  (4,sp),a3
    mov  a3,a0
    add  4660,a0             /* a0 = dst LUT */
    mov  a3,a2
    add  4656,a2
    mov  (a2),a1
    cmp  0,a1
    beq  gm_ret
    cmp  a0,a1
    beq  gm_nocopy
    clr  d1
gm_copy:
    movhu (d1,a1),d0
    movhu d0,(d1,a0)
    add  2,d1
    cmp  512,d1
    bne  gm_copy
    mov  a0,(a2)
gm_nocopy:
    mov  a0,a1
    add  512,a1
    mov  (8,sp),a2           /* a2 = 9 x u16 knots */
    clr  d3                  /* running monotonic floor */
gm_loop:
    movhu (a0),d0
    cmp  1023,d0
    bls  1f
    mov  1023,d0
1:
    mov  d0,d1
    lsr  7,d1                /* seg s = 0..7 */
    add  d1,d1               /* byte offset = 2*s */
    movhu (d1,a2),d2         /* k[s] */
    add  2,d1
    movhu (d1,a2),d1         /* k[s+1] */
    sub  d2,d1               /* delta = k[s+1] - k[s] */
    and  127,d0              /* f = y & 127 */
    mul  d0,d1
    add  64,d1
    asr  7,d1
    add  d2,d1
    cmp  0,d1
    bge  2f
    clr  d1
2:
    cmp  1023,d1
    ble  3f
    mov  1023,d1
3:
    cmp  d3,d1
    bcc  4f
    mov  d3,d1
4:
    mov  d1,d3
    movhu d1,(a0)
    add  2,a0
    cmp  a1,a0
    bne  gm_loop

gm_ret:
    ret  [d2,d3,a2,a3],48

.section .rodata
.balign 4
/* 9 knots per curve at y = 0,128,256,384,512,640,768,896,1024 for curves 2..7 */
curve_knots:
    .hword    0, 118, 246, 378, 512, 648, 780, 906, 1024   /* 2: auto */
    .hword   48, 168, 286, 404, 520, 636, 750, 864,  984   /* 3: pale */
    .hword   16, 160, 304, 444, 576, 700, 816, 924, 1024   /* 4: light */
    .hword    0,  96, 212, 344, 512, 680, 824, 940, 1024   /* 5: pop */
    .hword   28, 152, 276, 398, 516, 634, 752, 872,  996   /* 6: flat */
    .hword   32, 224, 384, 512, 616, 708, 792, 872,  948   /* 7: log */
.balign 4
