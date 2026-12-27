/* feature_precap - adapters between the stock calling convention (first pointers in a0, a1) and precap.c (d0, d1), and the sign.
 * Register lists and frames of the stock calls: fovea's sdk/arch/em10ii/firmware.toml (MIT). A stock "call" needs one free word
 * at (0,sp) for the return address. */

.text
/* --- entries for the three table words, the task and the button: all entered with "calls" --- */
.macro entry name,fn
.global \name
\name:
    add   -16,sp
    mov   a0,d0
    calls \fn
    ret   [],16
.endm
    entry _seq_frame_done_cb,_precap_frame_done
    entry _seq_take_fail_cb,_precap_take_fail
    entry _seq_take_end_cb,_precap_take_end

pc_task:                             /* the kernel leaves nothing free above the return address; precap_main never returns */
    add   -16,sp
    calls _precap_main
1:  mov   1000,d0
    calls _fovea_task_sleep
    bra   1b

/* --- the stock routines of the table words --- */
.macro stock name,at
.global \name
\name:
    add   -16,sp
    mov   d0,a0
    calls \at
    ret   [],16
.endm
    stock _fw_orig_seq_frame_done,SEQ_FRAME_DONE
    stock _fw_orig_seq_take_fail,SEQ_TAKE_FAIL
    stock _fw_orig_seq_take_end,SEQ_TAKE_END

/* --- stock routines --- */
.global _fw_psw_get
_fw_psw_get:
    add   -4,sp
    call  PSW_GET,[],0
    ret   [],4
.global _fw_irq_disable_all
_fw_irq_disable_all:
    add   -4,sp
    call  IRQ_OFF,[],0
    ret   [],4
.global _fw_irq_mask_restore
_fw_irq_mask_restore:
    add   -4,sp
    call  IRQ_RESTORE,[],0
    ret   [],4

.global _fovea_dcache_flush
_fovea_dcache_flush:                 /* interrupts off around it, as in feature_still_fx */
    add   -8,sp
    clr   d0
    call  CACHE_LOCK,[d2],8
    mov   d0,(4,sp)
    call  DCACHE_FLUSH,[d2],8
    mov   (4,sp),d0
    call  CACHE_UNLOCK,[d2],8
    ret   [],8

.global _fw_malloc
_fw_malloc:
    add   -4,sp
    call  MALLOC,[],4
    mov   a0,d0
    ret   [],4
.global _fw_free
_fw_free:
    add   -4,sp
    mov   d0,a0
    call  FREE,[],4
    ret   [],4
.global _fovea_task_sleep
_fovea_task_sleep:
    add   -4,sp
    call  TASK_SLEEP,[d2],8
    ret   [],4

/* int fw_precap_task(void *stack, u32 stack_size, u32 priority): OlyTaskCreate(name, entry, 2 = create and start, 0, priority,
   stack size, stack) */
.global _fw_precap_task
_fw_precap_task:
    mov   (12,sp),a0
    add   -16,sp
    mov   a0,(4,sp)
    mov   d1,(8,sp)
    mov   d0,(12,sp)
    mov   TASK_NAME,a0
    mov   pc_task,a1
    mov   2,d0
    clr   d1
    call  TASK_CREATE,[d2,d3,a2,a3],52
    ret   [],16

.global _fw_ui_key_inject_level
_fw_ui_key_inject_level:
    add   -4,sp
    call  KEY_INJECT,[d2,d3,a2,a3],36
    ret   [],4
.global _fw_seq_discard_frame
_fw_seq_discard_frame:               /* (seq, dec, keep): dec in d0, keep in d1 */
    mov   (12,sp),a1
    add   -4,sp
    mov   d0,a0
    mov   d1,d0
    mov   a1,d1
    call  SEQ_DISCARD,[d2,a2],12
    ret   [],4
.global _fw_seq_record_frame
_fw_seq_record_frame:
    add   -4,sp
    mov   d0,a0
    call  SEQ_RECORD,[d2,d3,a2,a3],60
    ret   [],4
.global _fw_seq_end_paint_black
_fw_seq_end_paint_black:
    add   -4,sp
    mov   d0,a0
    call  SEQ_PAINT_BLACK,[a2],20
    ret   [],4

.global _fw_rec_plan
_fw_rec_plan:                        /* the camera divides its photo memory again, as after a change of a setting */
    add   -4,sp
    call  REC_PLAN,[],4
    ret   [],4

.global _fw_take_free
_fw_take_free:
    add   -4,sp
    call  TAKE_FREE,[d2,d3,a2],16
    exthu d0
    ret   [],4

