/* feature_look_page - adapters between the stock menu code and look_page.c. The menu enters both with "calls". */

.text
/* one entry per ART slot, 4 bytes each: a0 = page object, a1 = where the group goes, d0 = where the page state goes */
.global lp_choose_cb
lp_choose_cb:
.set n,0
.rept 14
    mov  n,d1
    bra  go_choose
.set n,n+1
.endr
go_choose:
    add  -16,sp
    mov  d0,(12,sp)
    mov  d1,d0
    mov  a1,d1
    calls _lp_choose
    ret  [],16

/* RIGHT or OK on the setting n, 4 bytes each */
.global lp_open_cb
lp_open_cb:
.set n,0
.rept 11
    mov  n,d0
    bra  go_open
.set n,n+1
.endr
go_open:
    add  -16,sp
    calls _lp_open
    ret  [],16

/* OK on the value n, 4 bytes each */
.global lp_pick_cb
lp_pick_cb:
.set n,0
.rept 11
    mov  n,d0
    bra  go_pick
.set n,n+1
.endr
go_pick:
    add  -16,sp
    calls _lp_pick
    ret  [],16

/* The stock page lookup did not find the page id in d3 (jumped to from 0x60a5dc00). Ours: go on as after a hit, which leaves the
   record's address in (16,sp) and where (8,sp) points. Others: the stock way out. */
.global lp_page_missed
lp_page_missed:
    mov  VALUE_PAGE_ID,d0
    cmp  d0,d3
    bne  not_ours
    mov  (VALUES_PTR),d0
    mov  (8,sp),a0
    mov  d0,(a0)
    mov  d0,(16,sp)
    jmp  PAGE_FOUND
not_ours:
    jmp  PAGE_NONE
