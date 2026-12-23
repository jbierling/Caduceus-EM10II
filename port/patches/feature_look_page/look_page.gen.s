	.file	"look_page.c"
	.section .text
	.type	_setting, @function
_setting:
	movm [d2,d3],(sp)
	add -4,sp
	mov 1,d2
	cmp 2,d1
	bhi .L2
	clr d2
.L2:
	asl2 d2
	mov d2,a0
	add d0,a0
	mov (a0),d0
	cmp 2,d1
	bls .L3
	mov d0,d2
	and 33554431,d2
	mov d2,(sp)
	mov d0,d3
	lsr 25,d3
	mov d3,a1
	lsr 7,d2
	mov d2,d3
	mov (sp),d2
	lsr 14,d2
	xor d3,d2
	mov d2,d3
	mov (sp),d2
	xor d2,d3
	lsr 21,d2
	xor d3,d2
	and 127,d2
	cmp d2,a1
	bne .L19
	cmp 9,d1
	bne .L5
	lsr 21,d0
	and 15,d0
	mov 11,d1
	jmp .L6
.L5:
	cmp 10,d1
	beq .L7
	add -3,d1
	mov 3,d2
	mul d2,d1
	lsr d1,d0
	jmp .L8
.L7:
	lsr 18,d0
.L8:
	and 7,d0
	mov 5,d1
.L6:
	cmp d0,d1
	bhi .L1
	jmp .L19
.L3:
	cmp 0,d1
	beq .L10
	lsr 16,d0
.L10:
	mov d0,d2
	lsr 8,d2
	xor d0,d2
	not d2
	btst 255,d2
	bne .L19
	cmp 0,d1
	bne .L12
	extbu d0
	jmp .L13
.L12:
	cmp 1,d1
	beq .L18
	lsr 4,d0
.L18:
	and 15,d0
.L13:
	cmp 4,d0
	bls .L1
.L19:
	clr d0
.L1:
	ret [d2,d3],12
	.size	_setting, .-_setting
	.type	_split_valid, @function
_split_valid:
	mov d0,d1
	and 15,d1
	cmp 11,d1
	bhi .L25
	mov d0,d1
	asl 24,d1
	asr 28,d1
	cmp 0,d1
	beq .L25
	add 5,d1
	cmp 10,d1
	bls .L24
.L25:
	clr d0
.L24:
	rets
	.size	_split_valid, .-_split_valid
	.type	_add, @function
_add:
	movm [d2,d3],(sp)
	mov 0,a0
.L28:
	mov (20,sp),d3
	cmp a0,d3
	beq .L31
	mov a0,a1
	add d1,a1
	movbu (a1),d2
	mov d2,d3
	extbu d3
	cmp 0,d3
	beq .L31
	mov a0,a1
	add d0,a1
	movbu d2,(a1)
	inc a0
	jmp .L28
.L31:
	add a0,d0
	clr d1
	mov d0,a0
	movbu d1,(a0)
	retf [d2,d3],8
	.size	_add, .-_add
	.section	.rodata
.LC0:
	.string	"Std"
.LC1:
	.string	"Camera"
	.section .text
	.type	_name, @function
_name:
	movm [d2],(sp)
	cmp 2,d0
	bne .L35
	asl2 d1
	add d1,d1
	mov _halos,d0
	jmp .L43
.L35:
	cmp 3,d0
	bne .L37
	asl2 d1
	add d1,d1
	mov _glows,d0
	jmp .L43
.L37:
	mov d0,d2
	and -3,d2
	cmp 4,d2
	bne .L38
	asl2 d1
	add d1,d1
	mov _tints,d0
	jmp .L43
.L38:
	cmp 8,d0
	bne .L39
	cmp 4,d1
	bne .L40
	jmp .L41
.L39:
	cmp 10,d0
	bne .L40
	cmp 2,d1
	bls .L40
	cmp 3,d1
	bne .L41
	jmp .L42
.L40:
	asl2 d1
	add d1,d1
	mov _levels,d0
.L43:
	add d1,d0
	jmp .L34
.L41:
	mov .LC1,d0
	jmp .L34
.L42:
	mov .LC0,d0
.L34:
	mov d0,a0
	retf [d2],4
	.size	_name, .-_name
	.type	_look, @function
_look:
	mov (-1610219620),d1
	cmp 808595781,d1
	beq .L46
.L48:
	clr d1
	jmp .L45
.L46:
	movbu (-1610219644),d1
	cmp 1,d1
	bne .L48
	movbu (-1610219641),d1
	cmp d0,d1
	bls .L48
	mov (-1610219648),d1
	cmp 0,d1
	beq .L45
	mov (-1610219648),d1
	add 64,d1
	asl 6,d0
	add d0,d1
.L45:
	mov d1,d0
	rets
	.size	_look, .-_look
	.section	.rodata
