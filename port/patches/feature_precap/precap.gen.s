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
	mov (_precap+80),d0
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
	movbu (56,a0),d0
	cmp 0,d0
	bne .L76
.L78:
	clr d0
	jmp .L77
.L76:
	movbu (a0),d0
	cmp 0,d0
	beq .L78
	movbu (57,a0),d0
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
	mov d3,(_precap+164,a0)
.L88:
	ret [d2,d3],24
	.size	_precap_slot_replace, .-_precap_slot_replace
	.type	_precap_gate, @function
_precap_gate:
	movm [d2,a2],(sp)
	add -12,sp
	mov 12,d0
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
	movbu d0,(_precap+116)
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
	movbu (_precap+57),d0
	cmp 0,d0
	bne .L130
	mov 1,d0
	movbu d0,(_precap+57)
	mov d2,(_precap+160)
	mov (_precap+112),d0
	and -3,d0
	cmp 1,d0
	bne .L130
	mov 5,d0
	mov d0,(_precap+112)
	mov (_precap+64),d0
	mov d0,(_precap+124)
.L130:
	ret [d2],16
	.size	_precap_failsafe, .-_precap_failsafe
	.type	_pc_image, @function
_pc_image:
	add -12,sp
	movbu (_precap+44),d0
	cmp 0,d0
	beq .L133
	movbu (_precap+57),d0
	cmp 0,d0
	bne .L136
	call _precap_gate,[],0
	cmp 0,d0
	beq .L137
	mov 2,d0
	jmp .L133
.L136:
	mov 3,d0
	jmp .L133
.L137:
	mov 1,d0
.L133:
	ret [],12
	.size	_pc_image, .-_pc_image
	.type	_precap_flush, @function
_precap_flush:
	movm [d2,d3,a2,a3],(sp)
	add -20,sp
	mov d0,d3
	mov d1,a2
	mov _precap,a3
	mov (12,a3),d0
	cmp 0,d0
	beq .L139
	mov d3,d0
	call _precap_seq_ok,[],0
	extbu d0
	cmp 0,d0
	beq .L139
	mov d3,a0
	mov (520,a0),d2
	mov 4,d1
	mov d2,d0
	call _fovea_dram_ptr,[],0
	extbu d0
	cmp 0,d0
	bne .L141
.L142:
	mov 10,d0
	jmp .L155
.L141:
	mov (12,a3),d1
	mov d2,d0
	call _precap_walk,[],0
	cmp 0,d0
	beq .L142
	mov a2,(16,sp)
	clr d0
	mov d0,(12,sp)
	mov d2,d1
	mov d3,d0
	call _precap_trim,[],0
	mov (12,a3),d0
	cmp 0,d0
	beq .L139
	movbu (30,a2),d0
	cmp 0,d0
	bne .L139
	mov 13,d0
.L155:
	movbu d0,(30,a2)
.L139:
	ret [d2,d3,a2,a3],36
	.size	_precap_flush, .-_precap_flush
	.type	_precap_call_done.isra.0, @function
_precap_call_done.isra.0:
	add -12,sp
	extbu d0
	cmp 0,d0
	beq .L157
	call _precap_disarm,[],0
.L157:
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
	bne .L164
	movhu (12,sp),d0
	and d3,d0
	exthu d0
	jmp .L172
.L164:
	mov d3,d0
	exthu d0
	not d0
	movhu (12,sp),d2
	and d2,d0
.L172:
	cmp a0,a1
	beq .L166
.L168:
	mov -1,d0
	jmp .L163
.L166:
	movhu (12,sp),d2
	xor d3,d2
	exthu d2
	cmp 1,d2
	bhi .L168
	btst 1,d0
	beq .L168
	mov 257,d0
	call _fw_ui_key_inject_level,[],0
	clr d1
	sub d0,d1
	or d1,d0
	lsr 31,d0
.L163:
	ret [d2,d3],28
	.size	_precap_inject, .-_precap_inject
	.global _memset
	.type	_memset, @function
_memset:
	movm [a2],(sp)
	mov (16,sp),a1
	mov 0,a0
.L175:
	cmp a0,a1
	beq .L178
	mov a0,a2
	add d0,a2
	movbu d1,(a2)
	inc a0
	jmp .L175
.L178:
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
	beq .L180
	call _fw_orig_seq_frame_done,[],0
	mov d0,d2
	jmp .L179
.L180:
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
	beq .L182
	mov (404,a3),d0
	mov d0,(40,sp)
.L182:
	mov (_precap+16),d0
	cmp 1,d0
	beq .L183
	mov (_precap+16),d0
	cmp 2,d0
	bne .L184
.L183:
	mov (_precap+16),d2
	jmp .L185
