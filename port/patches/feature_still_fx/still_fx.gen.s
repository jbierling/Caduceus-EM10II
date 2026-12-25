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
	movm [d2,d3,a2,a3],(sp)
	mov d0,a0
	mov (28,sp),a1
	asl2 d1
	add d0,d1
	mov (32,sp),d2
	asr 16,d2
.L36:
	cmp d1,a0
	bcc .L42
	mov (56,a1),d0
	movbu (a0),d3
	mov d3,a2
	mov (36,a1),a3
	cmp 0,a3
	ble .L37
	mov d3,a3
	add d0,a3
	movbu (a3),d0
	add d2,d0
	cmp d3,d0
	bls .L38
	jmp .L40
.L37:
	add a2,a2
	add d0,a2
	movhu (a2),d0
	mov (60,a1),a2
	add d2,a2
	add d0,a2
	movbu (a2),d0
.L40:
	movbu d0,(a0)
.L38:
	add 2,a0
	jmp .L36
.L42:
	retf [d2,d3,a2,a3],16
	.size	_even, .-_even
	.type	_pause, @function
_pause:
	add -12,sp
	mov 1,d0
	call _fw_sleep,[],0
	mov (_FX+40),d0
	cmp 0,d0
	beq .L43
	mov (-1735393164),a0
	mov d0,d1
	sub a0,d1
	asl2 d1
	lsr 2,d1
	mov d1,(_FX+44)
	mov 1,d0
	cmp 8000000,d1
	bhi .L43
	clr d0
.L43:
	ret [],12
	.size	_pause, .-_pause
	.type	_part, @function
_part:
	movm [d2,d3,a2,a3],(sp)
	add -104,sp
	mov d0,a3
	mov d1,d2
	mov (a3),d3
	mov d3,(40,sp)
	mov (132,sp),d0
	mov 12288,d1
	mul d1,d0
	mov (68,a3),d1
	mov d0,a0
	add d1,a0
	mov a0,(36,sp)
	mov (20,a3),d0
	mov -1,d3
	add d0,d3
	mov d3,(52,sp)
	mov 1,d1
	asl d3,d1
	mov d1,(48,sp)
	mov 1,a2
	add d2,a2
	mov (40,sp),a0
	cmp 0,a0
	beq .L51
	mov (24,a3),d3
	mov d3,(32,sp)
	cmp 0,a2
	beq .L52
	mov a2,d1
	add d1,d1
	asl d0,d1
	mov d1,a2
	mov (48,sp),d3
	sub d3,a2
.L52:
	mov (36,a3),d3
	mov d3,(40,sp)
	mov (36,sp),a0
	add 4096,a0
	mov a0,(56,sp)
	mov a0,(80,sp)
	mov (44,a3),d1
	mov d1,(84,sp)
	mov (48,a3),d1
	mov d1,(88,sp)
	mov (52,a3),d1
	mov d1,(92,sp)
	mov (56,a3),d1
	mov d1,(96,sp)
	mov (60,a3),d1
	mov d1,(100,sp)
	cmp 0,d2
	beq .L53
	add d2,d2
	asl d0,d2
	mov (48,sp),d3
	sub d3,d2
.L53:
	mov (32,sp),d3
	add d3,d3
	mov d3,(60,sp)
	mov (32,sp),d0
	asl2 d0
	add 4096,d0
	mov (36,sp),a0
	add d0,a0
	mov a0,(76,sp)
	mov (48,sp),d3
	lsr 1,d3
	mov d3,(72,sp)
.L54:
	cmp a2,d2
	bcc .L50
	mov (16,a3),d0
	cmp d0,d2
	bcc .L50
	mov (_FX+52),d0
	mov (136,sp),a0
	cmp d0,a0
	bne .L50
	mov (8,a3),d0
	mul d2,d0
	mov (4,a3),d1
	add d1,d0
	mov d0,(44,sp)
	cmp 0,d2
	beq .L57
	mov 2,d0
	mov (52,sp),d3
	asl d3,d0
	add -1,d0
	and d2,d0
	mov (48,sp),d3
	cmp d3,d0
	beq .L57
	mov (36,sp),a0
	add 4096,a0
	jmp .L58
.L57:
	mov (20,a3),d0
	mov d2,d1
	lsr d0,d1
	mov (60,sp),d3
	mul d1,d3
	mov (64,a3),d0
	add d3,d0
	cmp 0,d2
	bne .L59
.L61:
	mov d0,(68,sp)
	jmp .L60
.L59:
	inc d1
	mov (28,a3),a0
	cmp a0,d1
	bcc .L61
	mov (60,sp),d3
	add d0,d3
	mov d3,(68,sp)
.L60:
	mov (36,sp),a1
	add 4096,a1
	mov 0,a0
	mov a0,(24,sp)
.L62:
	mov (32,sp),d3
	mov (24,sp),a0
	cmp a0,d3
	beq .L64
	mov (24,sp),d1
	add d1,d1
	mov d1,(20,sp)
	mov d1,a0
	add d0,a0
	movhu (a0),d3
	mov d3,(64,sp)
	mov (40,sp),d3
	mov (64,sp),d1
	mul d1,d3
	add 32767,d3
	mov d3,(a1)
	mov (20,sp),d1
	mov (68,sp),d3
	mov d3,a0
	add d1,a0
	movhu (a0),d3
	mov (64,sp),d1
	sub d1,d3
	mov (40,sp),d1
	mul d1,d3
	mov (20,a3),d1
	asr d1,d3
	mov d3,(4096,a1)
	mov (24,sp),d3
	inc d3
	mov d3,(24,sp)
	inc4 a1
	jmp .L62
.L58:
	mov (76,sp),d3
	cmp d3,a0
	beq .L64
	mov (a0),d0
	mov (4096,a0),d1
	add d1,d0
	mov d0,(a0)
	inc4 a0
	jmp .L58
.L64:
	mov (36,sp),a0
	mov (4096,a0),d0
	mov d0,(16,sp)
	mov a3,(12,sp)
	mov (72,sp),d1
	mov (44,sp),d0
	call _even,[],0
	mov (72,sp),d0
	asl2 d0
	mov (44,sp),d3
	add d3,d0
	mov (40,sp),d3
	mov sp,a0
	add 80,a0
	mov a0,d1
	cmp 0,d3
	ble .L66
	call _fx_bloom,[],0
	jmp .L67
.L66:
	call _fx_clarity,[],0
