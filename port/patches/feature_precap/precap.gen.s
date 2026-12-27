	.file	"precap.c"
	.section .text
	.type	_fovea_dram_ptr, @function
_fovea_dram_ptr:
	add -1,d1
	and d0,d1
	bne .L4
	mov -1610612736,a0
	add d0,a0
	cmp 536870911,a0
	bls .L5
	mov 1610612736,a0
	add d0,a0
	mov 1,d0
	cmp 536870911,a0
	bls .L2
.L4:
	clr d0
	jmp .L2
.L5:
	mov 1,d0
.L2:
	and 1,d0
	rets
	.size	_fovea_dram_ptr, .-_fovea_dram_ptr
	.type	_precap_prop, @function
_precap_prop:
	movm [d2,a2],(sp)
	add -12,sp
	mov d0,d1
	lsr 4,d0
	movhu (-1581350416),d2
	cmp 0,d2
	beq .L8
	mov -197664705,a0
	mov d0,d2
	add a0,d2
	asl2 d2
	add d2,d2
	mov d2,a0
	mov (a0),a1
	cmp 0,a1
	beq .L8
	mov (a0),a2
	jmp .L9
.L8:
	asl2 d0
	add d0,d0
	mov d0,a0
	mov (-1581350408,a0),a2
.L9:
	and 7,d1
	cmp 4,d1
	bne .L10
	mov a2,d0
	call _fovea_dram_ptr,[],0
	extbu d0
	cmp 0,d0
	bne .L11
.L14:
	mov -1,d0
	jmp .L7
.L11:
	mov (a2),d0
	jmp .L7
.L10:
	cmp 2,d1
	bne .L13
	mov a2,d0
	call _fovea_dram_ptr,[],0
	extbu d0
	cmp 0,d0
	beq .L14
	movhu (a2),d0
	jmp .L7
.L13:
	mov 1,d1
	mov a2,d0
	call _fovea_dram_ptr,[],0
	extbu d0
	cmp 0,d0
	beq .L14
	movbu (a2),d0
.L7:
	ret [d2,a2],20
	.size	_precap_prop, .-_precap_prop
	.type	_precap_gate_n, @function
_precap_gate_n:
	movm [d2,d3,a2],(sp)
	add -12,sp
	mov _precap_gate_props,a2
	asl2 d0
	mov d0,d2
	add a2,d2
.L33:
	movhu (a2),d3
	mov d3,d0
	call _precap_prop,[],0
	cmp -1,d0
	beq .L28
	movbu (3,a2),d1
	mov d1,a0
	mov 1,d1
	cmp d0,a0
	beq .L31
	clr d1
.L31:
	movbu (2,a2),d0
	cmp d0,d1
	beq .L28
	inc4 a2
	cmp d2,a2
	bne .L33
	clr d3
.L28:
	mov d3,d0
	ret [d2,d3,a2],24
	.size	_precap_gate_n, .-_precap_gate_n
	.type	_precap_pools_full, @function
_precap_pools_full:
	movm [d2],(sp)
	clr d0
.L41:
	mov d0,d1
	asl2 d1
	mov d1,a1
	mov (_precap_pools,a1),a0
	movhu (20,a0),d1
	movhu (24,a0),d2
	exthu d1
	cmp d1,d2
	bne .L42
	inc d0
	cmp 3,d0
	bne .L41
	mov 1,d0
	jmp .L39
.L42:
	clr d0
.L39:
	retf [d2],4
	.size	_precap_pools_full, .-_precap_pools_full
	.type	_precap_real_full, @function
_precap_real_full:
	mov (_precap+72),d0
	not d0
	and 1,d0
	rets
	.size	_precap_real_full, .-_precap_real_full
	.type	_precap_disarm, @function
_precap_disarm:
	clr d1
	movbu d1,(_precap)
	mov (_precap+8),d1
	cmp 0,d1
	bne .L46
	mov d0,(_precap+8)
.L46:
	rets
	.size	_precap_disarm, .-_precap_disarm
	.type	_precap_seq_ok, @function
_precap_seq_ok:
	movm [a2],(sp)
	add -12,sp
	mov d0,a2
	mov 4,d1
	call _fovea_dram_ptr,[],0
	extbu d0
	cmp 0,d0
	beq .L57
	mov (1633569040),d0
	cmp d0,a2
	bne .L57
	mov (a2),d1
	mov 1,d0
	cmp 1622448528,d1
	beq .L51
.L57:
	clr d0
.L51:
	and 1,d0
	ret [a2],16
	.size	_precap_seq_ok, .-_precap_seq_ok
	.type	_precap_buf_ok, @function
_precap_buf_ok:
	add -16,sp
	mov d0,(12,sp)
	mov 4,d1
	call _fovea_dram_ptr,[],0
	mov d0,d1
	extbu d1
	cmp 0,d1
	beq .L59
	mov (12,sp),a0
	mov (56,a0),d1
	and 15,d1
	mov 1,d0
	cmp 3,d1
	beq .L59
	clr d0
.L59:
	ret [],16
	.size	_precap_buf_ok, .-_precap_buf_ok
	.type	_precap_walk, @function
_precap_walk:
	movm [d2,d3,a2],(sp)
	add -12,sp
	mov d0,a0
	mov (280,a0),a2
	mov 1,d2
	add d1,d2
	mov 1,d3
	clr d0
.L70:
	cmp d2,d3
	beq .L69
	mov a2,d0
	call _precap_buf_ok,[],0
	extbu d0
	cmp 0,d0
	beq .L69
	inc d3
	mov a2,d0
	mov (40,a2),a2
	jmp .L70
.L69:
	ret [d2,d3,a2],24
	.size	_precap_walk, .-_precap_walk
	.type	_precap_ready, @function
_precap_ready:
	mov _precap,a0
	movbu (52,a0),d0
	cmp 0,d0
	bne .L76
.L78:
	clr d0
	jmp .L77
.L76:
	movbu (a0),d0
	cmp 0,d0
	beq .L78
	movbu (53,a0),d0
	cmp 0,d0
	bne .L78
	movbu (44,a0),d0
.L77:
	and 1,d0
	rets
	.size	_precap_ready, .-_precap_ready
	.type	_precap_slot_swap, @function
_precap_slot_swap:
	movm [d2,a2],(sp)
	add -16,sp
	mov d1,d2
	mov 12,d1
	mul d1,d0
	mov d0,a0
	mov (_precap_slots,a0),a2
	call _fovea_dcache_flush,[],0
	call _fw_psw_get,[],0
	mov d0,(12,sp)
	call _fw_irq_disable_all,[],0
	mov (a2),d1
	mov (12,sp),d0
	cmp d2,d1
	bne .L85
	mov (36,sp),d1
	mov d1,(a2)
	mov (a2),d1
	mov (36,sp),a0
	cmp a0,d1
	bne .L86
	clr d2
	jmp .L84
