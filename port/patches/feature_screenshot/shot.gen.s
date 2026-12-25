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
	.type	_sign_word, @function
_sign_word:
	movm [d2,d3,a2,a3],(sp)
	add -12,sp
	mov (40,sp),a0
	add -4,a0
	mov a0,d2
	lsr 1,d2
	mov d2,a0
	mov -6,a2
	add d1,a2
	mov d0,a1
	mov (12,a1),d0
	mov d0,(sp)
	clr d0
	mov d0,a1
.L26:
	cmp 6,a0
	bhi .L23
	mov a2,d2
	add a1,d2
	mov d2,d1
	lsr 1,d1
	mov d1,(8,sp)
	cmp 71,d2
	bls .L24
.L23:
	movbu (sp),d1
	jmp .L25
.L24:
	mov 6,d2
	mov (8,sp),d1
	clr d3
	mov d3,mdr
	divu d2,d1
	mov mdr,d3
	mov d3,(8,sp)
	mov d1,(4,sp)
	cmp 5,d3
	beq .L23
	mov a0,d1
	mul d1,d2
	mov (4,sp),d1
	mov d2,a3
	add d1,a3
	movbu (_font.4,a3),d1
	mov 4,d2
	sub d3,d2
	asr d2,d1
	btst 1,d1
	beq .L23
	mov (sp),d1
	lsr 8,d1
.L25:
	mov a1,d2
	asl2 d2
	add d2,d2
	asl d2,d1
	or d1,d0
	inc a1
	cmp 4,a1
	bne .L26
	ret [d2,d3,a2,a3],28
	.size	_sign_word, .-_sign_word
	.type	_sign_buffer, @function
_sign_buffer:
	movm [d2],(sp)
	add -12,sp
	asl2 d0
	mov d0,a0
	mov (1636598924,a0),d2
	cmp 0,d2
	beq .L35
	mov d2,d0
	call _ram,[],0
	cmp 0,d0
	bne .L37
.L38:
	mov d0,d2
	jmp .L35
.L37:
	mov d2,a0
	mov (a0),d2
	cmp 0,d2
	beq .L35
	mov d2,d0
	call _ram,[],0
	cmp 0,d0
	beq .L38
	asl2 d2
	lsr 2,d2
	or -2147483648,d2
.L35:
	mov d2,d0
	ret [d2],16
	.size	_sign_buffer, .-_sign_buffer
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
.L50:
	cmp 0,a1
	beq .L55
	mov 0,a0
.L51:
	mov (sp),d3
	cmp d3,a0
	beq .L56
	mov a0,a2
	add d2,a2
	mov a0,a3
	add d1,a3
	mov (a3),a3
	mov a3,(a2)
	inc4 a0
	jmp .L51
.L56:
	add -1,a1
	mov (32,sp),a0
	add a0,d1
	mov (36,sp),d3
	add d3,d2
	jmp .L50
.L55:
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
	beq .L57
	mov (12,a0),d0
	sub d0,d1
	bns .L57
	mov (20,a0),d0
	cmp d1,d0
	ble .L57
	mov (16,a0),d0
	asr 1,d0
	cmp 0,d0
	mov d0,a3
	beq .L57
	mov (4,a0),d0
	mov (8,a0),d2
	mul d0,d1
	lsr 1,d2
	add d2,d2
	add d1,a2
.L60:
	cmp 0,d2
	bge .L88
	inc4 a2
	add -1,a3
	add 2,d2
	cmp 0,a3
	bne .L60
.L57:
	ret [d2,d3,a2,a3],28
.L88:
	mov d2,a0
	add a0,a0
	add d2,a0
	add _ST+1428,a0
.L68:
	mov (_ST+56),d0
	cmp d2,d0
	ble .L57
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
.L66:
	mov d1,d3
	asl 16,d3
	and 16711680,d3
	mov d3,d0
	add a1,d0
	bns .L69
	cmp 16777215,d0
	bgt .L70
	asr 16,d0
.L63:
	movbu d0,(a0)
	mov (sp),d0
	add d3,d0
	bns .L71
	cmp 16777215,d0
	bgt .L72
	asr 16,d0
.L64:
	movbu d0,(1,a0)
	mov d3,d0
	add a2,d0
	add 3,a0
	cmp 0,d0
	blt .L73
	cmp 16777215,d0
	bgt .L74
	asr 16,d0
.L65:
	mov (4,sp),d3
	lsr 16,d1
	movbu d0,(-1,a0)
	cmp d3,a0
	bne .L66
	add -1,a3
	add 2,d2
	cmp 0,a3
	beq .L57
	mov (8,sp),a2
	jmp .L68
.L73:
	clr d0
	jmp .L65
.L71:
	clr d0
	jmp .L64
.L69:
	clr d0
	jmp .L63
.L70:
	mov -1,d0
	jmp .L63
.L74:
	mov -1,d0
	jmp .L65
.L72:
	mov -1,d0
	jmp .L64
	.size	_pic_line, .-_pic_line
	.type	_osd_line, @function
_osd_line:
	movm [d2,d3,a2,a3],(sp)
	mov d0,a0
	add -764,sp
	mov (8,a0),d2
	mov (_ST+56),d0
	mov d2,(24,sp)
	mov d1,(788,sp)
	cmp _ST+148,d2
	beq .L127
	mov 32,a1
	mov a1,(36,sp)
.L90:
	mov (a0),d1
	cmp 1024,d0
	beq .L128
	cmp 0,d1
	beq .L89
	mov d0,a1
	add a1,a1
	add a1,d0
	mov 8,d2
	add _ST+1428,d0
	mov d2,(32,sp)
	mov d0,(28,sp)
