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
	.global _fx_exec
	.type	_fx_exec, @function
_fx_exec:
	movm [d2,d3,a2,a3],(sp)
	add -32,sp
	mov d0,a3
	clr d0
	mov d0,(_FX+4)
	movhu d0,(_FX+12)
	movhu (68,a3),d0
	cmp 4097,d0
	bne .L12
	mov (_FX),d0
	inc d0
	mov d0,(_FX)
	mov (188,a3),a0
	mov a0,(12,sp)
	movhu (272,a3),d0
	cmp 1,d0
	bne .L14
	movbu (223,a3),d0
	cmp 1,d0
	beq .L14
	cmp 0,a0
	beq .L14
	movbu (19175,a0),d0
	cmp 0,d0
	beq .L16
	mov (-1610219620),d1
	cmp 808595781,d1
	bne .L16
	movbu (-1610219644),d1
	cmp 1,d1
	bne .L16
	movbu (-1610219641),d1
	cmp d1,d0
	bhi .L16
	mov (-1610219648),d1
	cmp 0,d1
	beq .L16
	mov (-1610219648),a1
	mov d0,d1
	asl 6,d1
	add d1,a1
	mov (-1581937984),d1
	cmp 1279541571,d1
	bne .L18
	mov (-1581937980),d1
	cmp 827543109,d1
	beq .L19
.L18:
	clr d1
	jmp .L20
.L19:
	mov (-1581937960),d1
.L20:
	mov sp,a2
	add 20,a2
	mov 0,a0
	mov d1,d2
	lsr 16,d2
	mov d2,(16,sp)
.L21:
	mov d1,d2
	lsr 8,d2
	xor d1,d2
	not d2
	btst 255,d2
	beq .L22
.L28:
	movbu (24,a1),d1
	movbu (28,a1),d3
	mov d3,mdr
	movbu (47,a1),d3
	cmp 0,a0
	bne .L78
	jmp .L82
.L22:
	cmp 0,a0
	bne .L25
	extbu d1
	jmp .L26
.L25:
	cmp 1,a0
	beq .L79
	lsr 4,d1
.L79:
	and 15,d1
.L26:
	cmp 4,d1
	bhi .L28
	mov d1,(a2)
	cmp 0,d1
	bne .L29
	jmp .L28
.L82:
	extbu d1
	cmp 3,d1
	bls .L30
	mov 3,d1
.L30:
	inc d1
	jmp .L31
.L78:
	extbu d3
	cmp 4,d3
	bls .L32
	clr d3
.L32:
	cmp 2,a0
	bne .L33
	mov d3,d1
	cmp 0,d3
	bne .L31
	jmp .L35
.L33:
	movbu (29,a1),d2
	add -1,d2
	cmp 4,d2
	bhi .L35
	mov mdr,d1
	extbu d1
	cmp 2,d1
	beq .L36
	cmp 1,d1
	beq .L37
.L35:
	mov 1,d1
	jmp .L31
.L37:
	cmp 0,d3
	beq .L31
.L36:
	lsr 1,d2
	mov 2,d1
	add d2,d1
.L31:
	mov d1,(a2)
.L29:
	inc a0
	cmp 3,a0
	beq .L83
	inc4 a2
	mov (16,sp),d1
	jmp .L21
.L83:
	mov (20,sp),d1
	add -1,d1
	mov d1,(_FX+8)
	mov (24,sp),d2
	add -1,d2
	mov d2,(_FX+20)
	add -1,d0
	mov (-1610219648),a1
	movbu (-1610219641),d3
	mov d3,a2
	mov d0,d3
	asl 6,d3
	mov a1,a0
	add d3,a0
	movbu (109,a0),d3
	cmp 1,d3
	beq .L39
	movhu (4,a1),d3
	cmp 4,d3
	bne .L40
	mov a2,d3
	extbu d3
	asl 6,d3
	mov a1,a0
	add d3,a0
	asl2 d0
	asl2 d0
	add d0,a0
	movbu (67,a0),d0
	extbu d0
	movbu (69,a0),d3
	cmp d3,d0
	bne .L40
	movbu (65,a0),d0
	extbu d0
	movbu (70,a0),d3
	cmp d3,d0
	bne .L40
	movbu (66,a0),d0
	extbu d0
	movbu (68,a0),d3
	cmp d3,d0
	bne .L40
	movbu (65,a0),d0
	mov d0,a2
	movbu (66,a0),d3
	movbu (67,a0),d0
	mov d0,a0
	mov a2,d0
	extb d0
	extb d3
	add d3,d0
	mov a0,d3
	extb d3
	add d3,d0
	cmp 128,d0
	bne .L40
