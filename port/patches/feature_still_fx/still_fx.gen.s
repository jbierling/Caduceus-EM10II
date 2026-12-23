	.file	"still_fx.c"
	.section .text
	.type	_spread, @function
_spread:
	movm [d2,d3,a2,a3],(sp)
	add -4,sp
	mov d0,a1
	mov d0,a2
	mov 0,a0
	mov a0,d3
.L4:
	cmp a0,d1
	beq .L8
	movbu (a2),d0
	mov d0,(sp)
	inc a0
	cmp a0,d1
	bhi .L3
	clr d2
.L5:
	mov (sp),d0
	inc d0
	add d0,d0
	add d2,d0
	add d3,d0
	lsr 2,d0
	movbu d0,(a2)
	mov (32,sp),d2
	add d2,a2
	mov (sp),d3
	jmp .L4
.L3:
	mov (32,sp),d0
	mov a2,a3
	add d0,a3
	movbu (a3),d2
	jmp .L5
.L8:
	clr d0
	mov d0,(sp)
	mov d0,a3
.L2:
	cmp d1,d0
	beq .L11
	movbu (a1),d3
	inc d0
	cmp d1,d0
	bcc .L9
	mov (32,sp),a0
	add a1,a0
	movbu (a0),d2
	mov d2,a2
	jmp .L6
.L9:
	mov a3,a2
.L6:
	mov 1,a0
	add d3,a0
	add a0,a0
	add a2,a0
	mov (sp),d2
	add a0,d2
	lsr 2,d2
	movbu d2,(a1)
	mov (32,sp),a0
	add a0,a1
	mov d3,(sp)
	jmp .L2
.L11:
	retf [d2,d3,a2,a3],20
	.size	_spread, .-_spread
	.type	_smooth, @function
_smooth:
	movm [d2,d3,a2,a3],(sp)
	add -12,sp
	mov d0,(32,sp)
	mov d1,(36,sp)
	mov (40,sp),d0
	add d0,d0
	mov d0,(8,sp)
	mov 2,a3
.L16:
	mov (32,sp),a0
	movhu (a0),d3
	mov a0,a1
	mov 0,a0
.L13:
	mov (36,sp),d0
	cmp d0,a0
	beq .L20
	movhu (a1),d2
	inc a0
	mov (8,sp),a2
	add a1,a2
	mov (36,sp),d0
	cmp d0,a0
	bcc .L17
	movhu (a2),d1
	mov d1,(4,sp)
	jmp .L14
.L17:
	mov d2,(4,sp)
.L14:
	mov 1,d0
	add d2,d0
	add d0,d0
	mov (4,sp),d1
	add d1,d0
	mov d0,(4,sp)
	add d3,d0
	lsr 2,d0
	movhu d0,(a1)
	mov a2,a1
	mov d2,d3
	jmp .L13
.L20:
	cmp 1,a3
	beq .L21
	mov 1,a3
	jmp .L16
.L21:
	retf [d2,d3,a2,a3],28
	.size	_smooth, .-_smooth
	.type	_box, @function
_box:
	movm [d2,d3,a2,a3],(sp)
	add -8,sp
	mov d0,a1
	mov d1,(32,sp)
	mov (a1),d1
	mov 5,d0
	mul d0,d1
	mov (36,sp),d0
	add -1,d0
	mov d0,(sp)
	mov 1,d0
.L24:
	mov (36,sp),d2
	cmp d0,d2
	bls .L29
	mov d0,d3
	asl2 d3
	mov d3,a0
	jmp .L23
.L29:
	mov (sp),d2
	asl2 d2
	mov d2,a0
.L23:
	add a1,a0
	mov (a0),a0
	add a0,d1
	inc d0
	cmp 5,d0
	bne .L24
	mov 0,a0
.L25:
	mov (36,sp),d0
	cmp d0,a0
	beq .L34
	mov a0,d0
	asl2 d0
	mov (32,sp),a2
	add d0,a2
	mov d1,d3
	clr d2
	mov d2,mdr
	mov 9,d2
	divu d2,d3
	mov d3,(a2)
	mov 5,a2
	add a0,a2
	mov (36,sp),d3
	cmp a2,d3
	bls .L30
	mov 20,a2
	add d0,a2
	jmp .L26
.L30:
	mov (sp),d2
	asl2 d2
	mov d2,a2
.L26:
	add a1,a2
	mov (a2),a2
	cmp 4,a0
	bls .L31
	add -16,d0
	jmp .L27
.L31:
	clr d0
.L27:
	mov a1,a3
	add d0,a3
	mov (a3),d0
	add a2,d1
	sub d0,d1
	inc a0
	jmp .L25
.L34:
	ret [d2,d3,a2,a3],24
	.size	_box, .-_box
	.type	_even, @function
_even:
	movm [d2,d3],(sp)
	add -4,sp
	mov d0,a0
	asl2 d1
	add d0,d1
	mov (28,sp),d0
	asr 16,d0
	mov d0,(sp)
.L36:
	cmp d1,a0
	bcc .L41
	movbu (a0),d3
	mov d3,a1
	add a1,a1
	mov (24,sp),d2
	add d2,a1
	movhu (a1),d2
	mov (24,sp),a1
	add d2,a1
	mov (sp),d0
	add d0,a1
	movbu (640,a1),d2
	mov (28,sp),d0
	cmp 0,d0
	blt .L37
	mov d2,d0
	extbu d0
	cmp d0,d3
	bcc .L38
.L37:
	movbu d2,(a0)
.L38:
	add 2,a0
	jmp .L36
.L41:
	retf [d2,d3],12
	.size	_even, .-_even
	.type	_pause, @function
_pause:
	add -12,sp
	mov 1,d0
	call _fw_sleep,[],0
	mov (_FX+40),d0
	cmp 0,d0
	beq .L42
	mov (-1735393164),a0
	mov d0,d1
	sub a0,d1
	asl2 d1
	lsr 2,d1
	mov d1,(_FX+44)
	mov 1,d0
	cmp 8000000,d1
	bhi .L42
	clr d0
.L42:
	ret [],12
	.size	_pause, .-_pause
	.global _fx_exec
	.type	_fx_exec, @function
_fx_exec:
	movm [d2,d3,a2,a3],(sp)
	add -44,sp
	mov d0,(64,sp)
	clr d0
	mov d0,(_FX+4)
	movhu d0,(_FX+12)
	mov (64,sp),a0
	movhu (68,a0),d0
	cmp 4097,d0
	bne .L49
	mov (_FX),d0
	inc d0
	mov d0,(_FX)
	mov (188,a0),a1
	mov a1,(24,sp)
	movhu (272,a0),d0
	cmp 1,d0
	bne .L51
	movbu (223,a0),d0
	cmp 1,d0
	beq .L51
	cmp 0,a1
	beq .L51
	movbu (19175,a1),d3
	cmp 0,d3
	beq .L53
	mov (-1610219620),d0
	cmp 808595781,d0
	bne .L53
	movbu (-1610219644),d0
	cmp 1,d0
	bne .L53
	movbu (-1610219641),d0
	cmp d0,d3
	bhi .L53
	mov (-1610219648),d0
	cmp 0,d0
	beq .L53
	mov (-1610219648),d1
	mov d3,d0
	asl 6,d0
	mov d1,a0
	add d0,a0
	mov a0,(20,sp)
	mov (-1581937984),d0
	cmp 1279541571,d0
	bne .L55
	mov (-1581937980),d0
	cmp 827543109,d0
	beq .L56
