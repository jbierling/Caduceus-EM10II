/* feature_lens_corr - the sign "LENS CORR OFF" in live view and the state in the menu text. All of it runs in the GUI task.
 * The sign is one more stock image item on the live view information panel, after fenykl's HUD library (MIT, hud_em10ii.c): the
 * GUI draws, moves and deletes it with its own items, on the monitor and in the viewfinder. It shows an empty image while
 * corrections are on. Its place in the panel's class table and this code are both in section 4's part of the memory. */

    .equ APP_PANEL, 0x19c           /* app: the panel on screen */
    .equ APP_RECTS, 0x4c            /* app: places per item, the place in use */
    .equ APP_RECT,  0x4e
    .equ VT_ATTACH, 0x94

    .text
    .global _start
    .global lc_panel_create
    .global lc_panel_destroy
    .global lc_changed

_start:
/* the panel's "create": the stock items, then the sign on top. a0 = panel; d0 = the stock answer */
lc_panel_create:
    movm  [d2,d3,a2,a3],(sp)
    add   -16,sp
    mov   a0,d2
    calls STOCK_CREATE
    mov   d0,d3
    exth  d0
    cmp   0,d0
    beq   9f
    call  lc_label,[],8             /* also right if the switch outlives a reload of this part */
    mov   (GUI_APP),a0
    movhu (APP_RECTS,a0),d0
    cmp   2,d0                      /* the item has two places, as the stock ones */
    bhi   9f
    movhu (APP_RECT,a0),d0
    cmp   1,d0
    bhi   9f
    mov   0x8003,d0
    mov   d2,d1
    mov   ITEM,a1
    call  WIDGET_CREATE,[d2,a2,a3],24
    cmp   0,a0
    beq   9f
    mov   a0,a3
    mov   d2,a0
    mov   a3,a1
    call  APPEND,[a2],8
    cmp   0,d0
    beq   9f
    mov   (a3),a2
    mov   (VT_ATTACH,a2),a2
    mov   a3,a0
    mov   d2,a1
    calls (a2)
    mov   a3,(SIGN_ITEM)
    mov   d2,(SIGN_PANEL)
    mov   a3,a0
    call  lc_show,[],8
9:  mov   d3,d0
    ret   [d2,d3,a2,a3],32

/* the panel's "destroy": the item goes with it. A new panel is made before the old one is destroyed */
lc_panel_destroy:
    mov   (SIGN_PANEL),d0
    mov   a0,d1
    cmp   d0,d1
    bne   1f
    clr   d0
    mov   d0,(SIGN_PANEL)
1:  jmp   STOCK_DESTROY

/* the button has changed the switch: the menu text, and the sign if its panel is the one on screen */
lc_changed:
    add   -8,sp
    call  lc_label,[],8
    mov   (SIGN_PANEL),d0
    cmp   0,d0
    beq   9f
    mov   (GUI_APP),a0
    mov   (APP_PANEL,a0),d1
    cmp   d0,d1
    bne   9f
    mov   (SIGN_ITEM),a0
    call  lc_show,[],8
9:  ret   [],8

/* the menu text for the switch. This and lc_show are entered with "call name,[],8", which makes the frame */
lc_label:
    movbu (LC_OFF),d0
    mov   0x296e4f28,d1             /* "(On)" */
    cmp   0,d0
    beq   1f
    mov   0x66664f28,d1             /* "(Off" */
1:  mov   d1,(LABEL_STATE)
    beq   2f
    mov   0x29,d0                   /* ")" */
2:  mov   d0,(LABEL_STATE + 4)
    ret   [],8

/* a0 = the item: give it the image for the switch, and the GUI draws it again */
lc_show:
    mov   HANDLE_ON,a1
    movbu (LC_OFF),d0
    cmp   0,d0
    beq   1f
    mov   HANDLE_OFF,a1
1:  clr   d0
    call  SET_HANDLE,[d2,d3,a2,a3],24
    ret   [],8
