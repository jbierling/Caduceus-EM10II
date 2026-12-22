	.file	"shot.c"
	.section .text
	.type	_prop, @function
_prop:
	mov d0,d1
	lsr 4,d1
	movhu (-1581350416),d0
	cmp 0,d0
	beq .L2
	mov d1,d0
	asl2 d0
	add d0,d0
	mov d0,a0
	mov (-1581317640,a0),d0
	cmp 0,d0
	bne .L1
.L2:
	asl2 d1
	add d1,d1
	mov d1,a0
	mov (-1581350408,a0),d0
.L1:
	rets
	.size	_prop, .-_prop
	.type	_ram, @function
_ram:
	btst 3,d0
	bne .L11
	mov d0,d1
	asl2 d1
	add d1,d1
	lsr 3,d1
	mov d1,a0
	mov 1,d1
	cmp 18874367,a0
	bhi .L10
	mov d0,d1
	and 3,d1
.L10:
	mov d1,d0
	rets
.L11:
	clr d0
	rets
	.size	_ram, .-_ram
	.type	_put, @function
_put:
	mov (_ST+44),d1
	xor d0,d1
	mov (_ST+40),a0
	mov 1,a1
	add a0,a1
	mov a1,(_ST+40)
	movbu d0,(a0)
	mov d1,d0
	lsr 4,d0
	and 15,d1
	asl2 d1
	mov d1,a0
	mov (_crc4,a0),d1
	xor d1,d0
	mov d0,d1
	and 15,d1
	asl2 d1
	lsr 4,d0
	mov d1,a0
	mov (_crc4,a0),d1
	xor d1,d0
	mov d0,(_ST+44)
	rets
	.size	_put, .-_put
	.type	_put32, @function
_put32:
	movm [d2],(sp)
	add -12,sp
	mov d0,d2
	lsr 24,d0
	call _put,[],0
	mov d2,d0
	lsr 16,d0
	extbu d0
	call _put,[],0
	mov d2,d0
	lsr 8,d0
	extbu d0
	call _put,[],0
	mov d2,d0
	extbu d0
	call _put,[],0
	ret [d2],16
	.size	_put32, .-_put32
	.type	_chunk_end, @function
_chunk_end:
	add -12,sp
	mov (_ST+44),d0
	not d0
	call _put32,[],0
	ret [],12
	.size	_chunk_end, .-_chunk_end
	.type	_path_of, @function
_path_of:
	movm [d2,d3,a2],(sp)
	mov d0,a1
	clr d0
.L17:
	mov a1,a0
	add d0,a0
	mov d0,a2
	movbu (_form.3,a2),d2
	movbu d2,(a0)
	inc d0
	cmp 16,d0
	bne .L17
	mov 10,a0
	mov a0,d2
.L18:
	mov a1,a2
	add a0,a2
	clr d3
	mov d3,mdr
	divu d2,d1
	mov mdr,d0
	add 48,d0
	movbu d0,(a2)
	add -1,a0
	cmp 6,a0
	bne .L18
	ret [d2,d3,a2],12
	.size	_path_of, .-_path_of
	.type	_copy, @function
_copy:
	movm [d2,d3,a2,a3],(sp)
	add -4,sp
	asl2 d1
	add d1,d1
	lsr 3,d1
	or 1610612736,d1
	mov (40,sp),a1
	mov d0,d2
	mov (36,sp),d3
	lsr 2,d3
	asl2 d3
	mov d3,(sp)
.L23:
	cmp 0,a1
	beq .L28
	mov 0,a0
.L24:
	mov (sp),d3
	cmp d3,a0
	beq .L29
	mov a0,a2
	add d2,a2
	mov a0,a3
	add d1,a3
	mov (a3),a3
	mov a3,(a2)
	inc4 a0
	jmp .L24
.L29:
	add -1,a1
	mov (32,sp),a0
	add a0,d1
	mov (36,sp),d3
	add d3,d2
	jmp .L23
.L28:
	mov (40,sp),d1
	mov (36,sp),d2
	mul d2,d1
	add d1,d0
	ret [d2,d3,a2,a3],20
	.size	_copy, .-_copy
	.type	_pic_line, @function
_pic_line:
	movm [d2,d3,a2,a3],(sp)
	mov d0,a0
	mov (a0),a2
	add -12,sp
	cmp 0,a2
	beq .L30
	mov (12,a0),d0
	sub d0,d1
	bns .L30
	mov (20,a0),d0
	cmp d1,d0
	ble .L30
	mov (16,a0),d0
	asr 1,d0
	cmp 0,d0
	mov d0,a3
	beq .L30
	mov (4,a0),d0
	mov (8,a0),d2
	mul d0,d1
	lsr 1,d2
	add d2,d2
	add d1,a2
.L33:
	cmp 0,d2
	bge .L61
	inc4 a2
	add -1,a3
	add 2,d2
	cmp 0,a3
	bne .L33
.L30:
	ret [d2,d3,a2,a3],28
.L61:
	mov d2,a0
	add a0,a0
	add d2,a0
	add _ST+1428,a0
