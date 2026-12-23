	.file	"lens_info.c"
	.section .text
	.type	_crc_add, @function
_crc_add:
	movm [d2],(sp)
	mov d1,a0
	mov (16,sp),a1
	add d1,a1
.L3:
	movbu (a0),d1
	xor d1,d0
	mov 8,d2
.L2:
	mov d0,d1
	and 1,d1
	not d1
	inc d1
	and -306674912,d1
	lsr 1,d0
	xor d1,d0
	add -1,d2
	bne .L2
	inc a0
	cmp a1,a0
	bne .L3
	retf [d2],4
	.size	_crc_add, .-_crc_add
	.type	_add, @function
_add:
	movm [d2,a2],(sp)
	mov d1,a0
	mov (20,sp),a1
.L8:
	movbu (a0),d1
	mov d1,d2
	extbu d2
	cmp 0,d2
	beq .L11
	cmp a1,d0
	bcc .L11
	inc a0
	mov d0,a2
	movbu d1,(a2)
	inc d0
	jmp .L8
.L11:
	clr d1
	mov d0,a0
	movbu d1,(a0)
	retf [d2,a2],8
	.size	_add, .-_add
	.type	_add_num, @function
_add_num:
	movm [d2,d3,a2,a3],(sp)
	add -28,sp
	mov d1,a0
	clr d1
	movbu d1,(27,sp)
	mov sp,a1
	add 27,a1
	mov a1,d1
	mov 10,a3
.L15:
	add -1,d1
	mov a0,d2
	clr d3
	mov d3,mdr
	mov a3,d3
	divu d3,d2
	mov mdr,d3
	mov d3,a1
	add 48,a1
	mov a1,d3
	mov d1,a2
	movbu d3,(a2)
	mov a0,a1
	mov d2,a0
	cmp 9,a1
	bhi .L15
	mov (56,sp),a0
	mov a0,(12,sp)
	call _add,[],0
	mov a0,d0
	ret [d2,d3,a2,a3],44
	.size	_add_num, .-_add_num
	.type	_add_dec, @function
_add_dec:
	movm [d2,d3,a2,a3],(sp)
	add -24,sp
	mov (56,sp),a3
	mov 100,d2
	clr d3
	mov d3,mdr
	divu d2,d1
	mov mdr,d3
	mov d3,(16,sp)
	mov 46,d3
	movbu d3,(20,sp)
	mov mdr,d3
	clr d2
	mov d2,mdr
	mov 10,d2
	divu d2,d3
	mov mdr,d2
	mov d2,a2
	add 48,d3
	movbu d3,(21,sp)
	add 48,a2
	mov a2,d3
	movbu d3,(22,sp)
	clr d3
	movbu d3,(23,sp)
	mov a3,(12,sp)
	call _add_num,[],0
	mov a0,d0
	mov (52,sp),d2
	cmp 2,d2
	beq .L19
	cmp 48,a2
	bne .L19
	movbu d3,(22,sp)
	mov (16,sp),d2
	mov (52,sp),d3
	or d3,d2
	bne .L19
	movbu d2,(20,sp)
.L19:
	mov a3,(12,sp)
	mov sp,a0
	add 20,a0
	mov a0,d1
	call _add,[],0
	mov a0,d0
	ret [d2,d3,a2,a3],40
	.size	_add_dec, .-_add_dec
	.type	_is_empty, @function
_is_empty:
	mov d0,a0
	movbu (a0),d0
	cmp 0,d0
	beq .L25
.L27:
	clr d0
	rets
.L25:
	mov (32,a0),d0
	cmp 0,d0
	bne .L27
	mov 1,d1
	mov (36,a0),a0
	cmp d0,a0
	beq .L28
	mov d0,d1
.L28:
	mov d1,d0
	rets
	.size	_is_empty, .-_is_empty
	.type	_put_rect, @function
_put_rect:
	movm [d2,d3],(sp)
	mov d1,a0
	mov (28,sp),d1
	mov d0,d2
	asl2 d2
	asl2 d2
	mov a0,d3
	mov d2,a1
	movhu d3,(_S+1512,a1)
	mov (20,sp),d3
	movhu d3,(_S+1514,a1)
	mov (24,sp),d3
	movhu d3,(_S+1516,a1)
	movhu d1,(_S+1518,a1)
	add 95,d0
	asl2 d0
	asl2 d0
	add 40,a0
	mov a0,d3
	mov d0,a1
	movhu d3,(_S,a1)
	mov (20,sp),d3
	movhu d3,(_S+2,a1)
	mov (24,sp),d0
	mov d2,a0
	movhu d0,(_S+1524,a0)
	movhu d1,(_S+1526,a0)
	retf [d2,d3],8
	.size	_put_rect, .-_put_rect
	.type	_put_rational, @function
_put_rational:
	movm [d2,d3,a2,a3],(sp)
	mov d0,a2
	mov d1,a3
	mov 100,d0
	mov 10,d2
.L35:
	mov a3,d1
	clr d3
	mov d3,mdr
	divu d2,d1
	mov mdr,d3
	cmp 0,d3
	bne .L36
	mov d1,a3
	mov d3,mdr
	divu d2,d0
	mov d0,a0
	mov d2,d0
	mov (28,sp),d3
	cmp a0,d3
	bcs .L35
	mov a0,d0
.L36:
	mov a3,(a2)
	mov d0,(4,a2)
	ret [d2,d3,a2,a3],16
	.size	_put_rational, .-_put_rational
	.type	_show, @function
_show:
	movm [d2,d3,a2,a3],(sp)
	add -16,sp
	mov d0,a3
	mov 796,a2
	add d0,a2
	clr d2