.L184:
	movbu (_precap+2),d0
	cmp 0,d0
	beq .L186
	mov 1,d0
	movbu d0,(56,sp)
	mov 1,d2
	jmp .L185
.L186:
	mov (40,sp),d2
	lsr 14,d2
	and 2,d2
.L185:
	movbu d2,(59,sp)
	movbu (_precap),d0
	cmp 0,d0
	bne .L187
	mov 1,d0
	jmp .L279
.L187:
	movbu (_precap+1),d0
	cmp 0,d0
	beq .L189
	mov d2,d0
	extbu d0
	cmp 1,d0
	bne .L190
	movbu (56,sp),d0
	cmp 1,d0
	bne .L191
.L190:
	movbu (1636071684),d0
	cmp 3,d0
	bne .L192
	movbu (1636072066),d0
	cmp 2,d0
	bne .L192
	mov (_precap+4),a2
	cmp 0,a2
	bne .L193
	mov a3,d0
	call _precap_seq_ok,[],0
	extbu d0
	cmp a2,d0
	beq .L194
	mov 520,a1
	add a3,a1
	mov a1,(24,sp)
	mov 4,d1
	mov (a1),d0
	call _fovea_dram_ptr,[],0
	extbu d0
	cmp a2,d0
	beq .L281
	movbu (56,sp),d0
	cmp 1,d0
	beq .L196
	movhu (1633568048),d0
	cmp a2,d0
	beq .L197
	mov (1633568028),d0
	btst 16896,d0
	bne .L198
	mov (608,a3),d1
	cmp a2,d1
	beq .L199
	mov (200,a3),a2
	cmp 0,a2
	bne .L199
	mov (644,a3),a0
	mov a0,(36,sp)
	cmp a2,a0
	beq .L196
	mov 4,d1
	mov a0,d0
	mov a0,(20,sp)
	call _fovea_dram_ptr,[],0
	extbu d0
	mov (20,sp),a0
	cmp a2,d0
	beq .L200
	movhu (184,a0),d0
	movhu d0,(52,sp)
	exthu d0
	cmp 8,d0
	bls .L196
.L200:
	mov 11,d0
	jmp .L280
.L199:
	mov 10,d1
	movbu d1,(57,sp)
	and 16896,d0
	mov d0,a2
	jmp .L201
.L198:
	mov 9,d0
	jmp .L280
.L197:
	mov 8,d0
	jmp .L280
.L194:
	mov 6,d0
	jmp .L280
.L193:
	mov 5,d0
	jmp .L279
.L192:
	mov 4,d0
	jmp .L279
.L191:
	mov 3,d0
	jmp .L279
.L189:
	mov 2,d0
.L279:
	movbu d0,(57,sp)
	mov d3,a2
	jmp .L201
.L196:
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
	bne .L201
	mov 10,d0
	movbu d0,(58,sp)
.L281:
	mov 7,d0
.L280:
	movbu d0,(57,sp)
.L201:
	movbu (57,sp),d0
	cmp 0,d0
	beq .L205
	mov (_precap+12),d0
	cmp 0,d0
	beq .L214
	mov sp,a1
	add 28,a1
	mov a1,d1
	mov a3,d0
	call _precap_flush,[],0
	movbu (58,sp),d0
	cmp 0,d0
	bne .L214
	movbu (57,sp),d0
	cmp 1,d0
	beq .L214
	mov 18,d0
	jmp .L284
.L205:
	movbu (56,sp),d0
	cmp 1,d0
	bne .L208
	mov d0,(_precap+16)
	mov (_precap+12),d0
	cmp 0,d0
	beq .L209
	mov (608,a3),d0
	cmp 0,d0
	beq .L210
	mov (200,a3),d0
	cmp 0,d0
	bne .L210
	mov (1633568028),d3
	btst 16896,d3
	bne .L210
.L211:
	mov (_precap+12),d0
	cmp 0,d0
	beq .L286
	mov (280,a2),d2
	mov d2,d0
	call _precap_head_id,[],0
	cmp 0,d0
	beq .L210
	mov 20,d1
	mul d1,d0
	mov d0,a0
	movhu (1636069818,a0),d0
	cmp 0,d0
	bne .L210
	movhu (400,a3),d1
	movhu d1,(24,sp)
	mov a3,d0
	call _fw_seq_record_frame,[],0
	movhu (400,a3),d0
	mov d2,a0
	mov (56,a0),d1
	mov (280,a2),a1
	cmp a1,d2
	beq .L210
	mov d1,d2
	and 15,d2
	cmp 3,d2
	beq .L228
	movhu (24,sp),d1
	exthu d0
	inc d0
	cmp d0,d1
	bne .L229
	mov d3,d0
	and 16896,d0
	jmp .L212
.L228:
	mov 6,d0
	jmp .L212
.L229:
	mov 7,d0