.L41:
	mov (_ST+56),d0
	cmp d2,d0
	ble .L30
	mov (a2),d1
	mov d1,d0
	lsr 8,d0
	mov d1,d3
	lsr 24,d3
	mov -128,a1
	extbu d0
	add d3,a1
	add -128,d0
	mov d0,(4,sp)
	mov -22554,d3
	mul d3,d0
	mov d0,(8,sp)
	mov -46802,d3
	mov a1,d0
	mul d3,d0
	mov d0,(sp)
	mov (8,sp),d0
	add 32768,d0
	mov d0,(8,sp)
	mov 91881,d3
	mov a1,d0
	mul d3,d0
	mov d0,a1
	mov (4,sp),d0
	mov 116130,d3
	mul d3,d0
	mov d0,(4,sp)
	mov (sp),d0
	mov (8,sp),d3
	add d3,d0
	inc4 a2
	mov d0,(sp)
	mov a2,(8,sp)
	mov 6,d0
	mov (4,sp),a2
	add a0,d0
	mov d0,(4,sp)
	add 32768,a1
	add 32768,a2
.L39:
	mov d1,d3
	asl 16,d3
	and 16711680,d3
	mov d3,d0
	add a1,d0
	bns .L42
	cmp 16777215,d0
	bgt .L43
	asr 16,d0
.L36:
	movbu d0,(a0)
	mov (sp),d0
	add d3,d0
	bns .L44
	cmp 16777215,d0
	bgt .L45
	asr 16,d0
.L37:
	movbu d0,(1,a0)
	mov d3,d0
	add a2,d0
	add 3,a0
	cmp 0,d0
	blt .L46
	cmp 16777215,d0
	bgt .L47
	asr 16,d0
.L38:
	mov (4,sp),d3
	lsr 16,d1
	movbu d0,(-1,a0)
	cmp d3,a0
	bne .L39
	add -1,a3
	add 2,d2
	cmp 0,a3
	beq .L30
	mov (8,sp),a2
	jmp .L41
.L46:
	clr d0
	jmp .L38
.L44:
	clr d0
	jmp .L37
.L42:
	clr d0
	jmp .L36
.L43:
	mov -1,d0
	jmp .L36
.L47:
	mov -1,d0
	jmp .L38
.L45:
	mov -1,d0
	jmp .L37
	.size	_pic_line, .-_pic_line
	.type	_osd_line, @function
_osd_line:
	movm [d2,d3,a2,a3],(sp)
	mov d0,a0
	mov (8,a0),a3
	add -24,sp
	mov (_ST+56),d0
	cmp _ST+148,a3
	beq .L86
	mov 32,a1
	mov a1,(20,sp)
.L63:
	mov (a0),a1
	cmp 1024,d0
	beq .L87
	cmp 0,a1
	beq .L62
	mov d0,d2
	add d2,d2
	add d2,d0
	add _ST+1428,d0
	mov d0,(8,sp)
	cmp _ST+1428,d0
	bls .L62
	mov (4,a0),d0
	mul d1,d0
	add a1,d0
	mov d0,(12,sp)
	mov 256,d0
	mov 8,d2
	mov d0,(sp)
	mov d2,(16,sp)
	mov _ST+1428,a0
	clr d0
.L71:
	mov d0,d1
	lsr 3,d1
	mov (12,sp),a1
	add d1,a1
	movbu (a1),d3
	mov d3,d1
	asl2 d1
	mov a3,a2
	add d1,a2
	mov (sp),d1
	cmp d3,d1
	beq .L67
	mov (20,sp),d2
	cmp d3,d2
	bls .L67
	movbu (3,a2),d1
	mov 32,d2
	sub d1,d2
	mov d2,(4,sp)
	cmp 0,d1
	beq .L67
	movbu (a2),d3
	mov d3,d2
	extbu d2
	mul d1,d2
	mov d2,a1
	add 16,a1
	cmp 32,d1
	beq .L88
	movbu (a0),d3
	mov (4,sp),d2
	mul d2,d3
	add a1,d3
	lsr 5,d3
	movbu d3,(a0)
	movbu (1,a2),d2
	mul d1,d2
	mov d2,a1
	movbu (1,a0),d3
	mov (4,sp),d2
	mul d2,d3
	add 16,a1
	add a1,d3
	lsr 5,d3
	movbu d3,(1,a0)
	movbu (2,a2),d2
	mul d2,d1
	movbu (2,a0),d3
	mov (4,sp),d2
	mul d2,d3
	add 16,d1
	add d3,d1
	lsr 5,d1
	movbu d1,(2,a0)
.L69:
	mov (16,sp),a1
	mov (8,sp),d1
	add 3,a0
	add a1,d0
	cmp d1,a0
	bcs .L71
.L62:
	ret [d2,d3,a2,a3],40
.L67:
	mov (16,sp),a1
	mov (8,sp),d1
	add 3,a0
	add a1,d0
	mov d3,(sp)
	cmp d1,a0
	bcs .L71
	jmp .L62
.L88:
	movbu d3,(a0)
	movbu (1,a2),d1
	movbu d1,(1,a0)
	movbu (2,a2),d1
	movbu d1,(2,a0)
	jmp .L69
