	.file	"osd.c"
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
	bne .L3
.L2:
	asl2 d1
	add d1,d1
	mov d1,a0
	mov (-1581350408,a0),d0
.L3:
	mov d0,d1
	lsr 1,d1
	add d1,d1
	mov -1610612736,a0
	add d1,a0
	cmp 536870911,a0
	bls .L1
	add 1610612736,d1
	cmp 536870911,d1
	bls .L1
	clr d0
.L1:
	rets
	.size	_prop, .-_prop
	.type	_dof_muldiv, @function
_dof_muldiv:
	movm [d2,d3,a2,a3],(sp)
	add -12,sp
	mov d1,d2
	mov (40,sp),a1
	mov d0,d1
	exthu d1
	mov d0,d3
	lsr 16,d3
	mov d2,d0
	exthu d0
	mov d0,a2
	lsr 16,d2
	mov d2,(4,sp)
	mov d1,d2
	mul d0,d2
	mov (4,sp),d0
	mul d0,d1
	mov d1,(sp)
	mov a2,d0
	mul d3,d0
	mov d0,(8,sp)
	mov d2,d0
	lsr 16,d0
	exthu d1
	add d1,d0
	movhu (8,sp),d1
	add d1,d0
	exthu d2
	mov d0,d1
	asl 16,d1
	or d1,d2
	mov (sp),d1
	lsr 16,d1
	mov d1,a2
	mov (8,sp),d1
	lsr 16,d1
	mov a2,a0
	add d1,a0
	mov (4,sp),d1
	mul d1,d3
	mov d3,d1
	add a0,d1
	lsr 16,d0
	add d0,d1
	mov a1,d0
	lsr 1,d0
	mov d2,a0
	add d0,a0
	cmp a0,d0
	bls .L10
	inc d1
.L10:
	cmp a1,d1
	bcc .L15
	mov 31,a3
	clr d0
.L14:
	mov d1,d3
	add d3,d3
	mov d3,mdr
	mov a0,d2
	mov a3,d3
	lsr d3,d2
	and 1,d2
	mov mdr,d3
	or d3,d2
	mov d2,a2
	cmp 0,d1
	mov d2,d1
	blt .L12
	cmp d2,a1
	bhi .L13
.L12:
	sub a1,d1
	mov 1,d2
	mov a3,d3
	asl d3,d2
	or d2,d0
.L13:
	add -1,a3
	cmp -1,a3
	bne .L14
	jmp .L9
.L15:
	mov -1,d0
.L9:
	ret [d2,d3,a2,a3],28
	.size	_dof_muldiv, .-_dof_muldiv
	.type	_af_mf, @function
_af_mf:
	mov (-1581136916),d0
	cmp 0,d0
	beq .L19
	mov d0,a0
	movbu (6,a0),d0
	xor 1,d0
	add -1,d0
	lsr 31,d0
.L19:
	rets
	.size	_af_mf, .-_af_mf
	.type	_pack, @function
_pack:
	movm [d2,d3,a2,a3],(sp)
	add -28,sp
	mov d0,(48,sp)
	mov d1,(52,sp)
	mov (64,sp),d0
	mov (60,sp),d1
	add d0,d1
	mov d1,(24,sp)
	mov (60,sp),a0
	inc4 a0
	mov (52,sp),d0
	add -1,d0
	asl 12,d0
	mov (56,sp),d1
	add -1,d1
	or d1,d0
	or 50331648,d0
	mov (60,sp),a1
	mov d0,(a1)
	mov 0,a3
	mov a3,(8,sp)
	mov a3,d0
.L24:
	mov (8,sp),a1
	mov (56,sp),a3
	cmp a3,a1
	beq .L40
	mov 0,a2
.L35:
	mov (52,sp),a1
	cmp a1,a2
	bcc .L41
	mov 10,d2
	mul d0,d2
	mov 1,a1
	add a2,a1
	mov 4,d1
	add a2,d1
	mov d1,(16,sp)
	mov (48,sp),d1
	mov a2,a3
	add d1,a3
	movbu (a3),d1
	movbu d1,(3,sp)
	movbu (3,sp),d1
	mov d1,(4,sp)
.L25:
	mov a1,a3
	sub a2,a3
	mov a3,(12,sp)
	mov (52,sp),d1
	cmp a1,d1
	beq .L26
	mov (48,sp),d1
	mov a1,a3
	add d1,a3
	movbu (a3),d1
	mov (4,sp),d3
	cmp d3,d1
	bne .L26
	inc a1
	mov (16,sp),d3
	cmp d3,a1
	bne .L25
	mov 4,a1
	mov a1,(12,sp)
.L26:
	movbu (3,sp),d1
	asl2 d1
	mov (12,sp),d3
	add -1,d3
	or d3,d1
	mov d1,a3
	cmp 0,d0
	bne .L29
	mov 8,a1
	add a0,a1
	mov (24,sp),d1
	cmp a1,d1
	bcs .L23
	mov d0,(4,a0)
	mov d0,(a0)
	jmp .L31
.L29:
	cmp 31,d2
	bls .L31
	asl d2,d1
	jmp .L38
.L31:
	mov a3,d3
	asl d2,d3
	mov (a0),d1
	or d1,d3
	mov d3,(a0)
	cmp 22,d2
	bls .L32
	mov 32,d3
	sub d2,d3
	mov a3,d1
	lsr d3,d1
.L38:
	mov (4,a0),d2
	or d2,d1
	mov d1,(4,a0)
.L32:
	inc d0
	cmp 6,d0
	bne .L33
	add 8,a0
	clr d0
.L33:
	mov (12,sp),d3
	add d3,a2
	jmp .L35
.L41:
	mov (8,sp),a3
	inc a3
	mov a3,(8,sp)
	mov (48,sp),d3
	add a1,d3
	mov d3,(48,sp)
	jmp .L24
.L40:
	clr d1
	sub d0,d1
	or d0,d1
	lsr 31,d1
	asl2 d1
	add d1,d1
	mov (60,sp),a1
	sub a1,a0
	mov d1,d0
	add a0,d0
.L23:
	ret [d2,d3,a2,a3],44
	.size	_pack, .-_pack
	.type	_pack4, @function
_pack4:
	movm [d2,d3,a2,a3],(sp)
	add -28,sp
	mov d0,a1
	mov (60,sp),d0
	add 4,d0
	mov (64,sp),a0
	mov (60,sp),d2
	add a0,d2
	mov d2,(12,sp)
	mov -1,d2
	add d1,d2
	asl 12,d2
	mov (56,sp),d3
	add -1,d3
	or d3,d2
	or 33554432,d2
	mov (60,sp),a0
	mov d2,(a0)
	mov 0,a3
	mov a3,(8,sp)
.L43:
	mov (8,sp),d3
	mov (56,sp),a0
	cmp a0,d3
	beq .L50
	mov d0,a2
	mov 0,a0
.L51:
	mov a2,d0
	cmp d1,a0
	bcc .L48
	mov 1,d0
	add a0,d0
	mov 16,d2
	add a0,d2
	mov d2,(16,sp)
	mov a1,a3
	add a0,a3
	mov a3,(24,sp)
.L49:
	mov d0,d3
	sub a0,d3
	mov d3,(sp)
	cmp d0,d1
	beq .L44
	mov a1,a3
	add d0,a3
	movbu (a3),d3
	mov (24,sp),a3
	movbu (a3),d2
	cmp d2,d3
	bne .L44
	inc d0
	mov (16,sp),d2
	cmp d2,d0
	bne .L49
	mov 16,d0
	mov d0,(sp)
.L44:
	mov (12,sp),d2
	cmp a2,d2
	beq .L53
	mov a1,a3
	add a0,a3
	movbu (a3),d3
	asl2 d3
	asl2 d3
	mov (sp),d0
	add -1,d0
	or d3,d0
	movbu d0,(a2)
	mov (sp),d0
	add d0,a0
	inc a2
	jmp .L51
.L48:
	mov (8,sp),d2
	inc d2
	mov d2,(8,sp)
	add d1,a1
	jmp .L43
.L50:
	mov (60,sp),a3
	sub a3,d0
	jmp .L42
.L53:
	clr d0
.L42:
	retf [d2,d3,a2,a3],44
	.size	_pack4, .-_pack4
	.type	_pack_item, @function
_pack_item:
	movm [d2],(sp)
	add -24,sp
	cmp 0,d0
	bne .L57
	mov _pack4,a1
	jmp .L56
.L57:
	mov _pack,a1
.L56:
	mov 6,d2
	mul d2,d0
	mov _PLACES,a0
	add d0,a0
	movhu (4,a0),d0
	mov d0,(20,sp)
	mov d1,(16,sp)
	movhu (2,a0),d0
	mov d0,(12,sp)
	movhu (a0),d1
	mov _SCRATCH,d0
	calls (a1)
	ret [d2],28
	.size	_pack_item, .-_pack_item
	.type	_item_put, @function