.L212:
	mov (_precap+12),d1
	add -1,d1
	mov d1,(_precap+12)
	cmp 0,d0
	bne .L210
	mov (_precap+36),d0
	inc d0
	mov d0,(_precap+36)
	jmp .L211
.L286:
	mov (280,a2),d1
	mov (32,sp),d0
	cmp d0,d1
	beq .L209
.L210:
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
.L209:
	mov (_precap+12),d0
	cmp 0,d0
	beq .L214
	movbu (58,sp),d0
	cmp 0,d0
	bne .L214
	mov 13,d0
.L284:
	movbu d0,(58,sp)
.L214:
	mov (_precap+28),d0
	inc d0
	mov d0,(_precap+28)
	mov a3,d0
	call _fw_orig_seq_frame_done,[],0
	mov d0,d2
	jmp .L223
.L208:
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
	beq .L215
	movhu (184,a0),d0
	movhu d0,(54,sp)
.L215:
	mov (44,sp),d0
	or 512,d0
	cmp d1,d0
	beq .L216
	mov 1,d0
	jmp .L282
.L216:
	mov (644,a3),d0
	cmp d0,a0
	bne .L218
	movhu (54,sp),d1
	movhu (52,sp),d0
	cmp d0,d1
	beq .L217
.L218:
	mov 9,d0
.L282:
	movbu d0,(58,sp)
.L217:
	mov (280,a2),d1
	mov (28,sp),d0
	cmp d0,d1
	beq .L219
	mov 2,d0
	call _precap_disarm,[],0
	jmp .L207
.L219:
	mov (_precap+12),d0
	inc d0
	mov d0,(_precap+12)
	mov (_precap+40),d0
	inc d0
	mov d0,(_precap+40)
	movhu (1633568048),d1
	mov d1,a0
	cmp 0,d1
	beq .L230
	movbu (59,sp),d0
	cmp 2,d0
	beq .L220
	cmp 1,d1
	bne .L221
	mov (_precap+12),d0
	cmp 6,d0
	bls .L222
.L221:
	mov 6,d3
	jmp .L220
.L222:
	mov d1,(20,sp)
	call _fw_take_free,[],0
	mov (20,sp),a0
	cmp 0,d0
	bne .L221
	mov (_precap+12),d3
	add -1,d3
	jmp .L220
.L230:
	mov d1,d3
.L220:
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
	bne .L223
	mov (_precap+12),d0
	cmp 7,d0
	bls .L224
	mov 12,d0
	jmp .L283
.L224:
	cmp 0,d3
	bne .L223
	mov (_precap+12),d0
	cmp d3,d0
	beq .L223
	cmp d3,a0
	bne .L287
.L225:
	mov 13,d0
.L283:
	movbu d0,(58,sp)
.L223:
	movbu (58,sp),d0
	call _precap_call_done.isra.0,[],0
.L207:
	mov (_precap+24),d0
	add -1,d0
	mov d0,(_precap+24)
	jmp .L179
.L287:
	movbu (59,sp),d0
	cmp 2,d0
	bne .L223
	jmp .L225
.L179:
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
	beq .L289
	mov a3,d0
	call _fw_orig_seq_take_fail,[],0
	jmp .L288
.L289:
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
.L288:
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
	beq .L293
	mov d2,d0
	call _fw_orig_seq_take_end,[],0
	jmp .L292
.L293:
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
	beq .L295
	mov (_precap+28),d0
	cmp 0,d0
	bne .L295
	mov (_precap+36),d0
	cmp 0,d0
	bne .L295
	mov (_precap+32),d0
	cmp 0,d0
	beq .L295
	mov (_precap+12),d0
	cmp 0,d0
	bne .L295
	cmp 1,d3
	bne .L295
	mov d2,a0
	mov (404,a0),d0
	btst 65536,d0
	bne .L295
	mov (1633568028),d0
	btst 256,d0
	bne .L295
	mov d2,d0
	call _fw_seq_end_paint_black,[],0
.L295:
	mov (_precap+20),d0
	inc d0
	mov d0,(_precap+20)
	mov (_precap+24),d0
	add -1,d0
	mov d0,(_precap+24)
.L292:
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
	mov d0,(72,a2)
	movhu (1636057778),d0
	extbu d0
	mov d0,(76,a2)
	mov 1,d0
	movbu d0,(116,a2)