.L85:
	mov -1,d2
	jmp .L84
.L86:
	mov -2,d2
.L84:
	call _fw_irq_mask_restore,[],0
	call _fovea_dcache_flush,[],0
	mov d2,d0
	ret [d2,a2],24
	.size	_precap_slot_swap, .-_precap_slot_swap
	.type	_precap_slot_replace, @function
_precap_slot_replace:
	movm [d2,d3],(sp)
	add -16,sp
	mov d0,d2
	mov 12,d0
	mul d2,d0
	mov _precap_slots,a0
	add d0,a0
	mov (8,a0),d3
	mov d3,(12,sp)
	mov (4,a0),d1
	mov d2,d0
	call _precap_slot_swap,[],0
	cmp 0,d0
	bne .L88
	asl2 d2
	mov d2,a0
	mov d3,(_precap+156,a0)
.L88:
	ret [d2,d3],24
	.size	_precap_slot_replace, .-_precap_slot_replace
	.type	_precap_gate, @function
_precap_gate:
	movm [d2,a2],(sp)
	add -12,sp
	mov 13,d0
	call _precap_gate_n,[],0
	mov d0,d2
	cmp 0,d0
	bne .L91
	mov (-1581136916),a2
	mov 1,d1
	mov a2,d0
	call _fovea_dram_ptr,[],0
	extbu d0
	cmp d2,d0
	bne .L93
.L94:
	mov 1,d2
	jmp .L91
.L93:
	movbu (8,a2),d0
	cmp 0,d0
	bne .L94
	mov 41002,d0
	call _precap_prop,[],0
	cmp -1,d0
	bne .L95
.L96:
	mov 41002,d2
	jmp .L91
.L95:
	add -32768,d0
	cmp 1,d0
	bls .L96
	movhu (1633568032),d0
	cmp 1,d0
	bls .L91
	mov 17696,d2
.L91:
	mov d2,d0
	ret [d2,a2],20
	.size	_precap_gate, .-_precap_gate
	.type	_precap_head_id, @function
_precap_head_id:
	movm [a2],(sp)
	add -12,sp
	mov d0,a2
	call _precap_buf_ok,[],0
	extbu d0
	cmp 0,d0
	beq .L100
	mov (12,a2),d0
	mov -1,d1
	add d0,d1
	cmp 27,d1
	bhi .L100
	movbu (16,a2),d1
	cmp 0,d1
	beq .L101
.L100:
	clr d0
	jmp .L99
.L101:
	mov (8,a2),d1
	cmp 0,d1
	bne .L100
	mov 20,d1
	mul d0,d1
	mov d1,a0
	movhu (1636069800,a0),d1
	cmp 0,d1
	bne .L99
	mov d1,d0
.L99:
	ret [a2],16
	.size	_precap_head_id, .-_precap_head_id
	.type	_precap_trim, @function
_precap_trim:
	movm [d2,d3,a2,a3],(sp)
	add -28,sp
	mov d0,a2
	mov d1,(52,sp)
	mov (60,sp),a3
	mov 20,d3
.L109:
	mov (_precap+12),d0
	mov (56,sp),a0
	cmp a0,d0
	bls .L108
	mov (52,sp),a0
	mov (280,a0),d2
	mov d2,d0
	call _precap_head_id,[],0
	cmp 0,d0
	beq .L110
	mul d3,d0
	mov d0,(16,sp)
	mov d0,a0
	movhu (1636069818,a0),d0
	cmp 1,d0
	beq .L108
	cmp 0,d0
	bne .L110
	mov (212,a2),a1
	mov 1,d1
	cmp d0,a1
	beq .L112
	mov d0,d1
.L112:
	mov 0,a1
	mov a1,(12,sp)
	mov a2,d0
	mov a1,(24,sp)
	call _fw_seq_discard_frame,[],0
	mov (52,sp),a0
	mov (280,a0),d0
	mov (24,sp),a1
	cmp d0,d2
	bne .L113
	mov 3,d0
	jmp .L127
.L113:
	mov (_precap+12),d0
	add -1,d0
	mov d0,(_precap+12)
	mov (_precap+32),d0
	inc d0
	mov d0,(_precap+32)
	mov a1,(528,a2)
	mov (16,sp),a0
	movhu (1636069800,a0),d0
	cmp 0,d0
	beq .L109
	mov 7,d0
	jmp .L127
.L110:
	movbu (30,a3),d0
	cmp 0,d0
	bne .L108
	mov 11,d0
.L127:
	movbu d0,(30,a3)
.L108:
	ret [d2,d3,a2,a3],44
	.size	_precap_trim, .-_precap_trim
	.type	_precap_enter.part.0, @function
_precap_enter.part.0:
	mov 1,d0
	movbu d0,(_precap+108)
	clr d0
	movbu d0,(_precap+1)
	movbu d0,(_precap+2)
	rets
	.size	_precap_enter.part.0, .-_precap_enter.part.0
	.type	_precap_failsafe, @function
_precap_failsafe:
	movm [d2],(sp)
	add -12,sp
	mov d0,d2
	call _precap_disarm,[],0
	movbu (_precap+53),d0
	cmp 0,d0
	bne .L130
	mov 1,d0
	movbu d0,(_precap+53)
	mov d2,(_precap+152)
	mov (_precap+104),d0
	and -3,d0
	cmp 1,d0
	bne .L130
	mov 5,d0
	mov d0,(_precap+104)
	mov (_precap+56),d0
	mov d0,(_precap+116)
.L130:
	ret [d2],16
	.size	_precap_failsafe, .-_precap_failsafe
	.type	_precap_flush, @function
_precap_flush:
	movm [d2,d3,a2,a3],(sp)
	add -20,sp
	mov d0,d3
	mov d1,a2
	mov _precap,a3
	mov (12,a3),d0
	cmp 0,d0
	beq .L133
	mov d3,d0
	call _precap_seq_ok,[],0
	extbu d0
	cmp 0,d0
	beq .L133
	mov d3,a0
	mov (520,a0),d2
	mov 4,d1
	mov d2,d0
	call _fovea_dram_ptr,[],0
	extbu d0
	cmp 0,d0
	bne .L135
.L136:
	mov 10,d0
	jmp .L149
.L135:
	mov (12,a3),d1
	mov d2,d0
	call _precap_walk,[],0
	cmp 0,d0
	beq .L136
	mov a2,(16,sp)
	clr d0
	mov d0,(12,sp)
	mov d2,d1
	mov d3,d0
	call _precap_trim,[],0
	mov (12,a3),d0
	cmp 0,d0
	beq .L133
	movbu (30,a2),d0
	cmp 0,d0
	bne .L133
	mov 13,d0
.L149:
	movbu d0,(30,a2)