.L94:
	mov (4,a0),d0
	mov (788,sp),d2
	mul d2,d0
	mov (_ST+32),d3
	add d0,d1
	mov d3,(20,sp)
	cmp 0,d3
	mov d1,a2
	bne .L100
	mov (36,sp),a1
	cmp 256,a1
	beq .L129
.L100:
	mov (28,sp),d2
	cmp _ST+1428,d2
	bls .L89
	mov 256,d0
	mov d0,(40,sp)
	mov _ST+1428,a0
	clr d0
.L108:
	mov d0,d1
	lsr 3,d1
	mov a2,a1
	add d1,a1
	movbu (a1),d3
	mov d3,d1
	asl2 d1
	mov (24,sp),a3
	add d1,a3
	mov (40,sp),d1
	cmp d1,d3
	beq .L104
	mov (36,sp),d2
	cmp d3,d2
	bls .L105
	movbu (3,a3),d1
	mov 32,d2
	sub d1,d2
	mov d2,(20,sp)
	cmp 0,d1
	beq .L105
	movbu (a3),d3
	mov d3,d2
	extbu d2
	mul d1,d2
	mov d2,a1
	add 16,a1
	cmp 32,d1
	beq .L130
	movbu (a0),d3
	mov (20,sp),d2
	mul d2,d3
	add a1,d3
	lsr 5,d3
	movbu d3,(a0)
	movbu (1,a3),d3
	mov d3,d2
	mul d1,d2
	mov d2,a1
	movbu (1,a0),d3
	mov (20,sp),d2
	mul d2,d3
	add 16,a1
	add a1,d3
	lsr 5,d3
	movbu d3,(1,a0)
	movbu (2,a3),d3
	mul d3,d1
	movbu (2,a0),d3
	mov (20,sp),d2
	mul d2,d3
	add 16,d1
	add d3,d1
	lsr 5,d1
	movbu d1,(2,a0)
.L104:
	mov (32,sp),d3
	mov (28,sp),a1
	add 3,a0
	add d3,d0
	cmp a1,a0
	bcs .L108
.L89:
	add 764,sp
	ret [d2,d3,a2,a3],16
.L105:
	mov d3,(40,sp)
	mov (32,sp),d3
	mov (28,sp),a1
	add 3,a0
	add d3,d0
	cmp a1,a0
	bcs .L108
	jmp .L89
.L130:
	movbu d3,(a0)
	movbu (1,a3),d1
	movbu d1,(1,a0)
	movbu (2,a3),d1
	movbu d1,(2,a0)
	jmp .L104
.L128:
	cmp 0,d1
	beq .L89
	mov (788,sp),d0
	mov (788,sp),d3
	asl2 d0
	add d0,d3
	mov _ST+4500,a1
	mov 5,d2
	lsr 3,d3
	mov a1,(28,sp)
	mov d2,(32,sp)
	mov d3,(788,sp)
	jmp .L94
.L127:
	mov 256,d3
	mov d3,(36,sp)
	jmp .L90
.L129:
	mov sp,a0
	mov sp,a3
	add 44,a0
	add 764,a3
	sub a0,d1
.L96:
	mov a0,a1
	add d1,a1
	mov (a1),d0
	mov d0,(a0)
	inc4 a0
	cmp a0,a3
	bne .L96
	mov _ST+4500,a2
.L97:
	mov (12,a2),d0
	cmp 0,d0
	beq .L101
	mov (4,a2),d0
	mov (788,sp),a1
	sub d0,a1
	mov a1,(40,sp)
	cmp 21,a1
	bhi .L101
	mov (20,sp),d2
.L102:
	cmp 84,d2
	mov d2,d1
	mov a2,d0
	beq .L101
	mov (a2),a0
	mov d2,d3
	add a0,d3
	lsr 2,d3
	mov sp,a3
	asl2 d3
	add 44,a3
	add d3,a3
	mov (a3),a0
	mov (40,sp),d3
	mov a0,(16,sp)
	mov d3,(12,sp)
	call _sign_word,[],0
	mov (16,sp),a0
	add 4,d2
	cmp d0,a0
	bne .L102
	mov (8,a2),d0
	mov d0,(a3)
	jmp .L102
.L101:
	add 16,a2
	cmp _ST+4532,a2
	bne .L97
	mov sp,a2
	add 44,a2
	jmp .L100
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
	bls .L132
	mov (24,sp),d2
	mov _ST+1428,a0
	sub a0,d2
	mov _crc4,a2
	mov d2,(20,sp)
.L133:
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
	bne .L133
	mov (24,sp),a0
	sub _ST+1428,a0
	add a0,d2
	mov d2,(24,sp)
.L132:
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
	beq .L138
	call _fw_close,[],0
.L138:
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
.L145:
	movbu (1633578432),d0
	not d0
	and 1,d0
	asl2 d0
	mov d0,a0
	mov (1636598924,a0),a2
	mov a2,d0
	call _ram,[],0
	cmp 0,d0
	beq .L143
	cmp 0,a2
	beq .L143
	mov (a2),d0
	mov (-1581146000),d1
	xor d1,d0
	btst 536870911,d0
	beq .L143
	mov 1,d0
	call _fw_sleep,[],0
	add -1,d2
	bne .L145
.L143:
	ret [d2,a2],20
	.size	_wait_shown, .-_wait_shown
	.type	_sign_do, @function