.L55:
	clr d0
	mov d0,(16,sp)
	jmp .L57
.L56:
	mov (-1581937960),d0
	mov d0,(16,sp)
	mov (-1581937956),d0
.L57:
	mov sp,a2
	add 32,a2
	mov (16,sp),d2
	mov 0,a0
.L58:
	mov d2,d1
	lsr 8,d1
	xor d2,d1
	not d1
	btst 255,d1
	bne .L59
	cmp 0,a0
	bne .L60
	extbu d2
	jmp .L61
.L60:
	cmp 1,a0
	beq .L122
	lsr 4,d2
.L122:
	and 15,d2
.L61:
	cmp 4,d2
	bhi .L59
	mov d2,(a2)
	cmp 0,d2
	bne .L63
.L59:
	mov (20,sp),a1
	movbu (24,a1),d2
	movbu (28,a1),d1
	movbu d1,(31,sp)
	movbu (47,a1),d1
	cmp 0,a0
	bne .L64
	extbu d2
	cmp 5,d2
	bhi .L65
	cmp 3,d2
	bls .L66
	mov 3,d2
.L66:
	inc d2
	jmp .L67
.L64:
	mov d1,d2
	extbu d2
	mov d2,a3
	cmp 4,d2
	bls .L68
	mov 0,a3
.L68:
	cmp 2,a0
	bne .L69
	mov a3,d2
	cmp 0,a3
	bne .L67
	jmp .L65
.L69:
	mov (20,sp),a1
	movbu (29,a1),d2
	mov -1,a1
	add d2,a1
	cmp 4,a1
	bls .L71
.L65:
	mov 1,d2
	jmp .L67
.L71:
	movbu (31,sp),d2
	cmp 2,d2
	beq .L72
	cmp 1,d2
	bne .L65
	cmp 0,a3
	beq .L67
.L72:
	mov a1,d2
	lsr 1,d2
	add 2,d2
.L67:
	mov d2,(a2)
.L63:
	inc a0
	cmp 3,a0
	beq .L125
	inc4 a2
	mov (16,sp),d2
	lsr 16,d2
	jmp .L58
.L125:
	mov (32,sp),a0
	mov -1,d1
	add a0,d1
	mov d1,(16,sp)
	mov d1,(_FX+8)
	mov (36,sp),d2
	add -1,d2
	mov d2,(12,sp)
	mov d2,(_FX+20)
	mov -1,d1
	add d3,d1
	mov (-1610219648),a3
	movbu (-1610219641),d2
	mov d1,d3
	asl 6,d3
	mov a3,a1
	add d3,a1
	movbu (109,a1),d3
	cmp 1,d3
	beq .L74
	movhu (4,a3),d3
	cmp 4,d3
	bne .L75
	mov d2,d3
	extbu d3
	asl 6,d3
	mov a3,a1
	add d3,a1
	mov d1,d3
	asl2 d3
	asl2 d3
	add d3,a1
	movbu (67,a1),d3
	extbu d3
	movbu (69,a1),d1
	cmp d1,d3
	bne .L75
	movbu (65,a1),d3
	extbu d3
	movbu (70,a1),d1
	cmp d1,d3
	bne .L75
	movbu (66,a1),d3
	extbu d3
	movbu (68,a1),d1
	cmp d1,d3
	bne .L75
	movbu (65,a1),d3
	mov d3,d2
	movbu (66,a1),d3
	movbu (67,a1),d1
	extb d2
	extb d3
	add d2,d3
	extb d1
	add d1,d3
	cmp 128,d3
	bne .L75
.L74:
	mov 0,a1
	jmp .L76
.L75:
	mov (40,sp),a1
.L76:
	mov a1,(_FX+24)
	mov d0,d3
	lsr 25,d3
	mov d3,a2
	mov d0,d1
	and 33554431,d1
	mov d1,d2
	lsr 7,d2
	mov d1,d3
	lsr 14,d3
	xor d3,d2
	mov d2,d3
	xor d1,d3
	lsr 21,d1
	xor d1,d3
	and 127,d3
	mov d3,a1
	cmp d3,a2
	bne .L93
	mov d0,d1
	and 7,d1
	mov d1,a3
	cmp 4,d1
	bls .L77
.L93:
	mov 0,a3
.L77:
	mov (20,sp),a0
	movbu (28,a0),d3
	movbu (29,a0),d1
	cmp 3,a3
	beq .L94
	cmp 4,a3
	beq .L95
	cmp 0,a3
	beq .L79
	cmp 2,a3
	bne .L96
	mov 768,d1
	jmp .L78
.L79:
	extbu d1
	add -1,d1
	cmp 4,d1
	bhi .L96
	extbu d3
	cmp 1,d3
	bne .L81
	add d1,d1
	mov d1,a0
	movhu (_bloom,a0),d1
	jmp .L78
.L81:
	cmp 3,d3
	bne .L96
	add d1,d1
	mov d1,a0
	movhu (_clarity,a0),d1
	jmp .L78
.L94:
	mov 563,d1
	jmp .L78
.L95:
	mov 1260,d1
	jmp .L78
.L96:
	clr d1
.L78:
	mov d1,(_FX+32)
	cmp a1,a2
	bne .L97
	lsr 21,d0
	and 15,d0
	cmp 10,d0
	bls .L83
.L97:
	clr d0
.L83:
	mov d0,(_FX+36)
	mov (12,sp),d2
	mov (16,sp),d3
	or d3,d2
	or d2,d1
	or d1,d0
	beq .L53
	mov (24,sp),a0
	movbu (18475,a0),d0
	cmp 2,d0
	bne .L84
	mov 33681,d0
	call _fw_prop,[],0
	cmp 0,d0
	bne .L85
	mov 34289,d0
	call _fw_prop,[],0
	cmp 0,d0
	bne .L85
	mov 38593,d0
	call _fw_prop,[],0
	cmp 0,d0
	bne .L85
	mov 38626,d0
	call _fw_prop,[],0
	cmp 0,d0
	bne .L85
	movhu (1633568032),d0
	cmp 1,d0
	bne .L85
	movhu (-1581076408),d0
	cmp 0,d0
	beq .L86
	movhu (-1581076404),d0
	btst 2,d0
	beq .L87
.L86:
	mov 5,d0
	jmp .L123
.L87:
	mov (-1581086964),d1
	mov (-1581086904),d0
	movhu (-1581076404),d2
	btst 1,d2
	beq .L88
	not d0
	and d0,d1
	jmp .L89
.L88:
	and d1,d0
	bne .L90
.L89:
	mov -1,d0
	add d1,d0
	and d1,d0
	beq .L91
.L90:
	mov 6,d0
	jmp .L123
.L91:
	mov 10,d0
	movbu d0,(_FX+14)
	mov (64,sp),a1
	mov a1,(_FX+4)
	jmp .L49
.L85:
	mov 4,d0
	jmp .L123
.L84:
	mov 3,d0
	jmp .L123
.L53:
	mov 1,d0
	jmp .L123
.L51:
	mov 2,d0
.L123:
	movbu d0,(_FX+14)
