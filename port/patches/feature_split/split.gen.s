	.file	"split.c"
	.section .text
	.type	_split_valid, @function
_split_valid:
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
	.size	_split_valid, .-_split_valid
	.type	_chosen, @function
_chosen:
	movm [d2],(sp)
	mov d0,d2
	mov (16,sp),a0
	cmp 1,d1
	bne .L8
.L10:
	clr d0
	jmp .L7
.L8:
	cmp 1,a0
	beq .L10
	asl 24,d0
	asr 28,d0
	cmp 1,d1
	bls .L11
	cmp 0,d0
	bge .L12
	not d0
	inc d0
	jmp .L13
.L12:
	bne .L13
	mov 3,d0
.L13:
	mov d1,a1
	movbu (_colors.0-2,a1),d2
	cmp 1,a0
	bls .L15
	jmp .L14
.L11:
	cmp 1,a0
	bls .L15
	cmp 0,d0
	beq .L15
	mov a0,d1
	add d1,d1
	cmp 0,d0
	bge .L14
	mov 3,d0
	sub d1,d0
	jmp .L15
.L14:
	add a0,a0
	mov -3,d0
	add a0,d0
.L15:
	asl2 d0
	asl2 d0
	extbu d0
	and 15,d2
	or d2,d0
.L7:
	retf [d2],4
	.size	_chosen, .-_chosen
	.global _split_tone
	.type	_split_tone, @function
_split_tone:
	movm [d2,d3,a2,a3],(sp)
	add -72,sp
	mov d0,a2
	mov d1,(96,sp)
	mov d1,a0
	mov (a0),a0
	mov a0,(24,sp)
	mov d1,a1
	mov (4,a1),d0
	cmp a0,d0
	bne .L26
	mov (8,a1),d0
	cmp a0,d0
	bne .L26
	cmp 0,a0
	beq .L26
	mov a2,d0
	call _fw_look,[],0
	cmp 0,d0
	blt .L26
	movbu (-1610219642),d1
	cmp 4,d1
	bne .L50
	mov (-1610219648),a1
	movbu (-1610219641),d1
	asl 6,d1
	add d1,a1
	asl2 d0
	asl2 d0
	add d0,a1
	movbu (71,a1),d0
	mov a1,(20,sp)
	call _split_valid,[],0
	mov d0,a3
	mov (20,sp),a1
	movbu (72,a1),d0
	call _split_valid,[],0
	mov d0,d3
	jmp .L28
.L50:
	clr d3
	mov d3,a3
.L28:
	mov (48,a2),d0
	cmp 9,d0
	beq .L30
	mov (-1581937984),d0
	cmp 1279541571,d0
	bne .L30
	mov (-1581937980),d0
	cmp 827543109,d0
	bne .L30
	mov (-1581937956),d2
	mov d2,d0
	lsr 25,d0
	mov d0,a1
	mov d2,d1
	and 33554431,d1
	mov d1,mdr
	lsr 7,d1
	mov mdr,d0
	lsr 14,d0
	xor d1,d0
	mov d0,d1
	mov mdr,d0
	xor d0,d1
	lsr 21,d0
	xor d1,d0
	and 127,d0
	mov d0,a2
	cmp d0,a1
	bne .L51
	mov d2,d1
	lsr 3,d1
	and 7,d1
	cmp 4,d1
	bls .L33
	clr d1
.L33:
	mov d2,d0
	lsr 6,d0
	and 7,d0
	cmp 4,d0
	bls .L32
	clr d0
	jmp .L32
.L51:
	clr d1
	mov d1,d0
.L32:
	mov d0,(12,sp)
	mov a3,d0
	mov a1,(20,sp)
	call _chosen,[],0
	mov d0,a3
	mov (20,sp),a1
	cmp a2,a1
	bne .L52
	mov d2,d1
	lsr 9,d1
	and 7,d1
	cmp 4,d1
	bls .L35
	clr d1
.L35:
	lsr 12,d2
	and 7,d2
	cmp 4,d2
	bls .L34
	clr d2
	jmp .L34
.L52:
	clr d1
	mov d1,d2
.L34:
	mov d2,(12,sp)
	mov d3,d0
	call _chosen,[],0
	mov d0,d3
.L30:
	asl 8,d3
	mov a3,d1
	or d3,d1
	mov d1,a0
	beq .L26
	mov (_ST+12),d0
	cmp d0,d1
	bne .L36
	mov (_ST+8),d0
	mov (24,sp),d2
	cmp d0,d2
	beq .L53
