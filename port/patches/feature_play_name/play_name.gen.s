	.file	"play_name.c"
	.section .text
	.global _pn_read
	.type	_pn_read, @function
_pn_read:
	movm [d2,d3,a2,a3],(sp)
	add -48,sp
	mov 0,a3
	mov a3,(_PN)
.L2:
	mov 8,d3
	add a3,d3
	movbu (_prefix,a3),d2
	cmp 0,d2
	beq .L6
	mov d3,(12,sp)
	mov 37510,d1
	mov 3,d0
	call _fw_tag,[],0
	cmp d2,d0
	bne .L1
	inc a3
	jmp .L2
.L26:
	mov d2,a0
	add a0,a0
	mov sp,a1
	add 16,a1
	add a1,a0
	movhu d0,(a0)
	inc d2
	cmp 15,d2
	beq .L7
.L6:
	mov d3,d0
	add d2,d0
	mov d0,(12,sp)
	mov 37510,d1
	mov 3,d0
	call _fw_tag,[],0
	mov -32,d1
	add d0,d1
	cmp 94,d1
	bls .L26
	jmp .L7
.L28:
	mov -1,d0
	mov d2,a0
	add d0,a0
	add a0,a0
	mov sp,a2
	add 16,a2
	add a2,a0
	movhu (a0),d1
	cmp 32,d1
	bne .L27
	add d0,d2
.L7:
	cmp 0,d2
	bne .L28
	jmp .L1
.L27:
	clr d0
.L8:
	mov d2,a0
	add a0,a0
	mov sp,a1
	add 16,a1
	add a1,a0
	movhu d0,(a0)
	inc d2
	cmp 16,d2
	bne .L8
	clr d0
.L9:
	mov d0,d1
	asl 5,d1
	mov _PN,a0
	add d1,a0
	clr d1
.L13:
	mov a0,a3
	add d1,a3
	mov sp,a1
	add 16,a1
	add d1,a1
	movhu (16,a3),d3
	movhu (a1),d2
	cmp d2,d3
	bne .L29
	add 2,d1
	cmp 32,d1
	bne .L13
	jmp .L10
.L29:
	inc d0
	cmp 8,d0
	bne .L9
	mov (_PN+8),d0
	and 7,d0
	mov 1,d1
	add d0,d1
	mov d1,(_PN+8)
	mov d0,d3
	asl 5,d3
	clr d1
.L14:
	mov d3,a3
	add d1,a3
	mov sp,a0
	add 16,a0
	add d1,a0
	movhu (a0),d2
	movhu d2,(_PN+16,a3)
	add 2,d1
	cmp 32,d1
	bne .L14
.L10:
	add 51713,d0
	mov d0,(_PN)
.L1:
	ret [d2,d3,a2,a3],64
	.size	_pn_read, .-_pn_read
	.section	.rodata
	.type	_prefix, @object
	.size	_prefix, 10
_prefix:
	.string	"Caduceus "
	.ident	"GCC: (GNU) 16.2.0"