.L67:
	mov (32,a3),d0
	mov (12,a3),d1
	mov d0,d3
	asl2 d3
	mov d3,a0
	mov (84,sp),d3
	asl2 d3
	mov (56,sp),a1
	add d3,a1
	mov (a1),a1
	mov a1,(16,sp)
	mov a3,(12,sp)
	sub d0,d1
	mov (44,sp),d0
	add a0,d0
	call _even,[],0
	inc d2
	jmp .L54
.L51:
	mov (48,sp),d3
	lsr 1,d3
	mov d3,(44,sp)
	mov a2,d3
	asl2 d3
	add d3,d3
	mov d3,(60,sp)
	asl2 d2
	add d2,d2
	mov d2,(32,sp)
	mov 2,d0
	mov (52,sp),d2
	asl d2,d0
	mov d0,(76,sp)
.L70:
	mov (60,sp),d3
	mov (32,sp),d2
	cmp d2,d3
	bls .L50
	mov (28,a3),d0
	cmp d0,d2
	bcc .L50
	mov (20,a3),d0
	mov (32,sp),d2
	asl d0,d2
	mov (16,a3),d0
	mov (76,sp),a2
	add d2,a2
	cmp d0,a2
	bls .L71
	mov d0,a2
.L71:
	mov (44,sp),d0
	add -1,d0
	sub d2,d0
	add a2,d0
	clr d3
	mov d3,mdr
	mov (44,sp),d3
	divu d3,d0
	mov d0,(68,sp)
	mov (24,a3),d0
	mov (32,sp),d3
	mul d3,d0
	mov d0,d1
	add d1,d1
	mov (64,a3),d0
	add d1,d0
	asl2 d0
	add d0,d0
	lsr 3,d0
	or -1610612736,d0
	mov d0,(64,sp)
	mov (40,sp),d0
	mov 0,a0
.L72:
	mov (24,a3),d1
	cmp d1,d0
	bcc .L94
	mov d0,d1
	asl2 d1
	mov (36,sp),a1
	add d1,a1
	mov a0,(a1)
	inc d0
	jmp .L72
.L94:
	mov 4,d0
	mov (52,sp),d3
	asl d3,d0
	mov d0,(72,sp)
.L74:
	cmp d2,a2
	bls .L95
	mov (8,a3),d0
	mul d2,d0
	mov (4,a3),d1
	add d1,d0
	mov (12,a3),d3
	asl2 d3
	add d0,d3
	mov d3,(56,sp)
	mov (40,sp),d3
.L75:
	mov (24,a3),d1
	cmp d1,d3
	bcc .L96
	mov (72,sp),a1
	add d0,a1
	mov (56,sp),d1
	cmp d1,a1
	bcc .L76
	mov a1,d1
.L76:
	mov a1,(28,sp)
	call _fx_sum,[],0
	mov d3,d1
	asl2 d1
	mov (36,sp),a0
	add d1,a0
	mov (a0),d1
	add d0,d1
	mov d1,(a0)
	inc d3
	mov (28,sp),d0
	jmp .L75
.L96:
	mov (44,sp),d3
	add d3,d2
	jmp .L74
.L95:
	mov (40,sp),d0
	mov (64,sp),a1
	add -2,a1
.L79:
	cmp d0,d1
	beq .L97
	mov d0,d2
	asl2 d2
	mov (36,sp),a0
	add d2,a0
	mov (a0),d3
	asl 6,d3
	mov 1,a0
	add d0,a0
	cmp a0,d1
	bhi .L83
	mov (52,sp),d2
	asl d2,d0
	mov (12,a3),d2
	sub d0,d2
	jmp .L80
.L83:
	mov (48,sp),d2
.L80:
	mov a0,a2
	add a2,a2
	add a1,a2
	mov (68,sp),d0
	mul d0,d2
	clr d0
	mov d0,mdr
	divu d2,d3
	movhu d3,(a2)
	mov a0,d0
	jmp .L79
.L97:
	mov (32,sp),d2
	inc d2
	mov d2,(32,sp)
	jmp .L70
.L50:
	ret [d2,d3,a2,a3],120
	.size	_part, .-_part
	.type	_share_out, @function
_share_out:
	movm [d2,d3,a2,a3],(sp)
	add -56,sp
	mov d0,(76,sp)
	mov d1,(80,sp)
	mov (_FX+52),d3
	mov d3,(36,sp)
	clr d0
	mov d0,(40,sp)
	mov d0,(44,sp)
	mov d0,(48,sp)
	mov d0,(52,sp)
	mov (76,sp),d3
	mov d3,(_FX+48)
	mov (84,sp),a0
	cmp d0,a0
	beq .L99
	call _fw_flush,[],0
.L99:
	mov 0,a3
	mov a3,d2
.L111:
	mov (80,sp),a1
	cmp a1,d2
	bcc .L112
	cmp 0,a3
	bne .L112
	mov (84,sp),d3
	cmp a3,d3
	bne .L152
.L106:
	mov (36,sp),a0
	mov a0,(16,sp)
	clr d0
	mov d0,(12,sp)
	mov d2,d1
	mov (76,sp),d0
	call _part,[],0
	mov (_FX+64),d0
	inc d0
	mov d0,(_FX+64)
	inc d2
.L109:
	call _pause,[],0
	mov d0,a3
	jmp .L111
.L152:
	mov sp,a0
	add 40,a0
	mov a3,a2
.L108:
	mov (a0),d1
	cmp 0,d1
	beq .L100
	mov 28,d0
	mov a2,d3
	mul d3,d0
	mov d0,a1
	mov (_FX+92,a1),d3
	cmp d3,d1
	bne .L103
	mov (_FX+88,a1),d0
	cmp d0,d1
	beq .L103
	clr d0
	mov d0,(a0)
	mov (_FX+60),d0
	inc d0
	mov d0,(_FX+60)
.L100:
	mov 28,d1
	mov a2,d0
	mul d0,d1
	mov _FX+68,d3
	add d1,d3
	mov d3,(20,sp)
	clr d0
	mov d1,a1
	mov d0,(_FX+68,a1)
	mov d2,(_FX+76,a1)
	mov (36,sp),d3
	mov d3,(_FX+80,a1)
	mov d0,(_FX+72,a1)
	mov (_FX+56),a1
	mov 1,d1
	add a1,d1
	cmp -1,a1
	beq .L128
	mov d1,a1
	jmp .L104
.L128:
	mov (84,sp),a1
	mov a1,d1
