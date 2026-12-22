	.file	"look_page.c"
	.section .text
	.type	_setting, @function
_setting:
	movm [d2],(sp)
	cmp 0,d1
	beq .L2
	lsr 16,d0
.L2:
	mov d0,d2
	lsr 8,d2
	xor d0,d2
	not d2
	btst 255,d2
	bne .L7
	cmp 0,d1
	bne .L4
	extbu d0
	jmp .L5
.L4:
	cmp 1,d1
	beq .L11
	lsr 4,d0
.L11:
	and 15,d0
.L5:
	cmp 4,d0
	bls .L1
.L7:
	clr d0
.L1:
	retf [d2],4
	.size	_setting, .-_setting
	.type	_add, @function
_add:
	movm [d2,d3],(sp)
	mov 0,a0
.L14:
	mov (20,sp),d3
	cmp a0,d3
	beq .L17
	mov a0,a1
	add d1,a1
	movbu (a1),d2
	mov d2,d3
	extbu d3
	cmp 0,d3
	beq .L17
	mov a0,a1
	add d0,a1
	movbu d2,(a1)
	inc a0
	jmp .L14
.L17:
	add a0,d0
	clr d1
	mov d0,a0
	movbu d1,(a0)
	retf [d2,d3],8
	.size	_add, .-_add
	.type	_look, @function
_look:
	mov (-1610219620),d1
	cmp 808595781,d1
	beq .L21
.L23:
	clr d1
	jmp .L20
.L21:
	movbu (-1610219644),d1
	cmp 1,d1
	bne .L23
	movbu (-1610219641),d1
	cmp d0,d1
	bls .L23
	mov (-1610219648),d1
	cmp 0,d1
	beq .L20
	mov (-1610219648),d1
	add 64,d1
	asl 6,d0
	add d0,d1
.L20:
	mov d1,d0
	rets
	.size	_look, .-_look
	.section	.rodata
.LC0:
	.string	"Look"
.LC1:
	.string	"*"
.LC2:
	.string	""
.LC3:
	.string	" - NOT SAVED"
.LC4:
	.string	" ("
.LC5:
	.string	")"
	.section .text
	.type	_texts, @function
_texts:
	movm [d2,d3,a2,a3],(sp)
	add -28,sp
	mov _LP,a3
	mov (380,a3),d0
	call _look,[],0
	mov d0,a2
	call _li_looks_word,[],0
	mov d0,(20,sp)
	mov (384,a3),d1
	call _setting,[],0
	mov d0,(24,sp)
	cmp 0,a2
	beq .L50
	mov 48,d1
	add a2,d1
	jmp .L29
.L50:
	mov .LC0,d1
.L29:
	mov 16,d0
	mov d0,(12,sp)
	mov _LP,d0
	call _add,[],0
	mov a0,d0
	mov (388,a3),d1
	cmp 0,d1
	beq .L30
	mov 12,d1
	mov d1,(12,sp)
	mov .LC3,d1
	call _add,[],0
.L30:
	clr d3
.L44:
	mov d3,d1
	mov (20,sp),d0
	call _setting,[],0
	mov d0,d2
	mov d3,a3
	inc d3
	mov 36,d0
	mul d3,d0
	add _LP,d0
	mov 6,a0
	mov a0,d1
	mul d2,d1
	cmp 2,a3
	bne .L31
	add _colors,d1
	jmp .L32
.L31:
	add _levels,d1
.L32:
	mov a0,(12,sp)
	call _add,[],0
	mov a0,d0
	cmp 0,d2
	bne .L33
	cmp d2,a2
	beq .L33
	mov 2,d1
	mov d1,(12,sp)
	mov .LC4,d1
	call _add,[],0
	mov a0,d0
	movbu (24,a2),d1
	movbu d1,(19,sp)
	movbu (28,a2),d1
	mov d1,mdr
	movbu (47,a2),d1
	cmp d2,a3
	bne .L34
	movbu (19,sp),d1
	cmp 3,d1
	bls .L35
	mov 3,d1
.L35:
	inc d1
	jmp .L36
.L34:
	extbu d1
	cmp 4,d1
	bhi .L37
	mov d1,d2
.L37:
	cmp 2,a3
	bne .L38
	mov d2,d1
	cmp 0,d2
	bne .L39
	mov 1,d1
.L39:
	mov 6,d2
	mul d2,d1
	add _colors,d1
	jmp .L40
.L38:
	movbu (29,a2),d1
	mov -1,a0
	add d1,a0
	cmp 4,a0
	bhi .L41
	mov mdr,d1
	extbu d1
	cmp 2,d1
	beq .L42
	cmp 1,d1
	beq .L43
.L41:
	mov 1,d1
	jmp .L36
.L43:
	cmp 0,d2
	beq .L36