.L49:
	ret [d2,d3,a2,a3],60
	.size	_fx_exec, .-_fx_exec
	.global _fx_route
	.type	_fx_route, @function
_fx_route:
	mov (_FX+4),a0
	cmp d0,a0
	bne .L127
	cmp 0,a0
	beq .L128
	movhu (68,a0),d0
	cmp 4097,d0
	bne .L127
	movbu (223,a0),d0
	cmp 1,d0
	beq .L127
	movbu (_FX+12),d0
	cmp 0,d0
	bne .L129
	movhu (-1581076408),d0
	cmp 0,d0
	beq .L130
	movhu (-1581076404),d0
	btst 2,d0
	bne .L130
	mov 1,d0
	movbu d0,(_FX+12)
.L129:
	mov 1,d0
	rets
.L130:
	clr d0
	mov d0,(_FX+4)
	mov 7,d0
	movbu d0,(_FX+14)
.L127:
	clr d0
.L128:
	rets
	.size	_fx_route, .-_fx_route
	.global _fx_grain
	.type	_fx_grain, @function
_fx_grain:
	movm [d2,d3,a2,a3],(sp)
	add -112,sp
	mov d0,(132,sp)
	mov d1,(136,sp)
	mov (140,sp),d0
	mov d0,d1
	lsr 1,d1
	and 32767,d1
	mov d1,(60,sp)
	lsr 16,d0
	mov d0,(64,sp)
	mov (152,sp),d2
	mov d2,(36,sp)
	cmp 0,d2
	bne .L142
	mov 1,d3
	mov d3,(36,sp)
.L142:
	mov (144,sp),a1
	add 2097664,a1
	mov a1,(52,sp)
	mov (144,sp),a2
	add 2228736,a2
	mov a2,(48,sp)
	mov a1,a0
	mov -1640531535,d1
.L143:
	mov (36,sp),d2
	asl 13,d2
	mov (36,sp),d3
	xor d3,d2
	mov d2,d0
	lsr 17,d0
	xor d2,d0
	mov d0,d2
	asl 5,d2
	xor d0,d2
	mov d2,(36,sp)
	mov d2,d0
	mul d1,d0
	mov d0,(a0)
	inc4 a0
	mov (48,sp),d2
	cmp a0,d2
	bne .L143
	clr d3
	mov d3,(32,sp)
.L144:
	mov (32,sp),d0
	asl 14,d0
	mov (144,sp),d2
	add d2,d0
	clr d3
	add 2097664,d0
	mov d0,(56,sp)
.L150:
	mov d3,d0
	asl 7,d0
	mov (56,sp),a1
	add d0,a1
	mov d3,d0
	asl 8,d0
	mov (144,sp),a2
	add d0,a2
	mov a2,(40,sp)
	clr d0
.L149:
	mov 4,d1
	add d0,d1
	and 127,d1
	mov a1,a0
	add d1,a0
	movbu (a0),d1
	extb d1
	mov a1,a0
	add d0,a0
	movbu (a0),d2
	extb d2
	add d2,d1
	mov d1,(44,sp)
	mov 2,d2
	add d0,d2
	and 127,d2
	mov a1,a0
	add d2,a0
	movbu (a0),d2
	extb d2
	mov 6,d1
	mul d2,d1
	mov d1,a0
	mov d0,d2
	inc d0
	mov d0,a2
	add a2,a2
	mov (40,sp),d1
	add d1,a2
	add 3,d2
	and 127,d2
	mov a1,a3
	add d2,a3
	movbu (a3),d2
	extb d2
	mov d0,d1
	and 127,d1
	mov d1,a3
	add a1,a3
	movbu (a3),d1
	extb d1
	add d1,d2
	asl2 d2
	mov (44,sp),d1
	add a0,d1
	add d2,d1
	movhu d1,(2228734,a2)
	cmp 128,d0
	bne .L149
	inc d3
	cmp d0,d3
	bne .L150
	clr d1
.L151:
	mov (148,sp),d3
	cmp 1,d3
	beq .L176
	cmp 2,d3
	bne .L177
	mov 18,d0
	jmp .L152
.L176:
	mov 10,d0
	jmp .L152
.L177:
	mov 30,d0
.L152:
	mov d1,d2
	asl2 d2
	mov sp,a0
	add 112,a0
	add d2,a0
	mul d1,d0
	add 3,d0
	mov 7,d2
	clr d3
	mov d3,mdr
	divu d2,d0
	mov 271,d2
	mul d2,d0
	mov d0,(-32,a0)
	inc d1
	cmp 8,d1
	bne .L151
	mov (32,sp),d3
	asl 16,d3
	mov d3,a3
	clr d2
.L158:
	mov d2,d0
	asl 8,d0
	mov (48,sp),a1
	add d0,a1
	mov a1,(40,sp)
	mov d2,d0
	inc d2
	mov d2,d1
	and 127,d1
	add 8706,d1
	asl 8,d1
	mov d1,(56,sp)
	mov 2,d1
	add d0,d1
	and 127,d1
	add 8706,d1
	asl 8,d1
	mov d1,(68,sp)
	mov 3,d1
	add d0,d1
	and 127,d1
	add 8706,d1
	asl 8,d1
	mov d1,(72,sp)
	add 4,d0
	and 127,d0
	add 8706,d0
	asl 8,d0
	mov d0,(76,sp)
	clr d3
.L157:
	mov d3,d1
	add d1,d1
	mov d3,d0
	lsr 1,d0
	add a3,d0
	asl2 d0
	mov (144,sp),a1
	add d0,a1
	mov (56,sp),a0
	add d1,a0
	mov (144,sp),a2
	add a2,a0
	movhu (a0),d0
	exth d0
	mov d0,(44,sp)
	mov (72,sp),a0
	add d1,a0
	add a2,a0
	movhu (a0),d0
	exth d0
	mov d0,a0
	mov (44,sp),d0
	add a0,d0
	asl2 d0
	mov d0,a0
	mov (76,sp),a2
	add d1,a2
	mov (144,sp),d0
	add d0,a2
	movhu (a2),d0
	exth d0
	mov d0,(44,sp)
	mov (40,sp),a2
	add d1,a2
	movhu (a2),d0
	exth d0
	mov d0,a2
	mov (44,sp),d0
	add a2,d0
	mov a0,a2
	add d0,a2
	mov (68,sp),d0
	add d0,d1
	mov (144,sp),a0
	add d1,a0
	movhu (a0),d1
	exth d1
	mov 6,d0
	mul d0,d1
	mov d1,d0
	add a2,d0
	cmp -15477,d0
	bge .L153
	mov -15477,d0
	jmp .L154
.L153:
	cmp 15477,d0
	ble .L154
	mov 15477,d0
.L154:
	mov d3,d1
	and 1,d1
	mov d1,(44,sp)
	mov 0,a0
.L156:
	mov a0,d1
	asl2 d1
	mov sp,a2
	add 80,a2
	add d1,a2
	mov (a2),d1
	mul d0,d1
	add 2097152,d1
	asr 22,d1
	mov d1,(20,sp)
	mov (44,sp),d1
	cmp 0,d1
	beq .L155
	mov (20,sp),d1
	asl 16,d1
	mov d1,a2
	mov (a1),d1
	add a2,d1
	mov d1,(20,sp)