.L104:
	mov a1,(_FX+56)
	mov 28,d3
	mov a2,d0
	mul d0,d3
	mov d3,(32,sp)
	mov d3,a1
	mov d1,(_FX+68,a1)
	mov (_FX+68,a1),d1
	mov a2,d1
	and 1,d1
	inc d1
	mov (20,sp),d0
	mov a0,(28,sp)
	call _fw_post,[],0
	mov (28,sp),a0
	cmp 0,d0
	beq .L105
	clr d0
	mov (32,sp),a0
	mov d0,(_FX+68,a0)
	mov a3,(84,sp)
	jmp .L106
.L105:
	mov (_FX+56),d0
	mov d0,(a0)
	inc d2
.L103:
	inc a2
	cmp 4,a2
	beq .L107
	inc4 a0
	mov (80,sp),a1
	cmp a1,d2
	bcs .L108
	jmp .L109
.L107:
	mov (80,sp),d3
	cmp d3,d2
	bcc .L109
	jmp .L106
.L112:
	mov 0,a0
.L125:
	mov sp,a2
	add 40,a2
	clr d2
.L124:
	mov (a2),d3
	cmp 0,d3
	beq .L114
	mov 28,d0
	mul d2,d0
	mov d0,a1
	mov (_FX+84,a1),d1
	cmp d1,d3
	beq .L115
	mov d3,(_FX+72,a1)
	mov (_FX+72,a1),d0
.L115:
	mov 28,d0
	mul d2,d0
	mov d0,(32,sp)
	mov d0,a1
	mov (_FX+84,a1),d0
	cmp d0,d3
	bne .L116
	cmp 0,a0
	beq .L114
	mov (-1735393164),d1
	mov d1,(20,sp)
.L118:
	mov (32,sp),a1
	mov (_FX+92,a1),d0
	cmp d0,d3
	beq .L121
	cmp 0,a3
	beq .L119
	mov (_FX+52),d0
	mov (36,sp),a1
	cmp a1,d0
	bne .L120
	inc d0
	mov d0,(_FX+52)
	mov (-1735393164),d1
	mov d1,(20,sp)
.L120:
	mov (-1735393164),a1
	mov (20,sp),d0
	sub a1,d0
	asl2 d0
	lsr 2,d0
	cmp 1000000,d0
	bhi .L121
.L119:
	mov a0,(28,sp)
	call _pause,[],0
	mov a3,d1
	or d0,d1
	mov d1,a3
	mov (28,sp),a0
	jmp .L118
.L121:
	mov 28,d0
	mul d2,d0
	mov d0,a1
	mov (_FX+92,a1),d1
	cmp d1,d3
	bne .L123
	mov (_FX+88,a1),d0
	cmp d0,d3
	beq .L116
.L123:
	clr d0
	mov d0,(a2)
	mov (_FX+60),d0
	inc d0
	mov d0,(_FX+60)
	jmp .L114
.L116:
	clr d0
	mov d0,(a2)
	cmp d0,a3
	bne .L114
	mov 28,d0
	mul d2,d0
	mov d0,a1
	mov (_FX+76,a1),d1
	mov (36,sp),d3
	mov d3,(16,sp)
	mov a3,(12,sp)
	mov (76,sp),d0
	mov a0,(28,sp)
	call _part,[],0
	mov (_FX+64),d0
	inc d0
	mov d0,(_FX+64)
	call _pause,[],0
	mov d0,a3
	mov (28,sp),a0
.L114:
	inc d2
	inc4 a2
	cmp 4,d2
	bne .L124
	cmp 1,a0
	beq .L153
	mov 1,a0
	jmp .L125
.L153:
	cmp 0,a3
	beq .L98
	mov (_FX+52),d0
	mov (36,sp),a0
	cmp a0,d0
	bne .L98
	inc d0
	mov d0,(_FX+52)
.L98:
	mov a3,d0
	ret [d2,d3,a2,a3],72
	.size	_share_out, .-_share_out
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
	bne .L154
	mov (_FX),d0
	inc d0
	mov d0,(_FX)
	mov (188,a0),a1
	mov a1,(24,sp)
	movhu (272,a0),d0
	cmp 1,d0
	bne .L156
	movbu (223,a0),d0
	cmp 1,d0
	beq .L156
	cmp 0,a1
	beq .L156
	movbu (19175,a1),d3
	cmp 0,d3
	beq .L158
	mov (-1610219620),d0
	cmp 808595781,d0
	bne .L158
	movbu (-1610219644),d0
	cmp 1,d0
	bne .L158
	movbu (-1610219641),d0
	cmp d0,d3
	bhi .L158
	mov (-1610219648),d0
	cmp 0,d0
	beq .L158
	mov (-1610219648),d1
	mov d3,d0
	asl 6,d0
	mov d1,a0
	add d0,a0
	mov a0,(20,sp)
	mov (-1581937984),d0
	cmp 1279541571,d0
	bne .L160
	mov (-1581937980),d0
	cmp 827543109,d0
	beq .L161
.L160:
	clr d0
	mov d0,(16,sp)
	jmp .L162
.L161:
	mov (-1581937960),d0
	mov d0,(16,sp)
	mov (-1581937956),d0
.L162:
	mov sp,a2
	add 32,a2
	mov (16,sp),d2
	mov 0,a0
.L163:
	mov d2,d1
	lsr 8,d1
	xor d2,d1
	not d1
	btst 255,d1
	bne .L164
	cmp 0,a0
	bne .L165
	extbu d2
	jmp .L166
.L165:
	cmp 1,a0
	beq .L224
	lsr 4,d2
.L224:
	and 15,d2
.L166:
	cmp 4,d2
	bhi .L164
	mov d2,(a2)
	cmp 0,d2
	bne .L168
.L164:
	mov (20,sp),a1
	movbu (24,a1),d2
	movbu (28,a1),d1
	movbu d1,(31,sp)
	movbu (47,a1),d1
	cmp 0,a0
	bne .L169
	extbu d2
	cmp 5,d2
	bhi .L170
	cmp 3,d2
	bls .L171
	mov 3,d2
.L171:
	inc d2
	jmp .L172
.L169:
	mov d1,d2
	extbu d2
	mov d2,a3
	cmp 4,d2
	bls .L173
	mov 0,a3
.L173:
	cmp 2,a0
	bne .L174
	mov a3,d2
	cmp 0,a3
	bne .L172
	jmp .L170
.L174:
	mov (20,sp),a1
	movbu (29,a1),d2
	mov -1,a1
	add d2,a1
	cmp 4,a1
	bls .L176
.L170:
	mov 1,d2
	jmp .L172
