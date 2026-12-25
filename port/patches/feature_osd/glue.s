/* feature_osd - adapters between the stock calling convention (first pointer in a0) and osd.c (d0, d1). Register lists and frame
 * sizes are part of each stock function's convention: its callers use the same ones. */

    .text
.macro stock name, frame=4
.global \name
\name:
    mov  d0,a0
    add  -\frame,sp
.endm

/* int fw_task_create(void *stack, u32 size): 2 = create and start; 55 = the lowest priority the camera shares out evenly */
.global _fw_task_create
_fw_task_create:
    add  -20,sp
    mov  d0,(12,sp)
    mov  d1,(8,sp)
    mov  55,d0
    movhu d0,(4,sp)
    mov  task_name,a0
    mov  task_entry,a1
    mov  2,d0
    clr  d1
    call E120_TASK_CREATE,[d2,d3,a2,a3],52
    ret  [],20
task_entry:
    add  -12,sp
    calls _osd_main
1:  mov  -1,d0                      /* it does not return */
    call E120_TASK_WAIT,[d2,d3,a2,a3],20
    bra  1b
task_name:
    .asciz "CADOSD"
    .p2align 2

/* void fw_sleep(ms), void fw_wait(ms): the time, -1 = for good, or until fw_wake(task) */
.global _fw_sleep
_fw_sleep:
    add  -4,sp
    call E120_TASK_SLEEP,[d2],8
    ret  [],4
.global _fw_wait
_fw_wait:
    add  -4,sp
    call E120_TASK_WAIT,[d2,d3,a2,a3],20
    ret  [],4
.global _fw_wake
_fw_wake:
    add  -4,sp
    call E120_TASK_WAKE,[d2,d3],12
    ret  [],4

.global _fw_flush
_fw_flush:                          /* interrupts off around it, as the stock callers do */
    add  -8,sp
    clr  d0
    call E120_IRQ_LOCK,[d2],8
    mov  d0,(4,sp)
    call E120_FLUSH,[d2],8
    mov  (4,sp),d0
    call E120_IRQ_UNLOCK,[d2],8
    ret  [],8

.global _fw_post
_fw_post:
    add  -4,sp
    call E120_GUI_POST,[a2],64
    ret  [],4
.global _fw_focal
_fw_focal:
    add  -4,sp
    call E120_FOCAL,[],4
    exthu d0
    ret  [],4
    stock _fw_cam_request
    call E120_CAM_REQUEST,[d2,d3,a2],28
    exthu d0
    ret  [],4

/* the camera's screen toolkit, only from its own task */
.global _fw_widget                  /* (panel, record): a picture item */
_fw_widget:
    add  -4,sp
    mov  d1,a1
    mov  d0,d1
    mov  0x8003,d0
    mov  (E120_GUI_APP),a0
    call E120_WIDGET_CREATE,[d2,a2,a3],24
    mov  a0,d0
    ret  [],4
    stock _fw_append                /* (panel, item) */
    mov  d1,a1
    call E120_APPEND,[a2],8
    ret  [],4
.global _fw_attach                  /* (item, panel) */
_fw_attach:
    movm [a2],(sp)
    add  -4,sp
    mov  d0,a0
    mov  d1,a1
    mov  (a0),a2
    mov  (0x94,a2),a2
    calls (a2)
    ret  [a2],8
    stock _fw_image                 /* (item, handle) */
    mov  d1,a1
    clr  d0
    call E120_SET_HANDLE,[d2,d3,a2,a3],24
    ret  [],4

    stock _fw_visible               /* (item): 1 = shown */
    mov  (a0),a1
    mov  (80,a1),a1
    calls (a1)
    exthu d0
    ret  [],4

/* The camera's routine that shows, hides or changes the battery sign (a0 = panel, entered with call ...,[a2,a3],12) begins with a
 * jump to here: run it, then ours. */
.global osd_sign_hook
osd_sign_hook:
    add  -20,sp
    mov  a0,(16,sp)
    call sign_stock,[a2,a3],12
    mov  (16,sp),d0
    calls _osd_sign
    add  20,sp
    ret  [a2,a3],12
sign_stock:                         /* the instructions the jump replaced */
    mov  a0,a2
    mov  832,a3
    add  a2,a3
    jmp  SIGN_REST

/* The row in Custom Menu A. The stock menu draws a row's value and opens its list of values through the camera's settings object,
 * with the row id as the setting's number. The menu's calls for that object come here and get SETTINGS_PROXY: {entries, the real
 * object}. Its five entries answer for our row and pass every other number on. d0 = number, a0 = object; entered with calls. */
.global osd_settings
osd_settings:
    call E120_SETTINGS,[],4
    mov  a0,(SETTINGS_PROXY+4)
    mov  SETTINGS_PROXY,a0
    ret  [],4
.macro setting name, stock
.global \name
\name:
    cmp  ROW_ID,d0
    beq  1f
    mov  (4,a0),a0
    jmp  \stock
1:
.endm
    setting osd_set, E120_SETTING_SET           /* a1 = value */
    mov  a1,d0
    add  -16,sp
    calls _osd_choose
    clr  d0
    ret  [],16
    setting osd_get, E120_SETTING_GET           /* a1 = where to put it */
    movbu (_O),d0
    mov  d0,(a1)
    clr  d0
    retf [],0
    setting osd_count, E120_SETTING_COUNT       /* how many values */
    mov  2,d0
    retf [],0
    setting osd_value, E120_SETTING_VALUE       /* the value in place d1: Off 0, On 1 */
    mov  d1,d0
    retf [],0
    setting osd_allowed, E120_SETTING_ALLOWED   /* is value d1 allowed now */
    mov  1,d0
    retf [],0

/* the button function: entered with calls */
.global osd_btn
osd_btn:
    add  -16,sp
    calls _osd_button
    ret  [],16

/* the information panel's message entry: a0 = panel, d0 = code */
.global osd_panel_message
osd_panel_message:
    cmp  0x7e47,d0
    beq  1f
    jmp  STOCK_MESSAGE
1:  mov  a0,d0
    add  -16,sp
    calls _osd_message
    clr  d0
    ret  [],16
/* its destroy entry: a0 = panel */
.global osd_panel_destroy
osd_panel_destroy:
    add  -20,sp
    mov  a0,(16,sp)
    mov  d0,(12,sp)
    mov  a0,d0
    calls _osd_destroyed
    mov  (12,sp),d0
    mov  (16,sp),a0
    add  20,sp
    jmp  NEXT_DESTROY

/* the contrast driver's callbacks, in an interrupt: d1 = events */
.global _client_frame_cb
_client_frame_cb:
    mov  d1,d0
    add  -16,sp
    calls _client_frame
    ret  [],16
.global _client_done_cb
_client_done_cb:
    add  -16,sp
    calls _client_done
    ret  [],16