_item_put:
	movm [d2,d3,a2],(sp)
	add -12,sp
	mov 108,d1
	mul d0,d1
	mov d1,a2
	movbu (_O+117,a2),d3
	xor 1,d3
	mov d3,d2
	extbu d2
	mov 3,d1
	mul d0,d1
	add d2,d1
	asl2 d1
	mov d1,a0
	mov (_BITS,a0),d1
	call _pack_item,[],0
	cmp 0,d0
	beq .L59
	mov 24,d1
	mul d1,d2
	mov a2,a0
	add d2,a0
	mov d0,(_O+40,a0)
	movbu d3,(_O+116,a2)
	mov 1,d0
	movbu d0,(_O+119,a2)
.L59:
	ret [d2,d3,a2],24
	.size	_item_put, .-_item_put
	.type	_gui_live_view, @function
_gui_live_view:
	movbu (1637496640),d0
	cmp 1,d0
	bne .L67
	movbu (1637496641),d0
	xor 8,d0
	add -1,d0
	lsr 31,d0
	rets
.L67:
	clr d0
	rets
	.size	_gui_live_view, .-_gui_live_view
	.type	_visible, @function
_visible:
	movm [d2,a2],(sp)
	add -12,sp
	mov 33569,d0
	call _prop,[],0
	mov d0,a2
	mov (-1581146184),d2
	movbu (_O),d0
	cmp 0,d0
	bne .L70
.L72:
	clr d0
	jmp .L71
.L70:
	movhu (1633578460),d0
	btst 16,d0
	bne .L72
	call _gui_live_view,[],0
	extbu d0
	cmp 0,d0
	beq .L72
	mov (1633631912),d0
	cmp 61441,d0
	bne .L72
	cmp 1,d2
	beq .L73
	cmp 6,d2
	bne .L72
.L73:
	cmp 0,a2
	beq .L72
	movbu (a2),d0
	not d0
	inc d0
	lsr 31,d0
.L71:
	ret [d2,a2],20
	.size	_visible, .-_visible
	.type	_item_show, @function
_item_show:
	movm [d2,d3,a2],(sp)
	add -12,sp
	mov d1,a2
	mov 108,d2
	mul d0,d2
	mov d2,a0
	movbu (_O+116,a0),d3
	mov d3,d1
	extbu d1
	cmp 255,d1
	beq .L85
	movbu d3,(_O+117,a0)
	mov -1,d3
	movbu d3,(_O+116,a0)
.L85:
	mov a2,d1
	extbu d1
	cmp 0,d1
	bne .L86
.L88:
	mov 2,d2
	jmp .L87
.L86:
	mov 108,d1
	mul d0,d1
	mov _O,a0
	add d1,a0
	movbu (119,a0),d1
	cmp 0,d1
	beq .L88
	movbu (117,a0),d2
.L87:
	mov 108,d1
	mul d0,d1
	mov _O,a2
	add d1,a2
	mov 112,a0
	add a2,a0
	mov (a0),d1
	cmp 0,d1
	beq .L84
	movbu (118,a2),d1
	cmp d2,d1
	beq .L84
	mov 27,d1
	mul d0,d1
	add 25,d1
	add d2,d1
	asl2 d1
	add _O,d1
	mov (a0),d0
	call _fw_image,[],0
	movbu d2,(118,a2)
.L84:
	ret [d2,d3,a2],24
	.size	_item_show, .-_item_show
	.type	_battery_show, @function
_battery_show:
	movm [a2],(sp)
	add -12,sp
	mov (_O+8),a0
	cmp 0,a0
	beq .L100
	mov (a0),d0
	cmp 1624215480,d0
	bne .L100
	mov (888,a0),d0
	call _fw_visible,[],0
	mov 1,d1
	cmp 1,d0
	beq .L102
	clr d1
.L102:
	movbu d1,(_O+2)
	movbu (_O+2),d1
	clr d0
	call _item_show,[],0
.L100:
	ret [a2],16
	.size	_battery_show, .-_battery_show
	.type	_item_make, @function
_item_make:
	movm [d2,d3,a2],(sp)
	add -12,sp
	mov d0,d2
	mov d1,a2
	mov (1633584060),a0
	movhu (76,a0),d0
	cmp 2,d0
	bhi .L110
	movhu (78,a0),d0
	cmp 1,d0
	bhi .L110
	mov 88,d1
	mul d2,d1
	add _RECORDS,d1
	mov a2,d0
	call _fw_widget,[],0
	mov a0,d3
	cmp 0,a0
	beq .L110
	mov a0,d1
	mov a2,d0
	call _fw_append,[],0
	cmp 0,d0
	beq .L110
	mov a2,d1
	mov d3,d0
	call _fw_attach,[],0
	mov 1,d1
	add d2,d1
	mov 108,d0
	mul d0,d1
	add _O,d1
	mov d3,d0
	call _fw_image,[],0
	mov 108,d0
	mul d0,d2
	mov 2,d0
	mov d2,a0
	movbu d0,(_O+118,a0)
	mov d3,(_O+112,a0)
.L110:
	ret [d2,d3,a2],24
	.size	_item_make, .-_item_make
	.type	_afc_sm_fail.constprop.0, @function
_afc_sm_fail.constprop.0:
	mov d0,a0
	mov (_C+56),d0
	cmp 0,d0
	bne .L120
	mov d1,(_C+56)
.L120:
	mov (_C),d0
	cmp 0,d0
	beq .L121
	mov -1,d1
	add d0,d1
	clr d0
	cmp 1,d1
	bhi .L119
	mov d0,(_C+48)
	movbu d0,(_C+52)
	mov (8,a0),d1
	mov d1,(_C+24)
	movbu d0,(_C+28)
	mov (a0),d0
	mov 3,d1
	mov d1,(_C)
	mov d0,(_C+4)
	mov 2,d0
	rets
.L121:
	mov (a0),d1
	mov 4,a0
	mov a0,(_C)
	mov d1,(_C+4)
.L119:
	rets
	.size	_afc_sm_fail.constprop.0, .-_afc_sm_fail.constprop.0
	.type	_sample, @function
_sample:
	movm [d2,d3,a2,a3],(sp)
	add -20,sp
	mov d0,a2
	mov d1,d2
	mov 34001,d0
	call _prop,[],0
	cmp 0,d0
	beq .L134
	mov d0,a0
	movbu (a0),d3
	xor 2,d3
	add -1,d3
	lsr 31,d3
	jmp .L126
.L134:
	mov d0,d3
.L126:
	mov 34994,d0
	call _prop,[],0
	mov d0,a0
	cmp 0,d0
	beq .L127
	movhu (a0),d0
	cmp 80,d0
	bhi .L127
	movhu (a0),d0
	mov d0,a1
	add a1,a1
	movbu (-1581136366,a1),d0
	cmp 0,d0
	beq .L127
	movhu (a0),d0
	mov d0,a0
	add a0,a0
	movbu (-1581136367,a0),d1
	cmp 0,d3
	bne .L128
	cmp 80,d1
	bls .L129
	jmp .L144
.L127:
	cmp 0,d3
	beq .L144
.L128:
	mov 1152,a3
	add d2,a3
	mov a3,(12,sp)
	clr d1
	mov d1,a1
	mov d1,a0
.L132:
	mov a0,d0
	clr d3
	mov d3,mdr
	mov 9,d3
	divu d3,d0
	mov mdr,d3
	asl2 d0
	asl2 d0
	add d3,d0
	asl2 d0
	mov (12,sp),a3
	add d0,a3
	mov (a3),d0
	cmp a1,d0
	bls .L131
	mov d0,a1
	mov a0,d1
.L131:
	inc a0
	cmp 81,a0
	bne .L132
	jmp .L129
.L144:
	mov 40,d1
.L129:
	movbu (a2),d3
	clr d0
	mov d0,mdr
	mov 9,d0
	divu d0,d1
	mov mdr,d0
	asl2 d1
	asl2 d1
	add d0,d1
	asl2 d1
	mov d2,a1
	add d1,a1
	mov _O+512,a0
.L133:
	mov (a1),d1
	mov (a0),d0
	xor d1,d0
	clr d2
	sub d0,d2
	or d2,d0
	lsr 31,d0
	or d3,d0
	mov d0,d3
	mov d1,(a0)
	add 576,a1
	inc4 a0
	mov _O+524,a3
	cmp a0,a3
	bne .L133
	movbu d0,(a2)
	mov d1,(_O+520)
	mov d1,(4,a2)
	mov (48,sp),d0
	movbu d0,(8,a2)
	ret [d2,d3,a2,a3],36
	.size	_sample, .-_sample
	.type	_fmt_dist.isra.0, @function
_fmt_dist.isra.0:
	movm [d2,d3,a2,a3],(sp)
	add -4,sp
	mov d0,a0
	cmp 0,d1
	beq .L163
	cmp -1,d1
	bne .L150
	mov 126,d0
	movbu d0,(a0)
	clr d0
	movbu d0,(1,a0)
	jmp .L147
