/* E120 (OM-D E-M10 Mark II v1.4) SD Card LOOKS.BIN Loader & Opt-In Logger
 * Placed in boot1_cave (0x6005b7c0..0x6005fa00, Section 0).
 * Hooked from GUI_APP::OnMessage vtable slot 0x60BD88C0 (Section 4) -> sd_on_msg.
 *
 * Resident CAD_STATE block at 0xA005FF80 (uncached mirror of 0x6005FF80):
 *   +0x00 u32 p_ptr            malloc'd raw LOOKS.BIN buffer ('EP7B' ...), 0 if none
 *   +0x04 u8  sd_state         0=pending, 1=loaded OK, 0xff=missing/corrupt
 *   +0x05 u8  attempts         retry count (0..SD_TRIES)
 *   +0x06 u8  ver_loaded       3 or 4
 *   +0x07 u8  count_loaded     1..32
 *   +0x08 u32 apply_count      incremented on look application
 *   +0x0C u32 last_logged_ap   last apply_count written to CADLOG.TXT
 *   +0x10 u8  debug_state      0=unchecked, 1=DEBUG.TXT present, 2=DEBUG.TXT absent
 *   +0x11 u8  active_slot      0=stock, 1..32=active look
 *   +0x12 u8  active_flags     bit0=ir_swap, bit1=sharp_off, bit2=xpan, bit3=border
 *   +0x13 u8  rot_mode         portrait movie rotation flag
 *   +0x14 u16 log_count        number of CADLOG.TXT writes
 *   +0x16 u8  last_sig         last logged (attempts, sd_state) signature
 *   +0x17 u8  refresh          live view rebuilds still to do (feature_look_page sets it, feature_caduceus counts down)
 *   +0x18 u32 crash_pc         crash info mirror
 *   +0x1C u32 magic            'E120' (0x30323145)
 *   +0x20 char[17] active_name ASCII active look name, 16 letters and a zero
 *   +0x31 u8  ir_toggle        bit0 = the IR Swap button (feature_ir_swap)
 *   +0x32 char[14] ir_label    menu text of that button, "IR Swap (Off)" or "IR Swap (On)" (feature_ir_swap)
 */

.equ LB_MAGIC,  0x42375045    /* 'EP7B' */
.equ LB_HDR,    64
.equ LB_MIN,    128           /* v3 header + 1 look (64 + 64) */
.equ LB_MAX,    2624          /* v4 max: header + 32*(64+16) = 2624 */
.equ SD_TRIES,  16
.equ LG_SIZE,   96

.equ ST_PTR,        0x00
.equ ST_STATE,      0x04
.equ ST_ATTEMPTS,   0x05
.equ ST_VER,        0x06
.equ ST_COUNT,      0x07
.equ ST_APPLY,      0x08
.equ ST_LAST_AP,    0x0C
.equ ST_DEBUG,      0x10
.equ ST_SLOT,       0x11
.equ ST_FLAGS,      0x12
.equ ST_ROT,        0x13
.equ ST_LOG_CNT,    0x14
.equ ST_LOG_SIG,    0x16
.equ ST_CRASH_PC,   0x18
.equ ST_MAGIC,      0x1C
.equ ST_NAME,       0x20

.text
.global _start
.global sd_on_msg
.global sd_gate
.global looks_load
.global looks_check
.global debug_log

_start:
/* Vtable hook for GUI_APP::OnMessage(a0=app, d0=code, d1=p1, a1=p2).
 * Preserves a0,a1,d0,d1 across sd_gate and tail-jumps to stock 0x6096311B. */
sd_on_msg:
    add  -20,sp
    mov  a0,(4,sp)
    mov  a1,(8,sp)
    mov  d0,(12,sp)
    mov  d1,(16,sp)
    call sd_gate,[d2,d3,a2,a3],36
    mov  (4,sp),a0
    mov  (8,sp),a1
    mov  (12,sp),d0
    mov  (16,sp),d1
    add  20,sp
    jmp  E120_GUI_APP_ON_MSG

/* sd_gate(): entered from Section 4 vtable (Sections 1..4 already resident),
 * loads LOOKS.BIN and runs opt-in DEBUG.TXT -> CADLOG.TXT logger. */
sd_gate:
    mov  E120_CAD_STATE,a3
    mov  (ST_MAGIC,a3),d0
    cmp  E120_MAGIC,d0
    bne  gate_out

.if ENABLE_CRASH_LOG
    mov  0xa0000100,a0
    mov  (a0),d0
    cmp  0x48535243,d0
    bne  1f
    mov  a3,a0
    call crash_flush,[d2,d3,a2,a3],36