.L44:
	movbu (917,a3),d0
	mov d0,a1
	movbu (918,a3),d0
	mov 1,d3
	cmp d2,d0
	beq .L41
	clr d3
.L41:
	cmp d2,a1
	bls .L47
	mov a3,a0
	add d2,a0
	movbu (912,a0),d1
	add 48,d1
	jmp .L42
.L47:
	clr d1
.L42:
	movhu d1,(12,sp)
	clr d1
	movhu d1,(14,sp)
	mov 1,d1
	mov d1,mdr
	cmp d2,a1
	bhi .L43
	clr d1
	mov d1,mdr
.L43:
	xor d2,d0
	clr d1
	sub d0,d1
	or d0,d1
	mov d1,d0
	lsr 31,d0
	mov mdr,d1
	and d0,d1
	mov (a2),d0
	call _fw_show,[],0
	mov d3,d1
	mov (24,a2),d0
	call _fw_show,[],0
	mov d3,d1
	mov (44,a2),d0
	call _fw_show,[],0
	mov d3,d1
	mov (64,a2),d0
	call _fw_show,[],0
	mov sp,a0
	add 12,a0
	mov a0,d1
	mov (84,a2),d0
	call _fw_text,[],0
	inc d2
	inc4 a2
	cmp 5,d2
	bne .L44
	mov (900,a3),d0
	movbu (919,a3),d1
	cmp 0,d1
	beq .L48
	mov _texts.0,d1
	jmp .L45
.L48:
	mov _texts.0+2,d1
.L45:
	call _fw_text,[],0
	mov _texts.0+6,d1
	mov (904,a3),d0
	call _fw_text,[],0
	mov (908,a3),d0
	movbu (919,a3),d1
	cmp 0,d1
	beq .L49
	mov _texts.0+16,d1
	jmp .L46
.L49:
	mov _texts.0+12,d1
.L46:
	call _fw_text,[],0
	ret [d2,d3,a2,a3],32
	.size	_show, .-_show
	.type	_db_store, @function
_db_store:
	movm [d2],(sp)
	add -16,sp
	mov (1639312144),a0
	mov 1581350556,d0
	add a0,d0
	cmp 139,d0
	bls .L53
.L55:
	mov 1,d2
	jmp .L54
.L53:
	mov a0,d0
	btst 3,d0
	bne .L55
	mov (a0),d0
	extbu d0
	cmp 44,d0
	beq .L56
.L57:
	mov 2,d2
	jmp .L54
.L56:
	mov (4,a0),a1
	cmp -1578554368,a1
	bne .L57
	mov (8,a0),d2
	cmp 0,d2
	bne .L57
	mov (16,a0),d0
	cmp 1639172800,d0
	bne .L57
	mov (20,a0),d1
	cmp 131072,d1
	bne .L57
	mov d0,a0
	movhu (a0),d0
	cmp 44,d0
	beq .L58
.L59:
	mov 3,d2
	jmp .L54
.L58:
	movhu (a1),d0
	cmp 44,d0
	bne .L59
	movhu (-1581284364),d0
	cmp 0,d0
	bne .L67
	mov (1639287488),d0
	cmp 1279541571,d0
	bne .L68
	mov (1639287492),d0
	cmp 827543109,d0
	beq .L54
.L68:
	mov 1639287488,a0
.L61:
	mov (a0),d2
	cmp 0,d2
	bne .L69
	inc4 a0
	cmp 1639288000,a0
	bne .L61
	jmp .L54
.L67:
	mov 4,d2
	jmp .L54
.L69:
	mov 6,d2
.L54:
	mov (_S+1008),d0
	inc d0
	mov d0,(_S+1008)
	clr d0
	mov d0,(_S+1012)
	mov 512,d0
	mov d0,(12,sp)
	mov _S+992,d1
	mov -1,d0
	call _crc_add,[],0
	not d0
	mov d0,(_S+1012)
	cmp 0,d2
	beq .L62
	mov d2,(_S+988)
	jmp .L52
.L62:
	call _fw_lock,[],0
	mov (1639172804),a0
	mov (-1578554364),d1
	cmp d1,a0
	bne .L70
	mov 1639287488,d1
.L65:
	mov d1,a1
	mov (_S-1639286496,a1),a0
	mov a0,(a1)
	add 4,d1
	cmp 1639288000,d1
	bne .L65
	mov -1581937984,d1
.L66:
	mov d1,a1
	mov (_S+1581938976,a1),a0
	mov a0,(a1)
	add 4,d1
	cmp -1581937472,d1
	bne .L66
	jmp .L64
.L70:
	mov 5,d2
.L64:
	call _fw_unlock,[],0
	mov d2,(_S+988)
	cmp 0,d2
	bne .L52
	mov (_S+984),d0
	inc d0
	mov d0,(_S+984)
.L52:
	ret [d2],20
	.size	_db_store, .-_db_store
	.section	.rodata
.LC0:
	.string	".."
	.section .text
	.type	_add_name.isra.0, @function
_add_name.isra.0:
	movm [d2,d3,a2],(sp)
	add -16,sp
	mov d0,d2
	mov (40,sp),d0
	mov 0,a1
.L79:
	mov a1,a0
	add d1,a0
	movbu (a0),d3
	cmp 0,d3
	beq .L87
	inc a1
	jmp .L79
.L87:
	cmp d0,a1
	bls .L81
	mov -2,a1
	add d0,a1
	mov d3,a0
	jmp .L82
.L81:
	mov (44,sp),d0
	mov d0,(12,sp)
	mov d2,d0
	jmp .L85