_sign_do:
	movm [d2,d3,a2,a3],(sp)
	add -24,sp
	mov d1,a0
	mov (52,sp),a2
	mov (12,a2),d1
	cmp 0,d1
	beq .L158
	mov (4,a2),d1
	mov a0,d2
	mul d2,d1
	mov (a2),d2
	add d0,d2
	add d1,d2
	mov 0,a3
.L159:
	clr d3
.L164:
	mov d2,a1
	add d3,a1
	mov (56,sp),d0
	cmp 0,d0
	bne .L160
	mov (8,a2),d0
	jmp .L161
.L160:
	mov a3,(12,sp)
	mov d3,d1
	mov a2,d0
	mov a0,(16,sp)
	mov a1,(20,sp)
	call _sign_word,[],0
	mov (16,sp),a0
	mov (20,sp),a1
	mov (56,sp),d1
	cmp 2,d1
	beq .L171
	mov (56,sp),d1
	cmp 3,d1
	bne .L161
	mov (a1),d1
	cmp d1,d0
	bne .L163
	mov (8,a2),d0
.L171:
	mov d0,(a1)
	jmp .L163
.L161:
	mov (a1),d1
	cmp d0,d1
	bne .L158
.L163:
	add 4,d3
	cmp 84,d3
	bne .L164
	inc a3
	add a0,d2
	cmp 22,a3
	bne .L159
	mov 1,d0
	jmp .L157
.L158:
	clr d0
.L157:
	ret [d2,d3,a2,a3],40
	.size	_sign_do, .-_sign_do
	.type	_sign_fits, @function
_sign_fits:
	movm [d2,d3,a2],(sp)
	add -24,sp
	mov d1,a1
	mov (4,a1),d2
	mov 896,d1
	mul d1,d2
	mov (a1),a0
	add d0,a0
	add d2,a0
	mov (a0),a2
	mov a2,(8,a1)
	mov a2,d2
	extbu d2
	mov 16843009,d3
	mul d3,d2
	mov 0,a0
	cmp d2,a2
	bne .L175
	mov a0,(16,sp)
	mov a1,(12,sp)
	call _sign_do,[],0
	jmp .L173
.L175:
	mov a0,d0
.L173:
	ret [d2,d3,a2],36
	.size	_sign_fits, .-_sign_fits
	.type	_sign_show, @function
_sign_show:
	movm [d2,d3,a2,a3],(sp)
	add -56,sp
	mov (-1581146000),d2
	cmp 0,d2
	beq .L177
	mov d2,d0
	call _ram,[],0
	cmp 0,d0
	beq .L177
	asl2 d2
	lsr 2,d2
	or -2147483648,d2
	clr d0
	call _sign_buffer,[],0
	mov d0,(32,sp)
	cmp d2,d0
	beq .L179
	mov 1,d0
	call _sign_buffer,[],0
	cmp d2,d0
	bne .L177
.L179:
	mov (32,sp),d0
	xor d2,d0
	clr d3
	sub d0,d3
	or d0,d3
	mov d3,d0
	lsr 31,d0
	mov d0,(36,sp)
	mov d0,d3
	mov 0,a2
	mov _ST+4500,a3
.L183:
	mov 1,a0
	mov a0,(16,sp)
	mov a2,d1
	asl2 d1
	asl2 d1
	mov d1,(28,sp)
	mov d1,d0
	add a3,d0
	mov d0,(12,sp)
	mov 896,d1
	mov d2,d0
	mov a0,(20,sp)
	call _sign_do,[],0
	mov d0,a1
	mov (20,sp),a0
	cmp 0,d0
	beq .L180
	mov d3,d0
	asl2 d0
	asl2 d0
	mov (28,sp),a0
	mov (_ST+4500,a0),a1
	mov d0,a0
	mov (_ST+4500,a0),d1
	cmp d1,a1
	bne .L181
	mov (28,sp),a1
	mov (_ST+4504,a1),d1
	mov (_ST+4504,a0),d0
	cmp d0,d1
	beq .L182
.L181:
	mov 3,d0
	mov d0,(16,sp)
	mov (36,sp),d0
	asl2 d0
	asl2 d0
	add _ST+4500,d0
	mov d0,(12,sp)
	mov 896,d1
	mov d2,d0
	call _sign_do,[],0
.L182:
	asl2 d3
	asl2 d3
	mov a3,a0
	add d3,a0
	mov a2,d0
	asl2 d0
	asl2 d0
	add d0,a3
	mov (a3),d0
	mov d0,(a0)
	mov (4,a3),d0
	mov d0,(4,a0)
	mov (8,a3),d0
	mov d0,(8,a0)
	mov (12,a3),d0
	mov d0,(12,a0)
	jmp .L177
.L180:
	cmp 1,a2
	beq .L222
	mov a0,a2
	jmp .L183
.L222:
	mov 3,a0
	mov a0,(16,sp)
	mov a3,(12,sp)
	mov 896,d1
	mov d2,d0
	mov a0,(20,sp)
	mov a1,(24,sp)
	call _sign_do,[],0
	mov (20,sp),a0
	mov a0,(16,sp)
	mov _ST+4516,d0
	mov d0,(12,sp)
	mov 896,d1
	mov d2,d0
	call _sign_do,[],0
	mov (24,sp),a1
	mov a1,d0
	mov a1,a2
.L190:
	mov d0,d1
	asl2 d1
	mov d1,a0
	add 1637539865,a0
	movbu (3,a0),d1
	cmp 30,d1
	bls .L184
	cmp 0,a2
	bne .L186
	movbu (a0),d1
	cmp 200,d1
	bls .L186
	movbu (1,a0),d1
	cmp 200,d1
	bls .L186
	movbu (2,a0),d1
	cmp 200,d1
	bls .L186
	mov d0,a2