.L150:
	cmp 99,d1
	bhi .L160
	cmp 9,d1
	bls .L152
	mov 10,d2
	mov d1,d0
	clr d3
	mov d3,mdr
	divu d2,d0
	add 48,d0
	movbu d0,(a0)
	inc a0
.L152:
	mov 10,d0
	clr d2
	mov d2,mdr
	divu d0,d1
	mov mdr,d0
	add 48,d0
	movbu d0,(a0)
	mov 109,d0
	movbu d0,(1,a0)
	movbu d0,(2,a0)
	clr d0
	movbu d0,(3,a0)
	jmp .L147
.L160:
	mov 0,a1
	mov 1,d2
.L151:
	mov d1,d0
	clr d3
	mov d3,mdr
	divu d2,d0
	mov mdr,d3
	cmp 999,d0
	bls .L165
	mov 10,d0
	mul d0,d2
	inc a1
	jmp .L151
.L165:
	mov d3,d1
	add d1,d1
	cmp d1,d2
	bhi .L154
	inc d0
	cmp 1000,d0
	bne .L154
	inc a1
	mov 100,d0
.L154:
	mov a1,d1
	asl2 d1
	add d1,d1
	mov d1,a2
	movbu (_fmt_units+4,a2),d1
	extb d1
	mov 10,d2
	clr d3
	mov d3,mdr
	divu d2,d0
	mov mdr,d3
	mov d3,a2
	mov 48,d3
	add a2,d3
	movbu d3,(3,sp)
	clr d3
	mov d3,mdr
	divu d2,d0
	mov mdr,d2
	add 48,d2
	movbu d2,(2,sp)
	add 48,d0
	movbu d0,(1,sp)
	mov 3,d3
	sub d1,d3
	clr d2
.L156:
	cmp d3,d2
	bne .L161
	mov 1,a3
	add a0,a3
	mov 46,d0
	movbu d0,(a0)
	jmp .L155
.L161:
	mov a0,a3
.L155:
	mov 1,a0
	add a3,a0
	mov sp,a2
	mov 1,d0
	add a2,d0
	mov d2,a2
	add d0,a2
	movbu (a2),d0
	movbu d0,(a3)
	inc d2
	cmp 3,d2
	bne .L156
	cmp 0,d1
	bge .L157
	mov 2,a0
	add a3,a0
	mov 48,d0
	movbu d0,(1,a3)
.L157:
	mov a1,d0
	asl2 d0
	add d0,d0
	mov d0,a1
	mov (_fmt_units,a1),d3
	clr d0
.L158:
	mov d0,a1
	add d3,a1
	movbu (a1),d2
	mov d2,d1
	extbu d1
	cmp 0,d1
	beq .L166
	mov a0,a1
	add d0,a1
	movbu d2,(a1)
	inc d0
	jmp .L158
.L166:
	add d0,a0
.L163:
	movbu d1,(a0)
.L147:
	ret [d2,d3,a2,a3],20
	.size	_fmt_dist.isra.0, .-_fmt_dist.isra.0
	.type	_panel_on_screen, @function
_panel_on_screen:
	mov (1633584060),a0
	cmp 0,a0
	beq .L168
	mov (412,a0),d1
	mov -1610612736,d0
	add d1,d0
	cmp 536870911,d0
	bls .L169
	mov 1610612736,d0
	add d1,d0
	cmp 536870911,d0
	bls .L169
.L168:
	clr d0
	jmp .L167
.L169:
	btst 1,d1
	bne .L168
	mov d1,d0
	mov d1,a1
	mov (a1),a0
	cmp 1623818268,a0
	beq .L167
	and 1,d0
.L167:
	mov d0,a0
	rets
	.size	_panel_on_screen, .-_panel_on_screen
	.type	_tell_screen, @function
_tell_screen:
	movm [d2,d3,a2,a3],(sp)
	add -20,sp
	call _panel_on_screen,[],0
	mov a0,(12,sp)
	call _visible,[],0
	mov _O,a2
	mov (12,sp),a0
	cmp 0,a0
	beq .L179
	mov (12,a2),d1
	cmp 0,d1
	bne .L197
	movbu (a2),d2
	jmp .L180
.L197:
	clr d2
.L180:
	mov (112,a2),d1
	cmp 0,d1
	beq .L182
	movbu (2,a2),d1
	cmp 0,d1
	beq .L182
	movbu (116,a2),d1
	cmp 255,d1
	bne .L198
	movbu (118,a2),d1
	movbu (119,a2),d3
	cmp 0,d3
	beq .L199
	movbu (117,a2),d3
	jmp .L185
.L199:
	mov 2,d3
.L185:
	xor d3,d1
	not d1
	inc d1
	lsr 31,d1
	jmp .L184
.L198:
	mov 1,d1
.L184:
	or d1,d2
.L182:
	mov (12,a2),d1
	cmp a0,d1
	bne .L186
	mov 1,a0
.L191:
	mov a0,d1
	mov 108,d3
	mul d3,d1
	mov a2,a3
	add d1,a3
	mov (112,a3),d1
	cmp 0,d1
	beq .L187
	movbu (116,a3),d1
	cmp 255,d1
	bne .L201
	movbu (118,a3),d1
	mov d0,d3
	extbu d3
	cmp 0,d3
	beq .L188
	movbu (119,a3),d3
	cmp 0,d3
	bne .L189
.L188:
	mov 2,a3
	jmp .L190
.L189:
	movbu (117,a3),d3
	mov d3,a3
.L190:
	mov a3,d3
	xor d3,d1
	not d1
	inc d1
	lsr 31,d1
	jmp .L187
.L201:
	mov 1,d1
.L187:
	or d1,d2
	inc a0
	cmp 4,a0
	bne .L191
.L186:
	extbu d2
	cmp 0,d2
	bne .L192
.L179:
	clr d0
	mov d0,(20,a2)
	jmp .L178
.L192:
	movbu (16,a2),d0
	cmp 0,d0
	bne .L194
.L196:
	clr d0
	mov d0,(20,a2)
	mov 1,d0
	movbu d0,(16,a2)
	mov 32327,d0
	call _fw_post,[],0
	cmp 0,d0
	bne .L178
	movbu d0,(16,a2)
	jmp .L178
.L194:
	mov (20,a2),d0
	inc d0
	mov d0,(20,a2)
	cmp 19,d0
	bhi .L196
.L178:
	ret [d2,d3,a2,a3],36
	.size	_tell_screen, .-_tell_screen
	.global _memset
	.type	_memset, @function
_memset:
	movm [a2],(sp)
	mov (16,sp),a1
	mov 0,a0
.L214:
	cmp a0,a1
	beq .L217
	mov a0,a2
	add d0,a2
	movbu d1,(a2)
	inc a0
	jmp .L214
.L217:
	mov d0,a0
	retf [a2],4
	.size	_memset, .-_memset
	.type	_item_text, @function
_item_text:
	movm [d2,d3,a2,a3],(sp)
	add -52,sp
	mov d0,d2
	mov d1,a3
	mov 108,d0
	mul d2,d0
	mov _O,a0
	add d0,a0
	movbu (119,a0),d1
	cmp 0,d1
	beq .L219
	movbu (132,a0),d3
	movbu (80,sp),d1
	cmp d1,d3
	bne .L219
	mov 120,d1
	add d0,d1
	clr d0
.L220:
	mov a3,a1
	add d0,a1
	mov d0,a2
	add d1,a2
	movbu (_O,a2),d3
	mov d3,a0
	movbu (a1),d3
	cmp d3,a0
	bne .L219
	inc d0
	cmp 12,d0
	bne .L220
	jmp .L218
.L219:
	mov 108,d0
	mul d2,d0
	mov _O,a0
	add d0,a0
	movbu (116,a0),d0
	cmp 255,d0
	bne .L218
	movbu (117,a0),d0
	xor 1,d0
	movbu (118,a0),d1
	extbu d0
	cmp d0,d1
	beq .L218
	mov 6,d0
	mul d2,d0
	mov _PLACES,a0
	add d0,a0
	movhu (2,a0),d0
	movhu (a0),d3
	mov d3,(32,sp)
	mul d3,d0
	mov d0,(12,sp)
	clr d1
	mov _SCRATCH,d0
	call _memset,[],0
	movbu (80,sp),d0
	cmp 0,d2
	beq .L222
	inc d0
	mov 16,d1
	jmp .L223
.L222:
	cmp 3,d0
	beq .L236
	mov 4,d0
	jmp .L249
.L236:
	mov 9,d0
.L249:
	mov 1,d1
.L223:
	movbu d1,(49,sp)
	movbu d0,(50,sp)
	movbu (80,sp),d3
	movbu d3,(51,sp)
	mov a3,a1
	clr d1
.L224:
	movbu (a1),d0
	mov d0,a2
	cmp 0,d0
	beq .L235
	clr d0
.L234:
	mov d0,d3
	asl2 d3
	mov d3,a0
	movbu (_LETTERS,a0),d3
	cmp 0,d3
	beq .L225
	cmp a2,d3
	beq .L225
	inc d0
	jmp .L234
