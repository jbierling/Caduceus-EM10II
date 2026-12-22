	.file	"look_icon.c"
	.section .text
	.type	_points, @function
_points:
	movm [d2],(sp)
	mov d0,a0
	mov (16,sp),d0
	cmp 0,d1
	bge .L2
.L6:
	clr d0
	jmp .L9
.L2:
	cmp 0,d0
	beq .L14
	cmp 27,d1
	bgt .L6
	mov 28,d0
	mov a0,d2
	mul d2,d0
	add d0,d1
	asl2 d1
	mov d1,a0
	mov (_font4,a0),d0
	jmp .L9
.L14:
	cmp 20,d1
	bgt .L9
	mov 21,d0
	mov a0,d2
	mul d2,d0
	add d0,d1
	add d1,d1
	mov d1,a0
	movhu (_font3,a0),d0
.L9:
	ret [d2],4
	.size	_points, .-_points
	.type	_glyph, @function
_glyph:
	mov -48,d1
	add d0,d1
	cmp 9,d1
	bhi .L16
	mov d1,d0
	rets
.L16:
	and -33,d0
	mov -65,d1
	add d0,d1
	cmp 25,d1
	bhi .L18
	add -55,d0
	rets
.L18:
	mov -1,d0
	rets
	.size	_glyph, .-_glyph
	.global _ic_draw
	.type	_ic_draw, @function
_ic_draw:
	movm [d2,d3,a2,a3],(sp)
	add -184,sp
	mov d0,d2
	mov d1,(208,sp)
	mov (1633631508),d1
	mov (1633631508),d0
	cmp d0,d2
	bcs .L21
	btst 3,d2
	beq .L22
.L21:
	clr d0
	jmp .L20
.L22:
	mov d2,d0
	sub d1,d0
	mov d0,d1
	lsr 2,d1
	cmp 262143,d0
	bhi .L24
	mov d2,a0
	mov (a0),a2
	cmp 0,a2
	beq .L24
	mov d2,d3
	and 3,d3
.L26:
	mov d3,d0
	add d0,d0
	mov d0,a1
	movhu (_symbols,a1),d0
	cmp d1,d0
	beq .L25
	inc d3
	cmp 56,d3
	bne .L26
	jmp .L24
.L25:
	mov (-1610219620),d0
	cmp 808595781,d0
	bne .L24
	movbu (-1610219644),d0
	mov d0,a3
	cmp 1,d0
	bne .L24
	mov d3,d0
	clr d1
	mov d1,mdr
	mov 14,d1
	divu d1,d0
	mov mdr,d1
	movbu (-1610219641),d0
	cmp d0,d1
	bcc .L24
	mov (-1610219648),d0
	cmp 0,d0
	beq .L20
	mov (-1610219648),a0
	asl 6,d1
	add 112,a0
	add d1,a0
	movbu (a0),d0
	mov a0,(36,sp)
	call _glyph,[],0
	mov d0,(112,sp)
	mov (36,sp),a0
	cmp -1,d0
	beq .L24
	movbu (1,a0),d0
	call _glyph,[],0
	mov d0,d1
	mov d0,(116,sp)
	mov (36,sp),a0
.L27:
	mov a0,a1
	add a3,a1
	movbu (a1),d0
	btst 223,d0
	beq .L30
	inc a3
	cmp 15,a3
	bne .L27
	jmp .L28
.L110:
	mov a0,a1
	add a3,a1
	movbu (a1),d0
	cmp 32,d0
	bne .L28
	inc a3
.L30:
	cmp 15,a3
	bne .L110
.L28:
	add a0,a3
	movbu (a3),d0
	cmp 0,d0
	beq .L33
	mov d1,(36,sp)
	call _glyph,[],0
	mov (36,sp),d1
	cmp -1,d0
	beq .L33
	mov d0,(116,sp)
	mov 2,d0
	jmp .L107
.L33:
	cmp -1,d1
	beq .L61
	mov 2,d1
	mov d1,(56,sp)
	jmp .L34
.L61:
	mov 1,d0
.L107:
	mov d0,(56,sp)