.L186:
	cmp 0,a1
	bne .L184
	movbu (a0),d1
	cmp 39,d1
	bhi .L184
	movbu (1,a0),d1
	cmp 39,d1
	bhi .L184
	movbu (2,a0),d1
	cmp 39,d1
	bhi .L184
	mov d0,a1
.L184:
	inc d0
	cmp 256,d0
	bne .L190
	cmp 0,a2
	beq .L177
	cmp 0,a1
	beq .L177
	mov a2,d1
	asl 8,d1
	mov a1,d0
	or d1,d0
	mov d0,a0
	mov d3,d0
	asl2 d0
	asl2 d0
	mov d0,a1
	mov (_ST+4512,a1),d1
	cmp 0,d1
	bne .L203
	mov 1,a1
	mov (32,sp),d0
	cmp d2,d0
	beq .L192
	mov d1,a1
.L192:
	mov a1,d0
	jmp .L191
.L203:
	mov d3,d0
.L191:
	asl2 d0
	asl2 d0
	mov a3,a1
	add d0,a1
	mov (a1),d0
	mov d0,(40,sp)
	mov (4,a1),d0
	mov d0,(44,sp)
	mov (8,a1),d0
	mov d0,(48,sp)
	mov (12,a1),d0
	cmp 0,d0
	beq .L193
	mov a0,(52,sp)
	mov sp,a1
	add 40,a1
	mov a1,d1
	mov d2,d0
	mov a0,(20,sp)
	call _sign_fits,[],0
	mov (20,sp),a0
	cmp 0,d0
	bne .L194
.L193:
	mov a0,(52,sp)
	mov 4,d0
.L195:
	mov d0,(44,sp)
	add 22,d0
	cmp 480,d0
	bhi .L177
	mov (_ST+56),d0
	cmp 1024,d0
	bne .L204
	mov 548,d0
	jmp .L197
.L204:
	mov 628,d0
	jmp .L197
.L198:
	mov sp,a0
	mov 40,d1
	add a0,d1
	mov d2,d0
	call _sign_fits,[],0
	cmp 0,d0
	bne .L194
	mov (40,sp),d0
	add -32,d0
.L197:
	mov d0,(40,sp)
	cmp 719,d0
	bls .L198
	mov (44,sp),d0
	add 12,d0
	jmp .L195
.L194:
	asl2 d3
	asl2 d3
	add d3,a3
	mov (40,sp),d0
	mov d0,(a3)
	mov (44,sp),d0
	mov d0,(4,a3)
	mov (48,sp),d0
	mov d0,(8,a3)
	mov (52,sp),d0
	mov d0,(12,a3)
	mov 2,d0
	mov d0,(16,sp)
	mov sp,a1
	add 40,a1
	mov a1,(12,sp)
	mov 896,d1
	mov d2,d0
	call _sign_do,[],0
.L177:
	ret [d2,d3,a2,a3],72
	.size	_sign_show, .-_sign_show
	.type	_block_ok, @function
_block_ok:
	movm [d2,d3],(sp)
	add -12,sp
	mov d0,d2
	mov 59729,d0
	call _prop,[],0
	cmp 0,d0
	bne .L224
.L226:
	clr d0
	jmp .L223
.L224:
	mov d0,a0
	movbu (a0),d0
	cmp 0,d0
	bne .L226
	mov (-1581136916),a0
	cmp d0,a0
	beq .L227
	movbu (8,a0),d0
	cmp 0,d0
	bne .L226
.L227:
	movbu (1637496640),d0
	cmp 6,d0
	beq .L226
	clr d0
.L228:
	mov d0,a0
	movbu (_shared,a0),d1
	asl2 d1
	add d1,d1
	mov d1,a0
	mov (1617003916,a0),a0
	cmp 0,a0
	beq .L226
	movhu (20,a0),d1
	exthu d1
	movhu (24,a0),d3
	cmp d3,d1
	bne .L226
	inc d0
	cmp 13,d0
	bne .L228
	cmp 0,d2
	bne .L230
	mov (-1581086964),d0
	mov (-1581086904),d1
	not d1
	and d0,d1
	mov 1,d0
	cmp d2,d1
	beq .L223
	jmp .L226
.L230:
	mov 1,d0
.L223:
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
	beq .L246
	clr d0
.L246:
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
	bne .L249
	mov 1024,d0
	call _fw_key,[],0
	cmp 1,d0
	beq .L250
	mov 1,d0
	mov d0,(_ST+8)
.L250:
	mov d3,d0
	exthu d0
	cmp 11,d0
	beq .L261
	cmp 4618,d0
	beq .L262
	cmp 4617,d0
	beq .L251
	cmp 4644,d0
	beq .L263
	cmp 4645,d0
	beq .L264
	cmp 8706,d0
	beq .L265
.L249:
	clr d0
	jmp .L248
.L261:
	clr d2
	jmp .L251
.L262:
	mov 1,d2
	jmp .L251
.L263:
	mov 3,d2
	jmp .L251
.L264:
	mov 4,d2
	jmp .L251
.L265:
	mov 5,d2
.L251:
	mov 6,d0
	mul d2,d0
	mov _keys,a2
	add d0,a2
	movhu (2,a2),d0
	call _prop,[],0
	cmp 0,d0
	beq .L249
	movhu (4,a2),d1
	add d1,d1
	mov d0,a0
	add d1,a0
	movhu (a0),d0
	cmp 959,d0
	bne .L249
	mov 57825,d0
	call _prop,[],0
	cmp 0,d0
	beq .L253
	mov d0,a0
	movbu (a0),d0