.L155:
	mov (20,sp),d1
	mov d1,(a1)
	inc a0
	add 256,a1
	cmp 8,a0
	bne .L156
	inc d3
	cmp 128,d3
	bne .L157
	add 512,a3
	cmp d3,d2
	bne .L158
	call _pause,[],0
	mov (32,sp),d3
	inc d3
	mov d3,(32,sp)
	cmp 8,d3
	beq .L178
	asl 14,d3
	mov d3,a3
	clr d0
.L160:
	cmp 3,d0
	bls .L184
	mov 4,a1
	jmp .L147
.L184:
	mov d2,a1
.L147:
	mov d0,d1
	asl 7,d1
	mov (52,sp),a0
	add d1,a0
	clr d1
.L145:
	mov a0,a2
	add a3,a2
	movbu (a0),d3
	movbu d3,(a2)
	inc d1
	inc a0
	cmp a1,d1
	bne .L145
	inc d0
	cmp 128,d0
	bne .L160
	jmp .L144
.L178:
	clr d1
	mov 10,a3
.L159:
	cmp 150,d1
	ble .L161
	mov -150,d0
	add d1,d0
	mov -18,d2
	ext d0
	div d2,d0
	add 7,d0
	jmp .L162
.L161:
	cmp 39,d1
	bgt .L163
	mov d1,d0
	clr d2
	mov d2,mdr
	mov a3,d2
	divu d2,d0
	add 3,d0
	mov d1,a0
	jmp .L165
.L163:
	cmp 127,d1
	ble .L179
	mov 7,d0
.L162:
	mov 255,a0
	sub d1,a0
	jmp .L165
.L179:
	mov d1,a0
	mov 7,d0
.L165:
	mov (148,sp),d3
	cmp 1,d3
	beq .L180
	cmp 2,d3
	bne .L181
	mov 18,d2
	jmp .L166
.L180:
	mov a3,d2
	jmp .L166
.L181:
	mov 30,d2
.L166:
	mul d0,d2
	mov 3,a2
	add a2,d2
	clr d3
	mov d3,mdr
	mov 7,d3
	divu d3,d2
	cmp d2,a0
	bge .L200
	add -1,d0
	jmp .L165
.L200:
	mov d1,a0
	add a0,a0
	mov (144,sp),a1
	add a1,a0
	asl 8,d0
	movhu d0,(2097152,a0)
	inc d1
	cmp 256,d1
	bne .L159
	mov (136,sp),d2
	asl 7,d2
	mov d2,(48,sp)
	mov 0,a2
	mov a2,(32,sp)
	add 2097152,a1
	mov a1,(40,sp)
.L168:
	mov (32,sp),a1
	mov (64,sp),d3
	cmp d3,a1
	bcc .L141
	call _pause,[],0
	mov d0,a3
	cmp 0,d0
	bne .L141
	mov (64,sp),a1
	mov (32,sp),d3
	sub d3,a1
	cmp 128,a1
	bls .L170
	mov 128,a1
.L170:
	mov (132,sp),a0
.L171:
	mov (60,sp),d2
	cmp d2,a3
	bcc .L201
	mov (36,sp),d0
	asl 13,d0
	mov (36,sp),d2
	xor d2,d0
	mov d0,d1
	lsr 17,d1
	xor d1,d0
	mov d0,d1
	asl 5,d1
	xor d0,d1
	mov d1,(36,sp)
	mov (60,sp),d2
	sub a3,d2
	cmp 64,d2
	bls .L172
	mov 64,d2
.L172:
	asl2 d2
	mov d2,(44,sp)
	mov (36,sp),d0
	lsr 8,d0
	and 7,d0
	mov a0,d2
	add a2,d2
	mov d0,d1
	asl 18,d1
	mov (144,sp),d3
	add d1,d3
	asl 7,d0
	add a1,d0
	asl 11,d0
	mov (144,sp),d1
	add d0,d1
	mov d1,(52,sp)
.L173:
	mov d3,(16,sp)
	mov (40,sp),d0
	mov d0,(12,sp)
	mov (44,sp),d1
	add d2,d1
	mov d2,d0
	mov a0,(24,sp)
	mov a1,(28,sp)
	call _fx_row,[],0
	mov (136,sp),d1
	add d1,d2
	add 2048,d3
	mov (24,sp),a0
	mov (28,sp),a1
	mov (52,sp),d0
	cmp d3,d0
	bne .L173
	add 64,a3
	add 256,a0
	jmp .L171
.L201:
	mov (32,sp),d3
	add 128,d3
	mov d3,(32,sp)
	mov (48,sp),d2
	add d2,a2
	jmp .L168
.L141:
	ret [d2,d3,a2,a3],128
	.size	_fx_grain, .-_fx_grain
	.global _fx_halo
	.type	_fx_halo, @function
_fx_halo:
	movm [d2,d3,a2,a3],(sp)
	add -72,sp
	mov d0,(92,sp)
	mov d1,(96,sp)
	mov (100,sp),d0
	mov d0,d1
	lsr 1,d1
	and 32767,d1
	mov d1,(32,sp)
	lsr 16,d0
	mov d0,(44,sp)
	mov d1,d0
	add 31,d0
	lsr 5,d0
	mov d0,(24,sp)
	mov (44,sp),d0
	add 63,d0
	lsr 6,d0
	mov d0,(40,sp)
	mov (24,sp),d0
	mov (40,sp),d2
	mul d2,d0
	clr d3
	mov d3,(20,sp)
	mov d3,d1
.L203:
	mov (20,sp),d3
	cmp d3,d0
	beq .L256
	mov (104,sp),a0
	mov (20,sp),d2
	add d2,a0
	movbu d1,(a0)
	inc d2
	mov d2,(20,sp)
	jmp .L203
.L256:
	mov (96,sp),d2
	asl2 d2
	mov d2,(28,sp)
	mov (96,sp),d0
	add d0,d0
	mov (92,sp),d3
	add d0,d3
	mov 2,a3
.L205:
	mov (44,sp),d2
	cmp d2,a3
	bcc .L257
	mov a3,d0
	extbu d0
	cmp 2,d0
	bne .L206
	call _pause,[],0
	cmp 0,d0
	bne .L207
.L206:
	mov a3,d0
	lsr 6,d0
	mov (24,sp),d2
	mul d2,d0
	mov (104,sp),a1
	add d0,a1
	clr d1
.L208:
	mov (32,sp),d2
	cmp d2,d1
	bcc .L258
	movbu (a1),d0
	mov d1,d2
	asl2 d2
	mov d3,a2
	add d2,a2
	mov (32,sp),a0
	sub d1,a0
	cmp 32,a0
	bls .L209
	mov 32,a0
.L209:
	mov d1,d2
	add a0,d2
	asl2 d2
	add d3,d2
	mov d2,(36,sp)
.L210:
	mov (36,sp),a0
	cmp a2,a0
	beq .L212
	cmp 247,d0
	bhi .L212
	movbu (a2),d2
	mov d2,a0
	add -224,a0
	cmp 0,a0
	ble .L211
	mov a0,d2
	asr 2,d2
	add d2,d0
.L211:
	inc4 a2
	jmp .L210
.L212:
	cmp 248,d0
	bls .L214
	mov 248,d0
.L214:
	movbu d0,(a1)
	add 32,d1
	inc a1
	jmp .L208