.L34:
	movhu (2,a2),d1
	mov -44,d0
	add d1,d0
	exthu d0
	cmp 20,d0
	bhi .L24
	movhu (4,a2),d0
	movhu d0,(40,sp)
	add -32,d0
	exthu d0
	cmp 28,d0
	bls .L35
.L24:
	mov d2,d0
	and 3,d0
	jmp .L20
.L35:
	mov 10,d0
	movhu d0,(_IC)
	movhu d1,(_IC+2)
	movhu (40,sp),d1
	movhu d1,(_IC+4)
	mov 8,d0
	movhu d0,(_IC+6)
	mov 1,d1
	mov d1,(_IC+8)
	mov _IC+28,d0
	mov d0,(_IC+16)
	mov 0,a0
	mov a0,(_IC+20)
	movhu (2,a2),d0
	mov d0,(40,sp)
	movhu (4,a2),d0
	mov d0,(48,sp)
	add -42,d3
	mov d3,(64,sp)
	mov d1,(60,sp)
	mov (40,sp),d3
	cmp 53,d3
	bhi .L106
	mov a0,(60,sp)
	bls .L62
.L106:
	mov 4,d0
	jmp .L37
.L62:
	mov 3,d0
.L37:
	mov 6,d1
	mul d0,d1
	mov d1,(76,sp)
	mov 5,d1
	mul d0,d1
	mov d1,(92,sp)
	mov (40,sp),a0
	mov (56,sp),d3
	mov (76,sp),d1
	mul d1,d3
	mov d0,d1
	add a0,d1
	sub d3,d1
	lsr 1,d1
	mov d1,(96,sp)
	mov (48,sp),d1
	add d1,d1
	mov _IC+28,a2
	add d1,a2
	cmp 3,d0
	beq .L80
	mov 22,d3
	mov d3,(84,sp)
	jmp .L39
.L80:
	mov 17,a0
	mov a0,(84,sp)
.L39:
	mov (64,sp),a1
	cmp 13,a1
	bls .L78
	mov 4,d3
	jmp .L108
.L78:
	mov 16,d3
.L108:
	movbu d3,(91,sp)
	mov 7,d1
	mul d1,d0
	mov (48,sp),d1
	sub d0,d1
	lsr 1,d1
	clr d3
	sub d1,d3
	mov d3,(52,sp)
	mov d2,d3
	and 3,d3
	mov d3,(44,sp)
.L44:
	mov (48,sp),d3
	mov (44,sp),d0
	cmp d0,d3
	bls .L111
	mov (52,sp),d3
	mov d3,(100,sp)
	mov d2,d1
	and 3,d1
	mov d1,d0
	mov (40,sp),a0
	add -4,a0
	mov a0,(68,sp)
	mov (44,sp),a1
	add -2,a1
	mov (48,sp),a3
	add -4,a3
	mov a3,(72,sp)
.L45:
	mov (40,sp),d3
	cmp d1,d3
	bls .L112
	mov (64,sp),d3
	cmp 13,d3
	bhi .L46
	mov -2,d0
	add d1,d0
	mov (68,sp),a0
	cmp d0,a0
	bls .L47
	mov (72,sp),a3
	cmp a3,a1
	bcs .L48
.L47:
	mov d2,d0
	and 3,d0
	jmp .L46
.L48:
	cmp 2,d1
	beq .L49
	mov (40,sp),d0
	add -3,d0
	cmp d0,d1
	bne .L63
.L49:
	mov (44,sp),d3
	cmp 2,d3
	beq .L47
	mov (48,sp),d0
	add -3,d0
	xor d0,d3
	clr d0
	sub d3,d0
	or d3,d0
	lsr 31,d0
	asl2 d0
	jmp .L46
.L63:
	mov 4,d0
.L46:
	mov sp,a3
	add 120,a3
	add d1,a3
	movbu d0,(a3)
	inc d1
	jmp .L45
.L112:
	mov (52,sp),d3
	add -1,d3
	mov d3,(104,sp)
	mov (52,sp),d3
	inc d3
	mov d3,(52,sp)
	mov (92,sp),a0
	inc a0
	mov a0,(108,sp)
	mov (96,sp),a1
	add -1,a1
	mov a1,(72,sp)
	mov d2,d3
	and 3,d3
	mov d3,(32,sp)