.L39:
	clr d0
	jmp .L41
.L40:
	mov (28,sp),d0
.L41:
	mov d0,(_FX+24)
	or d2,d1
	beq .L16
	mov (12,sp),a0
	movbu (18475,a0),d0
	cmp 2,d0
	bne .L42
	mov 33681,d0
	call _fw_prop,[],0
	cmp 0,d0
	bne .L43
	mov 34289,d0
	call _fw_prop,[],0
	cmp 0,d0
	bne .L43
	mov 38593,d0
	call _fw_prop,[],0
	cmp 0,d0
	bne .L43
	mov 38626,d0
	call _fw_prop,[],0
	cmp 0,d0
	bne .L43
	movhu (1633568032),d0
	cmp 1,d0
	bne .L43
	movhu (-1581076408),d0
	cmp 0,d0
	beq .L44
	movhu (-1581076404),d0
	btst 2,d0
	beq .L45
.L44:
	mov 5,d0
	jmp .L80
.L45:
	mov (-1581086964),d1
	mov (-1581086904),d0
	movhu (-1581076404),d2
	btst 1,d2
	beq .L46
	not d0
	and d0,d1
	jmp .L47
.L46:
	and d1,d0
	bne .L48
.L47:
	mov -1,d0
	add d1,d0
	and d1,d0
	beq .L49
.L48:
	mov 6,d0
	jmp .L80
.L49:
	mov 10,d0
	movbu d0,(_FX+14)
	mov a3,(_FX+4)
	jmp .L12
.L43:
	mov 4,d0
	jmp .L80
.L42:
	mov 3,d0
	jmp .L80
.L16:
	mov 1,d0
	jmp .L80
.L14:
	mov 2,d0
.L80:
	movbu d0,(_FX+14)
.L12:
	ret [d2,d3,a2,a3],48
	.size	_fx_exec, .-_fx_exec
	.global _fx_route
	.type	_fx_route, @function
_fx_route:
	mov (_FX+4),a0
	cmp d0,a0
	bne .L85
	cmp 0,a0
	beq .L86
	movbu (223,a0),d0
	cmp 1,d0
	beq .L85
	movbu (_FX+12),d0
	cmp 0,d0
	bne .L87
	movhu (-1581076408),d0
	cmp 0,d0
	beq .L88
	movhu (-1581076404),d0
	btst 2,d0
	bne .L88
	mov 1,d0
	movbu d0,(_FX+12)
.L87:
	mov 1,d0
	rets
.L88:
	clr d0
	mov d0,(_FX+4)
	mov 7,d0
	movbu d0,(_FX+14)
.L85:
	clr d0
.L86:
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
	mov d2,(32,sp)
	cmp 0,d2
	bne .L100
	mov 1,d3
	mov d3,(32,sp)
.L100:
	mov (144,sp),a1
	add 2097664,a1
	mov a1,(52,sp)
	mov (144,sp),a2
	add 2228736,a2
	mov a2,(48,sp)
	mov a1,a0
	mov -1640531535,d1
.L101:
	mov (32,sp),d2
	asl 13,d2
	mov (32,sp),d3
	xor d3,d2
	mov d2,d0
	lsr 17,d0
	xor d2,d0
	mov d0,d2
	asl 5,d2
	xor d0,d2
	mov d2,(32,sp)
	mov d2,d0
	mul d1,d0
	mov d0,(a0)
	inc4 a0
	mov (48,sp),d0
	cmp a0,d0
	bne .L101
	clr d1
	mov d1,(36,sp)
.L102:
	mov (36,sp),d0
	asl 14,d0
	mov (144,sp),d2
	add d2,d0
	clr d3
	add 2097664,d0
	mov d0,(56,sp)
.L108:
	mov d3,d0
	asl 7,d0
	mov (56,sp),a1
	add d0,a1
	mov d3,d0
	asl 8,d0
	mov (144,sp),a2
	add d0,a2
	mov a2,(44,sp)
	clr d0