.L253:
	mov -1,d1
	add d2,d1
	cmp 1,d1
	bhi .L254
	mov -5,d1
	add d0,d1
	cmp 1,d1
	bls .L249
	cmp 1,d2
	bne .L254
	cmp 3,d0
	beq .L249
.L254:
	mov (-1581136916),a0
	cmp 0,a0
	beq .L255
	movbu (8,a0),d0
	cmp 0,d0
	beq .L255
	movbu (15,sp),d0
	cmp 6,d0
	beq .L255
	cmp 17,d0
	bne .L249
.L255:
	lsr 16,d3
	cmp 512,d3
	bne .L256
	mov (_ST+4),d0
	mov (_ST+8),d1
	or d1,d0
	bne .L256
	mov (_ST+12),d0
	cmp 0,d0
	beq .L257
.L260:
	mov (_ST),d0
	cmp 0,d0
	bgt .L296
	jmp .L298
.L257:
	mov 16384,d0
	call _fw_malloc,[],0
	mov d0,(_ST+12)
	cmp 0,d0
	bne .L260
	jmp .L256
.L298:
	mov 8192,d0
	call _fw_malloc,[],0
	cmp 0,d0
	beq .L256
	mov 1,d1
	mov d1,(_ST+4)
	mov 8192,d1
	call _fw_task,[],0
	mov d0,(_ST)
	cmp 0,d0
	bgt .L256
	clr d0
	mov d0,(_ST+4)
	jmp .L256
.L296:
	mov 1,d1
	mov d1,(_ST+4)
	call _fw_wake,[],0
.L256:
	mov 1,d0
.L248:
	ret [d2,d3,a2],28
	.size	_shot_key, .-_shot_key
	.global _shot_task
	.type	_shot_task, @function
_shot_task:
	movm [d2,d3,a2,a3],(sp)
	add -72,sp
.L389:
	clr d0
	movhu d0,(54,sp)
	call _fw_flush,[],0
	call _fw_mounted,[],0
	cmp 0,d0
	beq .L390
	call _wait_shown,[],0
	mov (-1581146184),a0
	mov (-1677721552),d1
	mov d1,(36,sp)
	movhu (1633578460),d2
	mov d2,a2
	mov (-1677721436),d1
	exthu d1
	mov d1,(_ST+56)
	mov (-1677721428),d0
	exthu d0
	mov d0,(_ST+60)
	mov (-1677721436),d3
	mov (-1677721432),a3
	movbu (-1581146174),d2
	cmp 2,d2
	bne .L301
	cmp 1,a0
	bne .L302
	cmp 720,d1
	bne .L301
	cmp 480,d0
	jmp .L475
.L302:
	cmp 6,a0
	bne .L301
	cmp 1024,d1
	bne .L301
	cmp 768,d0
.L475:
	bne .L301
	mov a2,d1
	exthu d1
	mov d1,(40,sp)
	lsr 16,d3
	mov d3,(44,sp)
	mov a3,d2
	lsr 16,d2
	mov d2,(48,sp)
	mov _ST+64,a2
	clr d3
	mov d3,(32,sp)
.L306:
	mov (32,sp),d3
	asl2 d3
	mov d3,a0
	mov (-1677714376,a0),d2
	mov (-1677721520,a0),d0
	asl 6,d0
	mov d0,a3
	mov d0,(4,a2)
	mov (32,sp),d0
	not d0
	inc d0
	and 12,d0
	mov d0,a1
	mov (-1677721436,a1),d0
	lsr 16,d0
	mov (44,sp),d1
	sub d1,d0
	mov d0,(8,a2)
	mov (-1677721432,a1),d0
	lsr 16,d0
	mov (48,sp),d3
	sub d3,d0
	mov d0,(12,a2)
	mov (-1677721436,a1),d3
	exthu d3
	mov d3,(16,a2)
	mov (-1677721428,a1),d0
	exthu d0
	mov d0,(20,a2)
	mov 0,a1
	mov a1,(a2)
	mov (32,sp),d0
	cmp a1,d0
	beq .L391
	mov 16,d0
	jmp .L304
.L391:
	mov 32,d0
.L304:
	mov (36,sp),d1
	and d1,d0
	beq .L305
	cmp 0,d2
	beq .L305
	mov d2,d0
	mov a0,(24,sp)
	call _ram,[],0
	mov (24,sp),a0
	cmp 0,d0
	beq .L305
	mov (-1677721196,a0),d0
	btst 15728640,d0
	bne .L305
	mov (-1677721324,a0),d0
	btst 17,d0
	bne .L305
	add d3,d3
	cmp d3,a3
	bcs .L305
	cmp 8192,a3
	bhi .L305
	asl2 d2
	lsr 2,d2
	or -2147483648,d2
	mov d2,(a2)
.L305:
	add 24,a2
	mov (32,sp),d2
	cmp 1,d2
	beq .L477
	mov 1,d2
	mov d2,(32,sp)
	jmp .L306
.L477:
	mov _ST,a0
	mov 0,a3
.L317:
	movbu (_slot.7,a3),d1
	mov d1,d3
	asl2 d3
	mov d3,a1
	mov (-1581146000,a1),d3
	mov 2,d0
	sub d1,d0
	asl2 d0
	mov d0,a1
	mov (-1677720864,a1),d2
	mov a3,d0
	add d0,d0
	mov d0,a1
	movhu (_pal.6,a1),d0
	asl2 d0
	mov 1637539865,a1
	add d0,a1
	mov _ST+148,a2
	add d0,a2
	cmp 0,d3
	beq .L307
	mov d3,d0
	mov a0,(24,sp)
	mov a1,(28,sp)
	call _ram,[],0
	mov (24,sp),a0
	mov (28,sp),a1
	cmp 0,d0
	bne .L308
