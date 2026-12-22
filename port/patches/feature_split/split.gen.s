	.file	"split.c"
	.section .text
	.type	_valid, @function
_valid:
	mov d0,d1
	and 15,d1
	cmp 11,d1
	bhi .L5
	mov d0,d1
	asl 24,d1
	asr 28,d1
	cmp 0,d1
	beq .L5
	add 5,d1
	cmp 10,d1
	bls .L4
.L5:
	clr d0
.L4:
	rets
	.size	_valid, .-_valid
	.global _split_tone
	.type	_split_tone, @function
_split_tone:
	movm [d2,d3,a2,a3],(sp)
	add -72,sp
	mov d1,a3
	mov (a3),d1
	mov d1,(24,sp)
	mov (4,a3),d1
	mov (24,sp),d2
	cmp d2,d1
	bne .L7
	mov (8,a3),d3
	cmp d1,d3
	bne .L7
	cmp 0,d3
	beq .L7
	call _fw_look,[],0
	cmp 0,d0
	blt .L7
	movbu (-1610219642),d1
	cmp 4,d1
	bne .L7
	mov (-1610219648),a2
	movbu (-1610219641),d1
	asl 6,d1
	add d1,a2
	asl2 d0
	asl2 d0
	add d0,a2
	movbu (71,a2),d0
	call _valid,[],0
	mov d0,d2
	movbu (72,a2),d0
	call _valid,[],0
	asl 8,d0
	or d2,d0
	beq .L7
	mov (_ST+12),d1
	cmp d1,d0
	bne .L9
	mov (_ST+8),d1
	cmp d1,d3
	beq .L23
.L9:
	mov (_ST+1556),d1
	cmp d1,d0
	bne .L11
	mov (_ST+1552),d1
	mov (24,sp),a0
	cmp d1,a0
	beq .L24
.L11:
	mov (_ST),a1
	mov 1,d1
	mov d1,(28,sp)
	cmp 0,a1
	beq .L12
	clr d2
	mov d2,(28,sp)
.L12:
	mov (28,sp),a0
	mov a0,(20,sp)
	mov 1544,d1
	mov a0,d2
	mul d1,d2
	mov 0,a0
	mov d2,a2
	mov a0,(_ST+12,a2)
	mov d0,d2
	extbu d2
	mov d2,(32,sp)
	mov d0,d2
	lsr 8,d2
	mov d2,(40,sp)
	mov d0,d2
	and 15,d2
	mov 3,d3
	mul d3,d2
	add _wheel,d2
	mov d2,(56,sp)
	mov (40,sp),d2
	and 15,d2
	mov d2,(52,sp)
	cmp a0,a1
	beq .L14
	mov a0,d1
.L14:
	add _ST,d1
	mov d1,(60,sp)
	mov 0,a1
	mov (40,sp),d1
	asl 24,d1
	asr 28,d1
	mov d1,(68,sp)
.L22:
	mov (32,sp),d1
	cmp 0,d1
	beq .L25
	mov (56,sp),a0
	add a1,a0
	movbu (a0),d2
	extb d2
	asl 24,d1
	asr 28,d1
	mul d1,d2
	mov d2,(48,sp)
	clr d1
	mov d1,(44,sp)
	mov (40,sp),d2
	cmp d1,d2
	beq .L17
	jmp .L16
.L25:
	mov (32,sp),d1
	mov d1,(48,sp)
.L16:
	mov 3,d1
	mov (52,sp),d2
	mul d2,d1
	mov a1,a0
	add d1,a0
	movbu (_wheel,a0),d1
	extb d1
	mov (68,sp),d2
	mul d1,d2
	mov d2,(44,sp)
.L17:
	mov a1,d1
	asl 9,d1
	mov (60,sp),a0
	add d1,a0
	mov a0,(64,sp)
	clr d3
	mov d3,a2
.L21:
	mov (24,sp),a0
	add d3,a0
	movhu (a0),d2
	mov d2,d1
	exthu d1
	cmp 1023,d1
	bls .L18
	mov 1023,d2
.L18:
	exthu d2
	mov d2,(16,sp)
	mov 1023,d1
	sub d2,d1
	mov d1,(36,sp)
	mul d2,d1
	mov d1,d2
	asr 10,d2
	mov (36,sp),d1
	mul d1,d2
	asr 10,d2
	mov (48,sp),d1
	mul d2,d1
	mov d1,(12,sp)
	mov (16,sp),d1
	mul d1,d1
	asr 10,d1
	mov (36,sp),d2
	mul d2,d1
	asr 10,d1
	mov (44,sp),d2
	mul d2,d1
	mov d1,a0
	mov (12,sp),d1
	add a0,d1
	asr 8,d1
	mov (16,sp),d2
	add d2,d1
	cmp d1,a2
	bgt .L19
	mov d1,a2
	cmp 1023,d1
	ble .L19
	mov 1023,a2
.L19:
	mov (64,sp),a0
	add d3,a0
	mov a2,d1
	movhu d1,(16,a0)
	add 2,d3
	cmp 512,d3
	bne .L21
	inc a1
	cmp 3,a1
	bne .L22
	mov 1544,d1
	mov (28,sp),d2
	mul d2,d1
	mov (24,sp),a1
	mov d1,a0
	mov a1,(_ST+8,a0)
	mov d0,(_ST+12,a0)
	mov (_ST+4),d0
	inc d0
	mov d0,(_ST+4)
	jmp .L10
.L23:
	mov 0,a2
	mov a2,(20,sp)
	jmp .L10
.L24:
	mov 1,d0
	mov d0,(20,sp)
.L10:
	mov (20,sp),d1
	mov d1,(_ST)
	clr d0
	sub d1,d0
	and 1544,d0
	mov _ST+16,d1
	add d0,d1
	mov d1,(a3)
	mov _ST+528,d1
	add d0,d1
	mov d1,(4,a3)
	add _ST+1040,d0
	mov d0,(8,a3)
.L7:
	ret [d2,d3,a2,a3],88
	.size	_split_tone, .-_split_tone
	.section	.rodata
	.type	_wheel, @object
	.size	_wheel, 36
_wheel:
	.base64	"BwfH"
	.base64	"GvzR"
	.base64	"JfTf"
	.base64	"K+7u"
	.base64	"J+Yd"
	.base64	"Ee01"
	.base64	"9fs4"
	.base64	"3wkn"
	.base64	"1RIS"
	.base64	"0xj7"
	.base64	"3Bnc"
	.base64	"8xHJ"
	.ident	"GCC: (GNU) 16.2.0"