.L258:
	inc4 a3
	mov (28,sp),d1
	add d1,d3
	jmp .L205
.L257:
	mov (104,sp),a2
	mov a2,d3
	clr d2
	mov 1,a3
.L217:
	mov (40,sp),d1
	cmp d1,d2
	beq .L259
	mov a3,(12,sp)
	mov (24,sp),d1
	mov d3,d0
	call _spread,[],0
	inc d2
	mov (24,sp),d0
	add d0,d3
	jmp .L217
.L259:
	clr d2
.L219:
	mov (24,sp),d3
	cmp d3,d2
	beq .L260
	mov (24,sp),d3
	mov d3,(12,sp)
	mov (40,sp),d1
	mov (104,sp),d0
	add d2,d0
	call _spread,[],0
	inc d2
	jmp .L219
.L260:
	mov (104,sp),d1
	mov (20,sp),d2
	add d2,d1
	mov 0,a3
.L221:
	cmp a2,d1
	beq .L261
	movbu (a2),d0
	mov 21,d2
	mul d2,d0
	mov d0,d2
	asr 3,d2
	cmp 2047,d0
	bls .L222
	mov 255,d2
.L222:
	mov 511,d0
	sub d2,d0
	mul d2,d0
	lsr 8,d0
	mov (108,sp),a0
	movbu (_halo_gain-1,a0),d2
	mul d2,d0
	lsr 8,d0
	movbu d0,(a2)
	mov 1,a0
	cmp 15,d0
	bhi .L223
	mov 0,a0
.L223:
	add a0,a3
	inc a2
	jmp .L221
.L261:
	mov 3,d1
	mov a3,d0
	mul d1,d0
	mov (20,sp),d2
	cmp d2,d0
	bls .L225
.L207:
	mov 0,a3
	jmp .L202
.L225:
	cmp 0,a3
	beq .L202
	mov (112,sp),d0
	mul d1,d0
	mov d0,a0
	movbu (_halo_color,a0),d1
	extb d1
	mov d1,(60,sp)
	movbu (_halo_color+1,a0),d1
	extb d1
	mov d1,(64,sp)
	movbu (_halo_color+2,a0),d0
	extb d0
	mov d0,(68,sp)
	mov 0,a2
.L228:
	mov (44,sp),d2
	cmp d2,a2
	beq .L202
	cmp 31,a2
	bls .L239
	mov -32,d1
	add a2,d1
	mov d1,d0
	lsr 6,d0
	and 63,d1
	mov d1,(20,sp)
	jmp .L229
.L239:
	clr d0
	mov d0,(20,sp)
.L229:
	mov (24,sp),d1
	mul d0,d1
	mov (104,sp),a0
	add d1,a0
	mov a0,(28,sp)
	inc d0
	mov (40,sp),d2
	cmp d2,d0
	bcc .L240
	mov (24,sp),d3
	add d3,a0
	jmp .L254
.L240:
	mov (28,sp),a0
.L254:
	mov a0,(36,sp)
	mov (28,sp),a0
	movbu (a0),d2
	mov (36,sp),a0
	movbu (a0),d3
	mov a2,d0
	btst 63,d0
	bne .L231
	call _pause,[],0
	cmp 0,d0
	bne .L202
.L231:
	mov 64,d1
	mov (20,sp),d0
	sub d0,d1
	mov d1,(48,sp)
	extbu d2
	mul d1,d2
	extbu d3
	mul d0,d3
	mov d2,d0
	add d3,d0
	lsr 6,d0
	clr d2
.L237:
	mov (24,sp),d3
	cmp d2,d3
	bls .L241
	mov (28,sp),a0
	add d2,a0
	movbu (a0),d3
	mov (48,sp),d1
	mul d3,d1
	mov d1,a1
	mov (36,sp),a0
	add d2,a0
	movbu (a0),d1
	mov (20,sp),d3
	mul d3,d1
	mov d1,d3
	add a1,d3
	asr 6,d3
	mov d3,(16,sp)
	jmp .L232
.L241:
	mov d0,(16,sp)
.L232:
	cmp 0,d2
	beq .L242
	mov d2,d1
	asl 5,d1
	mov -16,a0
	add d1,a0
	jmp .L233
.L242:
	mov d2,a0
.L233:
	mov (16,sp),d1
	or d0,d1
	beq .L234
	mov d2,d1
	asl 5,d1
	add 16,d1
	mov (32,sp),d3
	cmp d3,d1
	bls .L235
	mov d3,d1
.L235:
	cmp d1,a0
	bcc .L234
	mov (16,sp),a1
	sub d0,a1
	mov a1,d3
	add d3,d3
	mov d3,(56,sp)
	asl 6,d0
	cmp 0,d2
	bne .L243
	mov a1,d3
	asl 5,d3
	mov d3,a1
	jmp .L236
.L243:
	mov 0,a1
.L236:
	add a1,d0
	mov d0,(52,sp)
	asl2 d1
	mov a0,d0
	asl2 d0
	mov sp,a0
	add 52,a0
	mov a0,(12,sp)
	mov (92,sp),d3
	add d3,d1
	add d3,d0
	call _fx_glow,[],0
.L234:
	inc d2
	mov (24,sp),d3
	cmp d2,d3
	bcs .L262
	mov (16,sp),d0
	jmp .L237
.L262:
	inc a2
	mov (92,sp),d3
	mov (96,sp),d2
	add d2,d3
	mov d3,(92,sp)
	jmp .L228
.L202:
	mov a3,d0
	ret [d2,d3,a2,a3],88
	.size	_fx_halo, .-_fx_halo
	.global _fx_soft
	.type	_fx_soft, @function
_fx_soft:
	movm [d2,d3,a2,a3],(sp)
	add -148,sp
	mov d0,(168,sp)
	mov d1,(172,sp)
	mov (180,sp),a3
	movhu (176,sp),d0
	mov d0,d2
	lsr 1,d2
	mov d2,(80,sp)
	cmp 2400,d0
	bhi .L318
	cmp 1200,d0
	bls .L319
	mov 4,d3
	jmp .L325
.L318:
	mov 5,d2
	mov d2,(52,sp)
	jmp .L264
.L319:
	mov 3,d3
.L325:
	mov d3,(52,sp)
.L264:
	mov (52,sp),d3
	add -1,d3
	mov 2,d0
	asl d3,d0
	mov d0,(76,sp)
	mov (80,sp),d2
	cmp d2,d0
	bhi .L263
	mov (176,sp),d0
	lsr 16,d0
	mov d0,(68,sp)
	mov 1,d0
	asl d3,d0
	mov d0,(100,sp)
	mov d2,d0
	add -1,d0
	mov (100,sp),d2
	add d2,d0
	lsr d3,d0
	mov d0,(36,sp)
	mov (68,sp),d0
	add -1,d0
	mov (76,sp),d2
	add d2,d0
	mov (52,sp),d2
	lsr d2,d0
	mov d0,(72,sp)
	mov (100,sp),d2
	lsr 1,d2
	mov d2,(56,sp)
	mov 5376,a0
	add a3,a0
	mov a0,(116,sp)
	mov 256,d1
	add a3,d1
	mov a3,a0
	mov 512,d0