.L309:
	clr d3
	jmp .L307
.L308:
	movbu (_hidden.5,a3),d1
	mov (40,sp),d0
	lsr d1,d0
	btst 1,d0
	bne .L309
	asl2 d3
	lsr 2,d3
	or -2147483648,d3
.L307:
	mov d3,(112,a0)
	mov 896,d0
	mov d0,(116,a0)
	mov a2,(120,a0)
	cmp 2,a3
	beq .L310
	mov 32,d0
	jmp .L311
.L310:
	mov 256,d0
.L311:
	mov d2,d1
	and 511,d1
	cmp 256,d1
	bls .L316
	mov 256,d1
.L316:
	asl2 d0
	add a2,d0
	mov d0,(36,sp)
.L314:
	movbu (a1),d0
	movbu d0,(a2)
	movbu (1,a1),d0
	movbu d0,(1,a2)
	movbu (2,a1),d0
	movbu d0,(2,a2)
	movbu (3,a1),d2
	mov 1,d0
	movbu (3,a1),d3
	cmp 15,d3
	bhi .L312
	clr d0
.L312:
	extbu d2
	add d2,d0
	cmp 32,d0
	bls .L313
	mov 32,d0
.L313:
	mul d1,d0
	lsr 8,d0
	movbu d0,(3,a2)
	inc4 a1
	inc4 a2
	mov (36,sp),d0
	cmp d0,a2
	bne .L314
	inc a3
	add 12,a0
	cmp 3,a3
	bne .L317
	call _sign_show,[],0
	clr d0
	call _block_ok,[],0
	cmp 0,d0
	beq .L318
	mov sp,a0
	add 54,a0
	mov a0,d0
	call _fw_block_get,[],0
	cmp 0,d0
	beq .L319
.L318:
	mov 0,a1
	mov a1,(36,sp)
	jmp .L320
.L319:
	movbu (54,sp),d1
	cmp 1,d1
	bne .L321
	movhu (54,sp),d0
	call _fw_block_at,[],0
	cmp -1556182016,d0
	bne .L321
.L322:
	mov (_ST+64),d0
	cmp 0,d0
	beq .L326
	mov (-1677714376),d3
	mov 100,d2
.L323:
	mov (-1677714376),d0
	cmp d0,d3
	bne .L324
	mov 1,d0
	call _fw_sleep,[],0
	add -1,d2
	bne .L323
.L324:
	mov (-1677714376),a2
	cmp 0,a2
	beq .L326
	mov a2,d0
	call _ram,[],0
	cmp 0,d0
	beq .L326
	call _fw_flush,[],0
	mov a2,(36,sp)
	clr d3
	mov d3,d2
.L327:
	mov (_ST+60),d0
	cmp d0,d2
	bcc .L478
	mov (_ST+56),d1
	mov (_ST+68),d0
	mul d2,d0
	mov d0,a0
	mov d1,d0
	mul d2,d0
	add -778091008,d0
	mov 1,a1
	mov a1,(20,sp)
	add d1,d1
	mov d1,(16,sp)
	clr d1
	mov d1,(12,sp)
	mov a2,d1
	add a0,d1
	add d0,d0
	call _copy,[],0
	mov (-1677714376),d0
	mov (36,sp),a0
	cmp a0,d0
	beq .L328
	mov (-1677714376),a1
	mov a1,(36,sp)
	inc d3
.L328:
	inc d2
	jmp .L327
.L478:
	cmp 1,d3
	bls .L330
	add -1,a3
	bne .L322
.L330:
	mov -1556182016,d0
	mov d0,(_ST+64)
	mov (_ST+56),d0
	add d0,d0
	mov d0,(_ST+68)
.L326:
	mov (_ST+56),d0
	mov (_ST+60),d1
	mul d1,d0
	mov -778091008,a3
	add d0,a3
	add a3,a3
	mov (_ST+88),d0
	cmp 0,d0
	beq .L333
	mov (_ST+104),d0
	btst 1,d0
	bne .L333
	cmp 1024,d0
	bgt .L333
	mov (_ST+108),d0
	cmp 768,d0
	bgt .L333
	call _fw_flush,[],0
	mov (_ST+88),d1
	mov a3,(_ST+88)
	mov (_ST+108),d0
	mov d0,(20,sp)
	mov (_ST+104),d0
	add d0,d0
	mov d0,(16,sp)
	mov (_ST+92),d0
	mov d0,(12,sp)
	mov a3,d0
	call _copy,[],0
	mov d0,a3
	mov (_ST+104),d0
	add d0,d0
	mov d0,(_ST+92)
.L333:
	mov 5,d3
.L338:
	call _wait_shown,[],0
	movbu (1633578432),d2
	call _fw_flush,[],0
	mov _ST,a0
	mov a3,d0
	mov -1581145992,a2
.L336:
	mov (112,a0),d1
	cmp 0,d1
	beq .L335
	mov (a2),d1
	mov 480,a1
	mov a1,(20,sp)
	mov 720,a1
	mov a1,(16,sp)
	mov 896,a1
	mov a1,(12,sp)
	mov a0,(24,sp)
	call _copy,[],0
	mov (24,sp),a0