.L82:
	mov a0,a2
	add d1,a2
	movbu (a2),d3
	mov a0,a2
	add d2,a2
	movbu d3,(a2)
	inc a0
	cmp a1,a0
	bcs .L82
	add d2,d0
	mov (44,sp),d1
	mov d1,(12,sp)
	mov .LC0,d1
	add -2,d0
.L85:
	call _add,[],0
	ret [d2,d3,a2],28
	.size	_add_name.isra.0, .-_add_name.isra.0
	.section	.rodata
.LC1:
	.string	"---"
.LC2:
	.string	"(no name)"
.LC3:
	.string	"mm"
.LC4:
	.string	" "
.LC5:
	.string	"F"
.LC6:
	.string	"* "
.LC7:
	.string	". "
.LC8:
	.string	"NOT SAVED: reason "
.LC9:
	.string	"Lens Info. Settings"
.LC10:
	.string	"Lens "
.LC11:
	.string	" - NOT SAVED"
.LC12:
	.string	"F "
.LC13:
	.string	"-.-"
.LC14:
	.string	"Press OK again"
	.section .text
	.type	_texts, @function
_texts:
	movm [d2,d3,a2,a3],(sp)
	add -32,sp
	mov (_S+972),d0
	mov d0,(28,sp)
	mov _S+1024,a1
	mov a1,(24,sp)
	mov _S+360,a3
	clr d3
.L98:
	mov 35,d2
	add a3,d2
	clr d0
	movbu d0,(a3)
	mov (24,sp),a1
	mov (32,a1),d1
	cmp 0,d1
	beq .L107
	mov d2,(16,sp)
	clr d0
	mov d0,(12,sp)
	mov a3,d0
	call _add_dec,[],0
	mov a0,d0
	mov d2,(12,sp)
	mov .LC3,d1
	call _add,[],0
	mov a0,d0
	mov (24,sp),a1
	mov (32,a1),d1
	cmp 0,d1
	beq .L89
	mov (36,a1),d1
	cmp 0,d1
	beq .L89
	mov d2,(12,sp)
	mov .LC4,d1
	call _add,[],0
	mov a0,d0
	jmp .L89
.L107:
	mov a3,d0
.L89:
	mov (24,sp),a1
	mov (36,a1),d1
	cmp 0,d1
	beq .L92
	mov d2,(12,sp)
	mov .LC5,d1
	call _add,[],0
	mov a0,d0
	mov d2,(16,sp)
	mov 1,d1
	mov d1,(12,sp)
	mov (24,sp),a1
	mov (36,a1),d1
	call _add_dec,[],0
.L92:
	mov -360,d0
	add a3,d0
	mov -325,d2
	add a3,d2
	clr d1
	movbu d1,(-360,a3)
	inc d3
	movhu (_S+1006),d1
	cmp d3,d1
	bne .L93
	mov d2,(12,sp)
	mov .LC6,d1
	call _add,[],0
	mov a0,d0
.L93:
	mov d2,(12,sp)
	mov d3,d1
	call _add_num,[],0
	mov a0,d0
	mov d2,(12,sp)
	mov .LC7,d1
	call _add,[],0
	mov (24,sp),a1
	movbu (a1),d0
	cmp 0,d0
	beq .L94
	movbu (a3),d0
	cmp 0,d0
	beq .L108
	mov 18,d0
	jmp .L95
.L108:
	mov 28,d0
.L95:
	mov d2,(16,sp)
	mov d0,(12,sp)
	mov (24,sp),d1
	mov a0,d0
	call _add_name.isra.0,[],0
	jmp .L96
.L94:
	mov (24,sp),d0
	mov a0,(20,sp)
	call _is_empty,[],0
	mov (20,sp),a0
	cmp 0,d0
	beq .L109
	mov .LC1,d1
	jmp .L97
.L109:
	mov .LC2,d1
.L97:
	mov d2,(12,sp)
	mov a0,d0
	call _add,[],0
.L96:
	mov (24,sp),a1
	add 48,a1
	mov a1,(24,sp)
	add 36,a3
	cmp 10,d3
	bne .L98
	mov (_S+988),d0
	mov _S+971,d2
	mov d2,(12,sp)
	cmp 0,d0
	beq .L99
	mov .LC8,d1
	mov _S+936,d0
	call _add,[],0
	mov a0,d0
	mov d2,(12,sp)
	mov (_S+988),d1
	call _add_num,[],0
	jmp .L100
.L99:
	mov .LC9,d1
	mov _S+936,d0
	call _add,[],0
.L100:
	mov _S+755,d2
	mov d2,(12,sp)
	mov .LC10,d1
	mov _S+720,d0
	call _add,[],0
	mov a0,d0
	mov (_S+972),d1
	mov d2,(12,sp)
	inc d1
	call _add_num,[],0
	mov a0,d0
	mov (_S+988),d1
	cmp 0,d1
	beq .L101
	mov d2,(12,sp)
	mov .LC11,d1
	call _add,[],0
.L101:
	clr d2
	movbu d2,(_S+756)
	mov 48,d3
	mov (28,sp),d0
	mul d0,d3
	mov _S+791,d0
	mov d0,(16,sp)
	mov 14,d0
	mov d0,(12,sp)
	mov _S+1024,d1
	add d3,d1
	mov _S+756,d0
	call _add_name.isra.0,[],0
	movbu d2,(_S+792)
	mov d3,a0
	mov (_S+1056,a0),d1
	mov _S+827,d2
	cmp 0,d1
	beq .L102
	mov d2,(16,sp)
	mov 1,d0
	mov d0,(12,sp)
	mov _S+792,d0
	call _add_dec,[],0
	mov a0,d0
	mov d2,(12,sp)
	mov .LC3,d1
	jmp .L123