.L176:
	movbu (31,sp),d2
	cmp 2,d2
	beq .L177
	cmp 1,d2
	bne .L170
	cmp 0,a3
	beq .L172
.L177:
	mov a1,d2
	lsr 1,d2
	add 2,d2
.L172:
	mov d2,(a2)
.L168:
	inc a0
	cmp 3,a0
	beq .L227
	inc4 a2
	mov (16,sp),d2
	lsr 16,d2
	jmp .L163
.L227:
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
	beq .L179
	movhu (4,a3),d3
	cmp 4,d3
	bne .L180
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
	bne .L180
	movbu (65,a1),d3
	extbu d3
	movbu (70,a1),d1
	cmp d1,d3
	bne .L180
	movbu (66,a1),d3
	extbu d3
	movbu (68,a1),d1
	cmp d1,d3
	bne .L180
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
	bne .L180
.L179:
	mov 0,a1
	jmp .L181
.L180:
	mov (40,sp),a1
.L181:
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
	bne .L198
	mov d0,d1
	and 7,d1
	mov d1,a3
	cmp 4,d1
	bls .L182
.L198:
	mov 0,a3
.L182:
	mov (20,sp),a0
	movbu (28,a0),d3
	movbu (29,a0),d1
	cmp 3,a3
	beq .L199
	cmp 4,a3
	beq .L200
	cmp 0,a3
	beq .L184
	cmp 2,a3
	bne .L201
	mov 768,d1
	jmp .L183
.L184:
	extbu d1
	add -1,d1
	cmp 4,d1
	bhi .L201
	extbu d3
	cmp 1,d3
	bne .L186
	add d1,d1
	mov d1,a0
	movhu (_bloom,a0),d1
	jmp .L183
.L186:
	cmp 3,d3
	bne .L201
	add d1,d1
	mov d1,a0
	movhu (_clarity,a0),d1
	jmp .L183
.L199:
	mov 563,d1
	jmp .L183
.L200:
	mov 1260,d1
	jmp .L183
.L201:
	clr d1
.L183:
	mov d1,(_FX+32)
	cmp a1,a2
	bne .L202
	lsr 21,d0
	and 15,d0
	cmp 10,d0
	bls .L188
.L202:
	clr d0
.L188:
	mov d0,(_FX+36)
	mov (12,sp),d2
	mov (16,sp),d3
	or d3,d2
	or d2,d1
	or d1,d0
	beq .L158
	mov (24,sp),a0
	movbu (18475,a0),d0
	cmp 2,d0
	bne .L189
	mov 33681,d0
	call _fw_prop,[],0
	cmp 0,d0
	bne .L190
	mov 34289,d0
	call _fw_prop,[],0
	cmp 0,d0
	bne .L190
	mov 38593,d0
	call _fw_prop,[],0
	cmp 0,d0
	bne .L190
	mov 38626,d0
	call _fw_prop,[],0
	cmp 0,d0
	bne .L190
	movhu (1633568032),d0
	cmp 1,d0
	bne .L190
	movhu (-1581076408),d0
	cmp 1,d0
	bne .L191
	movhu (-1581076404),d0
	btst 2,d0
	beq .L192
.L191:
	mov 5,d0
	jmp .L225
.L192:
	mov (-1581086964),d1
	mov (-1581086904),d0
	movhu (-1581076404),d2
	btst 1,d2
	beq .L193
	not d0
	and d0,d1
	jmp .L194
.L193:
	and d1,d0
	bne .L195
.L194:
	mov -1,d0
	add d1,d0
	and d1,d0
	beq .L196
.L195:
	mov 6,d0
	jmp .L225
.L196:
	mov 10,d0
	movbu d0,(_FX+14)
	mov (64,sp),a1
	mov a1,(_FX+4)
	jmp .L154
.L190:
	mov 4,d0
	jmp .L225
.L189:
	mov 3,d0
	jmp .L225
.L158:
	mov 1,d0
	jmp .L225
.L156:
	mov 2,d0
.L225:
	movbu d0,(_FX+14)
.L154:
	ret [d2,d3,a2,a3],60
	.size	_fx_exec, .-_fx_exec
	.global _fx_route
	.type	_fx_route, @function
_fx_route:
	mov (_FX+4),a0
	cmp d0,a0
	bne .L229
	cmp 0,a0
	beq .L230
	movhu (68,a0),d0
	cmp 4097,d0
	bne .L229
	movbu (223,a0),d0
	cmp 1,d0
	beq .L229
	movbu (_FX+12),d0
	cmp 0,d0
	bne .L231
	movhu (-1581076408),d0
	cmp 1,d0
	bne .L232
	movhu (-1581076404),d1
	btst 2,d1
	bne .L232
	movbu d0,(_FX+12)
.L231:
	mov 1,d0
	rets
.L232:
	clr d0
	mov d0,(_FX+4)
	mov 7,d0
	movbu d0,(_FX+14)
.L229:
	clr d0
.L230:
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
	bne .L241
	mov 1,d3
	mov d3,(36,sp)
.L241:
	mov (144,sp),a1
	add 2097664,a1
	mov a1,(52,sp)
	mov (144,sp),a2
	add 2228736,a2
	mov a2,(48,sp)
	mov a1,a0
	mov -1640531535,d1
.L242:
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
	bne .L242
	clr d3
	mov d3,(32,sp)
.L243:
	mov (32,sp),d0
	asl 14,d0
	mov (144,sp),d2
	add d2,d0
	clr d3
	add 2097664,d0
	mov d0,(56,sp)
.L249:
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
.L248:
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
	bne .L248
	inc d3
	cmp d0,d3
	bne .L249
	clr d1
.L250:
	mov (148,sp),d3
	cmp 1,d3
	beq .L275
	cmp 2,d3
	bne .L276
	mov 18,d0
	jmp .L251
.L275:
	mov 10,d0
	jmp .L251
.L276:
	mov 30,d0
.L251:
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
	bne .L250
	mov (32,sp),d3
	asl 16,d3
	mov d3,a3
	clr d2
.L257:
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
.L256:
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
	bge .L252
	mov -15477,d0
	jmp .L253
.L252:
	cmp 15477,d0
	ble .L253
	mov 15477,d0
.L253:
	mov d3,d1
	and 1,d1
	mov d1,(44,sp)
	mov 0,a0
.L255:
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
	beq .L254
	mov (20,sp),d1
	asl 16,d1
	mov d1,a2
	mov (a1),d1
	add a2,d1
	mov d1,(20,sp)