.L133:
	ret [d2,d3,a2,a3],36
	.size	_precap_flush, .-_precap_flush
	.type	_precap_call_done.isra.0, @function
_precap_call_done.isra.0:
	add -12,sp
	extbu d0
	cmp 0,d0
	beq .L151
	call _precap_disarm,[],0
.L151:
	ret [],12
	.size	_precap_call_done.isra.0, .-_precap_call_done.isra.0
	.type	_precap_inject, @function
_precap_inject:
	movm [d2,d3],(sp)
	add -20,sp
	mov d0,d1
	movhu (1635973700),d0
	movhu d0,(12,sp)
	movhu (-1581154260),d3
	movbu (-1581154256),d0
	mov (-1581155228),a1
	mov (-1581155224),a0
	cmp 0,d1
	bne .L158
	movhu (12,sp),d0
	and d3,d0
	exthu d0
	jmp .L166
.L158:
	mov d3,d0
	exthu d0
	not d0
	movhu (12,sp),d2
	and d2,d0
.L166:
	cmp a0,a1
	beq .L160
.L162:
	mov -1,d0
	jmp .L157
.L160:
	movhu (12,sp),d2
	xor d3,d2
	exthu d2
	cmp 1,d2
	bhi .L162
	btst 1,d0
	beq .L162
	mov 257,d0
	call _fw_ui_key_inject_level,[],0
	clr d1
	sub d0,d1
	or d1,d0
	lsr 31,d0
.L157:
	ret [d2,d3],28
	.size	_precap_inject, .-_precap_inject
	.global _memset
	.type	_memset, @function
_memset:
	movm [a2],(sp)
	mov (16,sp),a1
	mov 0,a0
.L169:
	cmp a0,a1
	beq .L172
	mov a0,a2
	add d0,a2
	movbu d1,(a2)
	inc a0
	jmp .L169
.L172:
	mov d0,a0
	retf [a2],4
	.size	_memset, .-_memset
	.global _precap_frame_done
	.type	_precap_frame_done, @function
_precap_frame_done:
	movm [d2,d3,a2,a3],(sp)
	add -60,sp
	mov d0,a3
	mov (32848),d3
	cmp 0,d3
	beq .L174
	call _fw_orig_seq_frame_done,[],0
	mov d0,d2
	jmp .L173
.L174:
	mov (_precap+24),d0
	inc d0
	mov d0,(_precap+24)
	mov 32,d0
	mov d0,(12,sp)
	mov d3,d1
	mov sp,a0
	add 28,a0
	mov a0,d0
	call _memset,[],0
	mov 4,d1
	mov a3,d0
	call _fovea_dram_ptr,[],0
	extbu d0
	cmp d3,d0
	beq .L176
	mov (404,a3),d0
	mov d0,(40,sp)
.L176:
	mov (_precap+16),d0
	cmp 1,d0
	beq .L177
	mov (_precap+16),d0
	cmp 2,d0
	bne .L178
.L177:
	mov (_precap+16),d2
	jmp .L179
.L178:
	movbu (_precap+2),d0
	cmp 0,d0
	beq .L180
	mov 1,d0
	movbu d0,(56,sp)
	mov 1,d2
	jmp .L179
.L180:
	mov (40,sp),d2
	lsr 14,d2
	and 2,d2
.L179:
	movbu d2,(59,sp)
	movbu (_precap),d0
	cmp 0,d0
	bne .L181
	mov 1,d0
	jmp .L273
.L181:
	movbu (_precap+1),d0
	cmp 0,d0
	beq .L183
	mov d2,d0
	extbu d0
	cmp 1,d0
	bne .L184
	movbu (56,sp),d0
	cmp 1,d0
	bne .L185
.L184:
	movbu (1636071684),d0
	cmp 3,d0
	bne .L186
	movbu (1636072066),d0
	cmp 2,d0
	bne .L186
	mov (_precap+4),a2
	cmp 0,a2
	bne .L187
	mov a3,d0
	call _precap_seq_ok,[],0
	extbu d0
	cmp a2,d0
	beq .L188
	mov 520,a1
	add a3,a1
	mov a1,(24,sp)
	mov 4,d1
	mov (a1),d0
	call _fovea_dram_ptr,[],0
	extbu d0
	cmp a2,d0
	beq .L275
	movbu (56,sp),d0
	cmp 1,d0
	beq .L190
	movhu (1633568048),d0
	cmp a2,d0
	beq .L191
	mov (1633568028),d0
	btst 16896,d0
	bne .L192
	mov (608,a3),d1
	cmp a2,d1
	beq .L193
	mov (200,a3),a2
	cmp 0,a2
	bne .L193
	mov (644,a3),a0
	mov a0,(36,sp)
	cmp a2,a0
	beq .L190
	mov 4,d1
	mov a0,d0
	mov a0,(20,sp)
	call _fovea_dram_ptr,[],0
	extbu d0
	mov (20,sp),a0
	cmp a2,d0
	beq .L194
	movhu (184,a0),d0
	movhu d0,(52,sp)
	exthu d0
	cmp 8,d0
	bls .L190
.L194:
	mov 11,d0
	jmp .L274
.L193:
	mov 10,d1
	movbu d1,(57,sp)
	and 16896,d0
	mov d0,a2
	jmp .L195
.L192:
	mov 9,d0
	jmp .L274
.L191:
	mov 8,d0
	jmp .L274
.L188:
	mov 6,d0
	jmp .L274
.L187:
	mov 5,d0
	jmp .L273
.L186:
	mov 4,d0
	jmp .L273
.L185:
	mov 3,d0
	jmp .L273
.L183:
	mov 2,d0
.L273:
	movbu d0,(57,sp)
	mov d3,a2
	jmp .L195
.L190:
	mov (24,sp),a0
	mov (a0),a2
	mov (280,a2),d0
	mov d0,(28,sp)
	mov (_precap+12),d1
	inc d1
	mov a2,d0
	call _precap_walk,[],0
	mov d0,(32,sp)
	cmp 0,d0
	bne .L195
	mov 10,d0
	movbu d0,(58,sp)
.L275:
	mov 7,d0
.L274:
	movbu d0,(57,sp)
.L195:
	movbu (57,sp),d0
	cmp 0,d0
	beq .L199
	mov (_precap+12),d0
	cmp 0,d0
	beq .L208
	mov sp,a1
	add 28,a1
	mov a1,d1
	mov a3,d0
	call _precap_flush,[],0
	movbu (58,sp),d0
	cmp 0,d0
	bne .L208
	movbu (57,sp),d0
	cmp 1,d0
	beq .L208
	mov 18,d0
	jmp .L278