.L102:
	mov d2,(12,sp)
	mov .LC1,d1
	mov _S+792,d0
.L123:
	call _add,[],0
	clr d0
	movbu d0,(_S+828)
	mov 48,d0
	mov (28,sp),d1
	mul d1,d0
	mov _S+1060,a3
	add d0,a3
	mov (a3),d0
	mov _S+863,d2
	mov d2,(12,sp)
	cmp 0,d0
	beq .L104
	mov .LC12,d1
	mov _S+828,d0
	call _add,[],0
	mov a0,d0
	mov d2,(16,sp)
	mov 2,d1
	mov d1,(12,sp)
	mov (a3),d1
	call _add_dec,[],0
	jmp .L105
.L104:
	mov .LC13,d1
	mov _S+828,d0
	call _add,[],0
.L105:
	clr d0
	movbu d0,(_S+864)
	mov (_S+980),d0
	cmp 0,d0
	beq .L88
	mov _S+899,d0
	mov d0,(12,sp)
	mov .LC14,d1
	mov _S+864,d0
	call _add,[],0
.L88:
	ret [d2,d3,a2,a3],48
	.size	_texts, .-_texts
	.type	_changed, @function
_changed:
	movm [d2],(sp)
	add -12,sp
	mov (_S+972),d2
	mov 48,d0
	mul d2,d0
	add _S+1024,d0
	call _is_empty,[],0
	cmp 0,d0
	beq .L126
	movhu (_S+1006),d0
	inc d2
	cmp d2,d0
	bne .L126
	clr d0
	movhu d0,(_S+1006)
.L126:
	call _db_store,[],0
	call _texts,[],0
	ret [d2],16
	.size	_changed, .-_changed
	.type	_db_load, @function
_db_load:
	movm [d2,d3],(sp)
	add -16,sp
	mov 1639287488,a0
.L132:
	mov (a0),d0
	mov d0,(_S-1639286496,a0)
	inc4 a0
	cmp 1639288000,a0
	bne .L132
	mov (_S+992),d0
	cmp 1279541571,d0
	beq .L133
.L135:
	clr d0
	mov d0,a0
	jmp .L134
.L133:
	mov (_S+996),d0
	cmp 827543109,d0
	bne .L135
	mov (_S+1000),d0
	cmp 33554433,d0
	bne .L135
	movhu (_S+1004),d0
	cmp 10,d0
	bne .L135
	movhu (_S+1006),d0
	cmp 10,d0
	bhi .L135
	mov (_S+1012),d3
	clr d2
	mov d2,(_S+1012)
	mov 512,d0
	mov d0,(12,sp)
	mov _S+992,d1
	mov -1,d0
	call _crc_add,[],0
	mov d3,(_S+1012)
	not d0
	cmp d0,d3
	bne .L135
	mov d2,d0
	mov 48,d3
	jmp .L136
.L134:
	mov d0,d1
	asl2 d1
	mov d1,a1
	mov a0,(_S+992,a1)
	inc d0
	cmp 128,d0
	bne .L134
	mov 1279541571,d0
	mov d0,(_S+992)
	mov 827543109,d0
	mov d0,(_S+996)
	mov 33554433,d0
	mov d0,(_S+1000)
	mov 10,d0
	movhu d0,(_S+1004)
	jmp .L131
.L136:
	mov d0,d1
	mul d3,d1
	mov d1,a0
	movbu d2,(_S+1055,a0)
	inc d0
	cmp 10,d0
	bne .L136
.L131:
	ret [d2,d3],24
	.size	_db_load, .-_db_load
	.global _li_looks_words
	.type	_li_looks_words, @function
_li_looks_words:
	add -12,sp
	call _db_load,[],0
	mov _S+1016,d0
	mov d0,a0
	ret [],12
	.size	_li_looks_words, .-_li_looks_words
	.global _li_store_looks_words
	.type	_li_store_looks_words, @function
_li_store_looks_words:
	movm [a2],(sp)
	add -20,sp
	mov d0,(16,sp)
	mov d1,(12,sp)
	call _db_load,[],0
	mov (16,sp),d0
	mov d0,(_S+1016)
	mov (12,sp),d1
	mov d1,(_S+1020)
	call _db_store,[],0
	mov (_S+988),d0
	ret [a2],24
	.size	_li_store_looks_words, .-_li_store_looks_words
	.global _li_open
	.type	_li_open, @function
_li_open:
	add -12,sp
	call _db_load,[],0
	clr d0
	mov d0,(_S+972)
	mov d0,(_S+980)
	mov d0,(_S+988)
	call _texts,[],0
	mov 4,d0
	ret [],12
	.size	_li_open, .-_li_open
	.global _li_edit
	.type	_li_edit, @function
_li_edit:
	add -12,sp
	mov d0,(_S+972)
	clr d0
	mov d0,(_S+980)
	call _texts,[],0
	mov 4,d0
	ret [],12
	.size	_li_edit, .-_li_edit
	.global _li_select
	.type	_li_select, @function
_li_select:
	movm [d2],(sp)
	add -12,sp
	mov d0,d2
	mov 48,d0
	mul d2,d0
	add _S+1024,d0
	call _is_empty,[],0
	cmp 0,d0
	beq .L147
	mov d2,(_S+972)
	clr d0
	mov d0,(_S+980)
	call _texts,[],0
	mov 4,d0
	jmp .L146
.L147:
	movhu (_S+1006),d1
	inc d2
	cmp d2,d1
	beq .L149
	mov d2,d0
.L149:
	movhu d0,(_S+1006)
	call _db_store,[],0
	call _texts,[],0
	mov 1,d0