.L254:
	mov (20,sp),d1
	mov d1,(a1)
	inc a0
	add 256,a1
	cmp 8,a0
	bne .L255
	inc d3
	cmp 128,d3
	bne .L256
	add 512,a3
	cmp d3,d2
	bne .L257
	call _pause,[],0
	mov (32,sp),d3
	inc d3
	mov d3,(32,sp)
	cmp 8,d3
	beq .L277
	asl 14,d3
	mov d3,a3
	clr d0
.L259:
	cmp 3,d0
	bls .L283
	mov 4,a1
	jmp .L246
.L283:
	mov d2,a1
.L246:
	mov d0,d1
	asl 7,d1
	mov (52,sp),a0
	add d1,a0
	clr d1
.L244:
	mov a0,a2
	add a3,a2
	movbu (a0),d3
	movbu d3,(a2)
	inc d1
	inc a0
	cmp a1,d1
	bne .L244
	inc d0
	cmp 128,d0
	bne .L259
	jmp .L243
.L277:
	clr d1
	mov 10,a3
.L258:
	cmp 150,d1
	ble .L260
	mov -150,d0
	add d1,d0
	mov -18,d2
	ext d0
	div d2,d0
	add 7,d0
	jmp .L261
.L260:
	cmp 39,d1
	bgt .L262
	mov d1,d0
	clr d2
	mov d2,mdr
	mov a3,d2
	divu d2,d0
	add 3,d0
	mov d1,a0
	jmp .L264
.L262:
	cmp 127,d1
	ble .L278
	mov 7,d0
.L261:
	mov 255,a0
	sub d1,a0
	jmp .L264
.L278:
	mov d1,a0
	mov 7,d0
.L264:
	mov (148,sp),d3
	cmp 1,d3
	beq .L279
	cmp 2,d3
	bne .L280
	mov 18,d2
	jmp .L265
.L279:
	mov a3,d2
	jmp .L265
.L280:
	mov 30,d2
.L265:
	mul d0,d2
	mov 3,a2
	add a2,d2
	clr d3
	mov d3,mdr
	mov 7,d3
	divu d3,d2
	cmp d2,a0
	bge .L299
	add -1,d0
	jmp .L264
.L299:
	mov d1,a0
	add a0,a0
	mov (144,sp),a1
	add a1,a0
	asl 8,d0
	movhu d0,(2097152,a0)
	inc d1
	cmp 256,d1
	bne .L258
	mov (136,sp),d2
	asl 7,d2
	mov d2,(48,sp)
	mov 0,a2
	mov a2,(32,sp)
	add 2097152,a1
	mov a1,(40,sp)
.L267:
	mov (32,sp),a1
	mov (64,sp),d3
	cmp d3,a1
	bcc .L240
	call _pause,[],0
	mov d0,a3
	cmp 0,d0
	bne .L240
	mov (64,sp),a1
	mov (32,sp),d3
	sub d3,a1
	cmp 128,a1
	bls .L269
	mov 128,a1
.L269:
	mov (132,sp),a0
.L270:
	mov (60,sp),d2
	cmp d2,a3
	bcc .L300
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
	bls .L271
	mov 64,d2
.L271:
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
.L272:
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
	bne .L272
	add 64,a3
	add 256,a0
	jmp .L270
.L300:
	mov (32,sp),d3
	add 128,d3
	mov d3,(32,sp)
	mov (48,sp),d2
	add d2,a2
	jmp .L267
.L240:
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
.L302:
	mov (20,sp),d3
	cmp d3,d0
	beq .L355
	mov (104,sp),a0
	mov (20,sp),d2
	add d2,a0
	movbu d1,(a0)
	inc d2
	mov d2,(20,sp)
	jmp .L302
.L355:
	mov (96,sp),d2
	asl2 d2
	mov d2,(28,sp)
	mov (96,sp),d0
	add d0,d0
	mov (92,sp),d3
	add d0,d3
	mov 2,a3
.L304:
	mov (44,sp),d2
	cmp d2,a3
	bcc .L356
	mov a3,d0
	extbu d0
	cmp 2,d0
	bne .L305
	call _pause,[],0
	cmp 0,d0
	bne .L306
.L305:
	mov a3,d0
	lsr 6,d0
	mov (24,sp),d2
	mul d2,d0
	mov (104,sp),a1
	add d0,a1
	clr d1
.L307:
	mov (32,sp),d2
	cmp d2,d1
	bcc .L357
	movbu (a1),d0
	mov d1,d2
	asl2 d2
	mov d3,a2
	add d2,a2
	mov (32,sp),a0
	sub d1,a0
	cmp 32,a0
	bls .L308
	mov 32,a0
.L308:
	mov d1,d2
	add a0,d2
	asl2 d2
	add d3,d2
	mov d2,(36,sp)
.L309:
	mov (36,sp),a0
	cmp a2,a0
	beq .L311
	cmp 247,d0
	bhi .L311
	movbu (a2),d2
	mov d2,a0
	add -224,a0
	cmp 0,a0
	ble .L310
	mov a0,d2
	asr 2,d2
	add d2,d0
.L310:
	inc4 a2
	jmp .L309
.L311:
	cmp 248,d0
	bls .L313
	mov 248,d0
.L313:
	movbu d0,(a1)
	add 32,d1
	inc a1
	jmp .L307
.L357:
	inc4 a3
	mov (28,sp),d1
	add d1,d3
	jmp .L304
.L356:
	mov (104,sp),a2
	mov a2,d3
	clr d2
	mov 1,a3
.L316:
	mov (40,sp),d1
	cmp d1,d2
	beq .L358
	mov a3,(12,sp)
	mov (24,sp),d1
	mov d3,d0
	call _spread,[],0
	inc d2
	mov (24,sp),d0
	add d0,d3
	jmp .L316
.L358:
	clr d2
.L318:
	mov (24,sp),d3
	cmp d3,d2
	beq .L359
	mov (24,sp),d3
	mov d3,(12,sp)
	mov (40,sp),d1
	mov (104,sp),d0
	add d2,d0
	call _spread,[],0
	inc d2
	jmp .L318
.L359:
	mov (104,sp),d1
	mov (20,sp),d2
	add d2,d1
	mov 0,a3
.L320:
	cmp a2,d1
	beq .L360
	movbu (a2),d0
	mov 21,d2
	mul d2,d0
	mov d0,d2
	asr 3,d2
	cmp 2047,d0
	bls .L321
	mov 255,d2
.L321:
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
	bhi .L322
	mov 0,a0
.L322:
	add a0,a3
	inc a2
	jmp .L320
