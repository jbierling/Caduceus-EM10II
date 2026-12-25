/* feature_still_fx - the four hooks in the camera's photo development and the calls still_fx.c makes.
 * Pointers go in a0/a1 in stock code and in d0/d1 in ours. Our code keeps d2, d3, a2, a3 and needs 16 bytes of frame. */

/* The hooks are in the boot1 cave, still_fx.c is in the gap after section 4, which loads later: ask fx_ready first. */

.section .stubs,"ax"
fx_ready:                        /* d0 = 1 when it is there; changes nothing else */
    movbu (E120_SECTION_LOADED),d0
    and  8,d0
    beq  1f
    mov  (FX_SIGN_AT),d0
    cmp  FX_SIGN,d0
    bne  1f
    mov  1,d0
    ret  [],0
1:  clr  d0
    ret  [],0

/* in rec_jpeg_exec, instead of "call STOCK_HELPER": a3 = job. The code after it needs d0. */
.global fx_exec_hook
fx_exec_hook:
    call E120_EXEC_HELPER,[d2,a2,a3],24
    add  -16,sp
    mov  d0,(12,sp)
    call fx_ready,[],0
    cmp  0,d0
    beq  1f
    mov  a3,d0
    calls _fx_exec
1:  mov  (12,sp),d0
    add  16,sp
    jmp  E120_EXEC_RESUME

/* first instructions of rec_yc_route: a0 = job; result in d0, a2 belongs to its caller's call */
.global fx_route_hook
fx_route_hook:
    add  -16,sp
    mov  a0,(12,sp)
    call fx_ready,[],0
    cmp  0,d0
    beq  1f
    mov  a0,d0
    calls _fx_route
1:  mov  (12,sp),a0
    add  16,sp
    cmp  0,d0
    bne  1f
    mov  (4,sp),d1               /* the function ends with retf, which returns to the address in MDR: our call changed it */
    mov  d1,mdr
    mov  68,a2
    add  a0,a2
    movhu (a2),d1
    jmp  E120_ROUTE_RESUME
1:  ret  [a2],4

/* instead of "call rec_face_detect" in the two-pass route: a3 = job, its result variable at (16,sp) */
.global fx_face_hook
fx_face_hook:
    call E120_FACE,[d2,d3,a2,a3],52
    mov  sp,a1
    add  16,a1
    add  -16,sp
    mov  d0,(12,sp)
    call fx_ready,[],0
    cmp  0,d0
    beq  1f
    mov  a3,d0
    mov  a1,d1
    calls _fx_face
    mov  d0,(12,sp)
1:  mov  (12,sp),d0
    add  16,sp
    jmp  E120_FACE_RESUME

/* instead of "call rec_beauty" in the two-pass route: a3 = job */
.global fx_beauty_hook
fx_beauty_hook:
    add  -16,sp
    call fx_ready,[],0
    cmp  0,d0
    beq  2f
    mov  a3,d0
    calls _fx_beauty
2:  add  16,sp
    cmp  0,d0
    beq  1f
    clr  d0
    jmp  E120_BEAUTY_RESUME
1:  mov  a3,a0
    call E120_BEAUTY,[d2,d3,a2,a3],112
    jmp  E120_BEAUTY_RESUME

.text
/* u32 fw_prop(id): a camera setting */
.global _fw_prop
_fw_prop:
    add  -4,sp
    clr  d1
    mov  0,a0
    call E120_PROP_GETTER,[d2,d3],12
    ret  [],4
/* void fw_src_yc(job, desc) */
.global _fw_src_yc
_fw_src_yc:
    add  -4,sp
    mov  d0,a0
    mov  d1,a1
    call E120_SRC_YC,[d2,d3,a2,a3],44
    ret  [],4
.global _fw_flush
_fw_flush:                           /* interrupts off around it, as the stock callers do: it switches the cache off and then empties
                                    it, so what an interrupt or another task stores meanwhile would be lost or overwritten */
    add  -8,sp
    clr  d0
    call E120_IRQ_LOCK,[d2],8
    mov  d0,(4,sp)
    call E120_FLUSH,[d2],8
    mov  (4,sp),d0
    call E120_IRQ_UNLOCK,[d2],8
    ret  [],8

/* void fw_sleep(ms): the camera's other tasks run */
.global _fw_sleep
_fw_sleep:
    add  -4,sp
    call E120_TASK_SLEEP,[d2],8
    ret  [],4

/* int fw_post(request, core): the stock way to run a function on another processor; that function gets the request in a0 */
.global _fw_post
_fw_post:
    add  -4,sp
    mov  d0,a1
    mov  fx_help_entry,a0
    mov  d1,d0
    call E120_CPUCALL,[d2,d3,a2,a3],40
    ret  [],4
