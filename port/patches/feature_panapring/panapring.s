/* ============================================================================
 * Caduceus-EM10II (E120 v1.4) - Panasonic Aperture Ring Support
 *
 * Clean port of E1209999_panapring.BIN into Caduceus-EM10II's boot1_alloc
 * architecture, split into separate Sec 3 (.text) and Sec 1 (.text_sec1)
 * chunks for strict section_gate / reach_audit compliance.
 *
 * Section 1 (.text_sec1, 9 inline hooks @ 0x6014..0x6016):
 *   - Enables bit 0 aperture-ring polling/status request for Panasonic lenses
 *     (LENS_IS_PANA == 1 and (*(LENS_CTX_PTR) + 560) & 0x80) on SSC commands
 *     0xc1/{0x80,0x00} and 0x81/0xe3.
 *   - Extends RX packet length checks before 0x60151a2e (+2 bytes when bit 0
 *     sub-field is requested), clearing valid flag and returning 25863 on fail.
 *   - Parses the 2-byte aperture-ring Av payload in 0x60151ae3 via 0x601734a2
 *     and snapshots state into uncached PANA_STATE (20 B).
 *   - Clears PANA_STATE.valid on lens table clear / pointer reset / idle.
 *
 * Section 3 (.text, 2 hooks @ 0x605b273c/384e):
 *   - Wraps prop_get(0x80ca) at both AE aperture read sites: in Mode A (2),
 *     M (4), or Custom A/M (53..56 submode 4/6) when a verified Panasonic
 *     aperture-ring lens is not in 'A' stop (0x8000), overrides returned Av
 *     with captured PANA_RING_AV.
 *
 * F-number steps (.text_ev, 3 routines @ 0x605ad4ed/511/531):
 *   - The camera's routines that turn an aperture value into the number of a
 *     1/3, 1/2 or 1 EV step serve every lens. They go up one step only from
 *     250/256 of the way; the ring's readings get the nearest step (125/256).
 *     The nearest step is used only while the ring sets the aperture.
 * ============================================================================ */

    .equ LENS_CTX_PTR,      0xA1C0004C
    .equ LENS_MAKER_ADDR,   0xA1C08EE0
    .equ LENS_TBL_BASE,     0xA1BFFDB4
    .equ LENS_PTR_INIT,     0xA1C00050
    .equ CMD_FLAG_ADDR,     0x6182DFD4

/* Note: PANA_STATE and all call/jmp targets are passed as linker symbols
 * via --defsym so ld resolves PC-relative 32-bit displacements cleanly. */

/* ============================================================================
 * Section 3 code (.text) — hooked from 0x605b273c and 0x605b384e
 * ============================================================================ */
    .text
    .global _start
    .global pana_av_hook_273c
    .global pana_av_hook_384e
    .global pana_prop_av_wrap

_start:
pana_av_hook_384e:
    call  pana_prop_av_wrap,[],4
    jmp   RESUME_AV_384E

pana_av_hook_273c:
    call  pana_prop_av_wrap,[],4
    jmp   RESUME_AV_273C

