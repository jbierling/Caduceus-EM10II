/* feature_lens_corr - the switch "lens corrections off" for every lens (state byte LC_OFF: 0 = stock, 1 = off).
 * All code is in the tail of section 1. The hooked sites are in sections 1 and 3, so it is always loaded before them.
 * The button that flips the byte is in feature_ir_swap (it owns the button hooks and lists). */

    .text
    .global _start
    .global lc_live_new
    .global lc_live_old
    .global lc_photo_dist
    .global lc_photo_ca
    .global lc_raw_dist
    .global lc_raw_ca

_start:
/* Live view and the coordinate maths that goes with it. Four routines end with "call distortion; ret": both are done here, a3 =
 * the answer (3 + 3 + 1 floats, +28 valid). The answer must stay valid: the camera blanks live view for a lens that wants its
 * correction and has none (0x6051ef23, seen on the camera with the DJI 15mm). So a valid answer becomes "no change": all
 * coefficients 0, scale 1.0. An answer that is not valid stays as it is. */
lc_live_new:
    call  STOCK_NEW,[d2,d3,a2,a3],40
    bra   lc_live
lc_live_old:
    call  STOCK_OLD,[d2,d3,a2,a3],36
lc_live:
    movbu (LC_OFF),d0
    cmp   0,d0
    beq   1f
    movbu (28,a3),d0
    cmp   0,d0
    beq   1f
    clr   d0
    mov   d0,(a3)
    mov   d0,(4,a3)
    mov   d0,(8,a3)
    mov   d0,(12,a3)
    mov   d0,(16,a3)
    mov   d0,(20,a3)
    mov   0x3f800000,d0
    mov   d0,(24,a3)
1:  ret   [d2,d3,a2,a3],36

/* Photos: the developer copies the corrections out of the shot record when the bits at record + 6162 say they are valid.
 * The record itself stays as it is, so the photo's EXIF and raw file keep the lens's data. */
lc_photo_dist:                      /* 0x604f808d: movbu (a3),d0; and 7,d0 */
    movbu (LC_OFF),d0
    cmp   0,d0
    bne   1f
    movbu (a3),d0
    and   7,d0
    jmp   PHOTO_DIST_ON
1:  jmp   PHOTO_DIST_NONE

lc_photo_ca:                        /* 0x604f8127: movbu (a3),d0; and 32,d0 */
    movbu (LC_OFF),d0
    cmp   0,d0
    bne   1f
    movbu (a3),d0
    and   32,d0
    jmp   PHOTO_CA_ON
1:  jmp   PHOTO_CA_NONE

lc_raw_dist:                        /* 0x604e38da: movbu (a1),d0; and 7,d0 */
    movbu (LC_OFF),d0
    cmp   0,d0
    bne   1f
    movbu (a1),d0
    and   7,d0
    jmp   RAW_DIST_ON
1:  jmp   RAW_DIST_NONE

lc_raw_ca:                          /* 0x604e3915: movbu (a1),d0; and 32,d0 */
    movbu (LC_OFF),d0
    cmp   0,d0
    bne   1f
    movbu (a1),d0
    and   32,d0
    jmp   RAW_CA_ON
1:  jmp   RAW_CA_NONE