.L225:
	asl2 d0
	mov _LETTERS,a0
	add d0,a0
	movbu (1,a0),d0
	mov d0,(16,sp)
	add d1,d0
	mov d0,(36,sp)
	mov (32,sp),d3
	cmp d0,d3
	bcc .L227
.L235:
	mov 108,d1
	mul d2,d1
	mov d1,a2
	clr d0
	jmp .L228
.L227:
	movhu (2,a0),d0
	asl2 d0
	add d0,d0
	mov d0,(28,sp)
	mov (16,sp),d0
	add d0,d0
	mov d0,(40,sp)
	mov 20,d3
	mov d3,(24,sp)
.L229:
	mov 0,a0
	mov _SCRATCH,a2
	add d1,a2
	mov a2,(44,sp)
.L233:
	mov (16,sp),d0
	cmp a0,d0
	bls .L251
	mov a0,a2
	add a2,a2
	mov (28,sp),d3
	add a2,d3
	mov d3,d0
	lsr 3,d0
	mov d0,a2
	movbu (_LETTER_BITS,a2),d0
	and 7,d3
	asr d3,d0
	and 3,d0
	beq .L230
	mov (44,sp),a2
	add a0,a2
	mov a2,(20,sp)
	mov sp,a2
	add 48,a2
	add d0,a2
	movbu (a2),d0
	mov (20,sp),a2
	movbu d0,(a2)
.L230:
	inc a0
	jmp .L233
.L251:
	mov (28,sp),d3
	mov (40,sp),a0
	add a0,d3
	mov d3,(28,sp)
	mov (24,sp),a2
	add -1,a2
	mov a2,(24,sp)
	mov (32,sp),d3
	add d3,d1
	cmp 0,a2
	bne .L229
	inc a1
	mov (36,sp),d1
	jmp .L224
.L228:
	mov a3,a0
	add d0,a0
	movbu (a0),d1
	mov a2,a1
	add d0,a1
	movbu d1,(_O+120,a1)
	inc d0
	cmp 12,d0
	bne .L228
	mov 108,d0
	mul d2,d0
	movbu (80,sp),d3
	mov d0,a0
	movbu d3,(_O+132,a0)
	mov d2,d0
	call _item_put,[],0
.L218:
	ret [d2,d3,a2,a3],68
	.size	_item_text, .-_item_text
	.type	_read_battery, @function
_read_battery:
	movm [d2,d3,a2,a3],(sp)
	add -44,sp
	clr d0
	mov d0,(32,sp)
	mov d0,(36,sp)
	mov d0,(40,sp)
	movhu (-1581284344),d1
	mov (_O+480),a0
	cmp d1,a0
	beq .L253
	mov d1,(_O+480)
	movhu d0,(_O+470)
	mov -1,d2
	movbu d2,(_O+472)
	mov d0,(_O+476)
.L253:
	cmp 512,d1
	beq .L254
	clr d0
	movbu d0,(_O+119)
	jmp .L252
.L254:
	call _gui_live_view,[],0
	extbu d0
	cmp 0,d0
	beq .L256
	movbu (-1581284342),d0
	cmp 0,d0
	beq .L256
	movhu (-1581284332),d1
	movbu (_O+471),d0
	mov d0,d2
	add d2,d2
	add 7,d1
	mov d2,a0
	movhu d1,(_O+460,a0)
	inc d0
	mov 5,d1
	clr d2
	mov d2,mdr
	divu d1,d0
	mov mdr,d1
	movbu d1,(_O+471)
	movbu (_O+470),d0
	mov d0,d1
	extbu d1
	cmp 4,d1
	bhi .L257
	mov 1,d1
	add d0,d1
	mov d1,d0
	movbu d1,(_O+470)
.L257:
	extbu d0
	mov _O+460,a2
	mov 0,a1
.L258:
	mov a1,a0
	add a0,a0
	mov sp,a3
	add 22,a3
	add a3,a0
	mov a1,d1
.L262:
	cmp 0,d1
	beq .L259
	movhu (-2,a0),d2
	mov d2,d3
	exthu d3
	mov d3,(16,sp)
	movhu (a2),d3
	mov d3,a3
	mov (16,sp),d3
	cmp a3,d3
	bls .L259
	add -1,d1
	movhu d2,(a0)
	add -2,a0
	jmp .L262
.L259:
	add d1,d1
	mov sp,a3
	add 44,a3
	add d1,a3
	movhu (a2),d1
	movhu d1,(-22,a3)
	inc a1
	add 2,a2
	cmp d0,a1
	bcs .L258
	and 254,d0
	mov sp,a0
	add 44,a0
	add d0,a0
	movhu (-22,a0),d0
	asl2 d0
	asl2 d0
	movbu (_O+472),d1
	cmp 255,d1
	beq .L263
	mov (_O+476),a0
	cmp a0,d0
	bcs .L264
	sub a0,d0
	lsr 3,d0
	add a0,d0
	jmp .L263
.L264:
	mov a0,d2
	sub d0,d2
	lsr 3,d2
	mov a0,d0
	sub d2,d0
.L263:
	mov d0,(_O+476)
	mov 9770,d2
	mul d2,d0
	add 16000,d0
	cmp 102431999,d0
	bls .L273
	mov 32000,d2
	clr d3
	mov d3,mdr
	divu d2,d0
	mov d0,a0
	mov 1,d0
.L267:
	mov d0,d2
	asl2 d2
	mov _batt_curve,a3
	add d2,a3
	movhu (a3),d3
	cmp d3,a0
	bcs .L266
	inc d0
	cmp 12,d0
	bne .L267
	mov 1000,d0
	jmp .L265
.L273:
	clr d0
.L265:
	cmp 255,d1
	beq .L268
	mov 10,d2
	mul d2,d1
	mov d1,a0
	add d2,a0
	cmp d0,a0
	bcs .L268
	mov d0,a0
	add d2,a0
	cmp a0,d1
	bls .L256
.L268:
	add 5,d0
	mov 10,d1
	clr d2
	mov d2,mdr
	divu d1,d0
	movbu d0,(_O+472)
.L256:
	movbu (_O+472),d0
	cmp 255,d0
	beq .L252
	cmp 99,d0
	bls .L269
	mov 49,d1
	movbu d1,(32,sp)
	mov sp,a1
	add 33,a1
	jmp .L270
.L269:
	cmp 9,d0
	bls .L274
	mov sp,a1
	add 32,a1
.L270:
	mov 1,a0
	add a1,a0
	mov 10,d1
	mov d0,d2
	clr d3
	mov d3,mdr
	divu d1,d2
	mov d3,mdr
	divu d1,d2
	mov mdr,d1
	add 48,d1
	movbu d1,(a1)
	jmp .L271
.L274:
	mov sp,a0
	add 32,a0
.L271:
	mov 10,d1
	mov d0,d2
	clr d3
	mov d3,mdr
	divu d1,d2
	mov mdr,d1
	add 48,d1
	movbu d1,(a0)
	mov 37,d1
	movbu d1,(1,a0)
	cmp 50,d0
	bls .L275
	mov 4,d0
	jmp .L272
.L275:
	mov 3,d0
.L272:
	extbu d0
	mov d0,(12,sp)
	mov sp,a0
	add 32,a0
	mov a0,d1
	clr d0
	call _item_text,[],0
	jmp .L252
.L266:
	asl2 d0
	mov _batt_curve-4,a2
	add d0,a2
	movhu (2,a3),d0
	movhu (2,a2),d2
	mov d2,a3
	mov d0,a1
	sub d2,a1
	movhu (a2),d0
	sub d0,a0
	sub d0,d3
	mov a1,d0
	mov a0,d2
	mul d2,d0
	clr d2
	mov d2,mdr
	divu d3,d0
	add a3,d0
	jmp .L265
.L252:
	ret [d2,d3,a2,a3],60
	.size	_read_battery, .-_read_battery
	.type	_start, @function
_start:
	movm [d2,d3,a2,a3],(sp)
	add -40,sp
	mov (_O+4),d2
	cmp 0,d2
	bne .L297
	call _fw_flush,[],0
	mov _PLACES,a0
	mov a0,(24,sp)
	mov _BITS,a3
	mov _O,a1
.L302:
	mov (24,sp),a0
	movhu (a0),d0
	movhu d0,(30,sp)
	movhu (2,a0),d0
	movhu d0,(32,sp)
	movhu (30,sp),d0
	movhu (32,sp),d1
	mul d1,d0
	mov d0,(12,sp)
	clr d1
	mov _SCRATCH,d0
	mov a1,(16,sp)
	call _memset,[],0
	mov (16,sp),a1
	cmp 0,d2
	beq .L306
	mov 8,d0
	jmp .L308
.L306:
	mov 4,d0
.L308:
	movhu d0,(34,sp)
	mov 28,a2
	add a1,a2
	mov a1,a0
	mov 12,d0
	add a3,d0
	mov d0,(36,sp)