fx_help_entry:
    add  -16,sp
    mov  a0,d0
    calls _fx_help
    ret  [],16

/* void fx_row(u32 *p, u32 *end, const u16 *step, const int *noise) */
.global _fx_row
_fx_row:
    mov  (12,sp),a0
    mov  (16,sp),a1
    movm [d2,a2,a3],(sp)
    mov  a1,a2                   /* noise */
    mov  a0,a1                   /* step */
    mov  d0,a0
    mov  d1,a3
1:  mov  (a0),d0
    mov  d0,d1
    extbu d1
    add  d1,d1
    movhu (d1,a1),d1
    mov  d0,d2
    lsr  16,d2
    extbu d2
    add  d2,d2
    movhu (d2,a1),d2
    cmp  d1,d2
    bcc  2f
    mov  d2,d1
2:  mov  (d1,a2),d1
    add  d1,d0
    mov  d0,(a0)
    inc4 a0
    inc4 a2
    cmp  a3,a0
    bne  1b
    ret  [d2,a2,a3],12

/* void fx_glow(u32 *p, u32 *end, struct glow *g): for each pair with the strength v >> 6:
 * Y += (255 - Y) * strength * y >> 16, and Cb, Cr by the first pixel's share of cb, cr, kept within 0..255 */
.global _fx_glow
_fx_glow:
    mov  (12,sp),a0
    movm [d2,d3,a2,a3],(sp)
    add  -16,sp
    mov  d1,(12,sp)
    mov  a0,a2
    mov  (a2),a1                 /* v */
    mov  (4,a2),a3               /* step */
    mov  (12,a2),d1
    mov  d1,(4,sp)
    mov  (16,a2),d1
    mov  d1,(8,sp)
    mov  (8,a2),a2               /* y */
    mov  d0,a0
1:  mov  a1,d3
    asr  6,d3
    add  a3,a1
    mov  a2,d1
    mul  d3,d1
    movbu (a0),d0
    mov  255,d2
    sub  d0,d2
    mul  d2,d3
    mul  d1,d2
    asr  16,d2
    add  d2,d0
    movbu d0,(a0)
    movbu (2,a0),d0
    mov  255,d2
    sub  d0,d2
    mul  d1,d2
    asr  16,d2
    add  d2,d0
    movbu d0,(2,a0)
    mov  (4,sp),d0
    mul  d3,d0
    asr  16,d0
    movbu (1,a0),d1
    add  d0,d1
    cmp  256,d1
    bcs  2f
    asr  31,d1
    not  d1
2:  movbu d1,(1,a0)
    mov  (8,sp),d0
    mul  d3,d0
    asr  16,d0
    movbu (3,a0),d1
    add  d0,d1
    cmp  256,d1
    bcs  2f
    asr  31,d1
    not  d1
2:  movbu d1,(3,a0)
    inc4 a0
    mov  (12,sp),d0
    cmp  d0,a0
    bcs  1b
    add  16,sp
    ret  [d2,d3,a2,a3],16

/* u32 fx_sum(const u32 *p, const u32 *end): the sum of the first bytes of the words */
.global _fx_sum
_fx_sum:
    mov  d0,a0
    mov  d1,a1
    clr  d0
1:  movbu (a0),d1
    add  d1,d0
    inc4 a0
    cmp  a1,a0
    bcs  1b
    ret  [],0

/* void fx_bloom, fx_clarity(u32 *p, const struct soft *g): glow and clarity over whole strips, at least one, see still_fx.c. Four
 * pairs a turn: every strip has a multiple of four. In clarity the two pixels of a pair take turns, so nothing waits for the
 * load just before it; glow leaves out writes that change nothing. */
.global _fx_bloom
_fx_bloom:
    movm [d2,d3,a2,a3],(sp)
    add  -24,sp
    mov  d0,a0
    mov  d1,a1
    mov  (a1),d0
    mov  d0,(20,sp)              /* at */
    mov  (4,a1),d0
    mov  d0,(8,sp)               /* strips to go */
    mov  (8,a1),d0
    mov  d0,(12,sp)              /* bytes */
    mov  (12,a1),d0
    mov  d0,(16,sp)              /* shift */
    mov  (16,a1),a2              /* own */
    mov  (20,a1),a3              /* limit */
1:  mov  (20,sp),a1
    mov  (a1),d3                 /* v */
    inc4 a1
    mov  a1,(20,sp)
    mov  (a1),d1
    sub  d3,d1
    mov  (16,sp),d0
    asr  d0,d1
    mov  d1,(4,sp)               /* its change for two pairs */
    mov  (12,sp),d0
    add  a0,d0
    mov  d0,a1