.L146:
	ret [d2],16
	.size	_li_select, .-_li_select
	.global _li_field
	.type	_li_field, @function
_li_field:
	movm [d2,d3],(sp)
	add -16,sp
	mov (_S+972),d2
	mov (_S+980),d3
	clr d1
	mov d1,(_S+980)
	cmp 2,d0
	bhi .L153
	mov d0,(_S+976)
	asl2 d0
	mov _S+935,d1
	mov d1,(12,sp)
	mov d0,a0
	mov (_names.1,a0),d1
	mov _S+900,d0
	call _add,[],0
	call _texts,[],0
	mov 4,d0
	jmp .L152
.L153:
	mov 48,d0
	mul d0,d2
	add _S+1024,d2
	mov d2,d0
	call _is_empty,[],0
	cmp 0,d0
	beq .L155
.L157:
	call _texts,[],0
	mov 1,d0
	jmp .L152
.L155:
	cmp d0,d3
	beq .L161
	mov d0,d3
	jmp .L156
.L161:
	mov 1,d0
	mov d0,(_S+980)
	jmp .L157
.L156:
	mov d0,d1
	asl2 d1
	mov d1,a0
	add d2,a0
	mov d3,(a0)
	inc d0
	cmp 12,d0
	bne .L156
	movhu (_S+1006),d1
	mov (_S+972),d0
	inc d0
	cmp d0,d1
	bne .L158
	movhu d3,(_S+1006)
.L158:
	call _db_store,[],0
	jmp .L157
.L152:
	ret [d2,d3],24
	.size	_li_field, .-_li_field
	.global _li_kb_load
	.type	_li_kb_load, @function
_li_kb_load:
	movm [d2,d3,a2],(sp)
	mov d0,a0
	mov (_S+972),d0
	mov 48,d1
	mul d1,d0
	mov 1024,d2
	add d0,d2
	mov 31,d0
	movhu d0,(28,a0)
	mov (20,a0),d3
	clr d0
.L164:
	mov d0,a1
	add a1,a1
	add d3,a1
	mov d2,a2
	add d0,a2
	movbu (_S,a2),d1
	movhu d1,(a1)
	cmp 0,d1
	beq .L167
	inc d0
	jmp .L164
.L167:
	movhu d0,(24,a0)
	mov 1,d0
	ret [d2,d3,a2],12
	.size	_li_kb_load, .-_li_kb_load
	.global _li_kb_done
	.type	_li_kb_done, @function
_li_kb_done:
	movm [d2,d3,a2,a3],(sp)
	add -12,sp
	mov (_S+972),d1
	mov d0,a0
	mov (20,a0),a1
.L169:
	movhu (a1),d0
	cmp 32,d0
	bne .L184
	add 2,a1
	jmp .L169
.L184:
	mov 48,d0
	mul d0,d1
	mov d1,a0
	mov _S,a2
	add d1,a2
	clr d0
	mov d0,d1
	mov 63,d2
	mov d2,mdr
.L171:
	mov d1,d2
	add d2,d2
	mov a1,a3
	add d2,a3
	movhu (a3),d3
	mov d3,d2
	exthu d2
	cmp 0,d2
	bne .L175
.L178:
	inc d0
	clr d2
	jmp .L176
.L175:
	cmp 31,d1
	beq .L178
	mov -32,a3
	add d2,a3
	cmp 94,a3
	bls .L172
	mov a2,a3
	add d1,a3
	mov mdr,d0
	movbu d0,(1024,a3)
	jmp .L173
.L172:
	mov a2,a3
	add d1,a3
	movbu d3,(1024,a3)
	cmp 32,d2
	beq .L174
.L173:
	mov 1,d0
	add d1,d0
.L174:
	inc d1
	jmp .L171
.L176:
	mov a0,a1
	add d0,a1
	movbu d2,(_S+1023,a1)
	inc d0
	cmp 33,d0
	bne .L176
	call _changed,[],0
	mov 1,d0
	ret [d2,d3,a2,a3],28
	.size	_li_kb_done, .-_li_kb_done
	.global _li_wheel_open
	.type	_li_wheel_open, @function
_li_wheel_open:
	movm [d2,d3],(sp)
	add -4,sp
	mov d0,a0
	mov (_S+972),d1
	clr d3
	movhu d3,(82,a0)
	mov _li_up_cb,d0
	mov d0,(44,a0)
	mov _li_down_cb,d0
	mov d0,(48,a0)
	mov _li_left_cb,d0
	mov d0,(52,a0)
	mov _li_right_cb,d0
	mov d0,(56,a0)
	mov _li_main_cb,d0
	mov d0,(60,a0)
	mov _li_sub_cb,d0
	mov d0,(64,a0)
	mov _li_wheel_key_cb,d0
	mov d0,(68,a0)
	mov (_S+976),d0
	mov 1,d2
	cmp 2,d0
	beq .L186
	mov d3,d2
.L186:
	movbu d2,(_S+1511)
	cmp 2,d0
	bne .L187
	mov 4,d0
	movbu d0,(_S+1509)
	mov 1,d2
	movbu d2,(_S+1510)
	mov 48,d2
	mul d2,d1
	mov d1,a0
	mov (_S+1060,a0),d1
	jmp .L188
.L187:
	mov 5,d0
	movbu d0,(_S+1509)
	mov 2,d2
	movbu d2,(_S+1510)
	mov 48,d2
	mul d2,d1
	mov d1,a0
	mov (_S+1056,a0),d1
	mov 10,d2
	clr d3
	mov d3,mdr
	divu d2,d1
.L188:
	extbu d0
	mov 10,d3