.L87:
	cmp 0,a1
	beq .L62
	mov d1,d0
	asl2 d0
	add d0,d1
	mov (4,a0),d0
	lsr 3,d1
	mul d1,d0
	add a1,d0
	mov d0,(12,sp)
	mov 5,a0
	mov 256,d0
	mov _ST+4500,d2
	mov a0,(16,sp)
	mov d0,(sp)
	mov d2,(8,sp)
	mov _ST+1428,a0
	clr d0
	jmp .L71
.L86:
	mov 256,d2
	mov d2,(20,sp)
	jmp .L63
	.size	_osd_line, .-_osd_line
	.type	_put_row, @function
_put_row:
	mov (_ST+56),d0
	mov d0,a0
	add a0,a0
	movm [d2,d3,a2,a3],(sp)
	add d0,a0
	add -28,sp
	mov (_ST+40),d0
	add _ST+1428,a0
	mov d0,(24,sp)
	mov (_ST+44),d0
	mov (_ST+48),d1
	mov (_ST+52),a1
	mov a0,(16,sp)
	cmp _ST+1428,a0
	bls .L90
	mov (24,sp),d2
	mov _ST+1428,a0
	sub a0,d2
	mov _crc4,a2
	mov d2,(20,sp)
.L91:
	movbu (a0),d2
	movbu d2,(sp)
	movbu (sp),d3
	xor d3,d0
	mov d0,mdr
	mov (20,sp),a3
	add a0,a3
	and 15,d0
	asl2 d0
	mov a3,(8,sp)
	mov a2,a3
	add d0,a3
	mov (a3),d0
	mov d0,(12,sp)
	mov mdr,d0
	mov (12,sp),d2
	lsr 4,d0
	xor d2,d0
	mov d0,mdr
	and 15,d0
	asl2 d0
	mov a2,a3
	add d0,a3
	add d3,d1
	mov (a3),d0
	movbu (sp),d2
	mov (8,sp),a3
	mov mdr,d3
	lsr 4,d3
	movbu d2,(a3)
	mov (16,sp),d2
	inc a0
	add d1,a1
	xor d3,d0
	cmp a0,d2
	bne .L91
	mov (24,sp),a0
	sub _ST+1428,a0
	add a0,d2
	mov d2,(24,sp)
.L90:
	mov -2146992015,d2
	mulu d1,d2
	mov mdr,d3
	mov d3,(4,sp)
	mov d2,(sp)
	mov -2146992015,d3
	mov a1,d2
	mulu d3,d2
	mov mdr,d3
	lsr 15,d3
	mov d3,a0
	mov (4,sp),d2
	lsr 15,d2
	mov 65521,d3
	mul d2,d3
	mov d3,a3
	mov a0,d3
	mov 65521,d2
	mul d3,d2
	mov (24,sp),a0
	sub a3,d1
	sub d2,a1
	mov a0,(_ST+40)
	mov d0,(_ST+44)
	mov d1,(_ST+48)
	mov a1,(_ST+52)
	ret [d2,d3,a2,a3],44
	.size	_put_row, .-_put_row
	.type	_exists, @function
_exists:
	movm [a3],(sp)
	add -28,sp
	mov d0,d1
	mov sp,a0
	mov 12,d0
	add a0,d0
	call _path_of,[],0
	mov _rd,d1
	mov sp,a0
	mov 12,d0
	add a0,d0
	call _fw_open,[],0
	mov d0,a3
	cmp 0,d0
	beq .L96
	call _fw_close,[],0
.L96:
	clr d0
	sub a3,d0
	mov a3,d1
	or d1,d0
	lsr 31,d0
	ret [a3],32
	.size	_exists, .-_exists
	.type	_wait_shown, @function
_wait_shown:
	movm [d2,a2],(sp)
	add -12,sp
	mov 50,d2
.L103:
	movbu (1633578432),d0
	not d0
	and 1,d0
	asl2 d0
	mov d0,a0
	mov (1636598924,a0),a2
	mov a2,d0
	call _ram,[],0
	cmp 0,d0
	beq .L101
	cmp 0,a2
	beq .L101
	mov (a2),d0
	mov (-1581146000),d1
	xor d1,d0
	btst 536870911,d0
	beq .L101
	mov 1,d0
	call _fw_sleep,[],0
	add -1,d2
	bne .L103
.L101:
	ret [d2,a2],20
	.size	_wait_shown, .-_wait_shown
	.type	_block_ok, @function
_block_ok:
	movm [d2,d3],(sp)
	add -12,sp
	mov d0,d2
	mov 59729,d0
	call _prop,[],0
	cmp 0,d0
	bne .L116
.L118:
	clr d0
	jmp .L115
.L116:
	mov d0,a0
	movbu (a0),d0
	cmp 0,d0
	bne .L118
	mov (-1581136916),a0
	cmp d0,a0
	beq .L119
	movbu (8,a0),d0
	cmp 0,d0
	bne .L118
.L119:
	movbu (1637496640),d0
	cmp 6,d0
	beq .L118
	clr d0
.L120:
	mov d0,a0
	movbu (_shared,a0),d1
	asl2 d1
	add d1,d1
	mov d1,a0
	mov (1617003916,a0),a0
	cmp 0,a0
	beq .L118
	movhu (20,a0),d1
	exthu d1
	movhu (24,a0),d3
	cmp d3,d1
	bne .L118
	inc d0
	cmp 13,d0
	bne .L120
	cmp 0,d2
	bne .L122
	mov (-1581086964),d0
	mov (-1581086904),d1
	not d1
	and d0,d1
	mov 1,d0
	cmp d2,d1
	beq .L115
	jmp .L118