/* --- the sign, one more image item on the live view information panel, in the way of feature_lens_corr/sign.s. All of it runs in
 * the GUI task. feature_lens_corr owns the panel's two table words and comes here instead of the stock routines; PANEL_CREATE and
 * PANEL_DESTROY are the next ones, stock or another module's. --- */
    .equ APP_PANEL, 0x19c            /* app: the panel on screen */
    .equ APP_RECTS, 0x4c             /* app: places per item, the place in use */
    .equ APP_RECT,  0x4e
    .equ VT_ATTACH, 0x94

/* a0 = panel; d0 = the stock answer */
.global pc_panel_create
pc_panel_create:
    movm  [d2,d3,a2,a3],(sp)
    add   -16,sp
    mov   a0,d2
    calls PANEL_CREATE
    mov   d0,d3
    calls _pc_notice
    mov   d3,d0
    exth  d0
    cmp   0,d0
    beq   9f
    mov   (GUI_APP),a0
    movhu (APP_RECTS,a0),d0
    cmp   2,d0                       /* the item has two places, as the stock ones */
    bhi   9f
    movhu (APP_RECT,a0),d0
    cmp   1,d0
    bhi   9f
    mov   0x8003,d0
    mov   d2,d1
    mov   ITEM,a1
    call  WIDGET_CREATE,[d2,a2,a3],24
    cmp   0,a0
    beq   9f
    mov   a0,a3
    mov   d2,a0
    mov   a3,a1
    call  APPEND,[a2],8
    cmp   0,d0
    beq   9f
    mov   (a3),a2
    mov   (VT_ATTACH,a2),a2
    mov   a3,a0
    mov   d2,a1
    calls (a2)
    mov   a3,(SIGN_ITEM)
    mov   d2,(SIGN_PANEL)
    mov   a3,a0
    call  pc_show,[],16
9:  mov   d3,d0
    ret   [d2,d3,a2,a3],32

/* the item goes with its panel. A new panel is made before the old one is destroyed */
.global pc_panel_destroy
pc_panel_destroy:
    mov   (SIGN_PANEL),d0
    mov   a0,d1
    cmp   d0,d1
    bne   1f
    clr   d0
    mov   d0,(SIGN_PANEL)
1:  jmp   PANEL_DESTROY

/* the sign, if its panel is the one on screen. Entered with "call pc_changed,[],8" */
pc_changed:
    mov   (SIGN_PANEL),d0
    cmp   0,d0
    beq   8f
    mov   (GUI_APP),a0
    mov   (APP_PANEL,a0),d1
    cmp   d0,d1
    bne   8f
    mov   (SIGN_ITEM),a0
    bra   9f
8:  mov   0,a0
9:  call  pc_show,[],16
    ret   [],8

/* the panel's message entry: a0 = panel, d0 = code. PC_EVENT comes from the task when the sign has to change */
.global pc_panel_message
pc_panel_message:
    cmp   0x7e48,d0
    beq   1f
    movm  [d2,d3],(sp)               /* any other message may follow a change of the drive mode */
    add   -20,sp
    mov   a0,(8,sp)
    mov   a1,(12,sp)
    mov   d0,(16,sp)
    mov   d1,d2
    calls _pc_notice
    mov   d2,d1
    mov   (8,sp),a0
    mov   (12,sp),a1
    mov   (16,sp),d0
    add   20,sp
    movm  (sp),[d2,d3]
    jmp   STOCK_MESSAGE
1:  add   -4,sp
    call  pc_changed,[],8
    clr   d0
    ret   [],4

.global _fw_post
_fw_post:
    add   -4,sp
    call  GUI_POST,[a2],64
    ret   [],4

/* a0 = the item, or 0. Entered with "call pc_show,[],16" */
pc_show:
    mov   a0,(12,sp)
    mov   a0,d0
    calls _pc_sign
    mov   (12,sp),a0
    cmp   0,a0
    beq   9f
    asl2  d0
    add   HANDLES,d0
    mov   d0,a1
    mov   (a1),a1
    clr   d0
    call  SET_HANDLE,[d2,d3,a2,a3],24
9:  ret   [],16

/* the end of the camera's look-up of a text: d2 = its number, a0 = the table of texts, d2 of the caller on the stack */
.global pc_text
pc_text:
    exthu d2
    cmp   NAME_ID,d2
    beq   1f
    asl2  d2
    mov   (d2,a0),a0
    ret   [d2],8
1:  mov   NAME_TEXT,a0
    ret   [d2],8