1:
.endif

    /* If already loaded or permanently failed AND logger disabled, exit fast */
    movbu (ST_STATE,a3),d0
    cmp  0,d0
    beq  try_load
    movbu (ST_DEBUG,a3),d0
    cmp  2,d0
    beq  gate_out
    cmp  1,d0
    bne  do_log

    /* Log enabled: only call debug_log if apply_count or state signature changed */
    mov  (ST_APPLY,a3),d0
    mov  (ST_LAST_AP,a3),d1
    cmp  d1,d0
    bne  do_log
    movhu (ST_LOG_CNT,a3),d0
    cmp  0,d0
    beq  do_log
    movbu (ST_ATTEMPTS,a3),d0
    asl  1,d0
    movbu (ST_STATE,a3),d1
    xor  d1,d0
    and  0xff,d0
    movbu (ST_LOG_SIG,a3),d1
    cmp  d1,d0
    beq  gate_out
    bra  do_log

try_load:
    movbu (ST_ATTEMPTS,a3),d1
    cmp  SD_TRIES,d1
    bcc  do_log
    inc  d1
    movbu d1,(ST_ATTEMPTS,a3)
    mov  a3,a0
    call looks_load,[d2,d3,a2,a3],36

do_log:
    mov  a3,a0
    call debug_log,[d2,d3,a2,a3],36

gate_out:
    ret  [d2,d3,a2,a3],36

/* looks_load(a0 = CAD_STATE) */
looks_load:
    add  -8,sp
    mov  a0,(4,sp)
    mov  0,a2
    mov  0,a3

    clr  d0
    mov  d0,(ST_PTR,a0)
    movbu d0,(ST_VER,a0)
    movbu d0,(ST_COUNT,a0)

    mov  path_looks,a0
    mov  mode_rb,a1
    call E120_FOPEN,[],4
    mov  a0,a3
    cmp  0,a3
    beq  lk_nofile

    /* Size = fseek(fp, 0, 1=END) + ftell(fp) */
    mov  a3,a0
    clr  d0
    mov  1,d1
    call E120_FSEEK,[d2,d3,a2,a3],20
    cmp  0,d0
    bne  lk_corrupt_close

    mov  a3,a0
    call E120_FTELL,[d2,a2,a3],16
    mov  d0,d3
    cmp  LB_MIN,d3
    bcs  lk_corrupt_close
    cmp  LB_MAX,d3
    bhi  lk_corrupt_close

    /* Rewind: fseek(fp, 0, 2=SET) */
    mov  a3,a0
    clr  d0
    mov  2,d1
    call E120_FSEEK,[d2,d3,a2,a3],20
    cmp  0,d0
    bne  lk_corrupt_close

    mov  d3,d0
    call E120_MALLOC,[],4
    mov  a0,a2
    cmp  0,a2
    beq  lk_close_retry

    /* fread(buf, 1, size, fp) */
    mov  a2,a0
    mov  1,d0
    mov  d3,d1
    mov  a3,a1
    call E120_FREAD,[d2,d3,a2,a3],24
    mov  d0,d2

    mov  a3,a0
    call E120_FCLOSE,[d2,a2,a3],16
    mov  0,a3

    cmp  d3,d2
    bne  lk_corrupt_free

    mov  a2,a0
    mov  d3,d0
    call looks_check,[d2,d3,a2,a3],24
    cmp  0,d0
    bne  lk_corrupt_free

    /* Valid LOOKS.BIN! Publish to CAD_STATE */
    mov  (4,sp),a0
    mov  a2,(ST_PTR,a0)
    movhu (4,a2),d0
    movbu d0,(ST_VER,a0)
    movhu (24,a2),d0
    movbu d0,(ST_COUNT,a0)
    mov  1,d0
    movbu d0,(ST_STATE,a0)
    add  8,sp
    ret  [d2,d3,a2,a3],36

lk_nofile:
    mov  (4,sp),a0
    movbu (ST_ATTEMPTS,a0),d0
    cmp  SD_TRIES,d0
    bcs  lk_ret
lk_mark_fail:
    mov  (4,sp),a0
    mov  0xff,d0
    movbu d0,(ST_STATE,a0)
lk_ret:
    add  8,sp
    ret  [d2,d3,a2,a3],36

lk_close_retry:
    mov  a3,a0
    call E120_FCLOSE,[d2,a2,a3],16
    bra  lk_nofile

lk_corrupt_close:
    mov  a3,a0
    call E120_FCLOSE,[d2,a2,a3],16