.L122:
	mov 1,d0
.L115:
	ret [d2,d3],20
	.size	_block_ok, .-_block_ok
	.type	_send, @function
_send:
	movm [d2],(sp)
	add -16,sp
	mov (_ST+12),d0
	add 63,d0
	and 1073741760,d0
	or -2147483648,d0
	mov (_ST+40),d2
	sub d0,d2
	mov d0,(_ST+40)
	mov (_ST+36),d1
	mov d1,(12,sp)
	mov d2,d1
	call _fw_write,[],0
	mov d0,d1
	mov 1,d0
	cmp d1,d2
	beq .L138
	clr d0
.L138:
	ret [d2],20
	.size	_send, .-_send
	.global _shot_key
	.type	_shot_key, @function
_shot_key:
	movm [d2,d3,a2],(sp)
	add -16,sp
	mov d0,d3
	movbu (1637496640),d0
	movbu d0,(15,sp)
	mov d3,d2
	lsr 24,d2
	cmp 2,d2
	bne .L141
	mov 1024,d0
	call _fw_key,[],0
	cmp 1,d0
	beq .L142
	mov 1,d0
	mov d0,(_ST+8)
.L142:
	mov d3,d0
	exthu d0
	cmp 11,d0
	beq .L153
	cmp 4618,d0
	beq .L154
	cmp 4617,d0
	beq .L143
	cmp 4644,d0
	beq .L155
	cmp 4645,d0
	beq .L156
	cmp 8706,d0
	beq .L157
.L141:
	clr d0
	jmp .L140
.L153:
	clr d2
	jmp .L143
.L154:
	mov 1,d2
	jmp .L143
.L155:
	mov 3,d2
	jmp .L143
.L156:
	mov 4,d2
	jmp .L143
.L157:
	mov 5,d2
.L143:
	mov 6,d0
	mul d2,d0
	mov _keys,a2
	add d0,a2
	movhu (2,a2),d0
	call _prop,[],0
	cmp 0,d0
	beq .L141
	movhu (4,a2),d1
	add d1,d1
	mov d0,a0
	add d1,a0
	movhu (a0),d0
	cmp 959,d0
	bne .L141
	mov 57825,d0
	call _prop,[],0
	cmp 0,d0
	beq .L145
	mov d0,a0
	movbu (a0),d0
.L145:
	mov -1,d1
	add d2,d1
	cmp 1,d1
	bhi .L146
	mov -5,d1
	add d0,d1
	cmp 1,d1
	bls .L141
	cmp 1,d2
	bne .L146
	cmp 3,d0
	beq .L141
.L146:
	mov (-1581136916),a0
	cmp 0,a0
	beq .L147
	movbu (8,a0),d0
	cmp 0,d0
	beq .L147
	movbu (15,sp),d0
	cmp 6,d0
	beq .L147
	cmp 17,d0
	bne .L141
.L147:
	lsr 16,d3
	cmp 512,d3
	bne .L148
	mov (_ST+4),d0
	mov (_ST+8),d1
	or d1,d0
	bne .L148
	mov (_ST+12),d0
	cmp 0,d0
	beq .L149
.L152:
	mov (_ST),d0
	cmp 0,d0
	bgt .L188
	jmp .L190
.L149:
	mov 16384,d0
	call _fw_malloc,[],0
	mov d0,(_ST+12)
	cmp 0,d0
	bne .L152
	jmp .L148
.L190:
	mov 8192,d0
	call _fw_malloc,[],0
	cmp 0,d0
	beq .L148
	mov 1,d1
	mov d1,(_ST+4)
	mov 8192,d1
	call _fw_task,[],0
	mov d0,(_ST)
	cmp 0,d0
	bgt .L148
	clr d0
	mov d0,(_ST+4)
	jmp .L148
.L188:
	mov 1,d1
	mov d1,(_ST+4)
	call _fw_wake,[],0
.L148:
	mov 1,d0
.L140:
	ret [d2,d3,a2],28
	.size	_shot_key, .-_shot_key
	.global _shot_task
	.type	_shot_task, @function
_shot_task:
	movm [d2,d3,a2,a3],(sp)
	add -80,sp
	mov _ST,a3
.L275:
	clr d0
	movhu d0,(62,sp)
	call _fw_flush,[],0
	call _fw_mounted,[],0
	cmp 0,d0
	beq .L276
	mov (20,a3),d0
	cmp 0,d0
	bne .L193
	call _exists,[],0
	cmp 0,d0
	beq .L193
	mov 14,d3
	mov 1,d2
.L194:
	mov d2,d0
	call _exists,[],0
	cmp 0,d0
	beq .L195
	add d2,d2
	add -1,d3
	bne .L194
.L195:
	mov d2,d0
	lsr 1,d0
	mov d0,a2
	cmp 10000,d2
	bls .L198
	mov 10000,d2
	jmp .L198