.L266:
	mov d0,d2
	lsr 10,d2
	mov a0,a1
	add a1,a1
	sub a3,a1
	movhu d2,(a1)
	movbu d2,(1024,a0)
	mov (184,sp),a1
	add a1,d0
	inc a0
	cmp d1,a0
	bne .L266
	mov -128,d0
.L269:
	mov a3,a0
	add d0,a0
	cmp 255,d0
	ble .L267
	mov 255,d1
	jmp .L268
.L267:
	mov d0,d1
	not d1
	asr 31,d1
	and d0,d1
.L268:
	movbu d1,(640,a0)
	inc d0
	cmp 384,d0
	bne .L269
	mov 640,d1
	add a3,d1
	mov (116,sp),a2
	mov a2,(124,sp)
	mov (80,sp),d0
	mov (56,sp),d2
	sub d2,d0
	lsr d3,d0
	mov d0,(64,sp)
	mov d0,(128,sp)
	mov 4,d0
	asl d3,d0
	mov d0,(92,sp)
	mov d0,(132,sp)
	mov (52,sp),d0
	add -2,d0
	mov d0,(136,sp)
	mov (184,sp),a0
	cmp 1023,a0
	bgt .L270
	mov 1024,d0
	add a3,d0
	jmp .L271
.L270:
	mov a3,d0
.L271:
	mov d0,(140,sp)
	mov d1,(144,sp)
	mov (80,sp),d2
	asl2 d2
	mov d2,(104,sp)
	mov (36,sp),d2
	asl2 d2
	mov d2,(88,sp)
	mov 1280,a0
	add a3,a0
	mov a0,(60,sp)
	add d2,a0
	mov a0,(84,sp)
	mov (56,sp),d2
	mov (172,sp),d0
	mul d0,d2
	mov d2,(108,sp)
	clr d2
	mov d2,(48,sp)
	mov d2,(40,sp)
	mov (56,sp),a0
	add -1,a0
	mov a0,(120,sp)
.L272:
	mov (40,sp),d2
	mov (72,sp),d0
	cmp d0,d2
	beq .L327
	mov (40,sp),d2
	btst 3,d2
	bne .L273
	call _pause,[],0
	cmp 0,d0
	bne .L263
.L273:
	mov (40,sp),d2
	mov (52,sp),d0
	asl d0,d2
	mov (76,sp),a0
	add d2,a0
	mov a0,(24,sp)
	mov (68,sp),d0
	cmp d0,a0
	bls .L274
	mov d0,(24,sp)
.L274:
	mov (120,sp),d0
	sub d2,d0
	mov (24,sp),a0
	add a0,d0
	clr d1
	mov d1,mdr
	mov (56,sp),d1
	divu d1,d0
	mov d0,(112,sp)
	mov (60,sp),a0
.L275:
	mov (84,sp),a2
	cmp a2,a0
	beq .L328
	mov 0,a1
	mov a1,(a0)
	inc4 a0
	jmp .L275
.L328:
	mov (172,sp),d0
	mul d2,d0
	mov (168,sp),a0
	add d0,a0
.L277:
	mov (24,sp),a1
	cmp a1,d2
	bcc .L329
	mov a0,d0
	mov (104,sp),a1
	add a0,a1
	mov a1,(96,sp)
	mov (60,sp),a2
.L278:
	mov (84,sp),a1
	cmp a1,a2
	beq .L330
	mov (92,sp),a1
	add d0,a1
	mov a1,(44,sp)
	mov a1,(20,sp)
	mov (96,sp),d1
	cmp a1,d1
	bcc .L279
	mov d1,(20,sp)
.L279:
	mov (20,sp),d1
	mov a0,(32,sp)
	call _fx_sum,[],0
	mov (a2),d1
	add d0,d1
	mov d1,(a2)
	inc4 a2
	mov (44,sp),d0
	mov (32,sp),a0
	jmp .L278
.L330:
	mov (56,sp),d0
	add d0,d2
	mov (108,sp),d1
	add d1,a0
	jmp .L277
.L329:
	mov (48,sp),a0
	add a0,a0
	add a3,a0
	clr d0
.L282:
	mov (36,sp),d2
	cmp d2,d0
	beq .L331
	mov 1,d2
	add d0,d2
	mov (36,sp),d1
	cmp d1,d2
	bcs .L320
	asl d3,d0
	mov (80,sp),d1
	sub d0,d1
	jmp .L283
.L320:
	mov (100,sp),d1
.L283:
	mov d2,a1
	add a1,a1
	add a0,a1
	mov d2,d0
	asl2 d0
	mov a3,a2
	add d0,a2
	mov (1276,a2),d0
	asl 6,d0
	mov d0,a2
	mov (112,sp),d0
	mul d1,d0
	mov d0,(44,sp)
	mov a2,d1
	clr d0
	mov d0,mdr
	mov (44,sp),d0
	divu d0,d1
	movhu d1,(13566,a1)
	mov d2,d0
	jmp .L282
.L331:
	mov (40,sp),d2
	inc d2
	mov d2,(40,sp)
	mov (48,sp),a0
	add d0,a0
	mov a0,(48,sp)
	jmp .L272
.L327:
	mov 13568,d2
	add a3,d2
	mov d2,(48,sp)
	mov 1024,d0
	mov (184,sp),a0
	sub a0,d0
	mov d0,(92,sp)
	mov (64,sp),d0
	asl d3,d0
	mov (56,sp),d2
	add d0,d2
	mov d2,(96,sp)
	cmp 1023,a0
	ble .L286
	mov (36,sp),a2
	add a2,a2
	mov (48,sp),d3
	clr d2
	mov 1,a0
	jmp .L287
.L286:
	mov (36,sp),d2
	mov (72,sp),d3
	mul d3,d2
	add d2,d2
	mov (48,sp),a0
	add a0,d2
	add 3,d2
	lsr 2,d2
	asl2 d2
	mov 0,a2
	mov a2,(40,sp)
	mov 4096,d3
	add d2,d3
	mov d3,(60,sp)
	mov 8192,a0
	add d2,a0
	mov a0,(44,sp)
.L288:
	mov (72,sp),d3
	mov (40,sp),a0
	cmp a0,d3
	bne .L290
	mov d3,d0
	asl2 d0
	mov d0,a1
	add d2,a1
	mov a1,(108,sp)
	mov (36,sp),a2
	add a2,a2
	mov a2,(84,sp)
	add 4096,d0
	add d2,d0
	mov d0,(104,sp)
	clr d3
	mov 8192,a0
	add d2,a0
	mov a0,(112,sp)
	mov 4096,d0
	add d2,d0
	mov d0,(44,sp)
	jmp .L291
.L290:
	mov a2,a0
	add a0,a0
	add a3,a0
	clr d0
.L292:
	mov (36,sp),d3
	cmp d0,d3
	beq .L332
	mov d0,a1
	add a1,a1
	add a0,a1
	movhu (13568,a1),d1
	mov d0,d3
	asl2 d3
	mov d2,a1
	add d3,a1
	mul d1,d1
	mov d1,(a1)
	inc d0
	jmp .L292
.L332:
	mov d3,(12,sp)
	mov (60,sp),d1
	mov d2,d0
	call _box,[],0
	mov d3,(12,sp)
	mov d2,d1
	mov (60,sp),d0
	call _box,[],0
	mov a2,d0
	asl2 d0
	mov d3,(12,sp)
	mov (44,sp),d1
	add d0,d1
	mov d2,d0
	call _box,[],0
	mov (40,sp),a0
	inc a0
	mov a0,(40,sp)
	add d3,a2
	jmp .L288