.L199:
	movbu (56,sp),d0
	cmp 1,d0
	bne .L202
	mov d0,(_precap+16)
	mov (_precap+12),d0
	cmp 0,d0
	beq .L203
	mov (608,a3),d0
	cmp 0,d0
	beq .L204
	mov (200,a3),d0
	cmp 0,d0
	bne .L204
	mov (1633568028),d3
	btst 16896,d3
	bne .L204
.L205:
	mov (_precap+12),d0
	cmp 0,d0
	beq .L280
	mov (280,a2),d2
	mov d2,d0
	call _precap_head_id,[],0
	cmp 0,d0
	beq .L204
	mov 20,d1
	mul d1,d0
	mov d0,a0
	movhu (1636069818,a0),d0
	cmp 0,d0
	bne .L204
	movhu (400,a3),d1
	movhu d1,(24,sp)
	mov a3,d0
	call _fw_seq_record_frame,[],0
	movhu (400,a3),d0
	mov d2,a0
	mov (56,a0),d1
	mov (280,a2),a1
	cmp a1,d2
	beq .L204
	mov d1,d2
	and 15,d2
	cmp 3,d2
	beq .L222
	movhu (24,sp),d1
	exthu d0
	inc d0
	cmp d0,d1
	bne .L223
	mov d3,d0
	and 16896,d0
	jmp .L206
.L222:
	mov 6,d0
	jmp .L206
.L223:
	mov 7,d0
.L206:
	mov (_precap+12),d1
	add -1,d1
	mov d1,(_precap+12)
	cmp 0,d0
	bne .L204
	mov (_precap+36),d0
	inc d0
	mov d0,(_precap+36)
	jmp .L205
.L280:
	mov (280,a2),d1
	mov (32,sp),d0
	cmp d0,d1
	beq .L203
.L204:
	mov 16,d0
	movbu d0,(58,sp)
	mov sp,a1
	add 28,a1
	mov a1,(16,sp)
	clr d0
	mov d0,(12,sp)
	mov a2,d1
	mov a3,d0
	call _precap_trim,[],0
.L203:
	mov (_precap+12),d0
	cmp 0,d0
	beq .L208
	movbu (58,sp),d0
	cmp 0,d0
	bne .L208
	mov 13,d0
.L278:
	movbu d0,(58,sp)
.L208:
	mov (_precap+28),d0
	inc d0
	mov d0,(_precap+28)
	mov a3,d0
	call _fw_orig_seq_frame_done,[],0
	mov d0,d2
	jmp .L217
.L202:
	extbu d2
	mov d2,(_precap+16)
	call _fw_psw_get,[],0
	mov d0,(20,sp)
	call _fw_irq_disable_all,[],0
	mov (1633568028),d2
	mov d2,d1
	or 512,d1
	mov d1,(1633568028)
	mov (20,sp),d0
	call _fw_irq_mask_restore,[],0
	mov d2,(44,sp)
	mov a3,d0
	call _fw_orig_seq_frame_done,[],0
	mov d0,d2
	call _fw_psw_get,[],0
	mov d0,(24,sp)
	call _fw_irq_disable_all,[],0
	mov (1633568028),d1
	mov d1,d0
	and -513,d0
	mov d0,(1633568028)
	mov (24,sp),d0
	mov d1,(20,sp)
	call _fw_irq_mask_restore,[],0
	mov (20,sp),d1
	mov d1,(48,sp)
	mov (36,sp),a0
	cmp 0,a0
	beq .L209
	movhu (184,a0),d0
	movhu d0,(54,sp)
.L209:
	mov (44,sp),d0
	or 512,d0
	cmp d1,d0
	beq .L210
	mov 1,d0
	jmp .L276
.L210:
	mov (644,a3),d0
	cmp d0,a0
	bne .L212
	movhu (54,sp),d1
	movhu (52,sp),d0
	cmp d0,d1
	beq .L211
.L212:
	mov 9,d0
.L276:
	movbu d0,(58,sp)
.L211:
	mov (280,a2),d1
	mov (28,sp),d0
	cmp d0,d1
	beq .L213
	mov 2,d0
	call _precap_disarm,[],0
	jmp .L201
.L213:
	mov (_precap+12),d0
	inc d0
	mov d0,(_precap+12)
	mov (_precap+40),d0
	inc d0
	mov d0,(_precap+40)
	movhu (1633568048),d1
	mov d1,a0
	cmp 0,d1
	beq .L224
	movbu (59,sp),d0
	cmp 2,d0
	beq .L214
	cmp 1,d1
	bne .L215
	mov (_precap+12),d0
	cmp 6,d0
	bls .L216
.L215:
	mov 6,d3
	jmp .L214
.L216:
	mov d1,(20,sp)
	call _fw_take_free,[],0
	mov (20,sp),a0
	cmp 0,d0
	bne .L215
	mov (_precap+12),d3
	add -1,d3
	jmp .L214
.L224:
	mov d1,d3
.L214:
	mov sp,a1
	add 28,a1
	mov a1,(16,sp)
	mov d3,(12,sp)
	mov a2,d1
	mov a3,d0
	mov a0,(20,sp)
	call _precap_trim,[],0
	movbu (58,sp),d0
	mov (20,sp),a0
	cmp 0,d0
	bne .L217
	mov (_precap+12),d0
	cmp 7,d0
	bls .L218
	mov 12,d0
	jmp .L277
.L218:
	cmp 0,d3
	bne .L217
	mov (_precap+12),d0
	cmp d3,d0
	beq .L217
	cmp d3,a0
	bne .L281
.L219:
	mov 13,d0
.L277:
	movbu d0,(58,sp)
.L217:
	movbu (58,sp),d0
	call _precap_call_done.isra.0,[],0
.L201:
	mov (_precap+24),d0
	add -1,d0
	mov d0,(_precap+24)
	jmp .L173
.L281:
	movbu (59,sp),d0
	cmp 2,d0
	bne .L217
	jmp .L219
.L173:
	mov d2,d0
	ret [d2,d3,a2,a3],76
	.size	_precap_frame_done, .-_precap_frame_done
	.global _precap_take_fail
	.type	_precap_take_fail, @function
_precap_take_fail:
	movm [a3],(sp)
	add -48,sp
	mov d0,a3
	mov 32,d0
	mov d0,(12,sp)
	clr d1
	mov sp,a0
	mov 16,d0
	add a0,d0
	call _memset,[],0
	mov 2,d0
	movbu d0,(44,sp)
	mov (32848),d0
	cmp 0,d0
	beq .L283
	mov a3,d0
	call _fw_orig_seq_take_fail,[],0
	jmp .L282
.L283:
	mov (_precap+24),d0
	inc d0
	mov d0,(_precap+24)
	mov sp,a0
	mov 16,d1
	add a0,d1
	mov a3,d0
	call _precap_flush,[],0
	mov a3,d0
	call _fw_orig_seq_take_fail,[],0
	movbu (46,sp),d0
	call _precap_call_done.isra.0,[],0
	mov (_precap+24),d0
	add -1,d0
	mov d0,(_precap+24)