.LC2:
	.string	"White +"
.LC3:
	.string	"Black -"
	.section .text
	.type	_value, @function
_value:
	movm [d2,d3],(sp)
	add -16,sp
	mov d0,d3
	mov d1,d0
	mov (36,sp),d2
	cmp 9,d1
	bne .L54
	cmp 0,d2
	beq .L59
	cmp 5,d2
	bhi .L60
	mov .LC2,d1
	jmp .L56
.L60:
	mov .LC3,d1
.L56:
	mov 7,d0
	mov d0,(12,sp)
	mov d3,d0
	call _add,[],0
	cmp 5,d2
	bhi .L61
	clr d0
	jmp .L57
.L61:
	mov 5,d0
.L57:
	add 48,d2
	sub d0,d2
	movbu d2,(a0)
	clr d0
	movbu d0,(1,a0)
	jmp .L53
.L54:
	mov d2,d1
	call _name,[],0
	mov a0,d1
	jmp .L55
.L59:
	mov _levels+8,d1
.L55:
	mov 7,d0
	mov d0,(12,sp)
	mov d3,d0
	call _add,[],0
.L53:
	ret [d2,d3],24
	.size	_value, .-_value
	.section	.rodata
.LC4:
	.string	"Look"
.LC5:
	.string	"*"
.LC6:
	.string	""
.LC7:
	.string	" - NOT SAVED"
.LC8:
	.string	" ("
.LC9:
	.string	")"
	.section .text
	.type	_texts, @function
_texts:
	movm [d2,d3,a2,a3],(sp)
	add -36,sp
	mov (_LP+908),d2
	mov d2,d0
	call _look,[],0
	mov d0,a3
	cmp 0,d0
	beq .L100
	movbu (-1610219642),d0
	cmp 4,d0
	bne .L100
	mov (-1610219648),a2
	asl2 d2
	asl2 d2
	add 64,a2
	add d2,a2
	movbu (-1610219641),d0
	asl 6,d0
	add d0,a2
	jmp .L64
.L100:
	mov 0,a2
.L64:
	call _li_looks_words,[],0
	mov a0,(24,sp)
	mov (_LP+912),d1
	mov a0,d0
	call _setting,[],0
	mov d0,(28,sp)
	cmp 0,a3
	beq .L101
	mov 48,d1
	add a3,d1
	jmp .L65
.L101:
	mov .LC4,d1
.L65:
	mov 16,d0
	mov d0,(12,sp)
	mov _LP,d0
	call _add,[],0
	mov a0,d0
	mov (_LP+916),d1
	cmp 0,d1
	beq .L66
	mov 12,d1
	mov d1,(12,sp)
	mov .LC7,d1
	call _add,[],0
.L66:
	mov _LP+36,d3
	clr d2
.L93:
	mov d2,d1
	mov (24,sp),d0
	call _setting,[],0
	mov d0,(12,sp)
	mov d2,d1
	mov d0,(20,sp)
	mov d3,d0
	call _value,[],0
	mov (20,sp),a1
	cmp 9,d2
	beq .L67
	cmp 0,a1
	bne .L67
	cmp a1,a3
	beq .L67
	mov 2,d0
	mov d0,(12,sp)
	mov .LC8,d1
	mov 4,d0
	add d3,d0
	mov a1,(20,sp)
	call _add,[],0
	mov a0,(32,sp)
	mov d2,d1
	and -3,d1
	mov d1,a0
	mov (20,sp),a1
	cmp 4,d1
	beq .L68
	movbu (24,a3),d1
	movbu (28,a3),d0
	movbu d0,(19,sp)
	movbu (47,a3),d0
	cmp 0,d2
	bne .L69
	extbu d1
	cmp 5,d1
	bhi .L102
	cmp 3,d1
	bls .L143
	mov 3,d1
	jmp .L143
.L69:
	cmp 10,d2
	bne .L73
	add -1,d1
	extbu d1
	cmp 5,d1
	bhi .L144
	mov d1,a0
	movbu (_CSWTCH.24,a0),d1
	jmp .L71
.L73:
	cmp 8,d2
	bne .L75
	cmp 0,a2
	beq .L144
	movbu (9,a2),d0
	btst 2,d0
	bne .L102
.L144:
	mov 4,d1
	jmp .L71
.L75:
	cmp 5,a0
	bne .L77
	cmp 0,a2
	beq .L103
	mov 7,a0
	add a2,a0
	mov 1,d0
	cmp 7,d2
	beq .L79
	clr d0
.L79:
	add d0,a0
	movbu (a0),d0
	call _split_valid,[],0
	asl 24,d0
	mov d0,d1
	asr 28,d1
	cmp 0,d0
	bge .L80
	not d1
	inc d1
	jmp .L80
.L103:
	mov a2,d1
.L80:
	inc d1
	lsr 1,d1