.L335:
	add 12,a0
	add -4,a2
	cmp -1581146004,a2
	bne .L336
	extbu d2
	movbu (1633578432),d0
	cmp d0,d2
	beq .L337
	add -1,d3
	bne .L338
.L337:
	mov _ST+112,a2
	clr d2
	mov 720,a0
.L341:
	mov (a2),d0
	cmp 0,d0
	beq .L339
	mov a3,(a2)
	mov a0,(4,a2)
	cmp 2,d2
	bne .L340
	mov 3,d3
	mov d3,(16,sp)
	mov _ST+4500,d0
	mov d0,(12,sp)
	mov 720,d1
	mov a3,d0
	mov a0,(24,sp)
	call _sign_do,[],0
	mov d3,(16,sp)
	mov _ST+4516,d0
	mov d0,(12,sp)
	mov 720,d1
	mov a3,d0
	call _sign_do,[],0
	mov (24,sp),a0
.L340:
	add 345600,a3
.L339:
	inc d2
	add 12,a2
	cmp 3,d2
	bne .L341
	call _fw_flush,[],0
	mov (32,sp),d2
	mov d2,(36,sp)
	jmp .L320
.L321:
	movhu (54,sp),d0
	call _fw_block_free,[],0
	jmp .L318
.L320:
	mov _ST,a2
	mov (36,sp),d3
	mov d3,(32,a2)
	mov (20,a2),d0
	cmp 0,d0
	bne .L342
	call _exists,[],0
	cmp 0,d0
	beq .L342
	mov 14,d2
.L343:
	mov (32,sp),d0
	call _exists,[],0
	cmp 0,d0
	beq .L344
	mov (32,sp),d3
	add d3,d3
	mov d3,(32,sp)
	add -1,d2
	bne .L343
.L344:
	mov (32,sp),d2
	lsr 1,d2
	mov d2,a3
	mov (32,sp),d2
	cmp 10000,d2
	bls .L347
	mov 10000,d2
	jmp .L347
.L349:
	mov d2,d3
	add a3,d3
	lsr 1,d3
	mov d3,d0
	call _exists,[],0
	cmp 0,d0
	beq .L348
	mov d3,a3
	mov d2,d3
.L348:
	mov d3,d2
.L347:
	mov d2,d0
	sub a3,d0
	cmp 1,d0
	bhi .L349
	mov d2,(16,a2)
.L342:
	mov 1,d0
	mov d0,(20,a2)
.L350:
	mov (16,a2),d0
	cmp 9999,d0
	bhi .L351
	call _exists,[],0
	cmp 0,d0
	beq .L351
	mov (16,a2),d0
	inc d0
	mov d0,(16,a2)
	jmp .L350
.L351:
	mov (16,a2),d3
	mov d3,(32,sp)
	mov d3,d1
	mov sp,a0
	mov 56,d0
	add a0,d0
	call _path_of,[],0
	cmp 9999,d3
	bhi .L394
	mov _wr,d1
	mov sp,a1
	mov 56,d0
	add a1,d0
	call _fw_open,[],0
	mov d0,(36,a2)
	cmp 0,d0
	beq .L395
	mov (56,a2),d1
	mov d1,(40,sp)
	mov (12,a2),d0
	add 63,d0
	and 1073741760,d0
	or -2147483648,d0
	mov d0,(40,a2)
	clr d2
.L354:
	mov d2,a0
	movbu (_sig.2,a0),d0
	call _put,[],0
	inc d2
	cmp 8,d2
	bne .L354
	mov 13,d0
	call _put32,[],0
	mov -1,d3
	mov d3,(44,a2)
	mov 1229472850,d0
	call _put32,[],0
	mov (56,a2),d0
	call _put32,[],0
	mov (60,a2),d0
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
	mov d3,(44,a2)
	mov 1950701684,d0
	call _put32,[],0
	clr d3
.L355:
	mov d3,a1
	movbu (_key.1,a1),d0
	call _put,[],0
	inc d3
	cmp 8,d3
	bne .L355
	mov 0,a3
.L358:
	mov a3,d0
	asl2 d0
	mov d0,a1
	mov (_regs.0,a1),a0
	mov (a0),d1
	mov d3,d2
.L357:
	mov d1,d0
	lsr 28,d0
	mov d0,a1
	cmp 9,d0
	bhi .L396
	mov 48,d0
	jmp .L356
.L396:
	mov 87,d0
.L356:
	add a1,d0
	mov d1,(28,sp)
	call _put,[],0
	mov (28,sp),d1
	asl2 d1
	asl2 d1
	add -1,d2
	bne .L357
	mov 32,d0
	call _put,[],0
	inc a3
	cmp 10,a3
	bne .L358
	call _chunk_end,[],0
	call _send,[],0
	cmp d2,d0
	beq .L397
	mov 3,d0
	mov (40,sp),d1
	mul d1,d0
	inc d0
	mov d0,(40,sp)
	mov 16288,d0
	mov d2,mdr
	mov (40,sp),d3
	divu d3,d0
	mov d0,(44,sp)
	mov 1,d0
	mov d0,(48,a2)
	mov d2,(52,a2)
.L360:
	mov (_ST+60),d3
	cmp d2,d3
	bls .L479
	mov (_ST+8),a3
	cmp 0,a3
	beq .L361
.L362:
	mov 2,d2
	jmp .L359
.L361:
	call _fw_mounted,[],0
	cmp a3,d0
	beq .L362
	mov (36,sp),a0
	cmp a3,a0
	beq .L363
	mov 1,d0
	call _block_ok,[],0
	cmp a3,d0
	beq .L362
.L363:
	sub d2,d3
	mov (44,sp),d0
	cmp d0,d3
	bls .L364
	mov d0,d3