.L200:
	mov d2,d3
	add a2,d3
	lsr 1,d3
	mov d3,d0
	call _exists,[],0
	cmp 0,d0
	beq .L199
	mov d3,a2
	mov d2,d3
.L199:
	mov d3,d2
.L198:
	mov d2,d0
	sub a2,d0
	cmp 1,d0
	bhi .L200
	mov d2,(16,a3)
.L193:
	mov 1,d0
	mov d0,(20,a3)
.L201:
	mov (16,a3),d0
	cmp 9999,d0
	bhi .L202
	call _exists,[],0
	cmp 0,d0
	beq .L202
	mov (16,a3),d0
	inc d0
	mov d0,(16,a3)
	jmp .L201
.L202:
	mov (16,a3),d2
	mov d2,(52,sp)
	cmp 9999,d2
	bhi .L278
	call _wait_shown,[],0
	mov (-1581146184),a0
	mov (-1677721552),d3
	mov d3,(36,sp)
	movhu (1633578460),d0
	mov d0,a2
	mov (-1677721436),d1
	exthu d1
	mov d1,(56,a3)
	mov (-1677721428),d0
	exthu d0
	mov d0,(60,a3)
	mov (-1677721436),d3
	mov (-1677721432),d2
	mov d2,(40,sp)
	movbu (-1581146174),d2
	cmp 2,d2
	bne .L204
	cmp 1,a0
	bne .L205
	cmp 720,d1
	beq .L206
.L204:
	mov 12,d2
	jmp .L192
.L206:
	cmp 480,d0
	jmp .L349
.L205:
	cmp 6,a0
	bne .L204
	cmp 1024,d1
	bne .L204
	cmp 768,d0
.L349:
	bne .L204
	mov a2,d1
	exthu d1
	mov d1,(44,sp)
	lsr 16,d3
	mov d3,(48,sp)
	mov (40,sp),d2
	lsr 16,d2
	mov d2,(56,sp)
	mov _ST+64,a2
	clr d3
	mov d3,(40,sp)
.L210:
	mov (40,sp),d3
	asl2 d3
	mov d3,a0
	mov (-1677714376,a0),d2
	mov (-1677721520,a0),d1
	asl 6,d1
	mov d1,(4,a2)
	mov (40,sp),d0
	not d0
	inc d0
	and 12,d0
	mov d0,a1
	mov (-1677721436,a1),d0
	lsr 16,d0
	mov (48,sp),d3
	sub d3,d0
	mov d0,(8,a2)
	mov (-1677721432,a1),d0
	lsr 16,d0
	mov (56,sp),d3
	sub d3,d0
	mov d0,(12,a2)
	mov (-1677721436,a1),d3
	exthu d3
	mov d3,(24,sp)
	mov d3,(16,a2)
	mov (-1677721428,a1),d0
	exthu d0
	mov d0,(20,a2)
	mov 0,a1
	mov a1,(a2)
	mov (40,sp),d3
	cmp a1,d3
	beq .L279
	mov 16,a1
	jmp .L208
.L279:
	mov 32,a1
.L208:
	mov a1,d0
	mov (36,sp),d3
	and d3,d0
	beq .L209
	cmp 0,d2
	beq .L209
	mov d2,d0
	mov d1,(32,sp)
	mov a0,(28,sp)
	call _ram,[],0
	mov (32,sp),d1
	mov (28,sp),a0
	cmp 0,d0
	beq .L209
	mov (-1677721196,a0),d0
	btst 15728640,d0
	bne .L209
	mov (-1677721324,a0),d0
	btst 17,d0
	bne .L209
	mov (24,sp),d3
	add d3,d3
	cmp d3,d1
	bcs .L209
	cmp 8192,d1
	bhi .L209
	asl2 d2
	lsr 2,d2
	or -2147483648,d2
	mov d2,(a2)
.L209:
	add 24,a2
	mov (40,sp),d2
	cmp 1,d2
	beq .L351
	mov 1,d2
	mov d2,(40,sp)
	jmp .L210
.L351:
	mov _ST,a0
	mov a0,(56,sp)
	clr d2
	mov d2,(36,sp)
.L221:
	mov (36,sp),a0
	movbu (_slot.6,a0),d1
	mov d1,d0
	asl2 d0
	mov d0,a0
	mov (-1581146000,a0),d3
	mov 2,d0
	sub d1,d0
	asl2 d0
	mov d0,a0
	mov (-1677720864,a0),d2
	mov (36,sp),d0
	add d0,d0
	mov d0,a1
	movhu (_pal.5,a1),d0
	asl2 d0
	mov 1637539865,a0
	add d0,a0
	mov _ST+148,a2
	add d0,a2
	cmp 0,d3
	beq .L211
	mov d3,d0
	mov a0,(28,sp)
	call _ram,[],0
	mov (28,sp),a0
	cmp 0,d0
	bne .L212
.L213:
	clr d3
	jmp .L211
.L212:
	mov (36,sp),a1
	movbu (_hidden.4,a1),d1
	mov (44,sp),d0
	lsr d1,d0
	btst 1,d0
	bne .L213
	asl2 d3
	lsr 2,d3
	or -2147483648,d3