pana_prop_av_wrap:
    call  PROP_GET,[d2,d3],12
    add   -40,sp
    mov   d0,(8,sp)
    mov   d1,(12,sp)
    mov   d2,(16,sp)
    mov   d3,(20,sp)
    mov   a0,(24,sp)
    mov   a1,(28,sp)
    mov   a2,(32,sp)
    mov   a3,(36,sp)

    mov   (LENS_CTX_PTR),a0
    cmp   0,a0
    beq   .Lav_ret
    mov   a0,d0
    and   3,d0
    bne   .Lav_ret
    cmp   0xA0000000,a0
    bcs   .Lav_ret
    cmp   0xA3FFFDCF,a0
    bhi   .Lav_ret
    movbu (560,a0),d0
    btst  0x80,d0
    beq   .Lav_ret

    mov   (PANA_VALID),d0
    cmp   1,d0
    bne   .Lav_ret

    movhu (PANA_RING_AV),d0
    cmp   0x8000,d0
    beq   .Lav_ret                  /* 'A' stop on ring -> keep body dial Av */

    clr   d0
    call  LENS_GET_CTX,[d2],8
    cmp   0,a0
    beq   .Lav_clear
    clr   d0
    call  LENS_GET_CTX2,[d2],8
    cmp   0,a0
    beq   .Lav_clear
    mov   (PANA_LENS_PTR),d0
    cmp   a0,d0
    bne   .Lav_clear

    call  LENS_GET_INFO,[],0
    mov   (a0),d0
    mov   (PANA_LENS_INFO),d1
    cmp   d1,d0
    bne   .Lav_clear

    movhu (LENS_MAKER_ADDR),d0
    movhu (PANA_LENS_MAKER),d1
    cmp   d1,d0
    bne   .Lav_clear

    clr   d0
    call  LENS_IS_PANA,[],0
    cmp   1,d0
    bne   .Lav_clear

    call  pana_check_mode,[d2],8
    cmp   2,d0
    beq   .Lav_override
    cmp   4,d0
    bne   .Lav_ret
.Lav_override:
    movhu (PANA_RING_AV),d0
    exth  d0
    mov   d0,(8,sp)
    bra   .Lav_ret

.Lav_clear:
    clr   d0
    mov   d0,(PANA_VALID)
.Lav_ret:
    mov   (8,sp),d0
    mov   (12,sp),d1
    mov   (16,sp),d2
    mov   (20,sp),d3
    mov   (24,sp),a0
    mov   (28,sp),a1
    mov   (32,sp),a2
    mov   (36,sp),a3
    add   40,sp
    ret   [],4

/* Returns shooting mode mapped for aperture ring: 2 (A), 4 (M), or 0 otherwise */
pana_check_mode:
    call  MODE_GET,[d2],8
    cmp   2,d0
    beq   .Lcm_done
    cmp   4,d0
    beq   .Lcm_done
    cmp   53,d0
    bcs   .Lcm_done
    cmp   56,d0
    bhi   .Lcm_done
    call  SUBMODE_GET,[],4
    cmp   4,d0
    beq   .Lcm_a
    cmp   6,d0
    beq   .Lcm_m
    clr   d0
.Lcm_done:
    ret   [d2],8
.Lcm_a:
    mov   2,d0
    ret   [d2],8
.Lcm_m:
    mov   4,d0
    ret   [d2],8

/* ============================================================================
 * Step number of an aperture value (.text_ev), in place of the stock routines.
 * d0 = value (s16, 256 = 1 EV) -> d0 = step, from 1, 0 for a negative value. The
 * stock loops give 1 + the smallest n with value * steps <= 256 * n + 250. By jmp
 * from the entry of a routine called with [d2,d3],8, so ret, not the stock retf:
 * the calls below change mdr.
 * ============================================================================ */
    .section .text_ev,"ax",@progbits
    .global pana_ev_third
    .global pana_ev_half
    .global pana_ev_full

pana_ev_third:
    mov   3,d1
    bra   .Lev
pana_ev_half:
    mov   2,d1
    bra   .Lev
pana_ev_full:
    mov   1,d1
.Lev:
    exth  d0
    cmp   0,d0
    blt   .Lev_zero
    mul   d1,d0
    add   -16,sp
    mov   d0,(8,sp)
    mov   a1,(12,sp)
    mov   256+255-250,d3
    mov   (PANA_VALID),d0
    cmp   1,d0
    bne   .Lev_step
    movhu (PANA_RING_AV),d0
    cmp   0x8000,d0
    beq   .Lev_step                 /* 'A' stop: the body sets the aperture */
    call  pana_check_mode,[d2],8
    cmp   2,d0
    beq   .Lev_near
    cmp   4,d0
    bne   .Lev_step
.Lev_near:
    mov   256+255-125,d3
.Lev_step:
    mov   (8,sp),d0
    mov   (12,sp),a1
    add   16,sp
    add   d3,d0
    lsr   8,d0
    ret   [d2,d3],8
