/* feature_screenshot - the hook in the camera's key events and the calls that shot.c makes. */

/* In the boot1 cave: shot.c is in the gap after section 4, and without its signature word the camera did not load that far.
 * 0x6018052b: d0 = event, d1 = parameter, a0 = flag; the stock call posts the event. */
.section .stubs,"ax"
.global sh_hook
sh_hook:
    mov  (SH_SIGN_AT),a1
    cmp  SH_SIGN,a1
    bne  1f
    add  -24,sp
    mov  d0,(12,sp)
    mov  d1,(16,sp)
    mov  a0,(20,sp)
    mov  _shot_key,a0
    calls (a0)
    mov  d0,a1
    mov  (12,sp),d0
    mov  (16,sp),d1
    mov  (20,sp),a0
    add  24,sp
    cmp  0,a1
    bne  2f
1:  call E120_EVENT_POST,[d2,d3,a2],16
2:  jmp  E120_EVENT_RESUME

.text
.global _fw_open
_fw_open:
    mov  d0,a0
    mov  d1,a1
    add  -4,sp
    call E120_FOPEN,[],4
    mov  a0,d0
    ret  [],4
.global _fw_close
_fw_close:
    mov  d0,a0
    add  -4,sp
    call E120_FCLOSE,[d2,a2,a3],16
    ret  [],4
.global _fw_write
_fw_write:                          /* buf, bytes, file */
    mov  d0,a0
    mov  (12,sp),a1
    mov  1,d0
    add  -4,sp
    call E120_FWRITE,[d2,d3,a2,a3],24
    ret  [],4
.global _fw_remove
_fw_remove:
    mov  d0,a0
    add  -4,sp
    call E120_FREMOVE,[d2,a2,a3],24
    ret  [],4
.global _fw_mounted
_fw_mounted:                        /* 0x100 = file system there, 0x4000 = still being read */
    clr  d0
    add  -4,sp
    call E120_MEDIA_STATUS,[d2,a2],12
    and  0x4100,d0
    cmp  0x100,d0
    beq  1f
    clr  d0
1:  ret  [],4
.global _fw_key
_fw_key:
    add  -4,sp
    call E120_KEY_STATE,[d2,d3,a2],24
    ret  [],4
.global _fw_malloc
_fw_malloc:
    add  -4,sp
    call E120_MALLOC,[],4
    mov  a0,d0
    ret  [],4
.global _fw_flush
_fw_flush:                          /* as the stock callers do it: interrupts off around it */
    add  -8,sp
    clr  d0
    call E120_IRQ_LOCK,[d2],8
    mov  d0,(4,sp)
    call E120_DCACHE_FLUSH,[d2],8
    mov  (4,sp),d0
    call E120_IRQ_UNLOCK,[d2],8
    ret  [],8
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
.global _fw_task
_fw_task:                           /* stack, its size; name, entry, create and start, no argument, priority 55 */
    mov  d0,a0
    add  -16,sp
    mov  a0,(12,sp)
    mov  d1,(8,sp)
    mov  55,d0
    mov  d0,(4,sp)
    mov  sh_name,a0
    mov  sh_entry,a1
    mov  2,d0
    clr  d1
    call E120_TASK_CREATE,[d2,d3,a2,a3],52
    ret  [],16
.global sh_entry
sh_entry:
    add  -12,sp
    call _shot_task,[],0
1:  bra  1b
.global _fw_block_get
_fw_block_get:                      /* picture pool 0 */
    mov  d0,a0
    clr  d0
    add  -4,sp
    call E120_BLOCK_GET,[d2,d3,a2,a3],40
    ret  [],4
.global _fw_block_at
_fw_block_at:
    add  -4,sp
    call E120_BLOCK_AT,[d2,d3,a2,a3],40
    ret  [],4
.global _fw_block_free
_fw_block_free:
    add  -4,sp
    call E120_BLOCK_FREE,[],4
    ret  [],4
    .balign 4
sh_name:
    .asciz "CADSHOT"