.L360:
	mov 3,d1
	mov a3,d0
	mul d1,d0
	mov (20,sp),d2
	cmp d2,d0
	bls .L324
.L306:
	mov 0,a3
	jmp .L301
.L324:
	cmp 0,a3
	beq .L301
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
.L327:
	mov (44,sp),d2
	cmp d2,a2
	beq .L301
	cmp 31,a2
	bls .L338
	mov -32,d1
	add a2,d1
	mov d1,d0
	lsr 6,d0
	and 63,d1
	mov d1,(20,sp)
	jmp .L328
.L338:
	clr d0
	mov d0,(20,sp)
.L328:
	mov (24,sp),d1
	mul d0,d1
	mov (104,sp),a0
	add d1,a0
	mov a0,(28,sp)
	inc d0
	mov (40,sp),d2
	cmp d2,d0
	bcc .L339
	mov (24,sp),d3
	add d3,a0
	jmp .L353
.L339:
	mov (28,sp),a0
.L353:
	mov a0,(36,sp)
	mov (28,sp),a0
	movbu (a0),d2
	mov (36,sp),a0
	movbu (a0),d3
	mov a2,d0
	btst 63,d0
	bne .L330
	call _pause,[],0
	cmp 0,d0
	bne .L301
.L330:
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
.L336:
	mov (24,sp),d3
	cmp d2,d3
	bls .L340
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
	jmp .L331
.L340:
	mov d0,(16,sp)
.L331:
	cmp 0,d2
	beq .L341
	mov d2,d1
	asl 5,d1
	mov -16,a0
	add d1,a0
	jmp .L332
.L341:
	mov d2,a0
.L332:
	mov (16,sp),d1
	or d0,d1
	beq .L333
	mov d2,d1
	asl 5,d1
	add 16,d1
	mov (32,sp),d3
	cmp d3,d1
	bls .L334
	mov d3,d1
.L334:
	cmp d1,a0
	bcc .L333
	mov (16,sp),a1
	sub d0,a1
	mov a1,d3
	add d3,d3
	mov d3,(56,sp)
	asl 6,d0
	cmp 0,d2
	bne .L342
	mov a1,d3
	asl 5,d3
	mov d3,a1
	jmp .L335
.L342:
	mov 0,a1
.L335:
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
.L333:
	inc d2
	mov (24,sp),d3
	cmp d2,d3
	bcs .L361
	mov (16,sp),d0
	jmp .L336
.L361:
	inc a2
	mov (92,sp),d3
	mov (96,sp),d2
	add d2,d3
	mov d3,(92,sp)
	jmp .L327
.L301:
	mov a3,d0
	ret [d2,d3,a2,a3],88
	.size	_fx_halo, .-_fx_halo
	.global _fx_help
	.type	_fx_help, @function
_fx_help:
	movm [d2,d3,a2],(sp)
	add -20,sp
	mov d0,a2
	mov (a2),d0
	mov (32848),d3
	cmp 0,d0
	beq .L362
	mov (16,a2),d1
	cmp d0,d1
	beq .L362
	mov -1,d1
	add d3,d1
	cmp 1,d1
	bhi .L362
	mov d0,(16,a2)
	mov (16,a2),d1
	mov (4,a2),d1
	cmp d0,d1
	beq .L364
	mov (a2),d2
	cmp d0,d2
	beq .L365
.L364:
	mov d0,(20,a2)
	mov d0,(24,a2)
	jmp .L362
.L365:
	call _fw_flush,[],0
	mov (8,a2),d1
	mov (12,a2),d0
	mov d0,(16,sp)
	mov d3,(12,sp)
	mov (_FX+48),d0
	call _part,[],0
	call _fw_flush,[],0
	mov 1,d0
	call _fw_sleep,[],0
	mov d2,(24,a2)
.L362:
	ret [d2,d3,a2],32
	.size	_fx_help, .-_fx_help
	.global _fx_soft
	.type	_fx_soft, @function
_fx_soft:
	movm [d2,d3,a2,a3],(sp)
	add -96,sp
	mov d0,(116,sp)
	mov d1,(120,sp)
	mov (128,sp),a2
	movhu (124,sp),d0
	mov d0,d2
	lsr 1,d2
	cmp 2400,d0
	bhi .L397
	cmp 1200,d0
	bls .L398
	mov 4,d3
	jmp .L405
.L397:
	mov 5,d3
	jmp .L405
.L398:
	mov 3,d3
.L405:
	mov d3,(48,sp)
	mov (48,sp),a1
	add -1,a1
	mov 2,d0
	mov a1,d1
	asl d1,d0
	cmp d2,d0
	bhi .L370
	mov 38272,d3
	add a2,d3
	mov d3,(52,sp)
	mov (124,sp),d1
	lsr 16,d1
	mov d1,(32,sp)
	mov 1,a3
	mov a3,d3
	mov a1,d1
	asl d1,d3
	mov d3,(60,sp)
	mov -1,a0
	add d2,a0
	add a0,d3
	lsr d1,d3
	mov d3,(36,sp)
	mov (32,sp),a0
	add -1,a0
	mov a0,(72,sp)
	add a0,d0
	mov (48,sp),d3
	lsr d3,d0
	mov d0,(40,sp)
	mov (116,sp),d0
	mov (120,sp),d1
	or d1,d0
	mov a3,(68,sp)
	btst 63,d0
	beq .L373
	clr d3
	mov d3,(68,sp)
.L373:
	mov 38144,d3
	add a2,d3
	mov d3,(64,sp)
	mov 37888,a0
	add a2,a0
	mov 512,d0
.L374:
	mov d0,d3
	lsr 10,d3
	mov a0,a3
	add a3,a3
	sub a2,a3
	movhu d3,(-38912,a3)
	movbu d3,(a0)
	mov (132,sp),d1
	add d1,d0
	inc a0
	mov (64,sp),d3
	cmp a0,d3
	bne .L374
	mov -128,d3
.L377:
	mov a2,a0
	add d3,a0
	cmp 255,d3
	ble .L375
	mov 255,d0
	jmp .L376
.L375:
	mov d3,d0
	not d0
	asr 31,d0
	and d3,d0