.L54:
	mov (32,sp),d0
	asl2 d0
	mov sp,a0
	add 112,a0
	add d0,a0
	mov (a0),d3
	mov (60,sp),a3
	mov a3,(12,sp)
	mov (100,sp),d1
	mov d3,d0
	call _points,[],0
	add d0,d0
	mov d0,(80,sp)
	mov a3,(12,sp)
	mov (104,sp),d1
	mov d3,d0
	call _points,[],0
	mov d0,a3
	add a3,a3
	mov a3,d0
	mov (80,sp),d1
	or d1,d0
	mov d0,a3
	mov (60,sp),a0
	mov a0,(12,sp)
	mov (52,sp),d1
	mov d3,d0
	call _points,[],0
	add d0,d0
	mov a3,d1
	or d1,d0
	mov d0,d3
	add d3,d3
	mov d0,d1
	lsr 1,d1
	or d3,d1
	or d0,d1
	mov d1,mdr
	mov d2,d1
	and 3,d1
	mov sp,a1
	add 120,a1
	mov (72,sp),a0
	add a0,a1
.L53:
	mov (108,sp),a3
	sub d1,a3
	mov 1,d0
	mov a3,d3
	asl d3,d0
	mov (80,sp),d3
	and d0,d3
	mov d3,a3
	beq .L51
	mov a1,a0
	add d1,a0
	movbu (91,sp),d3
	movbu d3,(a0)
	jmp .L52
.L51:
	mov (64,sp),a3
	cmp 13,a3
	bls .L52
	mov mdr,d3
	and d3,d0
	beq .L52
	mov a1,a3
	add d1,a3
	mov 16,d0
	movbu d0,(a3)
.L52:
	inc d1
	mov (84,sp),d3
	cmp d3,d1
	bcs .L53
	mov (32,sp),d3
	inc d3
	mov d3,(32,sp)
	mov (72,sp),a0
	mov (76,sp),d3
	add d3,a0
	mov a0,(72,sp)
	mov (56,sp),d3
	mov (32,sp),d0
	cmp d0,d3
	bne .L54
	mov (44,sp),d0
	add d0,d0
	mov a2,d1
	sub _IC+28,d1
	mov d0,a0
	movhu d1,(_IC+28,a0)
	mov d2,d0
	and 3,d0
.L55:
	mov (40,sp),d3
	cmp d0,d3
	bls .L59
	mov 1,d1
	add d0,d1
	mov sp,a0
	add 120,a0
	add d0,a0
.L57:
	mov (40,sp),d3
	cmp d1,d3
	bls .L56
	mov sp,a1
	add 120,a1
	add d1,a1
	movbu (a1),d3
	mov d3,a1
	movbu (a0),d3
	cmp d3,a1
	bne .L56
	inc d1
	jmp .L57
.L56:
	mov 3,a0
	add a2,a0
	cmp _IC+5148,a0
	bhi .L65
	mov d1,d3
	sub d0,d3
	or -128,d3
	movbu d3,(a2)
	add 2,a2
	mov sp,a0
	add 120,a0
	add d0,a0
	movbu (a0),d0
	movbu d0,(-1,a2)
	mov d1,d0
	jmp .L55
.L59:
	clr d0
	movbu d0,(a2)
	mov (44,sp),d3
	inc d3
	mov d3,(44,sp)
	inc a2
	jmp .L44
.L111:
	mov a2,d0
	sub _IC+28,d0
	jmp .L58
.L65:
	mov d2,d0
	and 3,d0
.L58:
	mov d0,(_IC+12)
	cmp 0,d0
	beq .L20
	mov (_IC+24),d0
	inc d0
	mov d0,(_IC+24)
	mov (224,sp),d0
	mov d0,(28,sp)
	mov (220,sp),d0
	mov d0,(24,sp)
	mov _IC+28,d0
	mov d0,(20,sp)
	mov (216,sp),d0
	mov d0,(16,sp)
	mov (212,sp),d0
	mov d0,(12,sp)
	mov _IC,d1
	mov (208,sp),d0
	call _fw_blit,[],0
	mov 1,d0
.L20:
	ret [d2,d3,a2,a3],200
	.size	_ic_draw, .-_ic_draw
	.ident	"GCC: (GNU) 16.2.0"