.L189:
	add -1,d0
	clr d2
	mov d2,mdr
	divu d3,d1
	mov mdr,d2
	mov d0,a0
	movbu d2,(_S+1504,a0)
	cmp 0,d0
	bne .L189
	ret [d2,d3],12
	.size	_li_wheel_open, .-_li_wheel_open
	.global _li_arrow
	.type	_li_arrow, @function
_li_arrow:
	movm [d2,d3],(sp)
	mov d1,a0
	movbu (_S+1510),d1
	mov d1,d2
	extbu d2
	cmp 0,d0
	beq .L196
	mov (_S+1508),d0
	cmp 65535,d0
	bhi .L204
	mov 2,d0
	jmp .L197
.L204:
	mov 9,d0
.L197:
	mov d2,a1
	movbu (_S+1504,a1),d1
	mov d1,d3
	extbu d3
	cmp 0,a0
	beq .L198
	cmp d0,d3
	bcc .L205
	inc d1
	jmp .L199
.L205:
	clr d1
.L199:
	mov d2,a0
	movbu d1,(_S+1504,a0)
	jmp .L200
.L198:
	cmp a0,d3
	beq .L202
	mov -1,d0
	add d1,d0
.L202:
	mov d2,a1
	movbu d0,(_S+1504,a1)
	jmp .L200
.L196:
	cmp d0,a0
	beq .L203
	inc d2
	movbu (_S+1509),d0
	cmp d0,d2
	bge .L200
	inc d1
	jmp .L209
.L203:
	cmp 0,d2
	beq .L200
	add -1,d1
.L209:
	movbu d1,(_S+1510)
.L200:
	mov 1,d0
	retf [d2,d3],8
	.size	_li_arrow, .-_li_arrow
	.global _li_dial
	.type	_li_dial, @function
_li_dial:
	movm [d2,d3],(sp)
	add -12,sp
	mov d0,d3
	mov d1,d2
	mov 170,d0
	call _fw_setting,[],0
	mov 1,d1
	cmp 22,d0
	beq .L212
	clr d1
.L212:
	mov d1,d0
	xor d3,d0
	cmp 0,d3
	beq .L213
	not d2
	mov d2,d1
	lsr 31,d1
	jmp .L214
.L213:
	mov 1,d1
	cmp d3,d2
	ble .L214
	mov d3,d1
.L214:
	and 1,d1
	call _li_arrow,[],0
	mov 1,d0
	ret [d2,d3],20
	.size	_li_dial, .-_li_dial
	.global _li_wheel_key
	.type	_li_wheel_key, @function
_li_wheel_key:
	movm [d2,d3,a2],(sp)
	add -12,sp
	cmp 36878,d0
	bne .L221
.L223:
	mov 3,d0
	jmp .L220
.L221:
	cmp 38729,d0
	beq .L223
	cmp 36876,d0
	beq .L224
	cmp 38699,d0
	bne .L230
.L224:
	mov (_S+972),a0
	movbu (_S+1509),d0
	mov d0,a1
	clr d1
	mov d1,d0
	mov 10,d2
.L225:
	cmp d1,a1
	bls .L239
	mul d2,d0
	mov d1,a2
	movbu (_S+1504,a2),d3
	add d3,d0
	inc d1
	jmp .L225
.L239:
	movbu (_S+1511),d1
	cmp 0,d1
	beq .L227
	mov 48,d1
	mov a0,d2
	mul d2,d1
	mov d1,a0
	mov d0,(_S+1060,a0)
	jmp .L228
.L227:
	cmp 20000,d0
	bhi .L231
	mov 10,d1
	mul d1,d0
	jmp .L229
.L231:
	mov 200000,d0
.L229:
	mov 48,d1
	mov a0,d2
	mul d2,d1
	mov d1,a0
	mov d0,(_S+1056,a0)
.L228:
	call _changed,[],0
	mov 2,d0
	jmp .L220
.L230:
	clr d0
.L220:
	ret [d2,d3,a2],24
	.size	_li_wheel_key, .-_li_wheel_key
	.global _li_wheel_draw
	.type	_li_wheel_draw, @function
_li_wheel_draw:
	movm [a2],(sp)
	add -16,sp
	mov d0,a2
	mov 1164,d0
	add a2,d0
	mov d0,(12,sp)
	mov (1633635148),d1
	mov 1,d0
	cmp 248,d1
	beq .L241
	clr d0
.L241:
	mov d0,(4,a2)
	mov 248,d0
	mov d0,(1633635148)
	clr d0
.L242:
	mov d0,a0
	movbu (_S+1504,a0),d1
	mov a2,a0
	add d0,a0
	movbu d1,(1164,a0)
	inc d0
	cmp 8,d0
	bne .L242
	mov a2,d0
	call _fw_title,[],0
	mov (4,a2),d1
	mov (12,sp),d0
	call _fw_publish,[],0
	mov (4,a2),d0
	cmp 0,d0
	bne .L240
	call _fw_paint,[],0
.L240:
	ret [a2],20
	.size	_li_wheel_draw, .-_li_wheel_draw
	.global _li_wheel_create
	.type	_li_wheel_create, @function
_li_wheel_create:
	movm [d2,d3,a2,a3],(sp)
	add -44,sp
	mov d0,(64,sp)
	movbu (_S+1511),d0
	cmp 0,d0
	beq .L258
	mov 222,a0
	jmp .L250
.L258:
	mov 164,a0
.L250:
	cmp 0,d0
	beq .L251
	mov 2,a1
	jmp .L252
.L251:
	mov 4,a1
.L252:
	clr d2
	mov d2,(32,sp)