.L376:
	movbu d0,(37504,a0)
	inc d3
	cmp 384,d3
	bne .L377
	mov 37504,a0
	add a2,a0
	clr d0
	mov d0,(38144,a2)
	mov (116,sp),d0
	mov d0,(38148,a2)
	mov (120,sp),d1
	mov d1,(38152,a2)
	mov d2,(38156,a2)
	mov (32,sp),d3
	mov d3,(38160,a2)
	mov (48,sp),d3
	mov d3,(38164,a2)
	mov (36,sp),d3
	mov d3,(38168,a2)
	mov (40,sp),d3
	mov d3,(38172,a2)
	mov 1024,d0
	mov (132,sp),d1
	sub d1,d0
	mov d0,(38180,a2)
	mov (52,sp),d3
	mov d3,(38208,a2)
	mov a2,(38212,a2)
	mov (60,sp),d0
	lsr 1,d0
	sub d0,d2
	mov a1,d1
	lsr d1,d2
	mov d2,(38188,a2)
	mov 4,d1
	mov a1,d3
	asl d3,d1
	mov d1,(38192,a2)
	mov (48,sp),d1
	add -2,d1
	mov d1,(38196,a2)
	mov (132,sp),d1
	cmp 1023,d1
	bgt .L378
	mov 37888,d1
	jmp .L406
.L378:
	mov 36864,d1
.L406:
	add a2,d1
	mov d1,(38200,a2)
	mov a0,(38204,a2)
	mov a1,d3
	asl d3,d2
	add d0,d2
	mov d2,(38176,a2)
	clr d0
	mov d0,(_FX+64)
	mov d0,(_FX+60)
	call _fw_flush,[],0
	mov (40,sp),d1
	add 7,d1
	mov (68,sp),a0
	mov a0,(12,sp)
	lsr 3,d1
	mov (64,sp),d0
	call _share_out,[],0
	mov d0,a3
	cmp 0,d0
	bne .L370
	mov (38180,a2),d0
	cmp a3,d0
	bgt .L380
	mov (36,sp),a0
	add a0,a0
	mov 38272,a1
	add a2,a1
	mov a1,(32,sp)
	mov a1,d3
	mov a3,d2
	mov 1,a1
	jmp .L381
.L380:
	mov (36,sp),d0
	mov (40,sp),d2
	mul d2,d0
	add d0,d0
	mov (52,sp),d3
	add d3,d0
	add 3,d0
	mov d0,d3
	lsr 2,d3
	asl2 d3
	mov a3,d2
	mov a3,(32,sp)
	mov 4096,d0
	add d3,d0
	mov d0,(44,sp)
	mov 8192,a0
	add d3,a0
	mov a0,(52,sp)
.L382:
	mov (40,sp),d0
	mov (32,sp),d1
	cmp d1,d0
	bne .L384
	mov (36,sp),d2
	asl2 d2
	mov d2,(56,sp)
	asl2 d0
	mov d0,a0
	add d3,a0
	mov a0,(84,sp)
	mov (36,sp),a1
	add a1,a1
	mov a1,(80,sp)
	add 4096,d0
	add d3,d0
	mov d0,(76,sp)
	mov a3,(40,sp)
	mov 8192,d2
	add d3,d2
	mov d2,(88,sp)
	mov 38272,a0
	add a2,a0
	mov a0,(92,sp)
	jmp .L385
.L384:
	mov d2,a0
	add a0,a0
	add a2,a0
	mov a3,d0
.L386:
	mov (36,sp),d1
	cmp d0,d1
	beq .L408
	mov d0,a1
	add a1,a1
	add a0,a1
	movhu (38272,a1),d1
	mov d1,(56,sp)
	mov d0,d1
	asl2 d1
	mov d3,a1
	add d1,a1
	mov (56,sp),d1
	mul d1,d1
	mov d1,(a1)
	inc d0
	jmp .L386
.L408:
	mov d1,(12,sp)
	mov (44,sp),d1
	mov d3,d0
	call _box,[],0
	mov (36,sp),d0
	mov d0,(12,sp)
	mov d3,d1
	mov (44,sp),d0
	call _box,[],0
	mov d2,d0
	asl2 d0
	mov (36,sp),d1
	mov d1,(12,sp)
	mov (52,sp),d1
	add d0,d1
	mov d3,d0
	call _box,[],0
	mov (32,sp),d0
	inc d0
	mov d0,(32,sp)
	mov (36,sp),d1
	add d1,d2
	jmp .L382
.L410:
	mov (40,sp),d2
	inc d2
	mov d2,(40,sp)
.L385:
	mov (36,sp),d2
	mov (40,sp),d0
	cmp d0,d2
	beq .L392
	asl2 d0
	mov (88,sp),a1
	add d0,a1
	mov d3,a0
.L393:
	mov (84,sp),d2
	cmp d2,a0
	beq .L409
	mov (a1),d0
	mov d0,(a0)
	mov (56,sp),d2
	add d2,a1
	inc4 a0
	jmp .L393
.L409:
	mov 4096,d2
	mov (32,sp),d0
	mov d0,(12,sp)
	mov d2,d1
	add d3,d1
	mov d3,d0
	call _box,[],0
	mov (32,sp),d1
	mov d1,(12,sp)
	mov d3,d1
	mov d2,d0
	add d3,d0
	call _box,[],0
	mov (32,sp),d0
	mov d0,(12,sp)
	mov d2,d1
	add d3,d1
	mov d3,d0
	call _box,[],0
	mov (40,sp),a1
	add a1,a1
	mov (92,sp),a0
	add a1,a0
	mov a0,(20,sp)
	mov d3,a0
	add d2,a0
.L388:
	mov (76,sp),a1
	cmp a0,a1
	beq .L410
	mov (a0),a1
	mov a1,(52,sp)
	mov a3,d0
	mov 15,d1
	mov d1,(16,sp)
	mov 268435456,d1
.L390:
	mov d0,d2
	add d1,d2
	mov d2,(44,sp)
	mov (52,sp),a1
	cmp a1,d2
	bhi .L389
	sub d2,a1
	mov a1,(52,sp)
	mov d2,d0
	add d1,d0
.L389:
	lsr 1,d0
	lsr 2,d1
	mov (16,sp),d2
	add -1,d2
	mov d2,(16,sp)
	bne .L390
	mov (20,sp),a1
	movhu d0,(a1)
	mov (80,sp),d2
	add d2,a1
	mov a1,(20,sp)
	inc4 a0
	jmp .L388
.L381:
	mov (40,sp),d1
	cmp d1,d2
	beq .L395
	mov a1,(12,sp)
	mov (36,sp),d1
	mov d3,d0
	mov a0,(28,sp)
	mov a1,(24,sp)
	call _smooth,[],0
	inc d2
	mov (28,sp),a0
	add a0,d3
	mov (24,sp),a1
	jmp .L381