.L301:
	mov (a3),d1
	mov 14,d0
	movhu d0,(a2)
	movhu (30,sp),d0
	movhu d0,(2,a2)
	movhu (32,sp),d0
	movhu d0,(4,a2)
	movhu (34,sp),d0
	movhu d0,(6,a2)
	clr d3
	mov d3,(8,a2)
	mov d3,(12,a2)
	mov d1,(16,a2)
	mov d3,(20,a2)
	mov a2,(100,a0)
	mov d2,d0
	mov a0,(20,sp)
	mov a1,(16,sp)
	call _pack_item,[],0
	mov d0,(12,a2)
	inc4 a3
	add 24,a2
	mov (20,sp),a0
	inc4 a0
	mov (16,sp),a1
	mov (36,sp),d0
	cmp d0,a3
	bne .L301
	mov 108,d0
	mul d2,d0
	mov _O,a2
	add d0,a2
	mov -1,d0
	movbu d0,(116,a2)
	mov 2,d1
	movbu d1,(118,a2)
	inc d2
	mov (24,sp),a0
	add 6,a0
	mov a0,(24,sp)
	add 108,a1
	cmp 4,d2
	bne .L302
	movhu d3,(_O+470)
	movbu d0,(_O+472)
	mov d3,(_O+476)
	mov 3072,d1
	mov _STACK,d0
	call _fw_task_create,[],0
	mov d0,d2
	mov d0,(_O+4)
.L297:
	mov 1,d0
	cmp 0,d2
	bgt .L303
	clr d0
.L303:
	ret [d2,d3,a2,a3],56
	.size	_start, .-_start
	.type	_live_info, @function
_live_info:
	movm [d2],(sp)
	add -12,sp
	mov d0,d2
	call _start,[],0
	and d0,d2
	movbu d2,(_O)
	mov (_O+4),d0
	cmp 0,d0
	ble .L311
	call _fw_wake,[],0
.L311:
	extbu d2
	cmp 0,d2
	beq .L313
	mov 695095080,d1
	clr d0
	jmp .L312
.L313:
	mov 1717980968,d1
	mov 41,d0
.L312:
	mov d1,(_LABEL_STATE)
	mov d0,(_LABEL_STATE+4)
	ret [d2],16
	.size	_live_info, .-_live_info
	.global _memcpy
	.type	_memcpy, @function
_memcpy:
	movm [d2,a2],(sp)
	mov (20,sp),a1
	mov 0,a0
.L316:
	cmp a0,a1
	beq .L319
	mov a0,a2
	add d1,a2
	movbu (a2),d2
	mov a0,a2
	add d0,a2
	movbu d2,(a2)
	inc a0
	jmp .L316
.L319:
	mov d0,a0
	retf [d2,a2],8
	.size	_memcpy, .-_memcpy
	.global _client_frame
	.type	_client_frame, @function
_client_frame:
	mov (32848),d1
	cmp 0,d1
	bne .L321
	mov (_C+60),d1
	inc d1
	mov d1,(_C+60)
	btst 512,d0
	beq .L323
	mov (_C+72),d0
	inc d0
	mov d0,(_C+72)
	jmp .L323
.L321:
	mov (_C_OTHER_CORE),d0
	inc d0
	mov d0,(_C_OTHER_CORE)
	rets
.L323:
	mov (_C+76),d0
	cmp 0,d0
	bne .L325
	movbu (-1581154276),d0
	cmp 1,d0
	bne .L320
.L325:
	clr d0
	movhu d0,(_C+660)
	mov (_C+68),d0
	inc d0
	mov d0,(_C+68)
.L320:
	rets
	.size	_client_frame, .-_client_frame
	.global _client_done
	.type	_client_done, @function
_client_done:
	mov (32848),d0
	cmp 0,d0
	bne .L328
	mov (_C+64),d0
	inc d0
	mov d0,(_C+64)
	rets
.L328:
	mov (_C_OTHER_CORE),d0
	inc d0
	mov d0,(_C_OTHER_CORE)
	rets
	.size	_client_done, .-_client_done
	.global _osd_message
	.type	_osd_message, @function
_osd_message:
	movm [d2,d3],(sp)
	add -16,sp
	mov d0,d2
	call _visible,[],0
	movbu d0,(15,sp)
	clr d0
	movbu d0,(_O+16)
	call _battery_show,[],0
	call _panel_on_screen,[],0
	cmp d2,a0
	bne .L331
	mov (_O+12),d0
	cmp d2,d0
	beq .L333
	mov (_O+12),d0
	cmp 0,d0
	bne .L331
	movbu (_O),d0
	cmp 0,d0
	beq .L331
	mov d2,(_O+12)
	mov 1,d3
.L334:
	mov d2,d1
	mov d3,d0
	call _item_make,[],0
	inc d3
	cmp 4,d3
	bne .L334
.L333:
	mov 1,d2
	movbu (15,sp),d3
.L335:
	mov d3,d1
	mov d2,d0
	call _item_show,[],0
	inc d2
	cmp 4,d2
	bne .L335
.L331:
	ret [d2,d3],24
	.size	_osd_message, .-_osd_message
	.global _osd_destroyed
	.type	_osd_destroyed, @function
_osd_destroyed:
	mov (_O+12),d1
	cmp d0,d1
	bne .L342
	clr d0
	mov d0,(_O+220)
	mov 2,d1
	movbu d1,(_O+226)
	mov d0,(_O+328)
	movbu d1,(_O+334)
	mov d0,(_O+436)
	movbu d1,(_O+442)
	mov d0,(_O+12)
.L342:
	rets
	.size	_osd_destroyed, .-_osd_destroyed
	.global _osd_main
	.type	_osd_main, @function
_osd_main:
	movm [d2,d3,a2,a3],(sp)
	add -80,sp
	mov (_C+80),d2
	mov (_C+60),a3
	mov (_C+64),a2
	mov (_C+68),d3
	mov (-1735393164),d1
	mov 1073741823,d0
	sub d1,d0
	mov d0,(_C+84)
	mov -500,d0
	mov d0,(_C+92)
	mov 60,d0
	mov d0,(12,sp)
	clr d1
	mov _C,d0
	call _memset,[],0
	mov d2,(4,a0)
	mov a3,(16,a0)
	mov d2,(20,a0)
	mov a2,(36,a0)
	mov d3,(40,a0)
	mov d2,(44,a0)
	clr d2
	mov d2,(28,sp)
	mov _C_DMA,d0
	asl2 d0
	add d0,d0
	lsr 3,d0
	mov d0,(44,sp)
.L436:
	movbu (_O),d3
	movbu d3,(24,sp)
	mov (_C),d2
	mov d2,(36,sp)
	movbu (24,sp),d0
	cmp 0,d0
	bne .L346
	and -5,d2
	cmp d0,d2
	bne .L346
	mov (_O+12),d0
	cmp d2,d0
	beq .L347
	mov 1,d0
	mov 108,d3
.L349:
	mov d0,d1
	mul d3,d1
	mov d1,a1
	mov (_O+112,a1),a0
	cmp 0,a0
	beq .L348
	movbu (_O+118,a1),d1
	cmp 2,d1
	bne .L346
.L348:
	inc d0
	cmp 4,d0
	bne .L349
.L347:
	clr d0
	movbu d0,(_O+227)
	movbu d0,(_O+335)
	movbu d0,(_O+443)
	movbu d0,(_O+502)
	mov (_O+8),d0
	cmp 0,d0
	beq .L350
	call _read_battery,[],0
	call _tell_screen,[],0
	mov (_O+8),d0
	cmp 0,d0
	bne .L351
.L350:
	mov -1,d0
	jmp .L352
.L351:
	movbu (_O+472),d0
	cmp 255,d0
	bne .L438
	mov 100,d0
	jmp .L352
.L438:
	mov 1000,d0
.L352:
	call _fw_wait,[],0
	mov (-1735393164),d1
	mov 1073741823,d0
	sub d1,d0
	mov d0,(_C+84)
	jmp .L353
.L346:
	call _gui_live_view,[],0
	mov d0,d2
	mov (-1735393164),d0
	mov 1073741823,d1
	sub d0,d1
	mov (_C+84),d0
	mov d1,d3
	sub d0,d3
	asl2 d3
	lsr 2,d3
	mov (_C+88),d0
	add d3,d0
	mov d1,(_C+84)
	mov 1000,d1
	clr d3
	mov d3,mdr
	divu d1,d0
	mov mdr,d1
	mov (_C+80),d3
	add d0,d3
	mov d3,(_C+80)
	mov d1,(_C+88)
	mov (_C+92),d1
	mov d3,d0
	sub d1,d0
	cmp 499,d0
	bls .L354
	mov (-1581136916),d0
	mov (1636292564),a2
	cmp 0,d0
	beq .L354
	cmp 0,a2
	beq .L354
	movbu (1636276808),d0
	cmp 2,d0
	bne .L354
	movbu (-1581154276),d0
	cmp 1,d0
	beq .L354
	call _af_mf,[],0
	extbu d0
	cmp 0,d0
	bne .L354
	mov (-1581136916),a0
	cmp d0,a0
	beq .L354
	movbu (8,a0),d0
	cmp 0,d0
	bne .L354
	movbu (1636276517),d0
	cmp 0,d0
	bne .L354
	movbu (1636276518),d0
	cmp 9,d0
	bne .L354
	movbu (1636276519),d0
	cmp 9,d0
	bne .L354
	movhu (3488,a2),d0
	exthu d0
	movbu (3502,a2),d1
	sub d1,d0
	cmp 9,d0
	bne .L354
	mov 3364,d0
	add a2,d0
	movhu (3364,a2),d1
	cmp 65535,d1
	bne .L354
	mov (3504,a2),a0
	mov (1636292568),d1
	cmp d1,a0
	bne .L354
	mov (3508,a2),a0
	mov (1636292572),d1
	cmp d1,a0
	bne .L354
	mov (3144,a2),d1
	cmp d1,d0
	bne .L354
	mov d3,(_C+92)
	clr d1