.Lev_zero:
    clr   d0
    ret   [d2,d3],8

/* ============================================================================
 * Section 1 code (.text_sec1) — all 9 lens-SSC hooks
 * ============================================================================ */
    .section .text_sec1,"ax",@progbits
    .global pana_init_clr_hook
    .global pana_ptr_reset_hook
    .global pana_pkt_parse_hook
    .global pana_cmd_tx_hook
    .global pana_cmd_state_hook
    .global pana_rx_len_a_hook
    .global pana_rx_done_hook
    .global pana_rx_len_b_hook
    .global pana_poll_req_hook

/* Hook 1 @ 0x60146478 (8 B) */
pana_init_clr_hook:
    clr   d0
    mov   d0,(PANA_VALID)
    clr   d1
    mov   LENS_TBL_BASE,a0
    jmp   RESUME_INIT_CLR

/* Hook 2 @ 0x6014d849 (8 B) */
pana_ptr_reset_hook:
    clr   d0
    mov   d0,(PANA_VALID)
    mov   -64,d1
    mov   LENS_PTR_INIT,d0
    jmp   RESUME_PTR_RESET

/* Hook 5 @ 0x601601e2 (7 B) */
pana_cmd_state_hook:
    add   -20,sp
    mov   d0,(4,sp)
    mov   d1,(8,sp)
    mov   a0,(12,sp)
    exthu d0
    cmp   0,d0
    bne   .Lcs_clr
    mov   (28,a0),d0
    cmp   0,d0
    bne   .Lcs_done
.Lcs_clr:
    clr   d0
    mov   d0,(PANA_VALID)
.Lcs_done:
    mov   (4,sp),d0
    mov   (8,sp),d1
    mov   (12,sp),a0
    add   20,sp
    mov   d0,d2
    mov   (CMD_FLAG_ADDR),d0
    jmp   RESUME_CMD_STATE

/* Hook 7 @ 0x60160bdc (5 B) */
pana_rx_done_hook:
    add   -40,sp
    mov   d0,(8,sp)
    mov   d1,(12,sp)
    mov   d2,(16,sp)
    mov   d3,(20,sp)
    mov   a0,(24,sp)
    mov   a1,(28,sp)
    mov   a2,(32,sp)
    mov   a3,(36,sp)
    cmp   0,a0
    beq   .Lrd_done
    movbu (18,a0),d1
    cmp   193,d1
    beq   .Lrd_chk19_c1
    cmp   129,d1
    bne   .Lrd_done
    movbu (19,a0),d1
    cmp   227,d1
    bne   .Lrd_done
    bra   .Lrd_chk_zero
.Lrd_chk19_c1:
    movbu (19,a0),d1
    cmp   128,d1
    beq   .Lrd_chk_zero
    cmp   0,d1
    bne   .Lrd_done
.Lrd_chk_zero:
    exthu d0
    cmp   0,d0
    bne   .Lrd_clr
    mov   (28,a0),d0
    cmp   0,d0
    bne   .Lrd_done
.Lrd_clr:
    clr   d0
    mov   d0,(PANA_VALID)
.Lrd_done:
    mov   (8,sp),d0
    mov   (12,sp),d1
    mov   (16,sp),d2
    mov   (20,sp),d3
    mov   (24,sp),a0
    mov   (28,sp),a1
    mov   (32,sp),a2
    mov   (36,sp),a3
    add   40,sp
    mov   a0,(8,sp)
    mov   d0,d2
    mov   d2,d3
    exthu d3
    jmp   RESUME_RX_DONE

/* Hook 9 @ 0x60161cc1 (6 B) */
pana_poll_req_hook:
    add   -40,sp
    mov   d0,(8,sp)
    mov   d1,(12,sp)
    mov   d2,(16,sp)
    mov   d3,(20,sp)
    mov   a0,(24,sp)
    mov   a1,(28,sp)
    mov   a2,(32,sp)
    mov   a3,(36,sp)
    mov   (24,sp),a0
    cmp   0,a0
    beq   .Lpr_done
    movbu (18,a0),d0
    cmp   193,d0
    beq   .Lpr_chk19_c1
    cmp   129,d0
    bne   .Lpr_done
    movbu (19,a0),d0
    cmp   227,d0
    bne   .Lpr_done
    bra   .Lpr_chk_ctx
