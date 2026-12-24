/* feature_movie_s2 - in Video mode with "Shutter records", a half-press of the shutter button focuses.
 *
 * With setting 793 = 1 the stock firmware gives the camera only the full press, as its movie key, and does nothing with a
 * half-press. In that mode the REC button is "Off", and the stock firmware makes a button that is Off lock the focus (function 9,
 * AFL) in Video. Here a half-press takes the same way: its two events become the REC button's.
 *
 * ms_event: takes the place of the event routine of the shooting screens in its table. a0 = the screens' state machine, its
 * state at (76,a0); a1 = the event, its code at (a1) and the button's own code at (4,a1); d0 = the code again.
 * ms_func: in the routine that looks up a button's function; d0 = d3 = the button's code. While a
 * half-press is down the REC codes mean function 9, whatever the REC row of the menu says; REC's "let go" code still does after
 * that, until the real REC button is used, because the stock code asks for it once more when the lock ends.
 * A full press after that becomes "let go" for the screens; the camera gets it apart from this, as its movie key. The camera's
 * "movie started" events must find the screens in live view: they do not know them while a focus lock is held, and then stay out of
 * the recording state for the whole movie (test build D).
 * HALF: 0 = no, 1 = half-press is down and was turned into REC, 2 = let go again. */

    .text
    .global _start
    .global ms_event
    .global ms_func
_start:
ms_event:
    cmp   0x01000002,d0             /* half-press */
    beq   1f
    cmp   0x01000003,d0             /* half-press let go */
    beq   3f
    cmp   0x01000004,d0             /* full press: ends the half-press, as letting go does */
    beq   3f
    cmp   0x0100006f,d0             /* the first event of the real REC button */
    bne   9f
    clr   d1
    movbu d1,(HALF)
9:  jmp   EVENT

1:  mov   (76,a0),d1
    cmp   LIVE_VIEW,d1
    bne   9b
    movm  [d2,d3,a2,a3],(sp)
    add   -16,sp
    mov   a0,(8,sp)
    mov   a1,(12,sp)
    mov   44,d0                     /* 1 = Video */
    call  SETTING,[d2,a2],24
    cmp   1,d0
    bne   2f
    mov   793,d0
    call  SETTING,[d2,a2],24
    cmp   1,d0
    bne   2f
    call  NOT_NOW,[d2],12           /* the stock check that also keeps the keys as they are */
    cmp   0,d0
    bne   2f
    mov   1,d0
    movbu d0,(HALF)
    mov   (8,sp),a0
    mov   (12,sp),a1
    mov   0x01000022,d1
    mov   d1,(4,a1)
    mov   0x0100002e,d0
    mov   d0,(a1)
    bra   4f
2:  mov   (8,sp),a0
    mov   (12,sp),a1
    mov   0x01000002,d0
4:  add   16,sp
    movm  (sp),[d2,d3,a2,a3]
    jmp   EVENT

3:  movbu (HALF),d1
    cmp   1,d1
    bne   9b
    mov   2,d1
    movbu d1,(HALF)
    mov   0x01000023,d1
    mov   d1,(4,a1)
    mov   0x0100002f,d0
    mov   d0,(a1)
    jmp   EVENT

ms_func:
    movbu (HALF),d1
    cmp   0,d1
    beq   1f
    cmp   0x01000023,d0
    beq   2f
    cmp   1,d1
    bne   1f
    cmp   0x01000022,d0
    beq   2f
1:  call  FUNC_1,[d2,d3],12
    jmp   FUNC_RESUME
2:  mov   9,d2
    jmp   FUNC_DONE