.L282:
	ret [a3],52
	.size	_precap_take_fail, .-_precap_take_fail
	.global _precap_take_end
	.type	_precap_take_end, @function
_precap_take_end:
	movm [d2,d3],(sp)
	add -12,sp
	mov d0,d2
	mov (32848),d0
	cmp 0,d0
	beq .L287
	mov d2,d0
	call _fw_orig_seq_take_end,[],0
	jmp .L286
.L287:
	mov (_precap+24),d0
	inc d0
	mov d0,(_precap+24)
	mov d2,d0
	call _fw_orig_seq_take_end,[],0
	mov (1633552292),d3
	mov d2,d0
	call _precap_seq_ok,[],0
	extbu d0
	cmp 0,d0
	beq .L289
	mov (_precap+28),d0
	cmp 0,d0
	bne .L289
	mov (_precap+36),d0
	cmp 0,d0
	bne .L289
	mov (_precap+32),d0
	cmp 0,d0
	beq .L289
	mov (_precap+12),d0
	cmp 0,d0
	bne .L289
	cmp 1,d3
	bne .L289
	mov d2,a0
	mov (404,a0),d0
	btst 65536,d0
	bne .L289
	mov (1633568028),d0
	btst 256,d0
	bne .L289
	mov d2,d0
	call _fw_seq_end_paint_black,[],0
.L289:
	mov (_precap+20),d0
	inc d0
	mov d0,(_precap+20)
	mov (_precap+24),d0
	add -1,d0
	mov d0,(_precap+24)
.L286:
	ret [d2,d3],20
	.size	_precap_take_end, .-_precap_take_end
	.global _precap_main
	.type	_precap_main, @function
_precap_main:
	movm [d2,d3,a2,a3],(sp)
	add -52,sp
	mov (-1735393164),d1
	mov _precap,a2
	mov 1073741823,d0
	sub d1,d0
	mov d0,(64,a2)
	movhu (1636057778),d0
	extbu d0
	mov d0,(68,a2)
	mov 1,d0
	movbu d0,(108,a2)
.L395:
	mov (-1735393164),d0
	mov 1073741823,d1
	sub d0,d1
	mov (64,a2),d0
	mov d1,d2
	sub d0,d2
	asl2 d2
	lsr 2,d2
	mov (60,a2),d0
	add d2,d0
	mov d1,(64,a2)
	mov 1000,d1
	clr d2
	mov d2,mdr
	divu d1,d0
	mov mdr,d1
	mov (56,a2),a3
	add d0,a3
	mov a3,(56,a2)
	mov d1,(60,a2)
	mov 61729,d0
	call _precap_prop,[],0
	mov d0,(4,a2)
	movhu (1635973700),d0
	movhu (-1581154260),d3
	movhu d3,(18,sp)
	movbu (-1581154256),d1
	movbu d1,(28,sp)
	mov (-1581155228),d2
	mov d2,(32,sp)
	mov (-1581155224),d3
	mov d3,(36,sp)
	movhu (1635973700),d2
	movhu (-1581154260),d1
	movbu (-1581154256),d3
	mov d3,mdr
	mov (-1581155228),a0
	mov (-1581155224),a1
	exthu d2
	exthu d0
	cmp d0,d2
	bne .L298
	exthu d1
	movhu (18,sp),d3
	cmp d3,d1
	bne .L298
	mov mdr,d0
	extbu d0
	movbu (28,sp),d3
	cmp d3,d0
	bne .L298
	mov (32,sp),d3
	cmp d3,a0
	bne .L298
	mov (36,sp),d3
	cmp d3,a1
	bne .L298
	mov d2,(72,a2)
	mov d1,(76,a2)
	mov d0,(80,a2)
	mov a0,(84,a2)
	mov a1,(88,a2)
.L298:
	mov (104,a2),d0
	cmp 3,d0
	bne .L299
	call _precap_real_full,[],0
	mov d0,d1
	extbu d1
	movbu (112,a2),d2
	cmp d2,d1
	beq .L299
	movbu d0,(112,a2)
	cmp 0,d1
	beq .L299
	mov (136,a2),d0
	inc d0
	mov d0,(136,a2)
	cmp 1,d0
	bne .L299
	movbu (1,a2),d0
	cmp 0,d0
	beq .L299
	mov (1633569040),d2
	mov d2,d0
	call _precap_seq_ok,[],0
	extbu d0
	cmp 0,d0
	beq .L300
	mov d2,a0
	mov (404,a0),d0
	btst 32768,d0
	bne .L299
.L300:
	mov 1,d0
	movbu d0,(2,a2)
.L299:
	movhu (1636057778),d0
	movhu (1636057776),d1
	mov (68,a2),a1
	mov d0,d2
	sub a1,d2
	extbu d2
	sub d1,d0
	extbu d0
	cmp d0,d2
	bls .L318
	extbu d1
	mov d1,(68,a2)
	mov d0,d2
	jmp .L318
.L319:
	mov (68,a2),a1
	add 818028891,a1
	add a1,a1
	movbu (a1),d0
	cmp 64,d0
	beq .L570
.L302:
	add -1,d2
	mov (68,a2),d0
	inc d0
	extbu d0
	mov d0,(68,a2)
.L318:
	cmp 0,d2
	bne .L319
	jmp .L571
.L570:
	movbu (1,a1),d1
	movbu d1,(28,sp)
	movbu (28,sp),d1
	clr d0
	movbu d0,(94,a2)
	movbu (92,a2),d0
	cmp 0,d0
	beq .L303
	mov (40,a2),a1
	mov (100,a2),d0
	cmp d0,a1
	beq .L306
	cmp 30,d1
	bhi .L305
	mov 2131521536,d0
	lsr d1,d0
	btst 1,d0
	bne .L306
.L305:
	cmp 11,d1
	bls .L307
	mov 6,d0
	mov d1,(20,sp)
	call _precap_failsafe,[],0
	mov (20,sp),d1
	jmp .L308
.L303:
	cmp 28,d1
	beq .L309
.L308:
	cmp 14,d1
	beq .L310
	cmp 24,d1
	bne .L311
.L310:
	movbu (92,a2),d0
	cmp 0,d0
	bne .L309
	movbu (1,a2),d3
	mov (40,a2),a1
	movhu d0,(_precap+94)
	movhu d0,(_precap+96)
	movhu d0,(_precap+98)
	mov 1,d0
	movbu d0,(92,a2)
	movbu d3,(93,a2)
	mov a1,(100,a2)
	mov d3,d0
	extbu d0
	cmp 0,d0
	bne .L309
	mov d0,(36,a2)
	mov d0,(32,a2)
	mov d0,(28,a2)
	jmp .L309
.L311:
	cmp 19,d1
	beq .L307
	cmp 11,d1
	bhi .L309