.L355:
	mov d1,a0
	add d0,a0
	movbu (a0),d3
	mov d1,a0
	movbu d3,(_SCRATCH,a0)
	inc d1
	cmp 396,d1
	bne .L355
	clr d1
.L356:
	mov d1,a1
	add d0,a1
	mov d1,a2
	movbu (_SCRATCH,a2),d3
	mov d3,a0
	movbu (a1),d3
	cmp d3,a0
	bne .L354
	inc d1
	cmp 396,d1
	bne .L356
	mov d1,(12,sp)
	mov _SCRATCH,d1
	mov _C+108,d0
	call _memcpy,[],0
	mov 1,d0
	movbu d0,(_C+104)
.L354:
	movbu (_C+104),d3
	xor 1,d3
	call _af_mf,[],0
	xor 1,d0
	extbu d0
	add d0,d0
	mov d0,mdr
	mov d2,d1
	xor 1,d1
	extbu d1
	asl2 d1
	mov d1,a3
	mov (-1581136916),a0
	cmp 0,a0
	beq .L439
	movbu (8,a0),d2
	not d2
	inc d2
	lsr 31,d2
	asl2 d2
	add d2,d2
	jmp .L357
.L439:
	mov 8,d2
.L357:
	movbu (-1581154276),d0
	mov d0,a0
	movbu (1636276808),d1
	clr d0
	sub d1,d0
	lsr 31,d0
	asl 5,d0
	mov d0,a2
	mov a0,d1
	xor 1,d1
	mov d1,d0
	extbu d0
	mov d0,a0
	add -1,a0
	mov a0,d1
	lsr 31,d1
	asl2 d1
	asl2 d1
	mov a2,d0
	or d1,d0
	or d3,d0
	mov d0,a2
	mov (1636074940),a0
	cmp 0,a0
	beq .L358
	mov (4,a0),a0
.L358:
	mov 3,a1
.L359:
	cmp 0,a0
	beq .L542
	add -1,a1
	bne .L360
.L362:
	mov 1,d3
	jmp .L361
.L360:
	mov (a0),d3
	xor _C+660,d3
	btst 536870911,d3
	bne .L362
	mov (12,a0),a0
	jmp .L359
.L542:
	mov a0,d3
.L361:
	movbu (24,sp),d1
	xor 1,d1
	mov d1,d0
	extbu d0
	asl 8,d0
	mov a2,d1
	or d1,d0
	mov a3,d1
	or d0,d1
	mov mdr,d0
	or d0,d1
	or d2,d1
	extbu d3
	asl 6,d3
	or d3,d1
	mov d1,(_C+96)
	mov (_C+80),d0
	mov (_C+60),a0
	mov (_C+64),d2
	mov (_C+68),a2
	mov d0,(60,sp)
	mov d1,(64,sp)
	mov a0,(68,sp)
	mov d2,(72,sp)
	mov a2,(76,sp)
	mov (_C+56),a1
	cmp 0,a1
	bne .L364
	mov (_C_OTHER_CORE),d3
	cmp a1,d3
	bne .L365
	mov (_C+72),d3
	cmp a1,d3
	beq .L364
.L365:
	mov (_C_OTHER_CORE),d0
	cmp 0,d0
	beq .L440
	mov 7,d1
	jmp .L532
.L440:
	mov 6,d1
	jmp .L532
.L364:
	mov (_C+16),a3
	mov a3,(32,sp)
	mov (_C+36),d3
	mov d3,(16,sp)
	mov (_C+40),a3
	mov a3,(40,sp)
	cmp 0,d1
	beq .L368
	clr d3
	movbu d3,(_C+12)
	jmp .L369
.L368:
	movbu (_C+12),d3
	cmp d1,d3
	bne .L369
	mov 1,d3
	movbu d3,(_C+12)
	mov d0,(_C+8)
.L369:
	mov (32,sp),a3
	cmp a3,a0
	beq .L370
	mov a0,(_C+16)
	mov d0,(_C+20)
.L370:
	mov d2,(_C+36)
	mov a2,(_C+40)
	mov (_C),a3
	cmp 2,a3
	bhi .L371
	cmp 0,a3
	beq .L531
	jmp .L543
.L371:
	cmp 3,a3
	beq .L374
	jmp .L375
.L531:
	cmp 1999,d0
	bls .L375
	movbu (_C+12),d1
	cmp a3,d1
	beq .L375
	mov (_C+8),a0
	mov d0,d1
	sub a0,d1
	cmp 499,d1
	bls .L375
	mov (_C+44),a0
	mov d0,d1
	sub a0,d1
	cmp 999,d1
	bls .L375
	mov (44,sp),d2
	or -1610612736,d2
	mov 2560,d3
	add d2,d3
	mov 1,d1
	mov d1,(_C)
	mov d0,(_C+4)
	mov 396,d0
	mov d0,(12,sp)
	mov _C+108,d1
	mov _C+660,d0
	call _memcpy,[],0
	mov 156,d0
	mov d0,(12,sp)
	mov a3,d1
	mov _C+1056,d0
	call _memset,[],0
	mov -1,d0
	movhu d0,(_C+660)
	mov 397311,d0
	mov d0,(_C+668)
	mov d2,(_C+800)
	mov d3,(_C+804)
	mov -1515870811,d1
	jmp .L376
.L543:
	mov (40,sp),d3
	cmp d3,a2
	beq .L377
	mov d1,(_C+48)
	mov 1,d1
	movbu d1,(_C+52)
	mov a0,(_C+24)
	clr d1
	movbu d1,(_C+28)
	mov 3,d1
	mov d1,(_C)
	mov d0,(_C+4)
	mov (16,sp),a0
	cmp a0,d2
	beq .L375
	mov d0,(_C+44)
	clr d0
	sub a1,d0
	mov a1,d1
	or d1,d0
	lsr 31,d0
	asl2 d0
	mov d0,(_C)
	jmp .L375
.L377:
	mov (16,sp),d3
	cmp d3,d2
	beq .L378
	cmp 0,a1
	bne .L386
	mov 4,d1
	mov d1,(_C+56)
	jmp .L386
.L378:
	cmp 0,d1
	beq .L380
	mov d1,(_C+48)
	clr d1
	jmp .L535
.L380:
	cmp 1,a3
	bne .L382
	mov (32,sp),a1
	cmp a1,a0
	beq .L383
	mov 2,d1
.L534:
	mov d1,(_C)
	mov d0,(_C+4)
	jmp .L375
.L383:
	mov (_C+4),d1
	sub d1,d0
	cmp 499,d0
	bls .L375
	mov 2,d1
	mov sp,a2
	add 60,a2
	mov a2,d0
	jmp .L533
.L382:
	mov (_C+20),d2
	mov d0,a1
	sub d2,a1
	cmp 499,a1
	bls .L375
	mov 512,a1
	mov a1,(_C+48)
.L535:
	movbu d1,(_C+52)
	mov a0,(_C+24)
	movbu d1,(_C+28)
	mov 3,d1
	mov d1,(_C)
	mov d0,(_C+4)
	jmp .L381
.L374:
	mov (16,sp),d1
	cmp d1,d2
	beq .L384
	mov d0,(_C+44)
	clr d1
	sub a1,d1
	mov a1,d2
	or d2,d1
	lsr 31,d1
	asl2 d1
	jmp .L534
.L384:
	movbu (_C+28),d1
	cmp 0,d1
	bne .L385
	mov (_C+24),d1
	cmp d1,a0
	beq .L375
	mov 1,d1
	movbu d1,(_C+28)
	mov d0,(_C+32)
	jmp .L375
.L385:
	mov (_C+32),a0
	mov d0,d1
	sub a0,d1
	cmp 499,d1
	bls .L375
	cmp 0,a1
	bne .L386
	mov a3,(_C+56)
.L386:
	mov 4,d1
	jmp .L534