.Lpr_chk19_c1:
    movbu (19,a0),d0
    cmp   128,d0
    beq   .Lpr_chk_ctx
    cmp   0,d0
    bne   .Lpr_done
.Lpr_chk_ctx:
    mov   (LENS_CTX_PTR),a0
    cmp   0,a0
    beq   .Lpr_done
    mov   a0,d0
    and   3,d0
    bne   .Lpr_done
    cmp   0xA0000000,a0
    bcs   .Lpr_done
    cmp   0xA3FFFDBF,a0
    bhi   .Lpr_done
    movbu (560,a0),d0
    btst  0x80,d0
    beq   .Lpr_done
    clr   d0
    call  LENS_GET_CTX,[d2],8
    cmp   0,a0
    beq   .Lpr_done
    clr   d0
    call  LENS_IS_PANA,[],0
    cmp   1,d0
    bne   .Lpr_done
    mov   (24,sp),a0
    movbu (21,a0),d0
    or    1,d0
    movbu d0,(21,a0)
.Lpr_done:
    mov   (8,sp),d0
    mov   (12,sp),d1
    mov   (16,sp),d2
    mov   (20,sp),d3
    mov   (24,sp),a0
    mov   (28,sp),a1
    mov   (32,sp),a2
    mov   (36,sp),a3
    add   40,sp
    mov   a0,a3
    clr   d2
    cmp   0,a3
    beq   .Lpr_null
    jmp   RESUME_POLL_OK
.Lpr_null:
    jmp   RESUME_POLL_NULL

/* Hook 4 @ 0x601601cf (6 B) */
pana_cmd_tx_hook:
    add   -40,sp
    mov   d0,(8,sp)
    mov   d1,(12,sp)
    mov   d2,(16,sp)
    mov   d3,(20,sp)
    mov   a0,(24,sp)
    mov   a1,(28,sp)
    mov   a2,(32,sp)
    mov   a3,(36,sp)
    mov   (LENS_CTX_PTR),a0
    cmp   0,a0
    beq   .Lct_done
    mov   a0,d0
    and   3,d0
    bne   .Lct_done
    mov   a0,d0
    cmp   0xA0000000,d0
    bcs   .Lct_done
    cmp   0xA3FE0000,d0
    bhi   .Lct_done
    movbu (560,a0),d0
    btst  0x80,d0
    beq   .Lct_done
    mov   (24,sp),a0
    movbu (18,a0),d0
    cmp   193,d0
    beq   .Lct_chk19_c1
    cmp   129,d0
    bne   .Lct_done
    movbu (19,a0),d0
    cmp   227,d0
    beq   .Lct_chk_pana
    bra   .Lct_done
.Lct_chk19_c1:
    movbu (19,a0),d0
    cmp   128,d0
    beq   .Lct_chk_pana
    cmp   0,d0
    bne   .Lct_done
.Lct_chk_pana:
    clr   d0
    call  LENS_GET_CTX,[d2],8
    cmp   0,a0
    beq   .Lct_done
    clr   d0
    call  LENS_IS_PANA,[],0
    cmp   1,d0
    bne   .Lct_done
    mov   (8,sp),d0
    or    256,d0
    mov   d0,(8,sp)
.Lct_done:
    mov   (8,sp),d0
    mov   (12,sp),d1
    mov   (16,sp),d2
    mov   (20,sp),d3
    mov   (24,sp),a0
    mov   (28,sp),a1
    mov   (32,sp),a2
    mov   (36,sp),a3
    add   40,sp
    asr   8,d0
    movbu d0,(1,a1)
    jmp   RESUME_CMD_TX