.L253:
	mov 58,d0
	mov d0,(20,sp)
	mov 44,d1
	mov d1,(16,sp)
	mov 211,d0
	mov d0,(12,sp)
	mov a0,d1
	mov d2,d0
	mov a0,(28,sp)
	mov a1,(24,sp)
	call _put_rect,[],0
	mov (28,sp),a0
	mov 6,a3
	add a0,a3
	mov 13,a2
	mov a2,(20,sp)
	mov 31,d3
	mov d3,(16,sp)
	mov 192,d1
	mov d1,(12,sp)
	mov a3,d1
	mov 5,d0
	add d2,d0
	call _put_rect,[],0
	mov a2,(20,sp)
	mov d3,(16,sp)
	mov 275,d0
	mov d0,(12,sp)
	mov a3,d1
	mov 10,d0
	add d2,d0
	call _put_rect,[],0
	mov 32,a2
	mov a2,(20,sp)
	mov a2,(16,sp)
	mov 224,d3
	mov d3,(12,sp)
	mov a3,d1
	mov 15,d0
	add d2,d0
	call _put_rect,[],0
	inc d2
	mov (28,sp),a0
	mov 52,a3
	add a0,a3
	mov (24,sp),a1
	cmp 5,d2
	beq .L261
	cmp d2,a1
	bne .L254
	mov 43,d0
	add a0,d0
	mov d0,(32,sp)
	mov 66,a3
	add a0,a3
.L254:
	mov a3,a0
	jmp .L253
.L261:
	mov a2,(20,sp)
	mov a2,(16,sp)
	mov d3,(12,sp)
	mov 190,d1
	mov 20,d0
	call _put_rect,[],0
	mov a2,(20,sp)
	mov 24,d0
	mov d0,(16,sp)
	mov d3,(12,sp)
	mov (32,sp),d1
	mov 21,d0
	call _put_rect,[],0
	mov a2,(20,sp)
	mov 44,a0
	mov a0,(16,sp)
	mov d3,(12,sp)
	mov a3,d1
	mov 22,d0
	call _put_rect,[],0
	mov 1,d2
.L257:
	mov d2,d0
	asl2 d0
	mov d0,(32,sp)
	mov (64,sp),d1
	mov d0,a0
	mov (_li_widgets,a0),d0
	call _fw_create,[],0
	mov a0,a3
	mov (64,sp),d0
	call _fw_root,[],0
	mov a0,d0
	clr d1
	mov d1,(12,sp)
	mov 4,d1
	call _fw_method,[],0
	exthu d0
	add -257,d0
	cmp 1,d0
	bhi .L256
	mov sp,a0
	add 36,a0
	mov a0,(12,sp)
	mov 52,d1
	mov a3,d0
	call _fw_method,[],0
	movhu (36,sp),d3
	movhu (1633584064),d0
	exth d0
	mov d3,d1
	exth d1
	mul d1,d0
	asr 12,d0
	movhu (1633584068),d1
	exth d1
	mov d1,a1
	add d0,a1
	movhu (38,sp),d0
	mov d0,a0
	movhu (1633584066),d0
	exth d0
	mov a0,d1
	exth d1
	mul d1,d0
	asr 12,d0
	movhu (1633584070),d1
	exth d1
	add d1,d0
	movhu (40,sp),d1
	sub d3,d1
	add a1,d1
	movhu d1,(40,sp)
	movhu (42,sp),d1
	sub a0,d1
	add d0,d1
	movhu d1,(42,sp)
	mov a1,d1
	movhu d1,(36,sp)
	movhu d0,(38,sp)
	mov sp,a0
	add 36,a0
	mov a0,(12,sp)
	mov 44,d1
	mov a3,d0
	call _fw_method,[],0
.L256:
	mov a3,d1
	mov (64,sp),d0
	call _fw_add,[],0
	mov (64,sp),a0
	mov (32,sp),d0
	add d0,a0
	mov a3,(792,a0)
	mov (64,sp),d1
	mov d1,(12,sp)
	mov 148,d1
	mov a3,d0
	call _fw_method,[],0
	inc d2
	cmp 30,d2
	bne .L257
	mov 1,d0
	ret [d2,d3,a2,a3],60
	.size	_li_wheel_create, .-_li_wheel_create
	.global _li_wheel_first
	.type	_li_wheel_first, @function
_li_wheel_first:
	movm [d2],(sp)
	add -12,sp
	mov d0,d2
	mov 912,d0
	add d2,d0
	call _fw_fetch,[],0
	cmp 0,d0
	beq .L263
	mov d2,d0
	call _show,[],0
.L263:
	call _fw_first_drawn,[],0
	ret [d2],16
	.size	_li_wheel_first, .-_li_wheel_first
	.global _li_wheel_update
	.type	_li_wheel_update, @function
_li_wheel_update:
	movm [d2],(sp)
	add -12,sp
	mov d0,d2
	mov d1,d0
	call _fw_is_wheel_data,[],0
	cmp 0,d0
	beq .L268
	mov 912,d0
	add d2,d0
	call _fw_fetch,[],0
	cmp 0,d0
	beq .L268
	mov d2,d0
	call _show,[],0
.L268:
	ret [d2],16
	.size	_li_wheel_update, .-_li_wheel_update
	.global _li_exif
	.type	_li_exif, @function
_li_exif:
	movm [d2,d3,a2,a3],(sp)
	add -88,sp
	mov d0,a3
	mov (2388,a3),d2
	cmp 0,d2
	bne .L277
	movhu (2806,a3),d0
	cmp d2,d0
	bne .L277
	movhu (2808,a3),d0
	cmp d2,d0
	bne .L277
	movhu (2810,a3),d0
	cmp d2,d0
	bne .L277
	movbu (2480,a3),d0
	cmp 32,d0
	bhi .L277
	movbu (2844,a3),d0
	cmp 32,d0
	bhi .L277
	mov d2,(32,sp)
	mov d2,(16,sp)
	mov d2,a2
	mov d2,d3
	mov -1,d0
	mov d0,(24,sp)