.L334:
	inc d3
.L291:
	mov (36,sp),d0
	cmp d3,d0
	beq .L298
	mov d3,d0
	asl2 d0
	mov (112,sp),a1
	add d0,a1
	mov d2,a0
.L299:
	mov (108,sp),a2
	cmp a2,a0
	beq .L333
	mov (a1),d0
	mov d0,(a0)
	mov (88,sp),d1
	add d1,a1
	inc4 a0
	jmp .L299
.L333:
	mov (40,sp),a0
	mov a0,(12,sp)
	mov (44,sp),d1
	mov d2,d0
	call _box,[],0
	mov (40,sp),a1
	mov a1,(12,sp)
	mov d2,d1
	mov (44,sp),d0
	call _box,[],0
	mov (40,sp),a2
	mov a2,(12,sp)
	mov (44,sp),d1
	mov d2,d0
	call _box,[],0
	mov 13568,a0
	add a3,a0
	mov d3,d0
	add d0,d0
	add d0,a0
	mov a0,(120,sp)
	mov (44,sp),a1
.L294:
	mov (104,sp),a0
	cmp a0,a1
	beq .L334
	mov (a1),d0
	mov d0,(60,sp)
	mov 15,d1
	mov d1,(64,sp)
	mov 268435456,d1
	clr d0
.L296:
	mov d1,a2
	add d0,a2
	mov (60,sp),a0
	cmp a0,a2
	bhi .L295
	sub a2,a0
	mov a0,(60,sp)
	mov d1,d0
	add a2,d0
.L295:
	lsr 1,d0
	lsr 2,d1
	mov (64,sp),a2
	add -1,a2
	mov a2,(64,sp)
	bne .L296
	mov (120,sp),a0
	movhu d0,(a0)
	mov (84,sp),a2
	add a2,a0
	mov a0,(120,sp)
	inc4 a1
	jmp .L294
.L287:
	mov (72,sp),d1
	cmp d1,d2
	beq .L335
	mov a0,(12,sp)
	mov (36,sp),d1
	mov d3,d0
	mov a0,(32,sp)
	call _smooth,[],0
	inc d2
	add a2,d3
	mov (32,sp),a0
	jmp .L287
.L335:
	clr d2
.L301:
	mov (36,sp),d3
	cmp d3,d2
	beq .L298
	mov d2,d0
	add d0,d0
	mov (36,sp),d3
	mov d3,(12,sp)
	mov (72,sp),d1
	mov (48,sp),a0
	add a0,d0
	call _smooth,[],0
	inc d2
	jmp .L301
.L298:
	mov (36,sp),d2
	add d2,d2
	mov d2,(40,sp)
	mov (56,sp),d3
	asl2 d3
	mov d3,(60,sp)
	mov (96,sp),d2
	asl2 d2
	mov d2,(64,sp)
	mov 5376,d3
	add a3,d3
	mov d3,(108,sp)
	mov (88,sp),a0
	add d3,a0
	mov a0,(88,sp)
	clr d2
	mov (76,sp),d3
	add -1,d3
	mov d3,(84,sp)
.L303:
	mov (68,sp),d3
	cmp d3,d2
	beq .L263
	btst 63,d2
	bne .L304
	call _pause,[],0
	cmp 0,d0
	bne .L263
	cmp d0,d2
	bne .L306
	mov d2,d0
	jmp .L305
.L304:
	mov (84,sp),d0
	and d2,d0
	mov (100,sp),d3
	cmp d3,d0
	bne .L306
	mov d2,d0
	mov (52,sp),d3
	lsr d3,d0
.L305:
	mov (40,sp),d3
	mul d3,d0
	mov (48,sp),a1
	add d0,a1
	cmp 0,d2
	bne .L307
.L309:
	mov a1,(44,sp)
	jmp .L308
.L307:
	mov d2,d0
	mov (52,sp),d3
	lsr d3,d0
	inc d0
	mov (72,sp),d3
	cmp d3,d0
	bcc .L309
	mov (40,sp),a0
	add a1,a0
	mov a0,(44,sp)
.L308:
	mov (108,sp),a0
	clr d0
.L310:
	mov (36,sp),d3
	cmp d3,d0
	beq .L312
	mov d0,a2
	add a2,a2
	mov a2,(104,sp)
	add a1,a2
	movhu (a2),d3
	mov d3,(76,sp)
	mov (92,sp),d1
	mul d1,d3
	add 32767,d3
	mov d3,(a0)
	mov (104,sp),d1
	mov (44,sp),d3
	mov d3,a2
	add d1,a2
	movhu (a2),d1
	mov (76,sp),d3
	sub d3,d1
	mov (92,sp),d3
	mul d3,d1
	mov (52,sp),d3
	asr d3,d1
	mov d1,(4096,a0)
	inc d0
	inc4 a0
	jmp .L310
.L306:
	mov (108,sp),a0
.L313:
	mov (88,sp),a1
	cmp a0,a1
	beq .L312
	mov (a0),d0
	mov (4096,a0),d1
	add d1,d0
	mov d0,(a0)
	inc4 a0
	jmp .L313
.L312:
	mov (5376,a3),d0
	mov d0,(16,sp)
	mov a3,(12,sp)
	mov (56,sp),d1
	mov (168,sp),d0
	call _even,[],0
	mov (168,sp),d0
	mov (60,sp),d3
	add d3,d0
	mov (184,sp),a0
	cmp 1023,a0
	bgt .L315
	mov sp,a1
	mov 124,d1
	add a1,d1
	call _fx_bloom,[],0
	jmp .L316
.L315:
	mov sp,a2
	mov 124,d1
	add a2,d1
	call _fx_clarity,[],0
.L316:
	mov (128,sp),d0
	asl2 d0
	mov (116,sp),a0
	add d0,a0
	mov (a0),d0
	mov d0,(16,sp)
	mov a3,(12,sp)
	mov (80,sp),d1
	mov (96,sp),d3
	sub d3,d1
	mov (168,sp),d0
	mov (64,sp),d3
	add d3,d0
	call _even,[],0
	inc d2
	mov (168,sp),d3
	mov (172,sp),d0
	add d0,d3
	mov d3,(168,sp)
	jmp .L303
.L263:
	ret [d2,d3,a2,a3],164
	.size	_fx_soft, .-_fx_soft
	.global _fx_border
	.type	_fx_border, @function
_fx_border:
	movm [d2,d3,a2,a3],(sp)
	add -16,sp
	mov d1,(40,sp)
	mov (44,sp),d3
	mov (48,sp),d1
	mov d3,d2
	lsr 1,d2
	and 32767,d2
	mov d2,(sp)
	mov d3,d2
	lsr 16,d2
	mov d2,a1
	cmp 5,d1
	bls .L348
	mov -2147450880,d2
	jmp .L337
.L348:
	mov -2130738945,d2
.L337:
	and 65534,d3
	cmp a1,d3
	bls .L338
	mov a1,d3
.L338:
	cmp 5,d1
	bls .L349
	mov 6,a0
	jmp .L339
.L349:
	mov 1,a0