.L211:
	mov (56,sp),a1
	mov d3,(112,a1)
	mov 896,d0
	mov d0,(116,a1)
	mov a2,(120,a1)
	mov (36,sp),d3
	cmp 2,d3
	beq .L214
	mov 32,d0
	jmp .L215
.L214:
	mov 256,d0
.L215:
	mov d2,d1
	and 511,d1
	cmp 256,d1
	bls .L220
	mov 256,d1
.L220:
	asl2 d0
	mov a2,a1
	add d0,a1
.L218:
	movbu (a0),d0
	movbu d0,(a2)
	movbu (1,a0),d0
	movbu d0,(1,a2)
	movbu (2,a0),d0
	movbu d0,(2,a2)
	movbu (3,a0),d2
	mov 1,d0
	movbu (3,a0),d3
	cmp 15,d3
	bhi .L216
	clr d0
.L216:
	extbu d2
	add d2,d0
	cmp 32,d0
	bls .L217
	mov 32,d0
.L217:
	mul d1,d0
	lsr 8,d0
	movbu d0,(3,a2)
	inc4 a0
	inc4 a2
	cmp a1,a2
	bne .L218
	mov (36,sp),d2
	inc d2
	mov d2,(36,sp)
	mov (56,sp),a0
	add 12,a0
	mov a0,(56,sp)
	cmp 3,d2
	bne .L221
	mov (52,sp),d1
	mov sp,a1
	mov 64,d0
	add a1,d0
	call _path_of,[],0
	mov _wr,d1
	mov sp,a0
	mov 64,d0
	add a0,d0
	call _fw_open,[],0
	mov d0,(36,a3)
	cmp 0,d0
	beq .L281
	clr d0
	call _block_ok,[],0
	cmp 0,d0
	beq .L222
	mov sp,a1
	add 62,a1
	mov a1,d0
	call _fw_block_get,[],0
	cmp 0,d0
	beq .L223
.L222:
	clr d2
	mov d2,(40,sp)
	jmp .L224
.L223:
	movbu (62,sp),d1
	cmp 1,d1
	bne .L225
	movhu (62,sp),d0
	call _fw_block_at,[],0
	cmp -1556182016,d0
	bne .L225
.L226:
	mov (_ST+64),d0
	cmp 0,d0
	beq .L230
	mov (-1677714376),d3
	mov 100,d2
.L227:
	mov (-1677714376),d0
	cmp d0,d3
	bne .L228
	mov 1,d0
	call _fw_sleep,[],0
	add -1,d2
	bne .L227
.L228:
	mov (-1677714376),a2
	cmp 0,a2
	beq .L230
	mov a2,d0
	call _ram,[],0
	cmp 0,d0
	beq .L230
	call _fw_flush,[],0
	mov a2,a1
	clr d3
	mov d3,d2
.L231:
	mov (_ST+60),d0
	cmp d0,d2
	bcc .L352
	mov (_ST+68),d1
	mul d2,d1
	mov (_ST+56),d0
	mul d2,d0
	add -778091008,d0
	mov 1,a0
	mov a0,(20,sp)
	mov (_ST+56),a0
	add a0,a0
	mov a0,(16,sp)
	mov 0,a0
	mov a0,(12,sp)
	add a2,d1
	add d0,d0
	mov a1,(32,sp)
	call _copy,[],0
	mov (-1677714376),d0
	mov (32,sp),a1
	cmp a1,d0
	beq .L232
	mov (-1677714376),a1
	inc d3
.L232:
	inc d2
	jmp .L231
.L352:
	cmp 1,d3
	bls .L234
	mov (36,sp),d2
	add -1,d2
	mov d2,(36,sp)
	bne .L226
.L234:
	mov -1556182016,d0
	mov d0,(_ST+64)
	mov (_ST+56),d0
	add d0,d0
	mov d0,(_ST+68)
.L230:
	mov (_ST+56),d2
	mov (_ST+60),d0
	mul d0,d2
	add -778091008,d2
	add d2,d2
	mov (_ST+88),d0
	cmp 0,d0
	beq .L237
	mov (_ST+104),d0
	btst 1,d0
	bne .L237
	cmp 1024,d0
	bgt .L237
	mov (_ST+108),d0
	cmp 768,d0
	bgt .L237
	call _fw_flush,[],0
	mov (_ST+88),d1
	mov d2,(_ST+88)
	mov (_ST+108),d0
	mov d0,(20,sp)
	mov (_ST+104),d0
	add d0,d0
	mov d0,(16,sp)
	mov (_ST+92),d0
	mov d0,(12,sp)
	mov d2,d0
	call _copy,[],0
	mov d0,d2
	mov (_ST+104),d0
	add d0,d0
	mov d0,(_ST+92)
.L237:
	mov 5,d3
.L242:
	call _wait_shown,[],0
	movbu (1633578432),d0
	movbu d0,(36,sp)
	call _fw_flush,[],0
	mov a3,a0
	mov d2,d0
	mov -1581145992,a2
.L240:
	mov (112,a0),d1
	cmp 0,d1
	beq .L239
	mov (a2),d1
	mov 480,a1
	mov a1,(20,sp)
	mov 720,a1
	mov a1,(16,sp)
	mov 896,a1
	mov a1,(12,sp)
	mov a0,(28,sp)
	call _copy,[],0
	mov (28,sp),a0