.L395:
	mov (36,sp),d2
	cmp d2,a3
	beq .L392
	mov a3,d0
	add d0,d0
	mov (36,sp),d2
	mov d2,(12,sp)
	mov (40,sp),d1
	mov (32,sp),d3
	add d3,d0
	call _smooth,[],0
	inc a3
	jmp .L395
.L392:
	mov 1,d0
	mov d0,(38144,a2)
	mov 2,d0
	mov (48,sp),d3
	asl d3,d0
	mov (72,sp),d1
	add d0,d1
	mov (60,sp),d2
	add d2,d1
	mov d3,d0
	inc d0
	mov (68,sp),d3
	mov d3,(12,sp)
	lsr d0,d1
	mov (64,sp),d0
	call _share_out,[],0
	call _fw_flush,[],0
.L370:
	ret [d2,d3,a2,a3],112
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
	bls .L423
	mov -2147450880,d2
	jmp .L412
.L423:
	mov -2130738945,d2
.L412:
	and 65534,d3
	cmp a1,d3
	bls .L413
	mov a1,d3
.L413:
	cmp 5,d1
	bls .L424
	mov 6,a0
	jmp .L414
.L424:
	mov 1,a0
.L414:
	sub a0,d1
	add d1,d1
	mov d1,a0
	movhu (_width.0,a0),d1
	mul d3,d1
	lsr 16,d1
	cmp 0,d1
	bne .L415
	mov 1,d1
.L415:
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
.L416:
	cmp a1,a0
	beq .L426
	cmp a0,d1
	bls .L417
.L419:
	mov (sp),d3
	jmp .L418
.L417:
	mov (8,sp),d3
	cmp a0,d3
	bls .L419
	mov (12,sp),d3
	lsr 1,d3
.L418:
	mov (4,sp),a3
	add d0,a3
	asl2 d3
	add d0,d3
	mov d0,a2
.L420:
	cmp a2,d3
	beq .L427
	add -4,a3
	mov d2,(a3)
	mov d2,(a2)
	inc4 a2
	jmp .L420
.L427:
	inc a0
	mov (40,sp),d3
	add d3,d0
	jmp .L416
.L426:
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
	bne .L430
	cmp 0,a0
	beq .L430
	movbu (_FX+12),d0
	cmp 0,d0
	beq .L430
	clr d0
	mov d1,a1
	movhu d0,(a1)
	exthu d2
	cmp 0,d2
	beq .L432
	mov 8,d0
	movbu d0,(_FX+14)
	clr d2
	jmp .L430
.L432:
	mov (216,a0),a3
	cmp d2,a3
	beq .L433
	mov sp,a1
	add 32,a1
	mov a1,d1
	mov a0,d0
	call _fw_src_yc,[],0
	mov (32,sp),d0
	mov d0,(28,sp)
	cmp d0,a3
	bne .L433
	movhu (40,sp),d1
	cmp 770,d1
	bne .L433
	mov a3,d3
	and 3,d3
	mov (36,sp),d1
	or d1,d3
	cmp d2,d3
	bne .L433
	movhu (42,sp),d1
	mov d1,d0
	exthu d0
	cmp 8192,d0
	bhi .L433
	movhu (46,sp),d0
	mov d0,a1
	cmp 8192,d0
	bhi .L433
	movhu (44,sp),d0
	mov d0,a0
	exthu d0
	mov d0,a2
	cmp d2,d0
	beq .L433
	cmp d2,a1
	beq .L433
	mov a0,d0
	or d1,d0
	btst 1,d0
	bne .L433
	exthu d1
	cmp a2,d1
	bcs .L433
	mov a1,d0
	mul d0,d1
	add d1,d1
	cmp 31850496,d1
	bhi .L433
	mov a3,d1
	asl2 d1
	add d1,d1
	lsr 3,d1
	or 1610612736,d1
	cmp 1665043455,d1
	bls .L433
	add -2083145648,d1
	cmp 64338000,d1
	bls .L433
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
	beq .L435
	movhu (42,sp),d1
	mov d0,(20,sp)
	mov a3,(16,sp)
	mov a2,(12,sp)
	add d1,d1
	mov d2,d0
	call _fx_soft,[],0
	jmp .L435
.L433:
	mov 9,d0
	movbu d0,(_FX+14)
	jmp .L430
.L435:
	mov (_FX+20),d0
	cmp 0,d0
	beq .L436
	movhu (42,sp),d1
	mov (_FX+24),a0
	mov a0,(24,sp)
	mov d0,(20,sp)
	mov a3,(16,sp)
	mov a2,(12,sp)
	add d1,d1
	mov d2,d0
	call _fx_halo,[],0
.L436:
	mov d0,(_FX+28)
	mov (_FX+8),d0
	cmp 0,d0
	beq .L437
	mov (-1735393164),a0
	movhu (42,sp),d1
	mov a0,(24,sp)
	mov d0,(20,sp)
	mov a3,(16,sp)
	mov a2,(12,sp)
	add d1,d1
	mov d2,d0
	call _fx_grain,[],0
.L437:
	mov (_FX+36),d0
	cmp 0,d0
	beq .L438
	movhu (42,sp),d1
	mov d0,(16,sp)
	mov a2,(12,sp)
	add d1,d1
	mov d2,d0
	call _fx_border,[],0
.L438:
	call _fw_flush,[],0
	call _pause,[],0
	mov d0,d2
	clr d0
	mov d0,(_FX+40)
	cmp d0,d2
	beq .L439
	mov 11,d0
	movbu d0,(_FX+14)
	mov d3,d2
	jmp .L430
.L439:
	mov 1,d0
	mov (88,sp),a0
	movhu d0,(a0)
	movbu d0,(_FX+13)
	movbu d2,(_FX+14)
	mov (_FX+16),d0
	inc d0
	mov d0,(_FX+16)
.L430:
	mov d2,d0
	ret [d2,d3,a2,a3],80
	.size	_fx_face, .-_fx_face
	.global _fx_beauty
	.type	_fx_beauty, @function
_fx_beauty:
	mov (_FX+4),d1
	cmp d0,d1
	beq .L466
.L468:
	clr d0
	rets
.L466:
	cmp 0,d0
	beq .L467
	movbu (_FX+13),d1
	cmp 0,d1
	beq .L468
	clr d1
	movbu d1,(_FX+13)
	mov d0,a1
	mov (188,a1),a0
	mov 1,d0
	movhu d0,(6010,a0)
	mov 1,d0
.L467:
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