lk_corrupt_free:
    cmp  0,a2
    beq  lk_mark_fail
    mov  a2,a0
    call E120_FREE,[],4
    bra  lk_mark_fail

/* looks_check(a0 = buf, d0 = size) -> d0 = 0 valid, 1 invalid */
looks_check:
    mov  a0,a2
    mov  d0,d3

    mov  (0,a2),d0
    cmp  LB_MAGIC,d0
    bne  chk_bad
    movhu (6,a2),d0
    cmp  LB_HDR,d0
    bne  chk_bad
    movhu (26,a2),d0
    cmp  64,d0
    bne  chk_bad

    movhu (24,a2),d2         /* d2 = n */
    cmp  1,d2
    bcs  chk_bad
    cmp  32,d2
    bhi  chk_bad

    mov  d2,d1
    asl  6,d1                /* d1 = 64*n */
    mov  (12,a2),d0
    cmp  d1,d0
    bne  chk_bad

    movhu (4,a2),d0
    cmp  3,d0
    beq  chk_v3
    cmp  4,d0
    bne  chk_bad

    /* v4: ext_len == 16, file_size == 64 + 64*n + 16*n, ext CRC at +32 */
    movhu (36,a2),d0
    cmp  16,d0
    bne  chk_bad
    mov  d2,d0
    asl  4,d0
    add  d1,d0
    add  LB_HDR,d0
    cmp  d0,d3
    bne  chk_bad

    mov  -1,d0
    mov  a2,a0
    add  LB_HDR,a0
    add  d1,a0
    mov  d2,d1
    asl  4,d1
    call crc32_upd,[d2,d3],12
    xor  -1,d0
    mov  (32,a2),d1
    cmp  d1,d0
    bne  chk_bad
    bra  chk_main_crc

chk_v3:
    mov  d1,d0
    add  LB_HDR,d0
    cmp  d0,d3
    bne  chk_bad

chk_main_crc:
    mov  -1,d0
    mov  a2,a0
    mov  16,d1
    call crc32_upd,[d2,d3],12

    movhu (24,a2),d2
    asl  6,d2
    add  44,d2
    mov  d2,d1
    mov  a2,a0
    add  20,a0
    call crc32_upd,[d2,d3],12
    xor  -1,d0
    mov  (16,a2),d1
    cmp  d1,d0
    bne  chk_bad
    clr  d0
    ret  [d2,d3,a2,a3],24

chk_bad:
    mov  1,d0
    ret  [d2,d3,a2,a3],24

/* crc32_upd(d0 = crc, a0 = ptr, d1 = len) -> d0 */
crc32_upd:
    movbu (a0),d2
    xor  d2,d0
    mov  8,d3
crc_bit:
    btst 1,d0
    beq  crc_b0
    lsr  1,d0
    xor  0xedb88320,d0
    bra  crc_b1
crc_b0:
    lsr  1,d0
crc_b1:
    add  -1,d3
    bne  crc_bit
    inc  a0
    add  -1,d1
    bne  crc32_upd
    ret  [d2,d3],12

/* debug_log(a0 = CAD_STATE): opt-in DEBUG.TXT probe + CADLOG.TXT writer */
debug_log:
    add  -8,sp
    cmp  0,a0
    beq  dbg_done
    mov  a0,(4,sp)
    movbu (ST_DEBUG,a0),d0
    cmp  2,d0
    beq  dbg_done
    cmp  1,d0
    beq  dbg_check_sig

    mov  path_debug,a0
    mov  mode_rb,a1
    call E120_FOPEN,[],4
    cmp  0,a0
    bne  dbg_found
    mov  (4,sp),a0
    mov  2,d0
    movbu d0,(ST_DEBUG,a0)
    bra  dbg_done

dbg_found:
    call E120_FCLOSE,[d2,a2,a3],16
    mov  (4,sp),a0
    mov  1,d0
    movbu d0,(ST_DEBUG,a0)

dbg_check_sig:
    mov  (4,sp),a0
    movbu (ST_ATTEMPTS,a0),d0
    asl  1,d0
    movbu (ST_STATE,a0),d1
    xor  d1,d0
    and  0xff,d0
    movhu (ST_LOG_CNT,a0),d1
    cmp  0,d1
    beq  dbg_write
    movbu (ST_LOG_SIG,a0),d1
    cmp  d1,d0
    bne  dbg_write
    mov  (ST_APPLY,a0),d1
    mov  (ST_LAST_AP,a0),d2
    cmp  d2,d1
    beq  dbg_done