.L107:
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
	mov d1,(40,sp)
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
	mov (44,sp),d1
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
	mov (40,sp),d1
	add a0,d1
	add d2,d1
	movhu d1,(2228734,a2)
	cmp 128,d0
	bne .L107
	inc d3
	cmp d0,d3
	bne .L108
	clr d1
.L109:
	mov (148,sp),d3
	cmp 1,d3
	beq .L133
	cmp 2,d3
	bne .L134
	mov 18,d0
	jmp .L110
.L133:
	mov 10,d0
	jmp .L110
.L134:
	mov 30,d0
.L110:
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
	bne .L109
	mov (36,sp),d3
	asl 16,d3
	mov d3,a3
	clr d2
.L116:
	mov d2,d0
	asl 8,d0
	mov (48,sp),a1
	add d0,a1
	mov a1,(44,sp)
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
.L115:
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
	mov d0,(40,sp)
	mov (72,sp),a0
	add d1,a0
	add a2,a0
	movhu (a0),d0
	exth d0
	mov d0,a0
	mov (40,sp),d0
	add a0,d0
	asl2 d0
	mov d0,a0
	mov (76,sp),a2
	add d1,a2
	mov (144,sp),d0
	add d0,a2
	movhu (a2),d0
	exth d0
	mov d0,(40,sp)
	mov (44,sp),a2
	add d1,a2
	movhu (a2),d0
	exth d0
	mov d0,a2
	mov (40,sp),d0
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
	bge .L111
	mov -15477,d0
	jmp .L112
.L111:
	cmp 15477,d0
	ble .L112
	mov 15477,d0
.L112:
	mov d3,d1
	and 1,d1
	mov d1,(40,sp)
	mov 0,a0
.L114:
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
	mov (40,sp),d1
	cmp 0,d1
	beq .L113
	mov (20,sp),d1
	asl 16,d1
	mov d1,a2
	mov (a1),d1
	add a2,d1
	mov d1,(20,sp)
.L113:
	mov (20,sp),d1
	mov d1,(a1)
	inc a0
	add 256,a1
	cmp 8,a0
	bne .L114
	inc d3
	cmp 128,d3
	bne .L115
	add 512,a3
	cmp d3,d2
	bne .L116
	mov (36,sp),d3
	inc d3
	mov d3,(36,sp)
	cmp a0,d3
	beq .L135
	asl 14,d3
	mov d3,a3
	clr d0
.L118:
	cmp 3,d0
	bls .L141
	mov 4,a1
	jmp .L105
.L141:
	mov d2,a1
.L105:
	mov d0,d1
	asl 7,d1
	mov (52,sp),a0
	add d1,a0
	clr d1
.L103:
	mov a0,a2
	add a3,a2
	movbu (a0),d3
	movbu d3,(a2)
	inc d1
	inc a0
	cmp a1,d1
	bne .L103
	inc d0
	cmp 128,d0
	bne .L118
	jmp .L102
.L135:
	clr d1
	mov 10,a3
.L117:
	cmp 150,d1
	ble .L119
	mov -150,d0
	add d1,d0
	mov -18,d2
	ext d0
	div d2,d0
	add 7,d0
	jmp .L120
.L119:
	cmp 39,d1
	bgt .L121
	mov d1,d0
	clr d2
	mov d2,mdr
	mov a3,d2
	divu d2,d0
	add 3,d0
	mov d1,a0
	jmp .L123
.L121:
	cmp 127,d1
	ble .L136
	mov 7,d0
.L120:
	mov 255,a0
	sub d1,a0
	jmp .L123
.L136:
	mov d1,a0
	mov 7,d0
.L123:
	mov (148,sp),d3
	cmp 1,d3
	beq .L137
	cmp 2,d3
	bne .L138
	mov 18,d2
	jmp .L124
.L137:
	mov a3,d2
	jmp .L124
.L138:
	mov 30,d2
.L124:
	mul d0,d2
	mov 3,a2
	add a2,d2
	clr d3
	mov d3,mdr
	mov 7,d3
	divu d3,d2
	cmp d2,a0
	bge .L157
	add -1,d0
	jmp .L123