.L307:
	movbu (92,a2),d0
	cmp 0,d0
	beq .L309
	clr d0
	movbu d0,(92,a2)
	movbu (93,a2),d0
	cmp 0,d0
	beq .L309
	mov 1,d3
	movbu d3,(144,a2)
	mov a3,(148,a2)
.L309:
	mov 1,d0
	cmp 5,d1
	beq .L312
	clr d0
.L312:
	movbu d0,(109,a2)
	cmp 5,d1
	bne .L313
	mov a3,(120,a2)
.L313:
	mov (104,a2),d0
	cmp 3,d0
	bne .L302
	cmp 24,d1
	bne .L314
	mov 1,d0
	movbu d0,(110,a2)
	jmp .L302
.L314:
	cmp 30,d1
	bne .L315
	mov (136,a2),d0
	cmp 0,d0
	beq .L316
	call _precap_real_full,[],0
	extbu d0
	cmp 0,d0
	bne .L316
	mov 4,d0
	jmp .L550
.L316:
	mov a3,(128,a2)
	mov 1,d1
	movbu d1,(113,a2)
	mov 5,d0
.L550:
	mov d0,(104,a2)
	mov a3,(116,a2)
	jmp .L302
.L315:
	movbu (28,sp),d3
	cmp 29,d3
	bhi .L317
	mov 1040201888,d0
	lsr d1,d0
	btst 1,d0
	bne .L302
.L317:
	mov 26,d0
	call _precap_failsafe,[],0
	jmp .L302