.L364:
	mov (40,sp),d0
	mul d3,d0
	mov d0,a2
	cmp 0,d2
	beq .L398
	mov 5,d0
	jmp .L365
.L398:
	mov 7,d0
.L365:
	add d2,d3
	mov 1,d1
	mov (_ST+60),a0
	cmp d3,a0
	beq .L366
	clr d1
.L366:
	asl2 d1
	add a2,d1
	add d1,d0
	call _put32,[],0
	mov -1,d0
	mov d0,(_ST+44)
	mov 1229209940,d0
	call _put32,[],0
	cmp 0,d2
	bne .L367
	mov 120,d0
	call _put,[],0
	mov 1,d0
	call _put,[],0
.L367:
	mov 1,d0
	mov (_ST+60),d1
	cmp d3,d1
	beq .L368
	clr d0
.L368:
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
.L369:
	cmp d2,d3
	beq .L372
	mov (_ST+56),d0
	mov 3,d1
	mul d0,d1
	mov d1,a2
	mov a3,d0
.L373:
	cmp a2,d0
	bcc .L480
	clr d1
	mov d0,a1
	movbu d1,(_ST+1428,a1)
	inc d0
	jmp .L373
.L480:
	mov d2,d1
	mov _ST+64,d0
	call _pic_line,[],0
	mov d2,d1
	mov _ST+88,d0
	call _pic_line,[],0
	mov _ST+112,a2
.L371:
	mov d2,d1
	mov a2,d0
	call _osd_line,[],0
	add 12,a2
	mov _ST+148,d0
	cmp a2,d0
	bne .L371
	clr d0
	call _put,[],0
	mov (_ST+52),d0
	mov (_ST+48),d1
	add d1,d0
	mov d0,(_ST+52)
	call _put_row,[],0
	inc d2
	jmp .L369
.L372:
	mov (_ST+60),d0
	cmp d0,d2
	bne .L374
	mov (_ST+52),d0
	asl 16,d0
	mov (_ST+48),d1
	or d1,d0
	call _put32,[],0
.L374:
	call _chunk_end,[],0
	mov (_ST+60),d0
	cmp d0,d2
	bne .L375
	clr d0
	call _put32,[],0
	mov -1,d0
	mov d0,(_ST+44)
	mov 1229278788,d0
	call _put32,[],0
	call _chunk_end,[],0
.L375:
	call _send,[],0
	cmp 0,d0
	beq .L399
	call _sign_show,[],0
	mov 1,d0
	call _fw_sleep,[],0
	jmp .L360
.L479:
	clr d2
	jmp .L359
.L397:
	mov 1,d2
	jmp .L359
.L399:
	mov 3,d2
.L359:
	mov (_ST+36),d0
	call _fw_close,[],0
	cmp 0,d0
	beq .L377
	cmp 0,d2
	bne .L378
	mov 14,d2
	jmp .L378
.L377:
	cmp d0,d2
	beq .L353
.L378:
	mov (_ST+8),d0
	cmp 0,d0
	bne .L353
	call _fw_mounted,[],0
	cmp 0,d0
	beq .L353
	mov sp,a0
	add 56,a0
	mov a0,d0
	call _fw_remove,[],0
	jmp .L353
.L394:
	mov 11,d2
	jmp .L353
.L395:
	mov 13,d2
.L353:
	mov (36,sp),a1
	cmp 0,a1
	beq .L380
	movhu (54,sp),d0
	call _fw_block_free,[],0
.L380:
	mov (_ST+4512),d0
	mov (_ST+4528),d1
	or d1,d0
	beq .L381
	clr d3
	mov 3,a2
.L386:
	mov d3,d0
	and 1,d0
	call _sign_buffer,[],0
	cmp 0,d0
	beq .L382
	mov a2,(16,sp)
	mov d3,d1
	asl2 d1
	add d1,d1
	and 16,d1
	add _ST+4500,d1
	mov d1,(12,sp)
	mov 896,d1
	call _sign_do,[],0
.L382:
	cmp 3,d3
	bne .L383
	mov 60,d0
	call _fw_sleep,[],0
	mov 4,d3
	jmp .L386
.L383:
	inc d3
	cmp 8,d3
	bne .L386
	clr d0
	mov d0,(_ST+4528)
	mov d0,(_ST+4512)
.L381:
	cmp 0,d2
	bne .L300
	mov (32,sp),d0
	inc d0
	mov d0,(_ST+16)
	mov (_ST+24),d0
	inc d0
	mov d0,(_ST+24)
	jmp .L300
.L301:
	mov 12,d2
	jmp .L300
.L390:
	mov 10,d2
.L300:
	mov d2,(_ST+28)
	clr d0
	mov d0,(_ST+4)
	mov -1,d0
	call _fw_wait,[],0
	jmp .L389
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
	.type	_font.4, @object
	.size	_font.4, 42
_font.4:
	.base64	"Dg4RDhEO"
	.base64	"ERERBBkR"
	.base64	"EBERBBkQ"
	.base64	"Dh8RBBUX"
	.base64	"ARERBBMR"
	.base64	"EREKBBMR"
	.base64	"DhEEDhEP"
	.type	_hidden.5, @object
	.size	_hidden.5, 3
_hidden.5:
	.string	"\b"
	.ascii	"\004"
	.align 1
	.type	_pal.6, @object
	.size	_pal.6, 6
_pal.6:
	.hword	288
	.hword	256
	.hword	0
	.type	_slot.7, @object
	.size	_slot.7, 3
_slot.7:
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