.L157:
	mov d1,a0
	add a0,a0
	mov (144,sp),a1
	add a1,a0
	asl 8,d0
	movhu d0,(2097152,a0)
	inc d1
	cmp 256,d1
	bne .L117
	mov (136,sp),d2
	asl 7,d2
	mov d2,(52,sp)
	mov 0,a0
	mov a0,a1
	mov (144,sp),d3
	add 2097152,d3
	mov d3,(44,sp)
.L126:
	mov (64,sp),d3
	cmp d3,a1
	bcc .L158
	mov (64,sp),a2
	sub a1,a2
	mov a2,(36,sp)
	cmp 128,a2
	bls .L127
	mov 128,d2
	mov d2,(36,sp)
.L127:
	mov (132,sp),d3
	mov d3,(40,sp)
	clr d2
.L128:
	mov (60,sp),d3
	cmp d3,d2
	bcc .L159
	mov (32,sp),d0
	asl 13,d0
	mov (32,sp),d3
	xor d3,d0
	mov d0,d1
	lsr 17,d1
	xor d1,d0
	mov d0,d1
	asl 5,d1
	xor d0,d1
	mov d1,(32,sp)
	mov (60,sp),d0
	sub d2,d0
	cmp 64,d0
	bls .L129
	mov 64,d0
.L129:
	asl2 d0
	mov d0,(48,sp)
	mov (32,sp),d0
	lsr 8,d0
	and 7,d0
	mov (40,sp),a2
	add a0,a2
	mov d0,d1
	asl 18,d1
	mov (144,sp),d3
	add d1,d3
	asl 7,d0
	mov (36,sp),d1
	add d1,d0
	asl 11,d0
	mov (144,sp),a3
	add d0,a3
.L130:
	mov d3,(16,sp)
	mov (44,sp),d0
	mov d0,(12,sp)
	mov (48,sp),d1
	add a2,d1
	mov a2,d0
	mov a0,(24,sp)
	mov a1,(28,sp)
	call _fx_row,[],0
	mov (136,sp),d1
	add d1,a2
	add 2048,d3
	mov (24,sp),a0
	mov (28,sp),a1
	cmp d3,a3
	bne .L130
	add 64,d2
	mov (40,sp),d3
	add 256,d3
	mov d3,(40,sp)
	jmp .L128
.L159:
	add 128,a1
	mov (52,sp),d2
	add d2,a0
	jmp .L126
.L158:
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
.L161:
	mov (20,sp),d3
	cmp d3,d0
	beq .L206
	mov (104,sp),a0
	mov (20,sp),d2
	add d2,a0
	movbu d1,(a0)
	inc d2
	mov d2,(20,sp)
	jmp .L161
.L206:
	mov (96,sp),d2
	asl2 d2
	mov d2,(28,sp)
	mov (96,sp),d1
	add d1,d1
	mov (92,sp),d3
	add d3,d1
	mov 2,d3
.L163:
	mov (44,sp),d2
	cmp d2,d3
	bcc .L207
	mov d3,d0
	lsr 6,d0
	mov (24,sp),d2
	mul d2,d0
	mov (104,sp),a3
	add d0,a3
	mov 0,a0
.L164:
	mov (32,sp),d2
	cmp d2,a0
	bcc .L208
	movbu (a3),d0
	mov a0,d2
	asl2 d2
	mov d1,a2
	add d2,a2
	mov (32,sp),a1
	sub a0,a1
	cmp 32,a1
	bls .L165
	mov 32,a1
.L165:
	mov a0,d2
	add a1,d2
	asl2 d2
	add d1,d2
	mov d2,(36,sp)
.L166:
	mov (36,sp),a1
	cmp a1,a2
	beq .L168
	cmp 247,d0
	bhi .L168
	movbu (a2),d2
	mov d2,a1
	add -224,a1
	cmp 0,a1
	ble .L167
	mov a1,d2
	asr 2,d2
	add d2,d0
.L167:
	inc4 a2
	jmp .L166
.L168:
	cmp 248,d0
	bls .L170
	mov 248,d0
.L170:
	movbu d0,(a3)
	add 32,a0
	inc a3
	jmp .L164
.L208:
	add 4,d3
	mov (28,sp),d0
	add d0,d1
	jmp .L163
.L207:
	mov (104,sp),a3
	mov a3,d3
	clr d2
	mov 1,a2