.L143:
	inc d1
	jmp .L71
.L77:
	mov d0,d1
	extbu d1
	cmp 4,d1
	bhi .L81
	mov d1,a1
.L81:
	cmp 2,d2
	bne .L82
	mov a1,d1
	cmp 0,a1
	bne .L71
	jmp .L102
.L82:
	movbu (29,a3),d0
	mov d0,a0
	mov -1,d1
	add d0,d1
	cmp 4,d1
	bhi .L102
	movbu (19,sp),d0
	cmp 3,d2
	bne .L85
	cmp d2,d0
	beq .L144
	cmp 1,d0
	bne .L102
	cmp 2,a0
	bls .L104
	mov d2,d1
	jmp .L71
.L85:
	cmp 2,d0
	beq .L86
	cmp 1,d0
	bne .L102
	cmp 0,a1
	beq .L102
.L86:
	lsr 1,d1
	add 2,d1
	jmp .L71
.L102:
	mov 1,d1
	jmp .L71
.L104:
	mov 2,d1
.L71:
	mov d2,d0
	call _name,[],0
	mov a0,d1
	jmp .L87
.L68:
	cmp 0,a2
	beq .L88
	mov 7,a0
	add a2,a0
	mov 1,d0
	cmp 6,d2
	beq .L89
	mov a1,d0
.L89:
	add d0,a0
	movbu (a0),d0
	call _split_valid,[],0
	cmp 0,d0
	bne .L90
.L88:
	mov _levels+8,d1
	jmp .L87
.L90:
	mov d0,d1
	and 15,d1
	and 128,d0
	beq .L91
	mov 6,d0
.L91:
	add d0,d1
	cmp 11,d1
	bls .L92
	add -12,d1
.L92:
	asl2 d1
	add d1,d1
	add _wheel,d1
.L87:
	mov 7,a0
	mov a0,(12,sp)
	mov (32,sp),d0
	call _add,[],0
	mov a0,d0
	mov 1,d1
	mov d1,(12,sp)
	mov .LC9,d1
	call _add,[],0
.L67:
	inc d2
	add 36,d3
	cmp 11,d2
	bne .L93
	mov _LP,a2
	mov (912,a2),d1
	mov 20,d0
	mul d0,d1
	mov 19,d0
	mov d0,(12,sp)
	add _items,d1
	mov _LP+432,d0
	call _add,[],0
	mov a0,d0
	mov (916,a2),d1
	cmp 0,d1
	beq .L94
	mov 12,d1
	mov d1,(12,sp)
	mov .LC7,d1
	call _add,[],0
.L94:
	mov (912,a2),d0
	cmp 9,d0
	beq .L95
	mov 5,d2
.L95:
	mov d2,(_LIST_COUNT)
	clr d2
.L96:
	mov (_LIST_COUNT),d0
	cmp d2,d0
	bls .L146
	mov 36,d0
	mul d2,d0
	mov d0,a0
	mov _LP+468,d0
	mov d2,(12,sp)
	mov (912,a2),d1
	add a0,d0
	call _value,[],0
	mov d2,d1
	asl2 d1
	mov _LP+864,d0
	add d1,d0
	mov (28,sp),d1
	cmp d1,d2
	bne .L106
	mov .LC5,d1
	jmp .L97
.L106:
	mov .LC6,d1
.L97:
	mov 1,a0
	mov a0,(12,sp)
	call _add,[],0
	inc d2
	jmp .L96
.L146:
	ret [d2,d3,a2,a3],52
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
	bne .L148
	add 9,d2
	mov (28,sp),a0
	movhu d2,(a0)
	jmp .L147
.L148:
	mov 42,d0
	mov (28,sp),a0
	movhu d0,(a0)
	mov d2,(_LP+908)
	clr d0
	mov d0,(_LP+916)
	call _texts,[],0
.L147:
	ret [d2],16
	.size	_lp_choose, .-_lp_choose
	.global _lp_open
	.type	_lp_open, @function
_lp_open:
	add -12,sp
	mov d0,(_LP+912)
	clr d0
	mov d0,(_LP+916)
	call _texts,[],0
	mov 4,d0
	ret [],12
	.size	_lp_open, .-_lp_open
	.global _lp_pick
	.type	_lp_pick, @function
_lp_pick:
	movm [d2,d3,a2,a3],(sp)
	add -20,sp
	mov d0,d2
	mov (_LP+912),a3
	call _li_looks_words,[],0
	mov a0,a2
	cmp 2,a3
	bls .L153
	clr d3
	mov 3,a1
.L156:
	cmp a1,a3
	beq .L163
	mov a1,d1
	mov a2,d0
	mov a1,(16,sp)
	call _setting,[],0
	mov d0,(12,sp)
	mov (16,sp),a1
	jmp .L154
.L163:
	mov d2,(12,sp)