.L376:
	mov a3,d0
	asl2 d0
	mov d2,a0
	add d0,a0
	mov d1,(a0)
	inc a3
	cmp 1152,a3
	bne .L376
	mov 136,d0
	mov d0,(12,sp)
	clr d1
	mov _C+1212,d0
	call _memset,[],0
	mov 7,d0
	movhu d0,(_C+1212)
	mov 1,d0
	movbu d0,(_C+1214)
	mov _C+660,d0
	mov d0,(_C+1240)
	mov _client_done_cb,d0
	mov d0,(_C+1268)
	mov _client_frame_cb,d0
	mov d0,(_C+1288)
	mov 515,d0
	mov d0,(_C+1320)
	clr d0
	mov d0,(_C+76)
	mov (_C+100),d0
	inc d0
	mov d0,(_C+100)
	mov _C+1212,d0
	call _fw_cam_request,[],0
	cmp 0,d0
	beq .L375
	mov 1,d1
.L532:
	mov sp,a0
	add 60,a0
	mov a0,d0
.L533:
	call _afc_sm_fail.constprop.0,[],0
	cmp 2,d0
	beq .L381
.L375:
	mov (_C),d0
	cmp 4,d0
	bne .L387
	mov (36,sp),d0
	add -1,d0
	cmp 1,d0
	bhi .L387
.L381:
	mov 1,d0
	mov d0,(_C+76)
	clr d0
	movhu d0,(_C+660)
.L387:
	mov _O,a2
	mov (8,a2),d0
	cmp 0,d0
	beq .L388
	mov 20,d0
	mov (28,sp),d1
	clr d2
	mov d2,mdr
	divu d0,d1
	mov mdr,d0
	cmp d2,d0
	beq .L389
	movbu (472,a2),d0
	cmp 255,d0
	bne .L388
.L389:
	call _read_battery,[],0
.L388:
	movbu (24,sp),d0
	cmp 0,d0
	beq .L390
	clr d0
	mov d0,(60,sp)
	mov d0,(64,sp)
	mov d0,(68,sp)
	movbu (-1581154276),d2
	mov d2,d0
	xor 1,d0
	extbu d0
	add -1,d0
	lsr 31,d0
	movbu d0,(69,sp)
	call _af_mf,[],0
	extbu d0
	cmp 0,d0
	beq .L391
	mov (_C+96),d0
	and 269,d0
	mov (_C+56),d1
	or d1,d0
	bne .L392
	mov (_C),d1
	cmp 2,d1
	bne .L393
	mov _C_DMA,d1
	asl2 d1
	add d1,d1
	lsr 3,d1
	or -1610612736,d1
	mov d1,a0
	mov (3712,a0),d1
	cmp -1515870811,d1
	beq .L393
	mov d0,(12,sp)
	mov 2560,d1
	add a0,d1
	mov sp,a0
	mov 60,d0
	add a0,d0
	jmp .L536
.L391:
	mov (1636292572),d0
	cmp 0,d0
	beq .L393
	movbu (1636276518),d0
	cmp 9,d0
	bne .L393
	movbu (1636276519),d0
	cmp 9,d0
	bne .L393
	mov (1636276816),d0
	cmp 144,d0
	bne .L393
	mov (1636292572),d1
	movbu (1636276517),d0
	mov d0,(12,sp)
	mov sp,a1
	mov 60,d0
	add a1,d0
.L536:
	call _sample,[],0
.L393:
	movbu (70,sp),d0
	cmp 0,d0
	beq .L394
.L392:
	clr d0
	movbu d0,(501,a2)
	jmp .L537
.L394:
	mov (24,a2),d1
	movbu (60,sp),d3
	cmp d0,d3
	bne .L396
	extbu d2
	cmp 1,d2
	bne .L397
	mov d1,(492,a2)
	jmp .L397
.L396:
	mov d1,(492,a2)
	mov 1,d2
	movbu d2,(501,a2)
	mov d1,(488,a2)
	mov (64,sp),d3
	movbu (68,sp),d2
	movbu d2,(24,sp)
	cmp 0,d3
	beq .L441
	mov d3,a0
.L399:
	cmp 1,a0
	beq .L544
	inc d0
	mov a0,d2
	lsr 1,d2
	mov d2,a0
	jmp .L399
.L544:
	cmp 7,d0
	ble .L401
	mov -8,a0
	add d0,a0
	mov a0,d2
	lsr d2,d3
	jmp .L402
.L401:
	mov 8,a0
	sub d0,a0
	mov a0,d2
	asl d2,d3
.L402:
	asl 8,d0
	extbu d3
	add d3,d0
	jmp .L398
.L441:
	mov d3,d0
.L398:
	movbu (24,sp),d3
	add -4,d3
	extbu d3
	cmp 3,d3
	bls .L403
	movbu (24,sp),d2
	add -19,d2
	extbu d2
	cmp 3,d2
	bhi .L404
.L403:
	add 384,d0
.L404:
	mov d0,(484,a2)
	mov 1,d2
	movbu d2,(502,a2)
	cmp 2816,d0
	ble .L442
	cmp 4863,d0
	bgt .L443
	add -2816,d0
	mov 10,d2
	mul d2,d0
	add 1024,d0
	lsr 11,d0
	jmp .L405
.L442:
	clr d0
	jmp .L405
.L443:
	mov 10,d0
.L405:
	movbu d0,(503,a2)
	mov d0,d2
	xor 10,d2
	extbu d2
	add -1,d2
	lsr 31,d2
	movbu d2,(505,a2)
	movbu (500,a2),d2
	mov d2,d3
	extbu d3
	mov d3,a0
	mov d0,d3
	extbu d3
	cmp d3,a0
	bls .L406
	mov (496,a2),a1
	mov d1,a0
	sub a1,a0
	cmp 1499,a0
	bls .L407
.L406:
	movbu d0,(500,a2)
	mov d1,(496,a2)
	clr d2
.L407:
	movbu d2,(504,a2)
	jmp .L408
.L397:
	movbu (501,a2),d0
	cmp 0,d0
	beq .L409
	mov (488,a2),a0
	mov d1,d0
	sub a0,d0
	cmp 499,d0
	bls .L410
	clr d0
	movbu d0,(501,a2)
.L409:
	mov (492,a2),d0
	sub d0,d1
	cmp 2999,d1
	bls .L410
	clr d0
.L537:
	movbu d0,(502,a2)
	jmp .L395
.L410:
	movbu (502,a2),d0
	cmp 0,d0
	bne .L408
.L395:
	clr d0
	movbu d0,(227,a2)
	jmp .L411
.L408:
	movbu (227,a2),d0
	cmp 0,d0
	beq .L412
	mov 4,d0
	mov _O+502,a0
.L413:
	movbu (6,a0),d2
	movbu (a0),d1
	cmp d1,d2
	bne .L412
	inc a0
	add -1,d0
	bne .L413
	jmp .L411
.L412:
	movbu (224,a2),d0
	cmp 255,d0
	bne .L411
	movbu (225,a2),d0
	xor 1,d0
	movbu (226,a2),d1
	extbu d0
	cmp d0,d1
	beq .L411
	mov 4,d0
	mov d0,(12,sp)
	mov _O+502,d1
	mov _O+508,d0
	call _memcpy,[],0
	movhu (_PLACES+6),d2
	mov d2,(24,sp)
	movhu (_PLACES+8),d3
	mov d3,(16,sp)
	mov d2,d0
	mul d3,d0
	mov d0,(12,sp)
	clr d1
	mov _SCRATCH,d0
	call _memset,[],0
	movbu (509,a2),d0
	mov d0,(32,sp)
	movbu (510,a2),d1
	mov d1,(36,sp)
	movbu (511,a2),d2
	movbu d2,(40,sp)
	clr d0
.L421:
	mov (32,sp),d3
	cmp d0,d3
	bls .L414
	movbu (40,sp),d1
	cmp 0,d1
	beq .L444
	mov 7,a2
	jmp .L415
.L414:
	mov 1,d1
	add d0,d1
	mov (36,sp),d2
	cmp d2,d1
	bne .L445
	mov 1,a2
	jmp .L415
.L444:
	mov 4,a2
	jmp .L415
.L445:
	mov 46,a2
.L415:
	mov 6,d2
	mul d0,d2
	clr d1
.L416:
	mov (16,sp),d3
	cmp d1,d3
	bls .L545
	mov 0,a0
	mov _SCRATCH,a3
	add d2,a3
.L420:
	mov -2,a1
	add a0,a1
	cmp 3,a1
	bhi .L540
	cmp 1,d1
	bls .L540
	mov (16,sp),a1
	add -2,a1
	cmp a1,d1
	bcs .L446
.L540:
	mov 16,d3
	jmp .L538
.L446:
	mov a2,d3
.L538:
	mov a3,a1
	add a0,a1
	movbu d3,(a1)
	inc a0
	cmp 8,a0
	bne .L420
	inc d1
	mov (24,sp),d3
	add d3,d2
	jmp .L416
.L545:
	inc d0
	cmp 10,d0
	bne .L421
	mov 1,d0
	call _item_put,[],0