/* Hook 3 @ 0x60151ae3 (6 B) */
pana_pkt_parse_hook:
    add   -44,sp
    mov   d0,(8,sp)
    mov   d1,(12,sp)
    mov   d2,(16,sp)
    mov   d3,(20,sp)
    mov   a0,(24,sp)
    mov   a1,(28,sp)
    mov   a2,(32,sp)
    mov   a3,(36,sp)
    mov   (64,sp),d0
    cmp   0,d0
    beq   .Lpp_clr
    cmp   2,d0
    beq   .Lpp_clr
    cmp   6,d0
    bne   .Lpp_chk_bit0
.Lpp_clr:
    clr   d0
    mov   d0,(PANA_VALID)
.Lpp_chk_bit0:
    btst  1,d3
    beq   .Lpp_resume
    mov   a3,a0
    call  SSC_DECODE_U16,[],0
    mov   d0,(40,sp)
    mov   (64,sp),d0
    cmp   0,d0
    beq   .Lpp_cap
    cmp   2,d0
    beq   .Lpp_cap
    cmp   6,d0
    bne   .Lpp_adv
.Lpp_cap:
    clr   d0
    call  LENS_GET_CTX,[d2],8
    cmp   0,a0
    beq   .Lpp_adv
    mov   a0,(PANA_LENS_PTR)
    clr   d0
    call  LENS_GET_CTX2,[d2],8
    cmp   0,a0
    beq   .Lpp_adv
    clr   d0
    call  LENS_IS_PANA,[],0
    cmp   1,d0
    bne   .Lpp_adv
    call  LENS_GET_INFO,[],0
    mov   (a0),d0
    mov   d0,(PANA_LENS_INFO)
    movhu (LENS_MAKER_ADDR),d0
    movhu d0,(PANA_LENS_MAKER)
    mov   (40,sp),d0
    movhu d0,(PANA_RING_AV)
    mov   1,d0
    mov   d0,(PANA_VALID)
.Lpp_adv:
    mov   (36,sp),a3
    add   2,a3
    mov   a3,(36,sp)
.Lpp_resume:
    mov   (8,sp),d0
    mov   (12,sp),d1
    mov   (16,sp),d2
    mov   (20,sp),d3
    mov   (24,sp),a0
    mov   (28,sp),a1
    mov   (32,sp),a2
    mov   (36,sp),a3
    add   44,sp
    extbu d3
    mov   d3,(16,sp)
    btst  2,d3
    jmp   RESUME_PKT_PARSE

/* Hook 6 @ 0x6016028c (7 B) & Hook 8 @ 0x60160c7d (7 B) — shared validator */
pana_rx_len_a_hook:
    add   -44,sp
    mov   d0,(8,sp)
    mov   d1,(12,sp)
    mov   d2,(16,sp)
    mov   d3,(20,sp)
    mov   a0,(24,sp)
    mov   a1,(28,sp)
    mov   a2,(32,sp)
    mov   a3,(36,sp)
    clr   d0
    mov   d0,(4,sp)                 /* mode 0: caller ctx=a2, fail d2=25863->BAIL_RX_LEN_A */
    mov   a2,d0
    mov   d0,(40,sp)
    bra   .Lrl_common

pana_rx_len_b_hook:
    add   -44,sp
    mov   d0,(8,sp)
    mov   d1,(12,sp)
    mov   d2,(16,sp)
    mov   d3,(20,sp)
    mov   a0,(24,sp)
    mov   a1,(28,sp)
    mov   a2,(32,sp)
    mov   a3,(36,sp)
    mov   1,d0
    mov   d0,(4,sp)                 /* mode 1: caller ctx=(52,sp), fail d0=25863->RESUME_RX_LEN_B */
    mov   (52,sp),d0
    mov   d0,(40,sp)

.Lrl_common:
    mov   (28,sp),d0
    cmp   0,d0
    beq   .Lrl_chk_len
    cmp   2,d0
    beq   .Lrl_chk_len
    cmp   6,d0
    beq   .Lrl_chk_len
    mov   (24,sp),d0
    btst  1,d0
    beq   .Lrl_ok
    bra   .Lrl_fail