.L36:
	mov (_ST+1556),d0
	cmp d0,a0
	bne .L38
	mov (_ST+1552),d0
	mov (24,sp),a1
	cmp d0,a1
	beq .L54
.L38:
	mov (_ST),d2
	mov 1,d0
	mov d0,(32,sp)
	cmp 0,d2
	beq .L39
	clr d1
	mov d1,(32,sp)
.L39:
	mov (32,sp),a1
	mov a1,(28,sp)
	mov 1544,d0
	mov a1,d1
	mul d0,d1
	mov 0,a1
	mov d1,a2
	mov a1,(_ST+12,a2)
	mov a0,d1
	extbu d1
	mov d1,(36,sp)
	mov a0,d1
	lsr 8,d1
	mov d1,(40,sp)
	mov a0,d1
	and 15,d1
	mov 3,d3
	mul d3,d1
	add _wheel,d1
	mov d1,(52,sp)
	mov (40,sp),d1
	and 15,d1
	mov d1,(60,sp)
	cmp a1,d2
	beq .L41
	mov a1,d0
.L41:
	add _ST,d0
	mov d0,(56,sp)
	clr d3
	mov (40,sp),d0
	asl 24,d0
	asr 28,d0
	mov d0,(68,sp)
.L49:
	mov (36,sp),d2
	cmp 0,d2
	beq .L55
	mov (52,sp),a1
	add d3,a1
	movbu (a1),d1
	extb d1
	mov d2,d0
	asl 24,d0
	asr 28,d0
	mul d0,d1
	mov d1,(44,sp)
	clr d0
	mov d0,(48,sp)
	mov (40,sp),d1
	cmp d0,d1
	beq .L44
	jmp .L43
.L55:
	mov (36,sp),d2
	mov d2,(44,sp)
.L43:
	mov 3,d0
	mov (60,sp),d1
	mul d1,d0
	mov d3,a1
	add d0,a1
	movbu (_wheel,a1),d0
	extb d0
	mov (68,sp),d1
	mul d0,d1
	mov d1,(48,sp)
.L44:
	mov d3,d0
	asl 9,d0
	mov (56,sp),d2
	add d0,d2
	mov d2,(64,sp)
	mov 0,a1
	mov a1,a2
.L48:
	mov (24,sp),a3
	add a1,a3
	movhu (a3),d1
	mov d1,d0
	exthu d0
	cmp 1023,d0
	bls .L45
	mov 1023,d1
.L45:
	exthu d1
	mov 1023,a3
	sub d1,a3
	mov a3,d0
	mul d1,d0
	asr 10,d0
	mov a3,d2
	mul d2,d0
	asr 10,d0
	mov (44,sp),d2
	mul d0,d2
	mov d2,(16,sp)
	mov d1,d2
	mul d1,d2
	asr 10,d2
	mov a3,d0
	mul d0,d2
	asr 10,d2
	mov (48,sp),d0
	mul d0,d2
	mov (16,sp),d0
	add d2,d0
	asr 8,d0
	add d1,d0
	cmp a2,d0
	blt .L46
	mov d0,a2
	cmp 1023,d0
	ble .L46
	mov 1023,a2
.L46:
	mov (64,sp),a3
	add a1,a3
	mov a2,d1
	movhu d1,(16,a3)
	add 2,a1
	cmp 512,a1
	bne .L48
	inc d3
	cmp 3,d3
	bne .L49
	mov 1544,d0
	mov (32,sp),d1
	mul d1,d0
	mov (24,sp),a2
	mov d0,a1
	mov a2,(_ST+8,a1)
	mov a0,(_ST+12,a1)
	mov (_ST+4),d0
	inc d0
	mov d0,(_ST+4)
	jmp .L37
.L53:
	clr d0
	mov d0,(28,sp)
	jmp .L37
.L54:
	mov 1,d1
	mov d1,(28,sp)
.L37:
	mov (28,sp),d2
	mov d2,(_ST)
	clr d0
	sub d2,d0
	and 1544,d0
	mov _ST+16,d1
	add d0,d1
	mov (96,sp),a0
	mov d1,(a0)
	mov _ST+528,d1
	add d0,d1
	mov d1,(4,a0)
	add _ST+1040,d0
	mov d0,(8,a0)
.L26:
	ret [d2,d3,a2,a3],88
	.size	_split_tone, .-_split_tone
	.section	.rodata
	.type	_colors.0, @object
	.size	_colors.0, 3
_colors.0:
	.base64	"AQoG"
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