.L411:
	mov (28,sp),d2
	and 1,d2
	bne .L390
	mov 2114630,d0
	mov d0,(48,sp)
	mov d2,(52,sp)
	mov d2,(56,sp)
	mov 541486916,d0
	mov d0,(60,sp)
	mov d2,(64,sp)
	mov d2,(68,sp)
	movhu (-1581253196),d0
	cmp d2,d0
	beq .L448
	mov (-1581252468),d3
	jmp .L422
.L448:
	mov d2,d3
.L422:
	mov 2,d0
	call _fw_sleep,[],0
	movhu (-1581253196),d0
	cmp 0,d0
	beq .L423
	mov (-1581252468),d2
.L423:
	cmp d3,d2
	beq .L424
	mov (_O+532),d0
	inc d0
	mov d0,(_O+532)
	jmp .L539
.L424:
	mov (_O+524),d0
	cmp d2,d0
	bne .L426
.L539:
	clr d0
	mov d0,(_O+528)
	jmp .L425
.L426:
	cmp 0,d3
	beq .L427
	cmp 0,d0
	beq .L427
	mov d3,d2
	clr d1
	mov d1,mdr
	mov 5,d1
	divu d1,d2
	cmp d2,d0
	bls .L428
	clr d2
	mov d2,mdr
	divu d1,d0
	cmp d0,d3
	bhi .L427
.L428:
	mov (_O+528),d0
	cmp d3,d0
	beq .L429
	mov (_O+536),d0
	inc d0
	mov d0,(_O+536)
	mov d3,(_O+528)
	jmp .L425
.L427:
	mov (_O+528),d0
	cmp d3,d0
	beq .L429
	clr d0
	mov d0,(_O+528)
.L429:
	mov d3,(_O+524)
.L425:
	mov (_O+524),d2
	cmp 0,d2
	bne .L430
	movbu d2,(_O+443)
	movbu d2,(_O+335)
	jmp .L390
.L430:
	mov d2,d1
	mov sp,a0
	add 51,a0
	mov a0,d0
	call _fmt_dist.isra.0,[],0
	mov 4,d0
	mov d0,(12,sp)
	mov sp,a1
	mov 48,d1
	add a1,d1
	mov 2,d0
	call _item_text,[],0
	mov 41018,d0
	call _prop,[],0
	cmp 0,d0
	beq .L432
	mov d0,a3
	movhu (a3),d0
	mov d0,a2
	mov d0,d1
	exthu d1
	cmp 0,d1
	beq .L432
	mov d1,(20,sp)
	call _fw_focal,[],0
	mov d0,d3
	mov -1,d0
	add d3,d0
	mov (20,sp),d1
	cmp 999,d0
	bhi .L432
	cmp d3,d2
	bls .L432
	cmp 4096,d1
	bhi .L432
	cmp -1294967297,d2
	bhi .L433
	mov d1,d0
	lsr 9,d0
	mov d0,a1
	lsr 5,d1
	and 15,d1
	mov d1,d0
	asl2 d0
	mov d0,a0
	mov (_dof_exp2,a0),a3
	mov (_dof_exp2+4,a0),d1
	mov d1,a0
	sub a3,a0
	mov a2,d0
	and 31,d0
	mov a0,d1
	mul d0,d1
	mov d1,a0
	mov 16,d1
	add a0,d1
	lsr 5,d1
	add a3,d1
	mov 1000,d0
	mul d0,d1
	mov d1,(32,sp)
	mov 15,a2
	sub a1,a2
	mov 1,a3
	mov a3,d0
	mov a2,d1
	asl d1,d0
	mov d0,a3
	mov (32,sp),d0
	add a3,d0
	mov 16,d1
	sub a1,d1
	lsr d1,d0
	mov 15,d1
	mul d1,d0
	mov d0,(12,sp)
	mov 1000000,d1
	mov d3,d0
	mul d3,d0
	call _dof_muldiv,[],0
	mov d0,a2
	mov d2,a3
	sub d3,a3
	cmp a3,d0
	bls .L433
	sub d2,d3
	add d0,d3
	mov d3,(12,sp)
	mov d0,d1
	mov d2,d0
	call _dof_muldiv,[],0
	mov d0,d3
	cmp -1,d0
	beq .L434
	add a2,a3
	mov a3,(12,sp)
	mov a2,d1
	mov d2,d0
	call _dof_muldiv,[],0
	sub d0,d3
	bne .L434
	mov 1,d3
	jmp .L434
.L432:
	clr d0
	movbu d0,(_O+443)
	jmp .L390
.L433:
	mov -1,d3
.L434:
	mov d3,d1
	mov sp,a0
	add 64,a0
	mov a0,d0
	call _fmt_dist.isra.0,[],0
	mov 4,d0
	mov d0,(12,sp)
	mov sp,a1
	mov 60,d1
	add a1,d1
	mov 3,d0
	call _item_text,[],0
.L390:
	call _tell_screen,[],0
	mov 50,d0
	call _fw_sleep,[],0
	mov (_O+24),d0
	add 50,d0
	mov d0,(_O+24)
	mov (28,sp),d2
.L353:
	inc d2
	mov d2,(28,sp)
	jmp .L436
	.size	_osd_main, .-_osd_main
	.global _osd_button
	.type	_osd_button, @function
_osd_button:
	add -12,sp
	movbu (_O),d0
	xor 1,d0
	call _live_info,[],0
	mov 1,d0
	movbu d0,(_O+1)
	mov (1624936432),a0
	cmp 0,a0
	beq .L546
	calls (a0)
	cmp 0,a0
	beq .L546
	movbu (_O),d0
	add 1330857008,d0
	mov d0,(436,a0)
	mov d0,(484,a0)
	mov (1624936436),a0
	calls (a0)
.L546:
	ret [],12
	.size	_osd_button, .-_osd_button
	.global _osd_choose
	.type	_osd_choose, @function
_osd_choose:
	add -12,sp
	movbu (_O),d1
	cmp d0,d1
	beq .L555
	call _osd_button,[],0
.L555:
	ret [],12
	.size	_osd_choose, .-_osd_choose
	.global _osd_sign
	.type	_osd_sign, @function
_osd_sign:
	movm [d2,d3,a2],(sp)
	add -12,sp
	mov d0,d2
	mov (-1610219620),d0
	cmp 808595781,d0
	bne .L558
	movbu (-1610219644),d3
	cmp 1,d3
	bne .L558
	mov (-1610219648),d0
	cmp 0,d0
	beq .L558
	call _start,[],0
	extbu d0
	cmp 0,d0
	beq .L558
	movbu (_O+1),d0
	cmp 0,d0
	bne .L560
	mov (1624936432),a0
	cmp d0,a0
	bne .L561
	movbu d3,(_O+1)
	jmp .L560
.L561:
	calls (a0)
	movbu d3,(_O+1)
	cmp 0,a0
	beq .L560
	mov (484,a0),d0
	cmp 1330857009,d0
	beq .L562
	mov (436,a0),d0
	cmp 1330857009,d0
	bne .L560
.L562:
	mov 1,d0
	call _live_info,[],0
.L560:
	mov (_O+8),d0
	cmp d2,d0
	beq .L563
	clr d0
	mov d0,(_O+112)
	mov d2,d1
	call _item_make,[],0
	mov d2,(_O+8)
	mov (_O+4),d0
	call _fw_wake,[],0
.L563:
	call _battery_show,[],0
.L558:
	ret [d2,d3,a2],24
	.size	_osd_sign, .-_osd_sign
	.section	.rodata
	.align 1
	.type	_batt_curve, @object
	.size	_batt_curve, 48
_batt_curve:
	.hword	3200
	.hword	0
	.hword	3500
	.hword	50
	.hword	3620
	.hword	100
	.hword	3700
	.hword	200
	.hword	3740
	.hword	300
	.hword	3780
	.hword	400
	.hword	3820
	.hword	500
	.hword	3870
	.hword	600
	.hword	3920
	.hword	700
	.hword	3980
	.hword	800
	.hword	4060
	.hword	900
	.hword	4150
	.hword	1000
.LC0:
	.string	"cm"
.LC1:
	.string	"m"
.LC2:
	.string	"km"
	.align 2
	.type	_fmt_units, @object
	.size	_fmt_units, 64
_fmt_units:
	.long	.LC0
	.byte	1
	.zero	3
	.long	.LC1
	.byte	2
	.zero	3
	.long	.LC1
	.byte	1
	.zero	3
	.long	.LC1
	.byte	0
	.zero	3
	.long	.LC2
	.byte	2
	.zero	3
	.long	.LC2
	.byte	1
	.zero	3
	.long	.LC2
	.byte	0
	.zero	3
	.long	.LC2
	.byte	-1
	.zero	3
	.align 2
	.type	_dof_exp2, @object
	.size	_dof_exp2, 68
_dof_exp2:
	.long	65536
	.long	68438
	.long	71468
	.long	74632
	.long	77936
	.long	81386
	.long	84990
	.long	88752
	.long	92682
	.long	96785
	.long	101070
	.long	105545
	.long	110218
	.long	115098
	.long	120194
	.long	125515
	.long	131072
	.ident	"GCC: (GNU) 16.2.0"
