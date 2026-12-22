/* feature_play_name - four hooks between the photo's EXIF data and the information screen, and the stock call of play_name.c. */

/* In the boot1 cave: the hook in section 2. play_name.c is in the gap after section 4; without its signature word the camera
 * did not load that far. */
.section .stubs,"ax"
/* 0x602d6596, reading a photo: (8,sp) = the record to fill */
.global pn_exif_hook
pn_exif_hook:
    mov  (PN_SIGN_AT),a0
    cmp  PN_SIGN,a0
    bne  1f
    mov  _pn_read,a0
    calls (a0)
1:  mov  (8,sp),a0
    call E120_EXIF_MODE,[d2,a2,a3],20
    jmp  E120_EXIF_RESUME

.text
/* 0x608a3dd4, building the answer for a photo: the picture mode is stored at (204,sp), (202,sp) is unused */
.global pn_convert_hook
pn_convert_hook:
    mov  (_PN),d0
    movhu d0,(202,sp)
    clr  d0
    mov  d0,(_PN)
    mov  E120_CONVERT_LOG,d0
    jmp  E120_CONVERT_RESUME

/* 0x60686957, the screen takes the answer: a3 = answer, 124 = picture mode, 122 = our mark */
.global pn_take_hook
pn_take_hook:
    movhu (122,a3),d0
    add  -0xCA01,d0
    cmp  8,d0
    bcs  1f
    clr  d0
    bra  2f
1:  add  0x7C01,d0
2:  mov  d0,(_PN+4)
    mov  (124,a3),d0
    mov  E120_TAKE_AT,a0
    jmp  E120_TAKE_RESUME

/* 0x60958e0a, the text for the picture mode: d0 = mode, d1 = 0, a0 = screen */
.global pn_text_hook
pn_text_hook:
    mov  (_PN+4),a1
    cmp  0,a1
    beq  1f
    mov  a1,d0
    jmp  E120_TEXT_RESUME
1:  call E120_TEXT,[d2,d3,a2],28
    jmp  E120_TEXT_RESUME

/* u32 fw_tag(u32 ifd, u32 tag, u32 i) */
.global _fw_tag
_fw_tag:
    add  -12,sp
    mov  (24,sp),a1
    mov  0,a0
    mov  a0,(8,sp)
    mov  sp,a0
    add  8,a0
    call E120_TAG,[d2,d3,a2,a3],56
    mov  (8,sp),d0
    ret  [],12