.Lrl_chk_len:
    clr   d0
    mov   d0,(PANA_VALID)
    mov   (8,sp),d0
    cmp   0,d0
    beq   .Lrl_fail
    mov   (LENS_CTX_PTR),a0
    cmp   0,a0
    beq   .Lrl_fail
    mov   a0,d0
    and   3,d0
    bne   .Lrl_fail
    mov   a0,d0
    cmp   0xA0000000,d0
    bcs   .Lrl_fail
    cmp   0xA3FE0000,d0
    bhi   .Lrl_fail
    mov   (12,sp),d2
    extbu d2
    cmp   0,d2
    bne   1f
    mov   1,d2
1:
    add   d2,d2
    add   12,d2
    mov   (24,sp),d3
    btst  1,d3
    beq   1f
    add   2,d2
1:
    btst  2,d3
    beq   1f
    add   16,d2
1:
    btst  8,d3
    beq   1f
    add   4,d2
1:
    mov   (28,sp),d0
    and   6,d0
    cmp   6,d0
    beq   .Lrl_add2
    cmp   2,d0
    bne   .Lrl_cmp_buf
    movbu (33216,a0),d1
    mov   d1,d0
    asl   2,d0
    add   d0,d2
    mov   (40,sp),a1
    movhu (24,a1),d0
    cmp   d2,d0
    bcs   .Lrl_fail
    cmp   0,d1
    beq   .Lrl_cmp_buf
    mov   (8,sp),a1
    add   d2,a1
    mov   d1,d0
    asl   2,d0
    sub   d0,a1
    movbu (a1),d0
    btst  1,d0
    beq   .Lrl_cmp_buf
    movbu (33224,a0),d0
    btst  1,d0
    beq   .Lrl_cmp_buf
.Lrl_add2:
    add   2,d2
.Lrl_cmp_buf:
    mov   (40,sp),a0
    cmp   0,a0
    beq   .Lrl_fail
    movhu (24,a0),d0
    cmp   d2,d0
    bcs   .Lrl_fail
.Lrl_ok:
    mov   (4,sp),d0
    cmp   0,d0
    bne   .Lrl_ok_b
    mov   (8,sp),d0
    mov   (12,sp),d1
    mov   (16,sp),d2
    mov   (20,sp),d3
    mov   (24,sp),a0
    mov   (28,sp),a1
    mov   (32,sp),a2
    mov   (36,sp),a3
    add   44,sp
    call  SSC_PARSE_PKT,[d2,d3,a2,a3],16
    jmp   RESUME_RX_LEN_A
.Lrl_ok_b:
    mov   (8,sp),d0
    mov   (12,sp),d1
    mov   (16,sp),d2
    mov   (20,sp),d3
    mov   (24,sp),a0
    mov   (28,sp),a1
    mov   (32,sp),a2
    mov   (36,sp),a3
    add   44,sp
    call  SSC_PARSE_PKT,[d2,d3,a2,a3],16
    jmp   RESUME_RX_LEN_B
.Lrl_fail:
    clr   d0
    mov   d0,(PANA_VALID)
    mov   (4,sp),d0
    cmp   0,d0
    bne   .Lrl_fail_b
    mov   (8,sp),d0
    mov   (12,sp),d1
    mov   (16,sp),d2
    mov   (20,sp),d3
    mov   (24,sp),a0
    mov   (28,sp),a1
    mov   (32,sp),a2
    mov   (36,sp),a3
    add   44,sp
    mov   25863,d2
    jmp   BAIL_RX_LEN_A
.Lrl_fail_b:
    mov   (8,sp),d0
    mov   (12,sp),d1
    mov   (16,sp),d2
    mov   (20,sp),d3
    mov   (24,sp),a0
    mov   (28,sp),a1
    mov   (32,sp),a2
    mov   (36,sp),a3
    add   44,sp
    mov   25863,d0
    jmp   RESUME_RX_LEN_B