.L289:
	mov d3,d1
	asl2 d1
	mov d1,a1
	mov (-1581937984,a1),d1
	mov d1,(36,sp)
	cmp 0,d3
	bne .L279
	xor 1279541571,d1
	jmp .L322
.L279:
	cmp 1,d3
	bne .L281
	mov d1,d0
	xor 827543109,d0
.L323:
	mov a2,d1
	or d0,d1
.L322:
	mov d1,a2
	jmp .L280
.L281:
	cmp 2,d3
	bne .L282
	mov d1,d0
	xor 33554433,d0
	jmp .L323
.L282:
	cmp 3,d3
	bne .L283
	cmp 0,a2
	bne .L277
	mov d1,d0
	exthu d0
	cmp 10,d0
	bne .L277
	lsr 16,d1
	mov -1,a0
	add d1,a0
	cmp 9,a0
	bhi .L277
	mov 12,d0
	mul d0,d1
	add -4,d1
	mov d1,(16,sp)
	jmp .L280
.L283:
	cmp 5,d3
	bne .L286
	mov 0,a1
	mov a1,(36,sp)
	mov d1,(32,sp)
	jmp .L280
.L286:
	mov d3,a1
	mov (16,sp),a0
	sub a0,a1
	cmp 11,a1
	bhi .L280
	mov a1,d0
	asl2 d0
	mov sp,a1
	add 88,a1
	add d0,a1
	mov d1,(-48,a1)
.L280:
	mov 4,d0
	mov d0,(12,sp)
	mov sp,a0
	mov 36,d1
	add a0,d1
	mov (24,sp),d0
	call _crc_add,[],0
	mov d0,(24,sp)
	inc d3
	cmp 128,d3
	bne .L289
	clr d1
	movbu d1,(71,sp)
	not d0
	mov (32,sp),a1
	cmp a1,d0
	bne .L277
	movbu (40,sp),d0
	cmp 0,d0
	beq .L291
	mov 2480,a0
	add a3,a0
	mov 2512,d1
	add a3,d1
	mov sp,a1
	add 40,a1
.L293:
	movbu (a1),d0
	mov d0,d3
	extbu d3
	cmp 0,d3
	beq .L292
	inc a1
.L292:
	movbu d0,(a0)
	inc a0
	cmp a0,d1
	bne .L293
	mov 2844,a0
	add a3,a0
	mov 2876,d1
	add a3,d1
	mov sp,a1
	add 40,a1
.L295:
	movbu (a1),d0
	mov d0,d3
	extbu d3
	cmp 0,d3
	beq .L294
	inc a1
.L294:
	movbu d0,(a0)
	inc a0
	cmp a0,d1
	bne .L295
.L291:
	mov (72,sp),d3
	cmp 0,d3
	beq .L296
	mov 1,a2
	mov a2,(12,sp)
	mov d3,d1
	mov 2388,d0
	add a3,d0
	call _put_rational,[],0
	mov a2,(12,sp)
	mov d3,d1
	mov 2448,d0
	add a3,d0
	call _put_rational,[],0
	mov a2,(12,sp)
	mov d3,d1
	mov 2456,d0
	add a3,d0
	call _put_rational,[],0
	add 50,d3
	mov 100,d0
	clr d1
	mov d1,mdr
	divu d0,d3
	movhu d3,(2886,a3)
	movhu d3,(2884,a3)
.L296:
	mov (76,sp),d3
	cmp 0,d3
	beq .L277
	mov d3,d1
	mov 15,d0
.L297:
	btst 32768,d1
	bne .L325
	add d1,d1
	add -1,d0
	jmp .L297
.L325:
	mov 12,a2
.L300:
	mul d1,d1
	mov d1,a0
	add d2,d2
	lsr 15,d1
	cmp 0,a0
	bge .L299
	mov a0,d1
	lsr 16,d1
	or 1,d2
.L299:
	add -1,a2
	bne .L300
	asl 12,d0
	or d2,d0
	mov 4,d1
	add d0,d1
	cmp 27213,d1
	bls .L301
	add -27209,d0
	lsr 3,d0
	mov d0,a2
.L301:
	mov 10,d2
	mov d2,(12,sp)
	mov d3,d1
	mov 2396,d0
	add a3,d0
	call _put_rational,[],0
	mov d2,(12,sp)
	mov d3,d1
	mov 2464,d0
	add a3,d0
	call _put_rational,[],0
	mov d2,(12,sp)
	mov d3,d1
	mov 2472,d0
	add a3,d0
	call _put_rational,[],0
	mov a2,(2372,a3)
	mov 256,d0
	mov d0,(2376,a3)
	mov a2,d0
	movhu d0,(2882,a3)
	movhu d0,(2880,a3)
	movhu d0,(2890,a3)
.L277:
	ret [d2,d3,a2,a3],104
	.size	_li_exif, .-_li_exif
	.section	.rodata
	.align 1
	.type	_texts.0, @object
	.size	_texts.0, 18
_texts.0:
	.hword	70
	.zero	4
	.hword	46
	.zero	4
	.hword	109
	.hword	109
	.zero	2
.LC15:
	.string	"Lens Name"
.LC16:
	.string	"Focal Length"
.LC17:
	.string	"Aperture Value"
	.align 2
	.type	_names.1, @object
	.size	_names.1, 12
_names.1:
	.long	.LC15
	.long	.LC16
	.long	.LC17
	.ident	"GCC: (GNU) 16.2.0"