dbg_write:
    movbu d0,(ST_LOG_SIG,a0)
    mov  (ST_APPLY,a0),d0
    mov  d0,(ST_LAST_AP,a0)
    movhu (ST_LOG_CNT,a0),d0
    inc  d0
    movhu d0,(ST_LOG_CNT,a0)

    mov  LG_SIZE,d0
    call E120_MALLOC,[],4
    mov  a0,a2
    cmp  0,a2
    beq  dbg_done

    mov  a2,a3
    mov  dbg_hdr,a0
    call dbg_puts,[],4
    mov  (4,sp),a0
    movbu (ST_ATTEMPTS,a0),d0
    asl  8,d0
    movbu (ST_STATE,a0),d1
    or   d1,d0
    call dbg_hex8,[d2],8

    mov  dbg_p,a0
    call dbg_puts,[],4
    mov  (4,sp),a0
    mov  (ST_PTR,a0),d0
    call dbg_hex8,[d2],8

    mov  dbg_n,a0
    call dbg_puts,[],4
    mov  (4,sp),a0
    movbu (ST_VER,a0),d0
    asl  16,d0
    movbu (ST_COUNT,a0),d1
    or   d1,d0
    call dbg_hex8,[d2],8

    mov  dbg_a,a0
    call dbg_puts,[],4
    mov  (4,sp),a0
    mov  (ST_APPLY,a0),d0
    call dbg_hex8,[d2],8

    mov  a2,a0
    add  LG_SIZE-2,a0
dbg_pad:
    cmp  a0,a3
    bcc  dbg_eol
    mov  32,d0
    movbu d0,(a3)
    inc  a3
    bra  dbg_pad
dbg_eol:
    mov  13,d0
    movbu d0,(a3)
    inc  a3
    mov  10,d0
    movbu d0,(a3)

    mov  path_cadlog,a0
    mov  mode_wb,a1
    call E120_FOPEN,[],4
    cmp  0,a0
    beq  dbg_free
    mov  a0,a3
    mov  a2,a0
    mov  1,d0
    mov  LG_SIZE,d1
    mov  a3,a1
    call E120_FWRITE,[d2,d3,a2,a3],24
    mov  a3,a0
    call E120_FCLOSE,[d2,a2,a3],16

dbg_free:
    mov  a2,a0
    call E120_FREE,[],4
dbg_done:
    add  8,sp
    ret  [d2,d3,a2,a3],36

.if ENABLE_CRASH_LOG
/* crash_flush(a0 = CAD_STATE): if 0xA0000100 holds 'CRSH' (0x48535243),
 * flush 32 B crash dump to C:\EM10MOD\CRASH.BIN and clear magic. Zero SD calls otherwise. */
crash_flush:
    mov  0xa0000100,a2
    mov  (a2),d0
    cmp  0x48535243,d0
    bne  cf_done
    mov  path_crash,a0
    mov  mode_wb,a1
    call E120_FOPEN,[],4
    cmp  0,a0
    beq  cf_done
    mov  a0,a3
    mov  a2,a0
    mov  1,d0
    mov  32,d1
    mov  a3,a1
    call E120_FWRITE,[d2,d3,a2,a3],24
    mov  a3,a0
    call E120_FCLOSE,[d2,a2,a3],16
    clr  d0
    mov  d0,(a2)
cf_done:
    ret  [d2,d3,a2,a3],36
.endif

dbg_puts:
    movbu (a0),d0
    cmp  0,d0
    beq  1f
    movbu d0,(a3)
    inc  a0
    inc  a3
    bra  dbg_puts
1:
    ret  [],4

dbg_hex8:
    mov  8,d2
    mov  d0,d1
1:
    mov  d1,d0
    lsr  28,d0
    cmp  10,d0
    bcs  2f
    add  55,d0
    bra  3f
2:
    add  48,d0
3:
    movbu d0,(a3)
    inc  a3
    asl  4,d1
    add  -1,d2
    bne  1b
    ret  [d2],8

.section .rodata
.balign 4
path_looks:
    .asciz "C:\\EM10MOD\\LOOKS.BIN"
path_debug:
    .asciz "C:\\EM10MOD\\DEBUG.TXT"
path_cadlog:
    .asciz "C:\\EM10MOD\\CADLOG.TXT"
.if ENABLE_CRASH_LOG
path_crash:
    .asciz "C:\\EM10MOD\\CRASH.BIN"
.endif
mode_rb:
    .asciz "rb"
mode_wb:
    .asciz "wb"
dbg_hdr:
    .asciz "E120 S="
dbg_p:
    .asciz " P="
dbg_n:
    .asciz " N="
dbg_a:
    .asciz " A="
.balign 4