.L571:
	movbu (92,a2),d0
	cmp d2,d0
	beq .L320
	movbu (94,a2),d0
	cmp d2,d0
	beq .L320
	movbu (95,a2),d0
	cmp d2,d0
	bne .L320
	mov (96,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 1999,d0
	bls .L320
	movhu (-1581086948),d0
	cmp d2,d0
	bne .L320
	mov (40,a2),d1
	mov (100,a2),d0
	cmp d0,d1
	beq .L320
	mov 1,d3
	movbu d3,(95,a2)
	mov 5,d0
	call _precap_failsafe,[],0
.L320:
	mov (1633569040),a1
	mov (1633552292),d3
	mov (16,a2),d0
	cmp 2,d0
	bne .L398
	mov 5000,a0
	mov a0,(28,sp)
	jmp .L321
.L398:
	mov 30000,d1
	mov d1,(28,sp)
.L321:
	movbu (144,a2),d0
	cmp 0,d0
	beq .L322
	movbu (92,a2),d0
	cmp 0,d0
	bne .L322
	mov a1,d0
	mov a1,(24,sp)
	call _precap_seq_ok,[],0
	extbu d0
	mov (24,sp),a1
	cmp 0,d0
	beq .L399
	movhu (400,a1),d1
	jmp .L323
.L399:
	mov -1,d1
.L323:
	mov 1636069800,a1
.L324:
	movhu (a1),d0
	not d0
	inc d0
	lsr 31,d0
	add d0,d2
	add 20,a1
	cmp 1636070380,a1
	bne .L324
	mov d1,(20,sp)
	call _precap_pools_full,[],0
	extbu d0
	mov (20,sp),d1
	cmp 0,d0
	beq .L325
	cmp 0,d2
	bne .L325
	mov (12,a2),d0
	or d3,d0
	or d1,d0
	cmp d2,d0
	bne .L325
	movbu d2,(144,a2)
	jmp .L322
.L325:
	mov (148,a2),d1
	mov a3,d0
	sub d1,d0
	mov (28,sp),a0
	cmp a0,d0
	bcs .L322
	clr d0
	movbu d0,(144,a2)
	mov (12,a2),d0
	cmp 0,d0
	beq .L326
	mov 13,d0
	jmp .L551
.L326:
	cmp d0,d2
	beq .L327
	mov 14,d0
	jmp .L551
.L327:
	call _precap_pools_full,[],0
	extbu d0
	cmp 0,d0
	bne .L328
	mov 4,d0
	jmp .L551
.L328:
	cmp 0,d3
	beq .L329
	mov 15,d0
	jmp .L551
.L329:
	mov 17,d0
.L551:
	call _precap_failsafe,[],0
.L322:
	movbu (52,a2),d0
	cmp 0,d0
	beq .L330
	mov _precap_slots,a0
	mov _precap+156,d2
	mov _precap_slots+36,d3
.L332:
	mov (a0),a1
	mov (a1),d1
	mov d2,a1
	mov (a1),d0
	cmp 0,d0
	beq .L331
	cmp d0,d1
	beq .L331
	mov 8,d0
	mov d1,(20,sp)
	mov a0,(24,sp)
	call _precap_failsafe,[],0
	mov (24,sp),a0
	mov (4,a0),d0
	mov (20,sp),d1
	cmp d0,d1
	bne .L331
	clr d0
	mov d2,a1
	mov d0,(a1)
.L331:
	add 12,a0
	add 4,d2
	cmp a0,d3
	bne .L332
.L330:
	mov (8,a2),d0
	cmp 0,d0
	beq .L333
	movbu (53,a2),d0
	cmp 0,d0
	bne .L333
	mov (8,a2),d0
	call _precap_failsafe,[],0
.L333:
	movbu (113,a2),d0
	cmp 0,d0
	beq .L334
	mov (76,a2),d1
	mov (72,a2),d0
	cmp d0,d1
	bne .L335
	clr d0
	movbu d0,(113,a2)
	jmp .L334
.L335:
	mov (128,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 200,d0
	bls .L334
	clr d0
	movbu d0,(113,a2)
	mov 24,d0
	call _precap_failsafe,[],0
.L334:
	mov (104,a2),d0
	cmp 3,d0
	bne .L336
	mov (84,a2),d0
	mov (88,a2),d1
	cmp d1,d0
	bcc .L552
	add 60,d0
.L552:
	sub d1,d0
	cmp 5,d0
	bhi .L339
	mov a3,(132,a2)
	jmp .L340
.L339:
	cmp 47,d0
	bls .L341
	mov 27,d0
	jmp .L553
.L341:
	mov (132,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 200,d0
	bls .L340
	mov 28,d0
.L553:
	call _precap_failsafe,[],0
.L336:
	mov (104,a2),d0
	cmp 2,d0
	beq .L342
	bhi .L343
	mov (80,a2),d1
	cmp 0,d0
	bne .L547
	jmp .L572
.L343:
	cmp 4,d0
	beq .L346
	cmp 5,d0
	beq .L347
	cmp 3,d0
	bne .L348
	jmp .L340
.L572:
	movbu (108,a2),d0
	cmp 0,d0
	beq .L349
	btst 2,d1
	beq .L348
	call _precap_real_full,[],0
	mov d0,d1
	extbu d1
	cmp 0,d1
	bne .L348
	jmp .L559
.L349:
	btst 2,d1
	bne .L348
	call _precap_real_full,[],0
	extbu d0
	cmp 0,d0
	bne .L348
	mov (76,a2),d0
	btst 1,d0
	beq .L348
	call _precap_gate,[],0
	mov d0,d2
	call _precap_ready,[],0
	extbu d0
	cmp 0,d0
	beq .L350
	cmp 0,d2
	beq .L351
.L350:
	mov 1,d0
.L559:
	movbu d0,(108,a2)
	jmp .L348
.L351:
	movhu d2,(110,a2)
	mov d2,(136,a2)
	mov 1,d0
	jmp .L563
.L547:
	btst 2,d1
	bne .L567
	call _precap_real_full,[],0
	extbu d0
	cmp 0,d0
	beq .L353
	mov 2,d0
	jmp .L563
.L353:
	call _precap_gate,[],0
	mov d0,d2
	call _precap_ready,[],0
	extbu d0
	cmp 0,d0
	beq .L567
	cmp 0,d2
	bne .L567
	movbu (109,a2),d0
	cmp d2,d0
	beq .L348
	mov (120,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 299,d0
	bls .L348
	movhu (1636057244),d0
	cmp 5,d0
	bne .L348
	mov (12,a2),d2
	cmp 0,d2
	beq .L356
	mov 21,d0
	jmp .L558
.L356:
	mov d2,(16,a2)
	mov d2,(36,a2)
	mov d2,(32,a2)
	mov d2,(28,a2)
	movbu d2,(2,a2)
	mov (20,a2),d0
	mov d0,(140,a2)
	mov 1,d0
	movbu d0,(1,a2)
	mov d2,d0
	call _precap_inject,[],0
	cmp d2,d0
	beq .L357
	movbu d2,(1,a2)
	cmp 1,d0
	bne .L348
	mov 20,d0
	jmp .L558
.L357:
	mov a3,(124,a2)
	mov a3,(132,a2)
	movbu d0,(112,a2)
	mov 3,d0
	jmp .L563
.L342:
	mov (80,a2),d0
	btst 2,d0
	beq .L348
	call _precap_real_full,[],0
	extbu d0
	cmp 0,d0
	bne .L348
	jmp .L568
.L340:
	movbu (110,a2),d0
	cmp 0,d0
	bne .L358
	mov (124,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 1000,d0
	bls .L358
	mov 22,d0
	jmp .L558
.L358:
	mov (80,a2),d0
	btst 2,d0
	beq .L348
	call _precap_real_full,[],0
	extbu d0
	cmp 0,d0
	bne .L348
	mov (76,a2),d0
	btst 1,d0
	bne .L566
	mov 1,d0
	call _precap_inject,[],0
	cmp 0,d0
	bne .L360
	mov 1,d1
	movbu d1,(111,a2)
	mov a3,(128,a2)
	movbu d1,(113,a2)
	jmp .L566
.L360:
	cmp 1,d0
	bne .L348
	mov 23,d0
.L558:
	call _precap_failsafe,[],0
	jmp .L348
.L347:
	mov (76,a2),d0
	btst 1,d0
	bne .L566
	movbu (111,a2),d0
	cmp 0,d0
	bne .L566
	call _precap_real_full,[],0
	mov d0,d2
	extbu d2
	cmp 0,d2
	bne .L560
	mov 1,d0
	call _precap_inject,[],0
	cmp d2,d0
	bne .L364
	mov 1,d2
	movbu d2,(111,a2)
	mov a3,(128,a2)
	movbu d2,(113,a2)
.L566:
	mov 4,d0
.L563:
	mov d0,(104,a2)
.L560:
	mov a3,(116,a2)
	jmp .L348
.L364:
	mov (116,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 2000,d0
	bls .L348
	jmp .L561
.L346:
	movbu (92,a2),d0
	cmp 0,d0
	bne .L400
	mov 1,d2
	movhu (1636057244),d1
	cmp 11,d1
	bls .L365
.L400:
	clr d2
.L365:
	movbu (1,a2),d0
	cmp 0,d0
	beq .L367
	movbu (52,a2),d0
	cmp 0,d0
	beq .L367
	mov (20,a2),d1
	mov (140,a2),d0
	cmp 0,d2
	beq .L368
	cmp d0,d1
.L555:
	bne .L567
.L368:
	mov (116,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 2000,d0
	bls .L348
	cmp 0,d2
	beq .L369
.L567:
	clr d0
.L568:
	mov d0,(104,a2)
	jmp .L556
.L369:
	mov 25,d0
	call _precap_failsafe,[],0
.L561:
	mov d2,(104,a2)
.L556:
	mov a3,(116,a2)
	call _precap_enter.part.0,[],0
.L348:
	mov 4,d0
	call _precap_gate_n,[],0
	mov d0,d2
	mov 1,d0
	cmp 0,d2
	beq .L370
	clr d0
.L370:
	movbu d0,(44,a2)
	cmp 0,d2
	beq .L371
	movbu (53,a2),d0
	cmp 0,d0
	beq .L371
	movbu (52,a2),d0
	cmp 0,d0
	bne .L371
	mov (104,a2),d0
	cmp 0,d0
	bne .L371
	movbu d0,(53,a2)
	mov d0,(8,a2)
.L371:
	mov (12,a2),d0
	cmp 0,d0
	bne .L372
	movbu (1,a2),d0
	cmp 0,d0
	bne .L372
	mov (24,a2),d0
	cmp 0,d0
	bne .L372
	mov (104,a2),d0
	cmp 2,d0
	bhi .L372
	movhu (1636057244),d0
	cmp 0,d0
	bne .L372
	movhu (1633568048),d0
	cmp 0,d0
	bne .L372
	mov (1633552292),d3
	cmp d0,d3
	bne .L372
	movbu (52,a2),d0
	cmp d3,d0
	beq .L373
	cmp d3,d2
	bne .L374
	movbu (53,a2),d0
	cmp d2,d0
	beq .L372
.L374:
	clr d0
	movbu d0,(a2)
	mov _precap+156,d2
	mov _precap_slots,a1
.L378:
	mov d2,a0
	mov (a0),d1
	cmp 0,d1
	beq .L401
	mov (4,a1),d0
	mov d0,(12,sp)
	mov d3,d0
	mov a1,(24,sp)
	call _precap_slot_swap,[],0
	mov (24,sp),a1
	cmp 0,d0
	bne .L375
	mov d2,a0
	mov d0,(a0)
	jmp .L375
.L401:
	mov d1,d0
.L375:
	mov d3,d1
	asl2 d1
	mov sp,a0
	add 40,a0
	add d1,a0
	mov d0,(a0)
	inc d3
	add 4,d2
	add 12,a1
	cmp 3,d3
	bne .L378
	clr d0
	movbu d0,(52,a2)
	clr d0
	mov d0,(_precap_plan)
	call _fw_rec_plan,[],0
	mov (40,sp),d0
	mov (44,sp),d1
	or d1,d0
	mov (48,sp),d1
	or d1,d0
	beq .L372
	mov 8,d0
	jmp .L564
.L373:
	cmp 0,d2
	bne .L372
	movbu (53,a2),d0
	cmp d2,d0
	bne .L372
	mov (1633569040),d3
	mov 4,d1
	mov d3,d0
	call _fovea_dram_ptr,[],0
	extbu d0
	cmp d2,d0
	beq .L380
	mov d3,a1
	mov (a1),d2
.L380:
	mov (1622452000),d3
	mov (1622452044),d1
	mov (1622452880),a1
	movbu (-1581154236),d0
	btst 8,d0
	beq .L372
	cmp 1622448528,d2
	bne .L372
	mov 1,d0
	cmp 1618878595,d1
	beq .L383
	clr d0
.L383:
	mov 1,d1
	cmp 1618877616,d3
	beq .L384
	clr d1
.L384:
	and d1,d0
	btst 1,d0
	beq .L389
	cmp 1618895980,a1
	beq .L381
.L389:
	mov 19,d0
.L564:
	call _precap_failsafe,[],0
	jmp .L372
.L381:
	mov 1,d2
	mov d2,(_precap_plan)
	call _fw_rec_plan,[],0
	clr d0
	mov d0,(8,a2)
	movbu d2,(a2)
	mov d2,d0
	call _precap_slot_replace,[],0
	cmp 0,d0
	bne .L548
	mov 2,d0
	call _precap_slot_replace,[],0
	cmp 0,d0
	beq .L573
.L548:
	movbu d2,(52,a2)
	jmp .L389
.L573:
	call _precap_slot_replace,[],0
	movbu d2,(52,a2)
	cmp 0,d0
	bne .L389
.L372:
	movbu (53,a2),d0
	cmp 0,d0
	bne .L390
	movbu (44,a2),d0
	cmp 0,d0
	beq .L390
	mov (80,a2),d0
	btst 2,d0
	beq .L391
	call _precap_real_full,[],0
	extbu d0
	cmp 0,d0
	bne .L391
.L390:
	clr d0
	jmp .L565
.L391:
	movbu (184,a2),d0
	cmp 0,d0
	bne .L392
	call _precap_ready,[],0
	extbu d0
	cmp 0,d0
	beq .L392
	call _precap_gate,[],0
	cmp 0,d0
	bne .L392
	mov 1,d0
.L565:
	movbu d0,(184,a2)
.L392:
	mov (176,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 29,d0
	bls .L393
	mov a3,(176,a2)
	mov (1633584060),d2
	mov (_pc_sign_panel),d0
	cmp 0,d0
	beq .L393
	mov 4,d1
	mov d2,d0
	call _fovea_dram_ptr,[],0
	extbu d0
	cmp 0,d0
	beq .L393
	mov d2,a0
	mov (412,a0),d1
	mov (_pc_sign_panel),d0
	cmp d0,d1
	bne .L393
	mov (168,a2),d1
	movbu (184,a2),d0
	cmp d0,d1
	beq .L393
	movbu (172,a2),d0
	cmp 0,d0
	beq .L394
	mov (180,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 1999,d0
	bls .L393
.L394:
	mov 1,d0
	movbu d0,(172,a2)
	mov a3,(180,a2)
	mov 32328,d0
	call _fw_post,[],0
	cmp 0,d0
	bne .L393
	movbu d0,(172,a2)
.L393:
	mov 10,d0
	call _fovea_task_sleep,[],0
	jmp .L395
.L367:
	cmp d0,d2
	jmp .L555
.L306:
	cmp 28,d1
	bne .L308
	mov 1,d0
	movhu d0,(94,a2)
	mov a3,(96,a2)
	jmp .L309
	.size	_precap_main, .-_precap_main
	.global _pc_notice
	.type	_pc_notice, @function
_pc_notice:
	add -20,sp
	mov (_precap+48),d0
	cmp 0,d0
	bgt .L574
	mov (_precap+152),d0
	cmp 0,d0
	bne .L574
	mov (32848),d0
	cmp 0,d0
	bne .L574
	mov 4,d0
	call _precap_gate_n,[],0
	cmp 0,d0
	bne .L574
	mov 4096,d0
	call _fw_malloc,[],0
	cmp 0,a0
	beq .L576
	mov 60,d0
	mov d0,(12,sp)
	mov 4096,d1
	mov a0,d0
	mov a0,(16,sp)
	call _fw_precap_task,[],0
	mov d0,(_precap+48)
	cmp 0,d0
	bgt .L574
	mov (16,sp),d0
	call _fw_free,[],0
.L576:
	mov 29,d0
	mov d0,(_precap+152)
.L574:
	ret [],20
	.size	_pc_notice, .-_pc_notice
	.global _pc_sign
	.type	_pc_sign, @function
_pc_sign:
	movm [d2],(sp)
	mov d0,d1
	movbu (_precap+184),d0
	clr d2
	movbu d2,(_precap+172)
	cmp 0,d1
	beq .L581
	mov d0,(_precap+168)
.L581:
	retf [d2],4
	.size	_pc_sign, .-_pc_sign
	.section	.rodata
	.align 1
	.type	_precap_gate_props, @object
	.size	_precap_gate_props, 52
_precap_gate_props:
	.hword	-31855
	.byte	0
	.byte	1
	.hword	-31311
	.byte	0
	.byte	2
	.hword	-3839
	.byte	0
	.byte	1
	.hword	-29279
	.byte	0
	.byte	1
	.hword	-31839
	.byte	0
	.byte	0
	.hword	-3807
	.byte	0
	.byte	0
	.hword	-16351
	.byte	1
	.byte	2
	.hword	-31247
	.byte	0
	.byte	0
	.hword	-26943
	.byte	0
	.byte	0
	.hword	-26910
	.byte	0
	.byte	0
	.hword	-8687
	.byte	0
	.byte	0
	.hword	-5807
	.byte	0
	.byte	0
	.hword	-15838
	.byte	1
	.byte	2
	.align 2
	.type	_precap_pools, @object
	.size	_precap_pools, 12
_precap_pools:
	.long	-1581086968
	.long	-1581086900
	.long	-1581084640
	.align 2
	.type	_precap_slots, @object
	.size	_precap_slots, 36
_precap_slots:
	.long	1622452000
	.long	1618877616
	.long	_seq_frame_done_cb
	.long	1622452044
	.long	1618878595
	.long	_seq_take_fail_cb
	.long	1622452880
	.long	1618895980
	.long	_seq_take_end_cb
	.ident	"GCC: (GNU) 16.2.0"