.L239:
	add 12,a0
	add -4,a2
	cmp -1581146004,a2
	bne .L240
	movbu (36,sp),d0
	movbu (1633578432),d1
	cmp d1,d0
	beq .L241
	add -1,d3
	bne .L242
.L241:
	mov _ST+112,a0
	clr d0
	mov 720,d1
.L244:
	mov (a0),a1
	cmp 0,a1
	beq .L243
	mov d2,(a0)
	mov d1,(4,a0)
	add 345600,d2
.L243:
	inc d0
	add 12,a0
	cmp 3,d0
	bne .L244
	call _fw_flush,[],0
	jmp .L224
.L225:
	movhu (62,sp),d0
	call _fw_block_free,[],0
	jmp .L222
.L224:
	mov (40,sp),d2
	mov d2,(32,a3)
	mov (56,a3),d3
	mov d3,(36,sp)
	mov (12,a3),d0
	add 63,d0
	and 1073741760,d0
	or -2147483648,d0
	mov d0,(40,a3)
	clr d2
.L245:
	mov d2,a0
	movbu (_sig.2,a0),d0
	call _put,[],0
	inc d2
	cmp 8,d2
	bne .L245
	mov 13,d0
	call _put32,[],0
	mov -1,d3
	mov d3,(44,a3)
	mov 1229472850,d0
	call _put32,[],0
	mov (56,a3),d0
	call _put32,[],0
	mov (60,a3),d0
	call _put32,[],0
	mov d2,d0
	call _put,[],0
	mov 2,d0
	call _put,[],0
	clr d0
	call _put,[],0
	clr d0
	call _put,[],0
	clr d0
	call _put,[],0
	call _chunk_end,[],0
	mov 98,d0
	call _put32,[],0
	mov d3,(44,a3)
	mov 1950701684,d0
	call _put32,[],0
	clr d3
.L246:
	mov d3,a1
	movbu (_key.1,a1),d0
	call _put,[],0
	inc d3
	cmp 8,d3
	bne .L246
	mov 0,a2
.L249:
	mov a2,d0
	asl2 d0
	mov d0,a1
	mov (_regs.0,a1),a0
	mov (a0),d1
	mov d3,d2
.L248:
	mov d1,d0
	lsr 28,d0
	mov d0,a1
	cmp 9,d0
	bhi .L282
	mov 48,d0
	jmp .L247
.L282:
	mov 87,d0
.L247:
	add a1,d0
	mov d1,(32,sp)
	call _put,[],0
	mov (32,sp),d1
	asl2 d1
	asl2 d1
	add -1,d2
	bne .L248
	mov 32,d0
	call _put,[],0
	inc a2
	cmp 10,a2
	bne .L249
	call _chunk_end,[],0
	call _send,[],0
	cmp d2,d0
	beq .L283
	mov 3,d0
	mov (36,sp),d1
	mul d1,d0
	inc d0
	mov d0,(36,sp)
	mov 16288,d0
	mov d2,mdr
	mov (36,sp),d3
	divu d3,d0
	mov d0,(48,sp)
	mov 1,d0
	mov d0,(48,a3)
	mov d2,(52,a3)
.L251:
	mov (60,a3),d3
	cmp d2,d3
	bls .L353
	mov (8,a3),a0
	mov a0,(44,sp)
	cmp 0,a0
	beq .L252
.L253:
	mov 2,d2
	jmp .L250
.L252:
	call _fw_mounted,[],0
	cmp 0,d0
	beq .L253
	mov (40,sp),d0
	cmp 0,d0
	beq .L254
	mov 1,d0
	call _block_ok,[],0
	cmp 0,d0
	beq .L284
.L254:
	sub d2,d3
	mov (48,sp),d1
	cmp d1,d3
	bls .L256
	mov d1,d3
.L256:
	mov (36,sp),d0
	mul d3,d0
	mov d0,a2
	cmp 0,d2
	beq .L285
	mov 5,d0
	jmp .L257
.L285:
	mov 7,d0
.L257:
	add d2,d3
	mov 1,d1
	mov (60,a3),a0
	cmp d3,a0
	beq .L258
	clr d1
.L258:
	asl2 d1
	add a2,d1
	add d1,d0
	call _put32,[],0
	mov -1,d0
	mov d0,(44,a3)
	mov 1229209940,d0
	call _put32,[],0
	cmp 0,d2
	bne .L259
	mov 120,d0
	call _put,[],0
	mov 1,d0
	call _put,[],0
.L259:
	mov 1,d0
	mov (60,a3),d1
	cmp d3,d1
	beq .L260
	clr d0
.L260:
	call _put,[],0
	mov a2,d0
	extbu d0
	call _put,[],0
	mov a2,d0
	lsr 8,d0
	call _put,[],0
	mov a2,d1
	not d1
	mov d1,a2
	mov d1,d0
	extbu d0
	call _put,[],0
	mov a2,d0
	lsr 8,d0
	extbu d0
	call _put,[],0
.L261:
	cmp d2,d3
	beq .L264
	mov (56,a3),d0
	mov 3,d1
	mul d0,d1
	mov d1,a2
	mov (44,sp),d0
