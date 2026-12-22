/* feature_lens_info - adapters between the stock calling convention (first pointer in a0) and lens_info.c (d0, d1).
 * Stock code enters every li_*_cb with "calls": return address at (0,sp), nothing reserved above it, so each adapter makes
 * its own 16-byte frame before it calls the C function. */

.text
.global li_open_cb
li_open_cb:
    add  -16,sp
    calls _li_open
    ret  [],16

/* one entry per lens row, 4 bytes each: patch.py points row n at li_sel_cb + 4*n and li_edit_cb + 4*n */
.macro entries common
.set n,0
.rept 10
    mov  n,d0
    bra  \common
.set n,n+1
.endr
.endm
.global li_sel_cb
li_sel_cb:
    entries go_select
go_select:
    add  -16,sp
    calls _li_select
    ret  [],16
.global li_edit_cb
li_edit_cb:
    entries go_edit
go_edit:
    add  -16,sp
    calls _li_edit
    ret  [],16
.global li_field_cb
li_field_cb:
.set n,0
.rept 4
    mov  n,d0
    bra  go_field
.set n,n+1
.endr
go_field:
    add  -16,sp
    calls _li_field
    ret  [],16

.global li_kb_load_cb
li_kb_load_cb:
    mov  a0,d0
    add  -16,sp
    calls _li_kb_load
    ret  [],16
.global li_kb_done_cb
li_kb_done_cb:
    mov  a0,d0
    add  -16,sp
    calls _li_kb_done
    ret  [],16

/* u32 fw_lock(void), void fw_unlock(u32) */
.global _fw_lock
_fw_lock:
    add  -4,sp
    mov  1,d0
    call E120_IRQ_LOCK,[d2],8
    ret  [],4
.global _fw_unlock
_fw_unlock:
    add  -4,sp
    call E120_IRQ_UNLOCK,[d2],8
    ret  [],4

/* number screen, menu side: a0 = controller, d0 = key, d1 = dial steps */
.macro arrow name,turns,forward
.global \name
\name:
    mov  \turns,d0
    mov  \forward,d1
    bra  go_arrow
.endm
    arrow _li_up_cb,1,1
    arrow _li_down_cb,1,0
    arrow _li_left_cb,0,0
    arrow _li_right_cb,0,1
go_arrow:
    add  -16,sp
    calls _li_arrow
    ret  [],16
.global _li_main_cb
_li_main_cb:
    clr  d0
    bra  go_dial
.global _li_sub_cb
_li_sub_cb:
    mov  1,d0
go_dial:
    add  -16,sp
    calls _li_dial
    ret  [],16
.global _li_wheel_key_cb
_li_wheel_key_cb:
    add  -16,sp
    calls _li_wheel_key
    ret  [],16

/* stock hooks with the object in a0 (and a second pointer in a1) */
.macro hook name,fn
.global \name
\name:
    mov  a0,d0
    mov  a1,d1
    add  -16,sp
    calls \fn
    ret  [],16
.endm
    hook li_wheel_open_cb,_li_wheel_open
    hook li_wheel_draw_cb,_li_wheel_draw
    hook li_wheel_create_cb,_li_wheel_create
    hook li_wheel_first_cb,_li_wheel_first
    hook li_wheel_update_cb,_li_wheel_update

/* the stock screen code, as its own callers call it (register lists and frame sizes are part of each entry's convention) */
.macro stock name
.global \name
\name:
    mov  d0,a0
    add  -4,sp
.endm
    stock _fw_create                /* (desc, group): d0 = the record's type, a1 = record, d1 = group */
    mov  a0,a1
    movhu (a1),d0
    call E120_UI_CREATE,[d2,a2,a3],24
    ret  [],4
    stock _fw_root
    call E120_UI_ROOT,[],0
    ret  [],4
    stock _fw_add
    mov  d1,a1
    call E120_UI_ADD,[a2],8
    ret  [],4
    stock _fw_show
    mov  d1,d0
    call E120_UI_SHOW,[d2,d3,a2],16
    ret  [],4
    stock _fw_text
    mov  d1,a1
    call E120_UI_TEXT,[d2,d3,a2,a3],24
    ret  [],4
    stock _fw_title
    call E120_UI_TITLE,[d2,a2,a3],16
    ret  [],4
    stock _fw_publish
    mov  d1,a1
    mov  E120_WHEEL_DATA,d0
    mov  E120_WHEEL_DATA_SIZE,d1
    call E120_UI_PUBLISH,[d2,a2],16
    ret  [],4
    stock _fw_fetch
    mov  E120_WHEEL_DATA,d0
    mov  E120_WHEEL_DATA_SIZE,d1
    call E120_UI_FETCH,[],4
    exth d0
    ret  [],4
    stock _fw_is_wheel_data
    mov  E120_WHEEL_DATA,d0
    call E120_UI_IS_DATA,[d2,a2],12
    exth d0
    ret  [],4
    stock _fw_first_drawn
    call E120_UI_FIRST_DRAWN,[d2,d3,a2,a3],20
    ret  [],4
    stock _fw_paint
    mov  E120_WHEEL_SCREEN,d0
    mov  1,d1
    call E120_UI_PAINT,[d2,d3,a2,a3],80
    ret  [],4

/* u32 fw_method(obj, offset, arg): the object's method at that offset of its table, with arg in a1 */
.global _fw_method
_fw_method:
    movm [a2],(sp)
    add  -16,sp
    mov  d0,a0
    mov  (a0),a2
    add  d1,a2
    mov  (a2),a2
    mov  (32,sp),a1
    calls (a2)
    ret  [a2],20

/* u32 fw_setting(id): a value of the camera's settings */
.global _fw_setting
_fw_setting:
    movm [d2,a2],(sp)
    add  -16,sp
    mov  d0,d2
    call E120_SETTINGS,[],4
    mov  (a0),a2
    mov  (8,a2),a2
    mov  sp,a1
    add  12,a1
    mov  d2,d0
    calls (a2)
    mov  (12,sp),d0
    ret  [d2,a2],24

/* The camera's EXIF writer (a0 = record, a1 = output) is entered here instead, from the gate in patch.py, with the frame its
 * caller made: "call ...,[d2,d3,a2,a3],40". The frame has room for our two values and the writer starts with it unchanged. */
.global li_exif_hook
li_exif_hook:
    mov  a0,(12,sp)
    mov  a1,(16,sp)
    mov  a0,d0
    calls _li_exif
    mov  (12,sp),a0
    mov  (16,sp),a1
    jmp  E120_EXIF_WRITE