.L42:
	mov a0,d1
	lsr 1,d1
	add 2,d1
.L36:
	mov 6,d2
	mul d2,d1
	add _levels,d1
.L40:
	mov 6,a0
	mov a0,(12,sp)
	call _add,[],0
	mov a0,d0
	mov 1,d1
	mov d1,(12,sp)
	mov .LC5,d1
	call _add,[],0
.L33:
	cmp 3,d3
	bne .L44
	mov 12,d2
	mov (_LP+384),d1
	mul d2,d1
	mov d2,(12,sp)
	add _items,d1
	mov _LP+144,d0
	call _add,[],0
	mov a0,d0
	mov (_LP+388),d1
	cmp 0,d1
	beq .L45
	mov d2,(12,sp)
	mov .LC3,d1
	call _add,[],0
.L45:
	clr d2
	mov 6,d3
.L49:
	mov 36,d0
	mul d2,d0
	add _LP+180,d0
	mov (_LP+384),d1
	cmp 2,d1
	mov d2,d1
	bne .L46
	mul d3,d1
	add _colors,d1
	jmp .L47
.L46:
	mul d3,d1
	add _levels,d1
.L47:
	mov d3,(12,sp)
	call _add,[],0
	mov d2,d0
	asl2 d0
	add _LP+360,d0
	mov (24,sp),d1
	cmp d2,d1
	bne .L51
	mov .LC1,d1
	jmp .L48
.L51:
	mov .LC2,d1
.L48:
	mov 1,a0
	mov a0,(12,sp)
	call _add,[],0
	inc d2
	cmp 5,d2
	bne .L49
	ret [d2,d3,a2,a3],44
	.size	_texts, .-_texts
	.global _lp_choose
	.type	_lp_choose, @function
_lp_choose:
	movm [d2],(sp)
	add -12,sp
	mov d0,d2
	mov 14,d0
	mov d1,a0
	movhu d0,(a0)
	mov d2,d0
	call _look,[],0
	cmp 0,d0
	bne .L71
	add 9,d2
	mov (28,sp),a0
	movhu d2,(a0)
	jmp .L70
.L71:
	mov 42,d0
	mov (28,sp),a0
	movhu d0,(a0)
	mov d2,(_LP+380)
	clr d0
	mov d0,(_LP+388)
	call _texts,[],0
.L70:
	ret [d2],16
	.size	_lp_choose, .-_lp_choose
	.global _lp_open
	.type	_lp_open, @function
_lp_open:
	add -12,sp
	mov d0,(_LP+384)
	clr d0
	mov d0,(_LP+388)
	call _texts,[],0
	mov 4,d0
	ret [],12
	.size	_lp_open, .-_lp_open
	.global _lp_pick
	.type	_lp_pick, @function
_lp_pick:
	movm [d2,d3,a2,a3],(sp)
	add -16,sp
	mov d0,d3
	call _li_looks_word,[],0
	mov d0,(12,sp)
	mov (_LP+384),a3
	clr d1
	call _setting,[],0
	mov d0,d2
	mov 1,d1
	mov (12,sp),d0
	call _setting,[],0
	mov d0,a2
	mov 2,d1
	mov (12,sp),d0
	call _setting,[],0
	mov d0,d1
	cmp 0,a3
	beq .L77
	cmp 1,a3
	bne .L78
	mov d3,a2
	jmp .L76
.L77:
	mov d3,d2
	jmp .L76
.L78:
	mov d3,d1
.L76:
	asl2 d1
	asl2 d1
	mov a2,d0
	or d0,d1
	mov d2,d0
	asl 8,d0
	xor 65280,d0
	or d2,d0
	mov d1,d2
	asl 16,d2
	or d2,d0
	asl 24,d1
	xor -16777216,d1
	or d1,d0
	call _li_store_looks_word,[],0
	mov d0,(_LP+388)
	call _texts,[],0
	mov 1,d0
	ret [d2,d3,a2,a3],32
	.size	_lp_pick, .-_lp_pick
	.section	.rodata
	.type	_colors, @object
	.size	_colors, 30
_colors:
	.string	"Look"
	.zero	1
	.string	"Red"
	.zero	2
	.string	"Amber"
	.string	"Warm"
	.zero	1
	.string	"Blue"
	.zero	1
	.type	_levels, @object
	.size	_levels, 30
_levels:
	.string	"Look"
	.zero	1
	.string	"Off"
	.zero	2
	.string	"Low"
	.zero	2
	.string	"Med"
	.zero	2
	.string	"High"
	.zero	1
	.type	_items, @object
	.size	_items, 36
_items:
	.string	"Grain"
	.zero	6
	.string	"Halation"
	.zero	3
	.string	"Halo Color"
	.zero	1
	.ident	"GCC: (GNU) 16.2.0"