.L339:
	sub a0,d1
	add d1,d1
	mov d1,a0
	movhu (_width.0,a0),d1
	mul d3,d1
	lsr 16,d1
	cmp 0,d1
	bne .L340
	mov 1,d1
.L340:
	mov (sp),d3
	asl2 d3
	mov d3,(4,sp)
	mov 0,a0
	mov a1,d3
	sub d1,d3
	mov d3,(8,sp)
	mov 1,d3
	add d1,d3
	mov d3,(12,sp)
.L341:
	cmp a1,a0
	beq .L351
	cmp a0,d1
	bls .L342
.L344:
	mov (sp),d3
	jmp .L343
.L342:
	mov (8,sp),d3
	cmp a0,d3
	bls .L344
	mov (12,sp),d3
	lsr 1,d3
.L343:
	mov (4,sp),a3
	add d0,a3
	asl2 d3
	add d0,d3
	mov d0,a2
.L345:
	cmp a2,d3
	beq .L352
	add -4,a3
	mov d2,(a3)
	mov d2,(a2)
	inc4 a2
	jmp .L345
.L352:
	inc a0
	mov (40,sp),d3
	add d3,d0
	jmp .L341
.L351:
	ret [d2,d3,a2,a3],32
	.size	_fx_border, .-_fx_border
	.global _fx_face
	.type	_fx_face, @function
_fx_face:
	movm [d2,d3,a2,a3],(sp)
	add -64,sp
	mov d1,(88,sp)
	mov (92,sp),d2
	mov (_FX+4),a0
	cmp d0,a0
	bne .L355
	cmp 0,a0
	beq .L355
	movbu (_FX+12),d0
	cmp 0,d0
	beq .L355
	clr d0
	mov d1,a1
	movhu d0,(a1)
	exthu d2
	cmp 0,d2
	beq .L357
	mov 8,d0
	movbu d0,(_FX+14)
	clr d2
	jmp .L355
.L357:
	mov (216,a0),a3
	cmp d2,a3
	beq .L358
	mov sp,a1
	add 32,a1
	mov a1,d1
	mov a0,d0
	call _fw_src_yc,[],0
	mov (32,sp),d0
	mov d0,(28,sp)
	cmp d0,a3
	bne .L358
	movhu (40,sp),d1
	cmp 770,d1
	bne .L358
	mov a3,d3
	and 3,d3
	mov (36,sp),d1
	or d1,d3
	cmp d2,d3
	bne .L358
	movhu (42,sp),d1
	mov d1,d0
	exthu d0
	cmp 8192,d0
	bhi .L358
	movhu (46,sp),d0
	mov d0,a1
	cmp 8192,d0
	bhi .L358
	movhu (44,sp),d0
	mov d0,a0
	exthu d0
	mov d0,a2
	cmp d2,d0
	beq .L358
	cmp d2,a1
	beq .L358
	mov a0,d0
	or d1,d0
	btst 1,d0
	bne .L358
	exthu d1
	cmp a2,d1
	bcs .L358
	mov a1,d0
	mul d0,d1
	add d1,d1
	cmp 31850496,d1
	bhi .L358
	mov a3,d1
	asl2 d1
	add d1,d1
	lsr 3,d1
	or 1610612736,d1
	cmp 1665043455,d1
	bls .L358
	add -2083145648,d1
	cmp 64338000,d1
	bls .L358
	mov a3,d2
	asl2 d2
	add d2,d2
	lsr 3,d2
	or 1610612736,d2
	call _fw_flush,[],0
	mov (44,sp),a2
	mov 31850559,d0
	add d2,d0
	and -64,d0
	mov d0,a3
	mov (-1735393164),d0
	or 1,d0
	mov d0,(_FX+40)
	mov (_FX+32),d0
	cmp d3,d0
	beq .L360
	movhu (42,sp),d1
	mov d0,(20,sp)
	mov a3,(16,sp)
	mov a2,(12,sp)
	add d1,d1
	mov d2,d0
	call _fx_soft,[],0
	jmp .L360
.L358:
	mov 9,d0
	movbu d0,(_FX+14)
	jmp .L355
.L360:
	mov (_FX+20),d0
	cmp 0,d0
	beq .L361
	movhu (42,sp),d1
	mov (_FX+24),a0
	mov a0,(24,sp)
	mov d0,(20,sp)
	mov a3,(16,sp)
	mov a2,(12,sp)
	add d1,d1
	mov d2,d0
	call _fx_halo,[],0
.L361:
	mov d0,(_FX+28)
	mov (_FX+8),d0
	cmp 0,d0
	beq .L362
	mov (-1735393164),a0
	movhu (42,sp),d1
	mov a0,(24,sp)
	mov d0,(20,sp)
	mov a3,(16,sp)
	mov a2,(12,sp)
	add d1,d1
	mov d2,d0
	call _fx_grain,[],0
.L362:
	mov (_FX+36),d0
	cmp 0,d0
	beq .L363
	movhu (42,sp),d1
	mov d0,(16,sp)
	mov a2,(12,sp)
	add d1,d1
	mov d2,d0
	call _fx_border,[],0
.L363:
	call _fw_flush,[],0
	call _pause,[],0
	mov d0,d2
	clr d0
	mov d0,(_FX+40)
	cmp d0,d2
	beq .L364
	mov 11,d0
	movbu d0,(_FX+14)
	mov d3,d2
	jmp .L355
.L364:
	mov 1,d0
	mov (88,sp),a0
	movhu d0,(a0)
	movbu d0,(_FX+13)
	movbu d2,(_FX+14)
	mov (_FX+16),d0
	inc d0
	mov d0,(_FX+16)
.L355:
	mov d2,d0
	ret [d2,d3,a2,a3],80
	.size	_fx_face, .-_fx_face
	.global _fx_beauty
	.type	_fx_beauty, @function
_fx_beauty:
	mov (_FX+4),d1
	cmp d0,d1
	beq .L391
.L393:
	clr d0
	rets
.L391:
	cmp 0,d0
	beq .L392
	movbu (_FX+13),d1
	cmp 0,d1
	beq .L393
	clr d1
	movbu d1,(_FX+13)
	mov d0,a1
	mov (188,a1),a0
	mov 1,d0
	movhu d0,(6010,a0)
	mov 1,d0
.L392:
	rets
	.size	_fx_beauty, .-_fx_beauty
	.section	.rodata
	.align 1
	.type	_width.0, @object
	.size	_width.0, 10
_width.0:
	.hword	983
	.hword	1966
	.hword	2949
	.hword	3932
	.hword	4915
	.type	_halo_color, @object
	.size	_halo_color, 15
_halo_color:
	.string	"0"
	.string	""
	.base64	"MOhI"
	.base64	"ONAw"
	.base64	"ONwe"
	.base64	"MDDs"
	.type	_halo_gain, @object
	.size	_halo_gain, 3
_halo_gain:
	.base64	"cLDw"
	.align 1
	.type	_clarity, @object
	.size	_clarity, 10
_clarity:
	.hword	1100
	.hword	1180
	.hword	1260
	.hword	1340
	.hword	1420
	.align 1
	.type	_bloom, @object
	.size	_bloom, 10
_bloom:
	.hword	870
	.hword	768
	.hword	666
	.hword	563
	.hword	461
	.ident	"GCC: (GNU) 16.2.0"