2:
    mov  d3,d2
    asr  16,d2
    mov  (4,sp),d0
    add  d0,d3
    movbu (a0),d0
    movbu (d0,a2),d1
    add  d2,d1
    cmp  d0,d1
    bls  3f
    movbu d1,(a0)
3:
    movbu (2,a0),d0
    movbu (d0,a2),d1
    add  d2,d1
    cmp  d0,d1
    bls  3f
    movbu d1,(2,a0)
3:
    movbu (4,a0),d0
    movbu (d0,a2),d1
    add  d2,d1
    cmp  d0,d1
    bls  3f
    movbu d1,(4,a0)
3:
    movbu (6,a0),d0
    movbu (d0,a2),d1
    add  d2,d1
    cmp  d0,d1
    bls  3f
    movbu d1,(6,a0)
3:
    mov  d3,d2
    asr  16,d2
    mov  (4,sp),d0
    add  d0,d3
    movbu (8,a0),d0
    movbu (d0,a2),d1
    add  d2,d1
    cmp  d0,d1
    bls  3f
    movbu d1,(8,a0)
3:
    movbu (10,a0),d0
    movbu (d0,a2),d1
    add  d2,d1
    cmp  d0,d1
    bls  3f
    movbu d1,(10,a0)
3:
    movbu (12,a0),d0
    movbu (d0,a2),d1
    add  d2,d1
    cmp  d0,d1
    bls  3f
    movbu d1,(12,a0)
3:
    movbu (14,a0),d0
    movbu (d0,a2),d1
    add  d2,d1
    cmp  d0,d1
    bls  3f
    movbu d1,(14,a0)
3:
    add  16,a0
    cmp  a1,a0
    bcs  2b
    mov  (8,sp),d0
    add  -1,d0
    mov  d0,(8,sp)
    cmp  0,d0
    bne  1b
    add  24,sp
    ret  [d2,d3,a2,a3],16

.global _fx_clarity
_fx_clarity:
    movm [d2,d3,a2,a3],(sp)
    add  -24,sp
    mov  d0,a0
    mov  d1,a1
    mov  (a1),d0
    mov  d0,(20,sp)              /* at */
    mov  (4,a1),d0
    mov  d0,(8,sp)               /* strips to go */
    mov  (8,a1),d0
    mov  d0,(12,sp)              /* bytes */
    mov  (12,a1),d0
    mov  d0,(16,sp)              /* shift */
    mov  (16,a1),a2              /* own */
    mov  (20,a1),a3              /* limit */
1:  mov  (20,sp),a1
    mov  (a1),d3                 /* v */
    inc4 a1
    mov  a1,(20,sp)
    mov  (a1),d1
    sub  d3,d1
    mov  (16,sp),d0
    asr  d0,d1
    mov  d1,(4,sp)               /* its change for two pairs */
    mov  (12,sp),d0
    add  a0,d0
    mov  d0,a1
2:
    mov  d3,d2
    asr  16,d2
    mov  (4,sp),d0
    add  d0,d3
    movbu (a0),d0
    movbu (2,a0),d1
    add  d0,d0
    add  d1,d1
    movhu (d0,a2),d0
    movhu (d1,a2),d1
    add  d2,d0
    add  d2,d1
    movbu (d0,a3),d0
    movbu (d1,a3),d1
    movbu d0,(a0)
    movbu d1,(2,a0)
    movbu (4,a0),d0
    movbu (6,a0),d1
    add  d0,d0
    add  d1,d1
    movhu (d0,a2),d0
    movhu (d1,a2),d1
    add  d2,d0
    add  d2,d1
    movbu (d0,a3),d0
    movbu (d1,a3),d1
    movbu d0,(4,a0)
    movbu d1,(6,a0)
    mov  d3,d2
    asr  16,d2
    mov  (4,sp),d0
    add  d0,d3
    movbu (8,a0),d0
    movbu (10,a0),d1
    add  d0,d0
    add  d1,d1
    movhu (d0,a2),d0
    movhu (d1,a2),d1
    add  d2,d0
    add  d2,d1
    movbu (d0,a3),d0
    movbu (d1,a3),d1
    movbu d0,(8,a0)
    movbu d1,(10,a0)
    movbu (12,a0),d0
    movbu (14,a0),d1
    add  d0,d0
    add  d1,d1
    movhu (d0,a2),d0
    movhu (d1,a2),d1
    add  d2,d0
    add  d2,d1
    movbu (d0,a3),d0
    movbu (d1,a3),d1
    movbu d0,(12,a0)
    movbu d1,(14,a0)
    add  16,a0
    cmp  a1,a0
    bcs  2b
    mov  (8,sp),d0
    add  -1,d0
    mov  d0,(8,sp)
    cmp  0,d0
    bne  1b
    add  24,sp
    ret  [d2,d3,a2,a3],16