.L397:
	mov (-1735393164),d0
	mov 1073741823,d1
	sub d0,d1
	mov (72,a2),d0
	mov d1,d2
	sub d0,d2
	asl2 d2
	lsr 2,d2
	mov (68,a2),d0
	add d2,d0
	mov d1,(72,a2)
	mov 1000,d1
	clr d2
	mov d2,mdr
	divu d1,d0
	mov mdr,d1
	mov (64,a2),a3
	add d0,a3
	mov a3,(64,a2)
	mov d1,(68,a2)
	mov 61729,d0
	call _precap_prop,[],0
	mov d0,(4,a2)
	movhu (1635973700),d3
	movhu (-1581154260),d0
	movhu d0,(18,sp)
	movbu (-1581154256),d1
	movbu d1,(28,sp)
	mov (-1581155228),d2
	mov d2,(32,sp)
	mov (-1581155224),a0
	mov a0,(36,sp)
	movhu (1635973700),d1
	movhu (-1581154260),d0
	movbu (-1581154256),d2
	mov d2,mdr
	mov (-1581155228),a0
	mov (-1581155224),a1
	exthu d1
	exthu d3
	cmp d3,d1
	bne .L304
	exthu d0
	movhu (18,sp),d2
	cmp d2,d0
	bne .L304
	mov mdr,d2
	extbu d2
	movbu (28,sp),d3
	cmp d3,d2
	bne .L304
	mov (32,sp),d3
	cmp d3,a0
	bne .L304
	mov (36,sp),d3
	cmp d3,a1
	bne .L304
	mov d1,(80,a2)
	mov d0,(84,a2)
	mov d2,(88,a2)
	mov a0,(92,a2)
	mov a1,(96,a2)
.L304:
	mov (112,a2),d0
	cmp 3,d0
	bne .L305
	call _precap_real_full,[],0
	mov d0,d1
	extbu d1
	movbu (120,a2),d2
	cmp d2,d1
	beq .L305
	movbu d0,(120,a2)
	cmp 0,d1
	beq .L305
	mov (144,a2),d0
	inc d0
	mov d0,(144,a2)
	cmp 1,d0
	bne .L305
	movbu (1,a2),d0
	cmp 0,d0
	beq .L305
	mov (1633569040),d2
	mov d2,d0
	call _precap_seq_ok,[],0
	extbu d0
	cmp 0,d0
	beq .L306
	mov d2,a0
	mov (404,a0),d0
	btst 32768,d0
	bne .L305
.L306:
	mov 1,d0
	movbu d0,(2,a2)
.L305:
	movhu (1636057778),d0
	movhu (1636057776),d1
	mov (76,a2),a1
	mov d0,d2
	sub a1,d2
	extbu d2
	sub d1,d0
	extbu d0
	cmp d0,d2
	bls .L324
	extbu d1
	mov d1,(76,a2)
	mov d0,d2
	jmp .L324
.L325:
	mov (76,a2),a1
	add 818028891,a1
	add a1,a1
	movbu (a1),d0
	cmp 64,d0
	beq .L560
.L308:
	add -1,d2
	mov (76,a2),d0
	inc d0
	extbu d0
	mov d0,(76,a2)
.L324:
	cmp 0,d2
	bne .L325
	jmp .L561
.L560:
	movbu (1,a1),d1
	movbu d1,(28,sp)
	movbu (28,sp),d1
	clr d0
	movbu d0,(102,a2)
	movbu (100,a2),d0
	cmp 0,d0
	beq .L309
	mov (40,a2),a1
	mov (108,a2),d0
	cmp d0,a1
	beq .L312
	cmp 30,d1
	bhi .L311
	mov 2131521536,d0
	lsr d1,d0
	btst 1,d0
	bne .L312
.L311:
	cmp 11,d1
	bls .L313
	mov 6,d0
	mov d1,(20,sp)
	call _precap_failsafe,[],0
	mov (20,sp),d1
	jmp .L314
.L309:
	cmp 28,d1
	beq .L315
.L314:
	cmp 14,d1
	beq .L316
	cmp 24,d1
	bne .L317
.L316:
	movbu (100,a2),d3
	cmp 0,d3
	bne .L315
	movbu (1,a2),d0
	mov (40,a2),a1
	movhu d3,(_precap+102)
	movhu d3,(_precap+104)
	movhu d3,(_precap+106)
	mov 1,d3
	movbu d3,(100,a2)
	movbu d0,(101,a2)
	mov a1,(108,a2)
	extbu d0
	cmp 0,d0
	bne .L315
	mov d0,(36,a2)
	mov d0,(32,a2)
	mov d0,(28,a2)
	jmp .L315
.L317:
	cmp 19,d1
	beq .L313
	cmp 11,d1
	bhi .L315
.L313:
	movbu (100,a2),d0
	cmp 0,d0
	beq .L315
	clr d0
	movbu d0,(100,a2)
	movbu (101,a2),d0
	cmp 0,d0
	beq .L315
	mov 1,d0
	movbu d0,(152,a2)
	mov a3,(156,a2)
.L315:
	mov 1,d0
	cmp 5,d1
	beq .L318
	clr d0
.L318:
	movbu d0,(117,a2)
	cmp 5,d1
	bne .L319
	mov a3,(128,a2)