.L154:
	cmp 9,a1
	beq .L164
	cmp 10,a1
	beq .L165
	mov -3,a0
	mov a1,d0
	add a0,d0
	mov 3,d1
	mul d1,d0
	mov d0,a0
	jmp .L155
.L164:
	mov 21,a0
	jmp .L155
.L165:
	mov 18,a0
.L155:
	mov (12,sp),d0
	mov a0,d1
	asl d1,d0
	or d0,d3
	inc a1
	cmp 11,a1
	bne .L156
	mov d3,d0
	and 33554431,d0
	mov d0,d1
	lsr 7,d1
	mov d0,d2
	lsr 14,d2
	xor d2,d1
	xor d0,d1
	lsr 21,d0
	xor d0,d1
	asl 25,d1
	or d3,d1
	mov (a2),d0
	jmp .L169
.L153:
	cmp 0,a3
	beq .L166
	clr d1
	mov a0,d0
	call _setting,[],0
	mov d0,d3
	cmp 1,a3
	bne .L158
	jmp .L171
.L166:
	mov d2,d3
.L158:
	mov 1,d1
	mov a2,d0
	call _setting,[],0
	mov d0,a0
	cmp 2,a3
	bne .L159
	jmp .L172
.L171:
	mov d2,a0
.L159:
	mov 2,d1
	mov a2,d0
	mov a0,(16,sp)
	call _setting,[],0
	mov d0,d2
	asl2 d2
	asl2 d2
	mov (16,sp),a0
	jmp .L161
.L172:
	asl2 d2
	asl2 d2
.L161:
	mov a0,d0
	or d0,d2
	mov d3,d0
	asl 8,d0
	xor 65280,d0
	mov d2,d1
	asl 16,d1
	or d1,d0
	or d3,d0
	asl 24,d2
	xor -16777216,d2
	mov (4,a2),d1
	or d2,d0
.L169:
	call _li_store_looks_words,[],0
	mov d0,(_LP+916)
	mov (-1610219620),d0
	cmp 808595781,d0
	bne .L162
	mov 8,d0
	movbu d0,(-1610219625)
.L162:
	call _texts,[],0
	mov 1,d0
	ret [d2,d3,a2,a3],36
	.size	_lp_pick, .-_lp_pick
	.section	.rodata
	.type	_CSWTCH.24, @object
	.size	_CSWTCH.24, 6
_CSWTCH.24:
	.byte	2
	.byte	1
	.byte	1
	.byte	1
	.byte	1
	.byte	3
	.type	_wheel, @object
	.size	_wheel, 96
_wheel:
	.string	"Yellow"
	.zero	1
	.string	"Orange"
	.zero	1
	.string	"Rust"
	.zero	3
	.string	"Red"
	.zero	4
	.string	"Pink"
	.zero	3
	.string	"Purple"
	.zero	1
	.string	"Blue"
	.zero	3
	.string	"Azure"
	.zero	2
	.string	"Cyan"
	.zero	3
	.string	"Teal"
	.zero	3
	.string	"Green"
	.zero	2
	.string	"Lime"
	.zero	3
	.type	_tints, @object
	.size	_tints, 40
_tints:
	.string	"Look"
	.zero	3
	.string	"Off"
	.zero	4
	.string	"Orange"
	.zero	1
	.string	"Green"
	.zero	2
	.string	"Blue"
	.zero	3
	.type	_glows, @object
	.size	_glows, 40
_glows:
	.string	"Look"
	.zero	3
	.string	"Off"
	.zero	4
	.string	"Bloom"
	.zero	2
	.string	"Bloom+"
	.zero	1
	.string	"Clarity"
	.type	_halos, @object
	.size	_halos, 40
_halos:
	.string	"Look"
	.zero	3
	.string	"Red"
	.zero	4
	.string	"Amber"
	.zero	2
	.string	"Warm"
	.zero	3
	.string	"Blue"
	.zero	3
	.type	_levels, @object
	.size	_levels, 40
_levels:
	.string	"Look"
	.zero	3
	.string	"Off"
	.zero	4
	.string	"Low"
	.zero	4
	.string	"Med"
	.zero	4
	.string	"High"
	.zero	3
	.type	_items, @object
	.size	_items, 220
_items:
	.string	"Grain"
	.zero	14
	.string	"Halation"
	.zero	11
	.string	"Halo Color"
	.zero	9
	.string	"Glow"
	.zero	15
	.string	"Shadow Tint"
	.zero	8
	.string	"Shadow Amount"
	.zero	6
	.string	"Highlight Tint"
	.zero	5
	.string	"Highlight Amount"
	.zero	3
	.string	"Sharpness"
	.zero	10
	.string	"Border"
	.zero	13
	.string	"Noise Filter"
	.zero	7
	.ident	"GCC: (GNU) 16.2.0"