.L173:
	mov (40,sp),d1
	cmp d1,d2
	beq .L209
	mov a2,(12,sp)
	mov (24,sp),d1
	mov d3,d0
	call _spread,[],0
	inc d2
	mov (24,sp),d0
	add d0,d3
	jmp .L173
.L209:
	clr d2
.L175:
	mov (24,sp),d3
	cmp d3,d2
	beq .L210
	mov (24,sp),d3
	mov d3,(12,sp)
	mov (40,sp),d1
	mov (104,sp),d0
	add d2,d0
	call _spread,[],0
	inc d2
	jmp .L175
.L210:
	mov (104,sp),d1
	mov (20,sp),d2
	add d2,d1
	mov 0,a2
.L177:
	cmp a3,d1
	beq .L211
	movbu (a3),d0
	mov 21,d2
	mul d2,d0
	mov d0,d2
	asr 3,d2
	cmp 2047,d0
	bls .L178
	mov 255,d2
.L178:
	mov 511,d0
	sub d2,d0
	mul d2,d0
	lsr 8,d0
	mov (108,sp),a0
	movbu (_halo_gain-1,a0),d2
	mul d2,d0
	lsr 8,d0
	movbu d0,(a3)
	mov 1,a0
	cmp 15,d0
	bhi .L179
	mov 0,a0
.L179:
	add a0,a2
	inc a3
	jmp .L177
.L211:
	mov 3,d1
	mov a2,d0
	mul d1,d0
	mov (20,sp),d2
	cmp d2,d0
	bhi .L194
	cmp 0,a2
	beq .L160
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
	mov 0,a3
.L183:
	mov (44,sp),d2
	cmp d2,a3
	beq .L160
	cmp 31,a3
	bls .L195
	mov -32,d1
	add a3,d1
	mov d1,d0
	lsr 6,d0
	and 63,d1
	mov d1,(20,sp)
	jmp .L184
.L195:
	clr d0
	mov d0,(20,sp)
.L184:
	mov (24,sp),d1
	mul d0,d1
	mov (104,sp),a0
	add d1,a0
	mov a0,(28,sp)
	inc d0
	mov (40,sp),d2
	cmp d2,d0
	bcc .L196
	mov (24,sp),d3
	add d3,a0
	jmp .L204
.L196:
	mov (28,sp),a0
.L204:
	mov a0,(36,sp)
	mov 64,d2
	mov (20,sp),d3
	sub d3,d2
	mov d2,(48,sp)
	mov (28,sp),a0
	movbu (a0),d0
	mul d2,d0
	mov (36,sp),a0
	movbu (a0),d1
	mul d3,d1
	add d1,d0
	lsr 6,d0
	clr d2
.L191:
	mov (24,sp),d3
	cmp d2,d3
	bls .L197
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
	jmp .L186
.L197:
	mov d0,(16,sp)
.L186:
	cmp 0,d2
	beq .L198
	mov d2,d1
	asl 5,d1
	mov -16,a0
	add d1,a0
	jmp .L187
.L198:
	mov d2,a0
.L187:
	mov (16,sp),d1
	or d0,d1
	beq .L188
	mov d2,d1
	asl 5,d1
	add 16,d1
	mov (32,sp),d3
	cmp d3,d1
	bls .L189
	mov d3,d1
.L189:
	cmp a0,d1
	bls .L188
	mov (16,sp),a1
	sub d0,a1
	mov a1,d3
	add d3,d3
	mov d3,(56,sp)
	asl 6,d0
	cmp 0,d2
	bne .L199
	mov a1,d3
	asl 5,d3
	mov d3,a1
	jmp .L190
.L199:
	mov 0,a1
.L190:
	add a1,d0
	mov d0,(52,sp)
	asl2 d1
	mov a0,d0
	asl2 d0
	mov sp,a0
	add 52,a0
	mov a0,(12,sp)
	mov (92,sp),a1
	add a1,d1
	add a1,d0
	call _fx_glow,[],0
.L188:
	inc d2
	mov (24,sp),d3
	cmp d2,d3
	bcs .L212
	mov (16,sp),d0
	jmp .L191
.L212:
	inc a3
	mov (92,sp),d3
	mov (96,sp),d2
	add d2,d3
	mov d3,(92,sp)
	jmp .L183
.L194:
	mov 0,a2