.L319:
	mov (112,a2),d0
	cmp 3,d0
	bne .L308
	cmp 24,d1
	bne .L320
	mov 1,d0
	movbu d0,(118,a2)
	jmp .L308
.L320:
	cmp 30,d1
	bne .L321
	mov (144,a2),d0
	cmp 0,d0
	beq .L322
	call _precap_real_full,[],0
	extbu d0
	cmp 0,d0
	bne .L322
	mov 4,d0
	jmp .L540
.L322:
	mov a3,(136,a2)
	mov 1,d0
	movbu d0,(121,a2)
	mov 5,d0
.L540:
	mov d0,(112,a2)
	mov a3,(124,a2)
	jmp .L308
.L321:
	movbu (28,sp),d3
	cmp 29,d3
	bhi .L323
	mov 1040201888,d0
	lsr d1,d0
	btst 1,d0
	bne .L308
.L323:
	mov 26,d0
	call _precap_failsafe,[],0
	jmp .L308
.L561:
	movbu (100,a2),d0
	cmp d2,d0
	beq .L326
	movbu (102,a2),d0
	cmp d2,d0
	beq .L326
	movbu (103,a2),d0
	cmp d2,d0
	bne .L326
	mov (104,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 1999,d0
	bls .L326
	movhu (-1581086948),d0
	cmp d2,d0
	bne .L326
	mov (40,a2),d1
	mov (108,a2),d0
	cmp d0,d1
	beq .L326
	mov 1,d0
	movbu d0,(103,a2)
	mov 5,d0
	call _precap_failsafe,[],0
.L326:
	mov (1633569040),a1
	mov (1633552292),d3
	mov (16,a2),d0
	cmp 2,d0
	bne .L400
	mov 5000,a0
	mov a0,(28,sp)
	jmp .L327
.L400:
	mov 30000,d1
	mov d1,(28,sp)
.L327:
	movbu (152,a2),d0
	cmp 0,d0
	beq .L328
	movbu (100,a2),d0
	cmp 0,d0
	bne .L328
	mov a1,d0
	mov a1,(24,sp)
	call _precap_seq_ok,[],0
	extbu d0
	mov (24,sp),a1
	cmp 0,d0
	beq .L401
	movhu (400,a1),d1
	jmp .L329
.L401:
	mov -1,d1
.L329:
	mov 1636069800,a1
.L330:
	movhu (a1),d0
	not d0
	inc d0
	lsr 31,d0
	add d0,d2
	add 20,a1
	cmp 1636070380,a1
	bne .L330
	mov d1,(20,sp)
	call _precap_pools_full,[],0
	extbu d0
	mov (20,sp),d1
	cmp 0,d0
	beq .L331
	cmp 0,d2
	bne .L331
	mov (12,a2),d0
	or d3,d0
	or d1,d0
	cmp d2,d0
	bne .L331
	movbu d2,(152,a2)
	jmp .L328
.L331:
	mov (156,a2),d1
	mov a3,d0
	sub d1,d0
	mov (28,sp),a0
	cmp a0,d0
	bcs .L328
	clr d0
	movbu d0,(152,a2)
	mov (12,a2),d0
	cmp 0,d0
	beq .L332
	mov 13,d0
	jmp .L541
.L332:
	cmp d0,d2
	beq .L333
	mov 14,d0
	jmp .L541
.L333:
	call _precap_pools_full,[],0
	extbu d0
	cmp 0,d0
	bne .L334
	mov 4,d0
	jmp .L541
.L334:
	cmp 0,d3
	beq .L335
	mov 15,d0
	jmp .L541
.L335:
	mov 17,d0
.L541:
	call _precap_failsafe,[],0
.L328:
	movbu (56,a2),d0
	cmp 0,d0
	beq .L336
	mov _precap_slots,a0
	mov _precap+164,d2
	mov _precap_slots+36,d1
.L338:
	mov (a0),a1
	mov (a1),d3
	mov d2,a1
	mov (a1),d0
	cmp 0,d0
	beq .L337
	cmp d0,d3
	beq .L337
	mov 8,d0
	mov d1,(20,sp)
	mov a0,(24,sp)
	call _precap_failsafe,[],0
	mov (24,sp),a0
	mov (4,a0),d0
	mov (20,sp),d1
	cmp d0,d3
	bne .L337
	clr d0
	mov d2,a1
	mov d0,(a1)
.L337:
	add 12,a0
	add 4,d2
	cmp a0,d1
	bne .L338
.L336:
	mov (8,a2),d0
	cmp 0,d0
	beq .L339
	movbu (57,a2),d0
	cmp 0,d0
	bne .L339
	mov (8,a2),d0
	call _precap_failsafe,[],0
.L339:
	movbu (121,a2),d0
	cmp 0,d0
	beq .L340
	mov (84,a2),d1
	mov (80,a2),d0
	cmp d0,d1
	bne .L341
	clr d0
	movbu d0,(121,a2)
	jmp .L340
.L341:
	mov (136,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 200,d0
	bls .L340
	clr d0
	movbu d0,(121,a2)
	mov 24,d0
	call _precap_failsafe,[],0
.L340:
	mov (112,a2),d0
	cmp 3,d0
	bne .L342
	mov (92,a2),d0
	mov (96,a2),d1
	cmp d1,d0
	bcc .L542
	add 60,d0
.L542:
	sub d1,d0
	cmp 5,d0
	bhi .L345
	mov a3,(140,a2)
	jmp .L346
.L345:
	cmp 47,d0
	bls .L347
	mov 27,d0
	jmp .L543
.L347:
	mov (140,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 200,d0
	bls .L346
	mov 28,d0
.L543:
	call _precap_failsafe,[],0
.L342:
	mov (112,a2),d0
	cmp 2,d0
	beq .L348
	bhi .L349
	mov (88,a2),d1
	cmp 0,d0
	bne .L537
	jmp .L562
.L349:
	cmp 4,d0
	beq .L352
	cmp 5,d0
	beq .L353
	cmp 3,d0
	bne .L354
	jmp .L346
.L562:
	movbu (116,a2),d0
	cmp 0,d0
	beq .L355
	btst 2,d1
	beq .L354
	call _precap_real_full,[],0
	mov d0,d1
	extbu d1
	cmp 0,d1
	bne .L354
	jmp .L549
.L355:
	btst 2,d1
	bne .L354
	call _precap_real_full,[],0
	extbu d0
	cmp 0,d0
	bne .L354
	mov (84,a2),d0
	btst 1,d0
	beq .L354
	call _precap_gate,[],0
	mov d0,d2
	call _precap_ready,[],0
	extbu d0
	cmp 0,d0
	beq .L356
	cmp 0,d2
	beq .L357
.L356:
	mov 1,d0
.L549:
	movbu d0,(116,a2)
	jmp .L354
.L357:
	movhu d2,(118,a2)
	mov d2,(144,a2)
	mov 1,d0
	jmp .L553
.L537:
	btst 2,d1
	bne .L556
	call _precap_real_full,[],0
	extbu d0
	cmp 0,d0
	beq .L359
	mov 2,d0
	jmp .L553
.L359:
	call _precap_gate,[],0
	mov d0,d2
	call _precap_ready,[],0
	extbu d0
	cmp 0,d0
	beq .L556
	cmp 0,d2
	bne .L556
	movbu (117,a2),d0
	cmp d2,d0
	beq .L354
	mov (128,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 299,d0
	bls .L354
	movhu (1636057244),d0
	cmp 5,d0
	bne .L354
	mov (12,a2),d2
	cmp 0,d2
	beq .L362
	mov 21,d0
	jmp .L548
.L362:
	mov d2,(16,a2)
	mov d2,(36,a2)
	mov d2,(32,a2)
	mov d2,(28,a2)
	movbu d2,(2,a2)
	mov (20,a2),d0
	mov d0,(148,a2)
	mov 1,d0
	movbu d0,(1,a2)
	mov d2,d0
	call _precap_inject,[],0
	cmp d2,d0
	beq .L363
	movbu d2,(1,a2)
	cmp 1,d0
	bne .L354
	mov 20,d0
	jmp .L548
.L363:
	mov a3,(132,a2)
	mov a3,(140,a2)
	movbu d0,(120,a2)
	mov 3,d0
	jmp .L553
.L348:
	mov (88,a2),d0
	btst 2,d0
	beq .L354
	call _precap_real_full,[],0
	extbu d0
	cmp 0,d0
	bne .L354
	jmp .L557
.L346:
	movbu (118,a2),d0
	cmp 0,d0
	bne .L364
	mov (132,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 1000,d0
	bls .L364
	mov 22,d0
	jmp .L548
.L364:
	mov (88,a2),d0
	btst 2,d0
	beq .L354
	call _precap_real_full,[],0
	extbu d0
	cmp 0,d0
	bne .L354
	mov (84,a2),d0
	btst 1,d0
	bne .L555
	mov 1,d0
	call _precap_inject,[],0
	cmp 0,d0
	beq .L558
	cmp 1,d0
	bne .L354
	mov 23,d0
.L548:
	call _precap_failsafe,[],0
	jmp .L354
.L353:
	mov (84,a2),d0
	btst 1,d0
	bne .L555
	movbu (119,a2),d0
	cmp 0,d0
	bne .L555
	call _precap_real_full,[],0
	mov d0,d2
	extbu d2
	cmp 0,d2
	bne .L550
	mov 1,d0
	call _precap_inject,[],0
	cmp d2,d0
	bne .L370
.L558:
	mov 1,d0
	movbu d0,(119,a2)
	mov a3,(136,a2)
	movbu d0,(121,a2)
.L555:
	mov 4,d0
.L553:
	mov d0,(112,a2)
.L550:
	mov a3,(124,a2)
	jmp .L354
.L370:
	mov (124,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 2000,d0
	bls .L354
	jmp .L551
.L352:
	movbu (100,a2),d0
	cmp 0,d0
	bne .L402
	mov 1,d2
	movhu (1636057244),d1
	cmp 11,d1
	bls .L371
.L402:
	clr d2
.L371:
	movbu (1,a2),d0
	cmp 0,d0
	beq .L373
	movbu (56,a2),d0
	cmp 0,d0
	beq .L373
	mov (20,a2),d1
	mov (148,a2),d0
	cmp 0,d2
	beq .L374
	cmp d0,d1
.L545:
	bne .L556
.L374:
	mov (124,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 2000,d0
	bls .L354
	cmp 0,d2
	beq .L375
.L556:
	clr d0
.L557:
	mov d0,(112,a2)
	jmp .L546
.L375:
	mov 25,d0
	call _precap_failsafe,[],0
.L551:
	mov d2,(112,a2)
.L546:
	mov a3,(124,a2)
	call _precap_enter.part.0,[],0
.L354:
	mov 3,d0
	call _precap_gate_n,[],0
	mov d0,d2
	mov (48,a2),d1
	mov (60,a2),d0
	cmp d0,d1
	beq .L376
	movbu (56,a2),d0
	cmp 0,d0
	bne .L376
	mov (112,a2),d0
	cmp 0,d0
	bne .L376
	mov (48,a2),d1
	mov d1,(60,a2)
	movbu d0,(57,a2)
	mov d0,(8,a2)
.L376:
	mov (12,a2),d0
	cmp 0,d0
	bne .L377
	movbu (1,a2),d0
	cmp 0,d0
	bne .L377
	mov (24,a2),d0
	cmp 0,d0
	bne .L377
	mov (112,a2),d0
	cmp 2,d0
	bhi .L377
	movhu (1636057244),d0
	cmp 0,d0
	bne .L377
	movhu (1633568048),d0
	cmp 0,d0
	bne .L377
	mov (1633552292),d3
	cmp d0,d3
	bne .L377
	movbu (56,a2),d0
	cmp d3,d0
	movbu (44,a2),d0
	beq .L378
	cmp d3,d0
	beq .L379
	cmp d3,d2
	bne .L379
	movbu (57,a2),d0
	cmp d2,d0
	beq .L377
.L379:
	clr d0
	movbu d0,(a2)
	mov _precap+164,d2
	mov _precap_slots,a1
.L383:
	mov d2,a0
	mov (a0),d1
	cmp 0,d1
	beq .L403
	mov (4,a1),d0
	mov d0,(12,sp)
	mov d3,d0
	mov a1,(24,sp)
	call _precap_slot_swap,[],0
	mov (24,sp),a1
	cmp 0,d0
	bne .L380
	mov d2,a0
	mov d0,(a0)
	jmp .L380
.L403:
	mov d1,d0
.L380:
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
	bne .L383
	clr d0
	movbu d0,(56,a2)
	clr d0
	mov d0,(_precap_plan)
	call _fw_rec_plan,[],0
	mov (40,sp),d0
	mov (44,sp),d1
	or d1,d0
	mov (48,sp),d1
	or d1,d0
	beq .L377
	mov 8,d0
	jmp .L554
.L378:
	cmp 0,d0
	beq .L377
	cmp 0,d2
	bne .L377
	movbu (57,a2),d0
	cmp d2,d0
	bne .L377
	mov (1633569040),d3
	mov 4,d1
	mov d3,d0
	call _fovea_dram_ptr,[],0
	extbu d0
	cmp d2,d0
	beq .L385
	mov d3,a1
	mov (a1),d2
.L385:
	mov (1622452000),d3
	mov (1622452044),d1
	mov (1622452880),a1
	movbu (-1581154236),d0
	btst 8,d0
	beq .L377
	cmp 1622448528,d2
	bne .L377
	mov 1,d0
	cmp 1618878595,d1
	beq .L388
	clr d0
.L388:
	mov 1,d1
	cmp 1618877616,d3
	beq .L389
	clr d1
.L389:
	and d1,d0
	btst 1,d0
	beq .L394
	cmp 1618895980,a1
	beq .L386
.L394:
	mov 19,d0
.L554:
	call _precap_failsafe,[],0
	jmp .L377
.L386:
	mov 1,d2
	mov d2,(_precap_plan)
	call _fw_rec_plan,[],0
	clr d0
	mov d0,(8,a2)
	movbu d2,(a2)
	mov d2,d0
	call _precap_slot_replace,[],0
	cmp 0,d0
	bne .L538
	mov 2,d0
	call _precap_slot_replace,[],0
	cmp 0,d0
	beq .L563
.L538:
	movbu d2,(56,a2)
	jmp .L394
.L563:
	call _precap_slot_replace,[],0
	movbu d2,(56,a2)
	cmp 0,d0
	bne .L394
.L377:
	mov (184,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 99,d0
	bls .L395
	mov a3,(184,a2)
	mov (1633584060),d2
	mov (_pc_sign_panel),d0
	cmp 0,d0
	beq .L395
	mov 4,d1
	mov d2,d0
	call _fovea_dram_ptr,[],0
	extbu d0
	cmp 0,d0
	beq .L395
	mov d2,a0
	mov (412,a0),d1
	mov (_pc_sign_panel),d0
	cmp d0,d1
	bne .L395
	mov (176,a2),d2
	call _pc_image,[],0
	cmp d0,d2
	beq .L395
	movbu (180,a2),d0
	cmp 0,d0
	beq .L396
	mov (188,a2),d1
	mov a3,d0
	sub d1,d0
	cmp 1999,d0
	bls .L395
.L396:
	mov 1,d0
	movbu d0,(180,a2)
	mov a3,(188,a2)
	mov 32328,d0
	call _fw_post,[],0
	cmp 0,d0
	bne .L395
	movbu d0,(180,a2)
.L395:
	mov 10,d0
	call _fovea_task_sleep,[],0
	jmp .L397
.L373:
	cmp d0,d2
	jmp .L545
.L312:
	cmp 28,d1
	bne .L314
	mov 1,d0
	movhu d0,(102,a2)
	mov a3,(104,a2)
	jmp .L315
	.size	_precap_main, .-_precap_main
	.global _pc_toggle
	.type	_pc_toggle, @function
_pc_toggle:
	add -20,sp
	mov (32848),d1
	cmp 0,d1
	bne .L564
	movbu (_precap+44),d0
	cmp d1,d0
	beq .L566
	mov (_precap+48),d0
	inc d0
	mov d0,(_precap+48)
	movbu d1,(_precap+44)
	jmp .L564
.L566:
	mov (_precap+52),d0
	cmp 0,d0
	bgt .L567
	mov 4096,d0
	call _fw_malloc,[],0
	cmp 0,a0
	beq .L568
	mov 60,d0
	mov d0,(12,sp)
	mov 4096,d1
	mov a0,d0
	mov a0,(16,sp)
	call _fw_precap_task,[],0
	mov d0,(_precap+52)
	cmp 0,d0
	bgt .L567
	mov (16,sp),d0
	call _fw_free,[],0
.L568:
	mov 29,d0
	mov d0,(_precap+160)
	jmp .L564
.L567:
	clr d0
	mov d0,(_precap+160)
	mov 1,d0
	movbu d0,(_precap+44)
.L564:
	ret [],20
	.size	_pc_toggle, .-_pc_toggle
	.global _pc_sign
	.type	_pc_sign, @function
_pc_sign:
	movm [d2,d3,a2],(sp)
	add -12,sp
	mov d0,a2
	mov d1,d3
	mov (_precap+160),d2
	call _pc_image,[],0
	clr d1
	movbu d1,(_precap+180)
	cmp 0,d3
	beq .L574
	mov d0,(_precap+176)
.L574:
	mov 40,d1
	movbu d1,(a2)
	cmp 3,d0
	beq .L575
	movbu (_precap+44),d1
	cmp 0,d1
	bne .L576
	cmp 29,d2
	bne .L576
.L575:
	mov 69,d1
	movbu d1,(1,a2)
	mov 10,d1
	clr d3
	mov d3,mdr
	divu d1,d2
	mov mdr,d1
	add 48,d2
	movbu d2,(2,a2)
	mov 4,a0
	add a2,a0
	add 48,d1
	jmp .L585
.L576:
	mov 79,d1
	movbu d1,(1,a2)
	movbu (_precap+44),d1
	cmp 0,d1
	beq .L578
	mov 3,a0
	add a2,a0
	mov 110,d1
	movbu d1,(2,a2)
	jmp .L577
.L578:
	mov 102,d1
	movbu d1,(2,a2)
	mov 4,a0
	add a2,a0
.L585:
	movbu d1,(3,a2)
.L577:
	mov 41,d1
	movbu d1,(a0)
	clr d1
	movbu d1,(1,a0)
	ret [d2,d3,a2],24
	.size	_pc_sign, .-_pc_sign
	.section	.rodata
	.align 1
	.type	_precap_gate_props, @object
	.size	_precap_gate_props, 48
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