.L265:
	cmp a2,d0
	bcc .L354
	clr d1
	mov d0,a1
	movbu d1,(_ST+1428,a1)
	inc d0
	jmp .L265
.L354:
	mov d2,d1
	mov _ST+64,d0
	call _pic_line,[],0
	mov d2,d1
	mov _ST+88,d0
	call _pic_line,[],0
	mov 112,a2
	add a3,a2
.L263:
	mov d2,d1
	mov a2,d0
	call _osd_line,[],0
	add 12,a2
	mov _ST+148,d0
	cmp a2,d0
	bne .L263
	clr d0
	call _put,[],0
	mov (52,a3),d0
	mov (48,a3),d1
	add d1,d0
	mov d0,(52,a3)
	call _put_row,[],0
	inc d2
	jmp .L261
.L264:
	mov (60,a3),d0
	cmp d0,d2
	bne .L266
	mov (52,a3),d0
	asl 16,d0
	mov (48,a3),d1
	or d1,d0
	call _put32,[],0
.L266:
	call _chunk_end,[],0
	mov (60,a3),d0
	cmp d0,d2
	bne .L267
	clr d0
	call _put32,[],0
	mov -1,d0
	mov d0,(44,a3)
	mov 1229278788,d0
	call _put32,[],0
	call _chunk_end,[],0
.L267:
	call _send,[],0
	cmp 0,d0
	beq .L286
	mov 1,d0
	call _fw_sleep,[],0
	jmp .L251
.L353:
	clr d2
	jmp .L250
.L283:
	mov 1,d2
	jmp .L250
.L286:
	mov 3,d2
.L250:
	mov (40,sp),d3
	cmp 0,d3
	beq .L269
	jmp .L255
.L284:
	mov 2,d2
.L255:
	movhu (62,sp),d0
	call _fw_block_free,[],0
.L269:
	mov (36,a3),d0
	call _fw_close,[],0
	cmp 0,d0
	beq .L270
	cmp 0,d2
	bne .L271
	mov 14,d2
	jmp .L271
.L270:
	cmp d0,d2
	beq .L272
.L271:
	mov (8,a3),d0
	cmp 0,d0
	bne .L192
	call _fw_mounted,[],0
	cmp 0,d0
	beq .L192
	mov sp,a0
	add 64,a0
	mov a0,d0
	call _fw_remove,[],0
	jmp .L192
.L272:
	mov (52,sp),d0
	inc d0
	mov d0,(16,a3)
	mov (24,a3),d0
	inc d0
	mov d0,(24,a3)
	jmp .L192
.L276:
	mov 10,d2
	jmp .L192
.L278:
	mov 11,d2
	jmp .L192
.L281:
	mov 13,d2
.L192:
	mov d2,(28,a3)
	clr d0
	mov d0,(4,a3)
	mov -1,d0
	call _fw_wait,[],0
	jmp .L275
	.size	_shot_task, .-_shot_task
	.section	.rodata
	.align 2
	.type	_regs.0, @object
	.size	_regs.0, 40
_regs.0:
	.long	-1581146184
	.long	-1677721552
	.long	-1677714376
	.long	-1677714372
	.long	-1677721424
	.long	-1677721420
	.long	-1677721416
	.long	-1677721320
	.long	-1677721192
	.long	1637496640
	.type	_key.1, @object
	.size	_key.1, 8
_key.1:
	.string	"Comment"
	.type	_sig.2, @object
	.size	_sig.2, 8
_sig.2:
	.base64	"iVBORw0KGgo="
	.type	_form.3, @object
	.size	_form.3, 16
_form.3:
	.string	"C:\\SHOT0000.PNG"
	.type	_hidden.4, @object
	.size	_hidden.4, 3
_hidden.4:
	.string	"\b"
	.ascii	"\004"
	.align 1
	.type	_pal.5, @object
	.size	_pal.5, 6
_pal.5:
	.hword	288
	.hword	256
	.hword	0
	.type	_slot.6, @object
	.size	_slot.6, 3
_slot.6:
	.base64	"AgEA"
	.type	_wr, @object
	.size	_wr, 2
_wr:
	.string	"w"
	.type	_rd, @object
	.size	_rd, 2
_rd:
	.string	"r"
	.align 2
	.type	_crc4, @object
	.size	_crc4, 64
_crc4:
	.long	0
	.long	498536548
	.long	997073096
	.long	651767980
	.long	1994146192
	.long	1802195444
	.long	1303535960
	.long	1342533948
	.long	-306674912
	.long	-267414716
	.long	-690576408
	.long	-882789492
	.long	-1687895376
	.long	-2032938284
	.long	-1609899400
	.long	-1111625188
	.type	_shared, @object
	.size	_shared, 13
_shared:
	.base64	"AgMEBggfICcqOj5CTw=="
	.align 1
	.type	_keys, @object
	.size	_keys, 36
_keys:
	.hword	11
	.hword	-4926
	.hword	0
	.hword	4618
	.hword	-4926
	.hword	1
	.hword	4617
	.hword	-4926
	.hword	2
	.hword	4644
	.hword	-4926
	.hword	4
	.hword	4645
	.hword	-4926
	.hword	5
	.hword	8706
	.hword	-4894
	.hword	0
	.ident	"GCC: (GNU) 16.2.0"