.L160:
	mov a2,d0
	ret [d2,d3,a2,a3],88
	.size	_fx_halo, .-_fx_halo
	.global _fx_face
	.type	_fx_face, @function
_fx_face:
	movm [d2,d3,a2,a3],(sp)
	add -68,sp
	mov d1,a2
	mov (96,sp),d2
	mov (_FX+4),a0
	cmp d0,a0
	bne .L215
	cmp 0,a0
	beq .L215
	movbu (_FX+12),d0
	cmp 0,d0
	beq .L215
	clr d0
	movhu d0,(a2)
	exthu d2
	cmp 0,d2
	beq .L217
	mov 8,d0
	movbu d0,(_FX+14)
	clr d2
	jmp .L215
.L217:
	mov (216,a0),a3
	cmp d2,a3
	beq .L218
	mov sp,a1
	add 36,a1
	mov a1,d1
	mov a0,d0
	call _fw_src_yc,[],0
	mov (36,sp),d1
	cmp d1,a3
	bne .L218
	movhu (44,sp),d0
	cmp 770,d0
	bne .L218
	mov a3,d3
	and 3,d3
	mov (40,sp),d0
	or d0,d3
	mov d3,(32,sp)
	cmp d2,d3
	bne .L218
	movhu (46,sp),d0
	mov d0,d3
	exthu d3
	cmp 8192,d3
	bhi .L218
	movhu (50,sp),d3
	mov d3,a0
	cmp 8192,d3
	bhi .L218
	movhu (48,sp),d3
	movhu d3,(28,sp)
	movhu (28,sp),d3
	mov d3,a1
	cmp d2,d3
	beq .L218
	cmp d2,a0
	beq .L218
	or d0,d3
	btst 1,d3
	bne .L218
	exthu d0
	cmp a1,d0
	bcs .L218
	mov a0,d3
	mul d3,d0
	add d0,d0
	cmp 31850496,d0
	bhi .L218
	mov a3,d0
	asl2 d0
	add d0,d0
	lsr 3,d0
	or 1610612736,d0
	cmp 1665043455,d0
	bls .L218
	add -2083145648,d0
	cmp 64338000,d0
	bls .L218
	asl2 d1
	add d1,d1
	lsr 3,d1
	mov d1,d2
	or 1610612736,d2
	call _fw_flush,[],0
	mov (48,sp),a3
	mov 31850559,d3
	add d2,d3
	and -64,d3
	mov (_FX+20),d0
	cmp 0,d0
	beq .L220
	movhu (46,sp),d1
	mov (_FX+24),a0
	mov a0,(24,sp)
	mov d0,(20,sp)
	mov d3,(16,sp)
	mov a3,(12,sp)
	add d1,d1
	mov d2,d0
	call _fx_halo,[],0
	jmp .L220
.L218:
	mov 9,d0
	movbu d0,(_FX+14)
	jmp .L215
.L220:
	mov d0,(_FX+28)
	mov (_FX+8),d0
	cmp 0,d0
	beq .L221
	mov (-1735393164),a0
	movhu (46,sp),d1
	mov a0,(24,sp)
	mov d0,(20,sp)
	mov d3,(16,sp)
	mov a3,(12,sp)
	add d1,d1
	mov d2,d0
	call _fx_grain,[],0
.L221:
	call _fw_flush,[],0
	mov 1,d0
	movhu d0,(a2)
	movbu d0,(_FX+13)
	clr d0
	movbu d0,(_FX+14)
	mov (_FX+16),d0
	inc d0
	mov d0,(_FX+16)
	mov (32,sp),d2
.L215:
	mov d2,d0
	ret [d2,d3,a2,a3],84
	.size	_fx_face, .-_fx_face
	.global _fx_beauty
	.type	_fx_beauty, @function
_fx_beauty:
	mov (_FX+4),d1
	cmp d0,d1
	beq .L242
.L244:
	clr d0
	rets
.L242:
	cmp 0,d0
	beq .L243
	movbu (_FX+13),d1
	cmp 0,d1
	beq .L244
	clr d1
	movbu d1,(_FX+13)
	mov d0,a1
	mov (188,a1),a0
	mov 1,d0
	movhu d0,(6010,a0)
	mov 1,d0
.L243:
	rets
	.size	_fx_beauty, .-_fx_beauty
	.section	.rodata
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
	.ident	"GCC: (GNU) 16.2.0"
