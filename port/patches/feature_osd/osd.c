/* feature_osd - a battery percentage below the camera's battery sign; a focus meter, the focus distance and the depth of field in
 * live view (E120 v1.4).
 *
 * The percentage is there whenever the sign is. The other three ("Live Info") are switched by a button function and by a row in
 * Custom Menu A, and stay as they are over a power-off. A small task reads the numbers and packs small pictures; the camera's own
 * screen code draws those as more items of its panels. Only that code touches the panels: the task sends it an event.
 * Without LOOKS.BIN there is no percentage, and nothing here runs before a button or the row switches Live Info on.
 *
 * After fovea by Leander Kuehnel (MIT, see LICENSE.fovea): sdk/projects/main/feat_*.c and sdk/lib/hud_em10ii.c, hud_rle.c.
 * Compiled by regen.sh to osd.gen.s. MN103 base ISA only. */

typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;
typedef u8 uint8_t;
typedef u16 uint16_t;
typedef u32 uint32_t;
typedef signed char int8_t;
typedef int int32_t;
#define bool _Bool
#define true 1
#define false 0
#define NULL ((void *)0)

#define R32(a) (*(volatile u32 *)(a))
#define R16(a) (*(volatile u16 *)(a))
#define R8(a) (*(volatile u8 *)(a))
#define UNCACHED(p) (((u32)(p) & 0x1FFFFFFFu) | 0xA0000000u)

/* camera state (fovea, sdk/arch/em10ii/firmware.toml) */
#define CORE_ID 0x8050u
#define TIMER 0x98900074u		/* 30 bits, 1 MHz, counts down */
#define TIMER_MASK 0x3FFFFFFFu
#define GUI_SUPER 0x619A3740u		/* u8, then the state */
#define GUI_DISP_REQ 0x615F3EA8u
#define GUI_APP 0x615E83BCu
#define GPI_HIDE_MASK 0x615E6DDCu
#define DISP_DEVICE 0xA1C19FB8u		/* 1 monitor, 6 viewfinder */
#define PROPS 0xA1BE81F4u		/* {u16 id, u16 n, u32 address} by id >> 4 */
#define PROPS_OVER 0xA1BF01F4u
#define PROPS_OVER_ON 0xA1BE81F0u
#define PROP_INFO 0x8321u		/* information screen */
#define PROP_AV 0xA03Au			/* aperture for the photo */
#define PROP_AREA 0x84D1u		/* AF area mode */
#define PROP_TARGET 0x88B2u		/* AF point, 9 a row */
#define LENS_ATTACHED 0xA1BFFDB4u
#define LENS_DISTANCE 0xA1C0008Cu	/* mm, 0xFFFFFFFF = infinity */
#define POWER_SRC 0xA1BF8408u		/* 0x200 battery */
#define POWER_CHECK 0xA1BF840Au
#define VBAT 0xA1BF8414u
#define TAKE_FOCUS_PTR 0xA1C1C3ECu	/* +6 focus mode (1 = MF), +8 movie */
#define AF_POINT_AREA 0xA1C1C611u	/* {u8 area, u8 valid} for each of the 81 points */
#define TRG_HALF 0xA1C1801Cu
#define FCS_STATE 0x61879A48u
#define FCS_PATTERN 0x61879925u
#define FCS_COLS 0x61879926u
#define FCS_ROWS 0x61879927u
#define FCS_AREA_SIZE 0x61879A50u
#define FCS_CTX 0x6187D7D4u
#define FCS_CNT_BUF 0x6187D7D8u
#define FCS_FC_BUF 0x6187D7DCu
#define CNT_UNIT 0x618485BCu
/* feature_sd_loader's record of LOOKS.BIN: +0 the file, +4 1 = valid, +0x1C magic */
#define CAD_STATE 0xA005FF80u
#define CAD_MAGIC 0x30323145u

/* glue.s */
extern int fw_task_create(void *stack, u32 size);
extern void fw_sleep(u32 ms);
extern void fw_wait(u32 ms);
extern void fw_wake(int task);
extern int fw_post(u32 code);
extern void fw_flush(void);
extern u32 fw_focal(void);
extern u32 fw_cam_request(void *req);
extern void *fw_widget(void *panel, const void *record);
extern int fw_append(void *panel, void *item);
extern void fw_attach(void *item, void *panel);
extern void fw_image(void *item, const void *handle);
extern u32 fw_visible(void *item);
extern void client_frame_cb(void), client_done_cb(void);

__attribute__((used)) void *memset(void *d, int c, u32 n)
{
	for (u8 *p = d; n; n--)
		*p++ = (u8)c;
	return d;
}

__attribute__((used)) void *memcpy(void *d, const void *s, u32 n)
{
	const u8 *q = s;

	for (u8 *p = d; n; n--)
		*p++ = *q++;
	return d;
}

static int memcmp(const void *a, const void *b, u32 n)
{
	const u8 *p = a, *q = b;

	for (; n; n--)
		if (*p++ != *q++)
			return 1;
	return 0;
}

static u32 timer_now(void)
{
	return TIMER_MASK - R32(TIMER);
}

static bool dram(u32 p)
{
	return ((p >= 0x60000000u && p < 0x80000000u) || (p >= 0xA0000000u && p < 0xC0000000u)) && !(p & 1);
}

/* address of a camera property's value, 0 without one */
static u32 prop(u32 id)
{
	u32 at = 8 * (id >> 4) + 4, p = R16(PROPS_OVER_ON) ? R32(PROPS_OVER + at) : 0;

	if (!p)
		p = R32(PROPS + at);
	return dram(p & ~1u) ? p : 0;
}

#include "model.c"
#include "client_sm.c"
#include "client.c"

/* ---- pictures ---- */

#define EVENT 0x7E47u			/* sent to the panel; no code of the camera uses it (fovea) */
#define TICK_MS 50
#define ITEMS 4
#define SIZES 3				/* of pictures */
#define NONE 0xFFu
#define EMPTY 2
#define STUCK 20			/* ticks without an answer before the event is sent again */
#define REC_SIZE 0x58
#define STACK_SIZE 0xC00
#define INFO_IMAGE_ONLY 0
#define INFO_PANEL_VT 0x60C9801Cu
/* the panel that lies over every screen, and its battery sign */
#define OVER_PANEL_VT 0x60CF8FB8u
#define OVER_SIGN 888

/* The setting is kept in feature_lens_info's block, which has one writer: words that belong to no setting of its own (the spare
 * ones of the last two lenses; deleting a lens clears one). Its patch.py leaves the addresses of two functions here. */
#define LINK_AT 0x60DA8FF0u		/* read the block and return its looks words; write it */
#define KEPT_1 121
#define KEPT_2 109
#define KEPT_ON 0x4F534431u
#define KEPT_OFF 0x4F534430u

enum { BATTERY, METER, DISTANCE, DEPTH };
enum { CLEAR = 0, BLACK = 0x10, GREY = 0x2E, WHITE = 0x04, GREEN = 0x07, YELLOW = 0x01 };	/* live view palette */
enum { BLACK4 = 1, ORANGE4 = 3, GREEN4 = 4, DARK_ORANGE4 = 9 };		/* the 16 colors of the panel over all screens */

struct image {				/* the camera's picture record */
	u16 type, w, h, bpp;
	u32 zero, size, bits, key;
};
/* Packed pictures: two for each item, used in turn, and an empty one. The task writes `ready`, the screen code takes it. */
struct item {
	struct image img[3];
	const void *handle[3];
	void *volatile obj;		/* the panel's item, NULL without one */
	volatile u8 ready, cur, shown;
	bool on;			/* has something to show */
	char text[12];			/* shown now */
	u8 ink;
};
struct osd {
	volatile bool enabled;		/* Live Info */
	bool loaded;			/* the kept setting has been read */
	volatile bool sign;		/* the battery sign shows */
	int task;
	void *over;			/* the panel our percentage is in */
	void *volatile panel;		/* the panel our items are in */
	volatile bool posted;
	u32 waits, now;
	struct item item[ITEMS];
	struct batt batt;
	u32 power;
	struct fmeter meter;
	struct fmeter_bar bar;
	u32 last[3];
	struct focus_filter focus;
};
extern struct osd O;
extern u8 STACK[];
extern const u8 RECORDS[ITEMS][REC_SIZE];	/* patch.py: the panel item records */
extern const struct place { u16 w, h, room; } PLACES[ITEMS];
/* the packed pictures: written and read past the cache, as the camera does with its own */
extern u8 *const BITS[ITEMS][3];
extern u32 LABEL_STATE[2];			/* the end of the button's menu text: "(On)" or "(Off)" */
/* the letters, drawn by patch.py: two bits a point (0 clear, 1 outline, 2 edge, 3 full), rows from the top */
extern const struct { char c; u8 w; u16 at; } LETTERS[];
extern const u8 LETTER_BITS[];
#define LETTER_H 20

/* The camera's run-length format 0x03: up to 4 equal points in 10 bits, 6 of those in 8 bytes. Size, or 0 without room. */
static u32 pack(const u8 *px, u32 w, u32 h, u8 *out, u32 room)
{
	u32 *q = (u32 *)out, n = 0, *end = (u32 *)(out + room);

	*q++ = (h - 1) | (w - 1) << 12 | 3u << 24;
	for (u32 y = 0; y < h; y++, px += w)
		for (u32 x = 0, run; x < w; x += run) {
			u32 bit = 10 * n, code;

			for (run = 1; run < 4 && x + run < w && px[x + run] == px[x]; run++)
				;
			code = (u32)px[x] << 2 | (run - 1);
			if (n == 0) {
				if (q + 2 > end)
					return 0;
				q[0] = q[1] = 0;
			}
			if (bit >= 32)
				q[1] |= code << (bit - 32);
			else {
				q[0] |= code << bit;
				if (bit > 22)
					q[1] |= code >> (32 - bit);
			}
			if (++n == 6) {
				n = 0;
				q += 2;
			}
		}
	return (u32)((u8 *)q - out) + (n ? 8 : 0);
}

/* Its format 0x02, 16 colors, which the panel over all screens needs: up to 16 equal points in a byte. */
static u32 pack4(const u8 *px, u32 w, u32 h, u8 *out, u32 room)
{
	u8 *q = out + 4, *end = out + room;

	*(u32 *)out = (h - 1) | (w - 1) << 12 | 2u << 24;
	for (u32 y = 0; y < h; y++, px += w)
		for (u32 x = 0, run; x < w; x += run) {
			for (run = 1; run < 16 && x + run < w && px[x + run] == px[x]; run++)
				;
			if (q == end)
				return 0;
			*q++ = (u8)(px[x] << 4 | (run - 1));
		}
	return (u32)(q - out);
}

static u32 pack_item(u32 i, u8 *out)
{
	return (i == BATTERY ? pack4 : pack)(SCRATCH, PLACES[i].w, PLACES[i].h, out, PLACES[i].room);
}

/* edge: the shade between the letters' ink and their outline */
static void draw_text(const char *s, u32 w, u8 ink, u8 edge, u8 outline)
{
	const u8 color[4] = { CLEAR, outline, edge, ink };
	u32 x = 0;

	for (; *s; s++) {
		u32 i = 0, bit;

		while (LETTERS[i].c && LETTERS[i].c != *s)
			i++;
		if (x + LETTERS[i].w > w)
			return;
		bit = LETTERS[i].at * 8u;
		for (u32 y = 0; y < LETTER_H; y++)
			for (u32 k = 0; k < LETTERS[i].w; k++, bit += 2) {
				u32 v = LETTER_BITS[bit >> 3] >> (bit & 7) & 3;

				if (v)
					SCRATCH[y * w + x + k] = color[v];
			}
		x += LETTERS[i].w;
	}
}

/* ten boxes 6 x 9 in a black bar */
static void draw_bar(const struct fmeter_bar *b, u32 w, u32 h)
{
	for (u32 k = 0; k < FMETER_CELLS; k++) {
		u8 c = k < b->lit ? b->green ? GREEN : WHITE : k + 1 == b->peak ? YELLOW : GREY;

		for (u32 y = 0; y < h; y++)
			for (u32 x = 0; x < 8; x++)
				SCRATCH[y * w + 6 * k + x] = x < 2 || x > 5 || y < 2 || y >= h - 2 ? BLACK : c;
	}
}

/* ---- the task's side of an item ---- */

/* a place to draw, or false while the screen code has not taken the last picture */
static bool item_free(u32 i)
{
	struct item *t = &O.item[i];

	return t->ready == NONE && (t->cur ^ 1) != t->shown;
}

static void item_put(u32 i)
{
	struct item *t = &O.item[i];
	u32 n = t->cur ^ 1u, size = pack_item(i, BITS[i][n]);

	if (!size)
		return;
	t->img[n].size = size;
	__asm__ volatile("" ::: "memory");
	t->ready = (u8)n;
	t->on = true;
}

static void item_text(u32 i, const char *s, u8 ink)
{
	struct item *t = &O.item[i];
	u32 n;

	if (t->on && t->ink == ink && !memcmp(t->text, s, sizeof(t->text)))
		return;
	if (!item_free(i))
		return;				/* next time */
	memset(SCRATCH, CLEAR, PLACES[i].w * PLACES[i].h);
	/* the camera's own live view letters have a shade next to each ink, its 16 colors only one for orange */
	draw_text(s, PLACES[i].w, ink, i != BATTERY ? ink + 1u : ink == ORANGE4 ? DARK_ORANGE4 : ink,
		  i != BATTERY ? BLACK : BLACK4);
	for (n = 0; n < sizeof(t->text); n++)
		t->text[n] = s[n];
	t->ink = ink;
	item_put(i);
}

/* ---- the numbers ---- */

static bool gui_live_view(void)
{
	return R8(GUI_SUPER) == 1 && R8(GUI_SUPER + 1) == 8;
}

static void read_battery(void)
{
	char s[12] = "";
	u32 src = R16(POWER_SRC), pct;
	char *p = s;

	if (src != O.power) {
		O.power = src;
		batt_reset(&O.batt);
	}
	if (src != 0x200) {
		O.item[BATTERY].on = false;
		return;
	}
	if (gui_live_view() && R8(POWER_CHECK))
		batt_add(&O.batt, R16(VBAT));
	pct = O.batt.shown;
	if (pct == BATT_NONE)
		return;
	if (pct >= 100)
		*p++ = '1';
	if (pct >= 10)
		*p++ = (char)('0' + pct / 10 % 10);
	*p++ = (char)('0' + pct % 10);
	*p = '%';
	item_text(BATTERY, s, pct > 50 ? GREEN4 : ORANGE4);
}

static u32 focus_read(void)
{
	return R16(LENS_ATTACHED) ? R32(LENS_DISTANCE) : FOCUS_HIDDEN;
}

static void read_distances(void)
{
	char s[12] = "FD ", d[12] = "DoF ";
	u32 a = focus_read(), b, v, av;
	struct dof dof;

	fw_sleep(2);				/* the lens code stores it in two steps: two equal reads */
	b = focus_read();
	if (focus_filter(&O.focus, a, b, true, &v))
		O.focus.shown = v;
	v = O.focus.shown;
	if (v == FOCUS_HIDDEN) {
		O.item[DISTANCE].on = O.item[DEPTH].on = false;
		return;
	}
	fmt_dist(s + 3, v);
	item_text(DISTANCE, s, WHITE);
	a = prop(PROP_AV);
	av = a ? R16(a) : 0;
	/* 0 also before the camera has measured; 0.015 mm: ExifTool's circle of confusion for this sensor */
	if (!av || !dof_calc(&dof, v, fw_focal(), av, 15)) {
		O.item[DEPTH].on = false;
		return;
	}
	fmt_dist(d + 4, dof.depth);
	item_text(DEPTH, d, WHITE);
}

/* the sharpness numbers of the AF point's part of the picture; fresh when they have changed */
static void sample(struct fmeter_in *in, u32 buf, u32 pattern)
{
	u32 p = prop(PROP_AREA), word, area = (u32)FMETER_AREA_NONE, n = GRID * ROW_WORDS;
	bool all = p && R8(p) == 2;

	p = prop(PROP_TARGET);
	if (p && R16(p) < 81 && R8(AF_POINT_AREA + 2 * R16(p) + 1))
		area = R8(AF_POINT_AREA + 2 * R16(p));
	word = fmeter_word(fmeter_area((const u32 *)(buf + 8 * n), GRID, GRID, all, (int)area), GRID);
	for (u32 c = 0; c < 3; c++) {
		u32 x = R32(buf + 4 * (c * n + word));

		in->fresh |= x != O.last[c];
		O.last[c] = x;
	}
	in->v = O.last[2];
	in->pattern = (u8)pattern;
}

static void read_meter(void)
{
	struct fmeter_in in = { .half = af_half() };
	u32 dma = client_dma() + 4 * DMA_FC;

	if (af_mf()) {
		if (C.sm.err != AFC_E_NONE || C.gates & (AFC_G_SNAP | AFC_G_LV | AFC_G_MOVIE | AFC_G_OFF))
			in.hide = true;
		else if (C.sm.state == AFC_ATTACHED && R32(dma + 8 * GRID * ROW_WORDS) != DMA_FILL)
			sample(&in, dma, 0);
	} else if (R32(FCS_FC_BUF) && R8(FCS_COLS) == GRID && R8(FCS_ROWS) == GRID &&
		   R32(FCS_AREA_SIZE) == GRID * ROW_WORDS)
		sample(&in, R32(FCS_FC_BUF), R8(FCS_PATTERN));
	fmeter_step(&O.meter, &in, O.now);
	if (!O.meter.bar.shown) {
		O.item[METER].on = false;
		return;
	}
	if ((O.item[METER].on && !memcmp(&O.bar, &O.meter.bar, sizeof(O.bar))) || !item_free(METER))
		return;
	memcpy(&O.bar, &O.meter.bar, sizeof(O.bar));
	memset(SCRATCH, CLEAR, PLACES[METER].w * PLACES[METER].h);
	draw_bar(&O.bar, PLACES[METER].w, PLACES[METER].h);
	item_put(METER);
}

/* ---- the screen's side: these run in the camera's screen task ---- */

static bool visible(void)
{
	u32 info = prop(PROP_INFO), dev = R32(DISP_DEVICE);

	return O.enabled && !(R16(GPI_HIDE_MASK) & 0x10) && gui_live_view() && R32(GUI_DISP_REQ) == 0xF001 &&
	       (dev == 1 || dev == 6) && info && R8(info) != INFO_IMAGE_ONLY;
}

static void *panel_on_screen(void)
{
	u32 app = R32(GUI_APP), p = app ? R32(app + 0x19C) : 0;

	return dram(p) && R32(p) == INFO_PANEL_VT ? (void *)p : NULL;
}

/* the picture item i should show; takes the newest */
static u32 item_want(u32 i, bool see)
{
	struct item *t = &O.item[i];
	u8 r = t->ready;

	if (r != NONE) {
		t->cur = r;
		__asm__ volatile("" ::: "memory");
		t->ready = NONE;
	}
	return see && t->on ? t->cur : EMPTY;
}

static void item_make(u32 i, void *panel)
{
	u32 app = R32(GUI_APP);
	void *obj;

	/* the records have two places, as the camera's */
	if (R16(app + 0x4C) > 2 || R16(app + 0x4E) > 1)
		return;
	obj = fw_widget(panel, RECORDS[i]);
	if (!obj || !fw_append(panel, obj))
		return;
	fw_attach(obj, panel);
	fw_image(obj, &O.item[i].handle[EMPTY]);
	O.item[i].shown = EMPTY;
	O.item[i].obj = obj;
}

static void item_show(u32 i, bool see)
{
	struct item *t = &O.item[i];
	u32 want = item_want(i, see);

	if (t->obj && t->shown != want) {
		fw_image(t->obj, &t->handle[want]);
		t->shown = (u8)want;
	}
}

static void battery_show(void)
{
	u32 p = (u32)O.over;

	if (!p || R32(p) != OVER_PANEL_VT)
		return;
	O.sign = fw_visible((void *)R32(p + OVER_SIGN)) == 1;
	item_show(BATTERY, O.sign);
}

/* EVENT has reached the panel */
void osd_message(void *panel)
{
	bool see = visible();

	O.posted = false;
	battery_show();
	if (panel != panel_on_screen())
		return;
	if (O.panel != panel) {
		if (O.panel || !O.enabled)
			return;			/* the old one is still there, or nothing to show */
		O.panel = panel;
		for (u32 i = BATTERY + 1; i < ITEMS; i++)
			item_make(i, panel);
	}
	for (u32 i = BATTERY + 1; i < ITEMS; i++)
		item_show(i, see);
}

/* The panel goes, and its items with it. The next panel is made before the old one goes. */
void osd_destroyed(void *panel)
{
	if (panel != O.panel)
		return;
	for (u32 i = BATTERY + 1; i < ITEMS; i++) {
		O.item[i].obj = NULL;
		O.item[i].shown = EMPTY;
	}
	O.panel = NULL;
}

/* ---- the task ---- */

static void tell_screen(void)
{
	void *panel = panel_on_screen();
	bool see = visible(), post = panel && !O.panel && O.enabled;
	struct item *b = &O.item[BATTERY];

	/* without the information panel the percentage waits for the next time the camera looks at its sign */
	if (panel && b->obj && O.sign)
		post |= b->ready != NONE || b->shown != (b->on ? b->cur : EMPTY);
	if (panel && O.panel == panel)
		for (u32 i = BATTERY + 1; i < ITEMS; i++) {
			struct item *t = &O.item[i];

			post |= t->obj && (t->ready != NONE || t->shown != (see && t->on ? t->cur : EMPTY));
		}
	if (!post) {
		O.waits = 0;
		return;
	}
	if (O.posted && ++O.waits < STUCK)
		return;
	O.waits = 0;
	O.posted = true;
	if (!fw_post(EVENT))
		O.posted = false;
}

/* Live Info: nothing on the screen and nothing asked of the camera */
static bool all_quiet(void)
{
	if (C.sm.state != AFC_IDLE && C.sm.state != AFC_OFF)
		return false;
	if (O.panel)
		for (u32 i = BATTERY + 1; i < ITEMS; i++)
			if (O.item[i].obj && O.item[i].shown != EMPTY)
				return false;
	return true;
}

void osd_main(void)
{
	client_init();
	for (u32 tick = 0;; tick++) {
		bool on = O.enabled;

		if (!on && all_quiet()) {
			for (u32 i = BATTERY + 1; i < ITEMS; i++)
				O.item[i].on = false;
			O.meter.bar.shown = false;
			if (O.over) {
				read_battery();
				tell_screen();
			}
			/* the button and the row wake it */
			fw_wait(!O.over ? ~0u : O.batt.shown == BATT_NONE ? 100 : 1000);
			C.last_us = timer_now();
			tick = 0;
			continue;
		}
		client_poll(on, gui_live_view());
		if (O.over && (tick % 20 == 0 || O.batt.shown == BATT_NONE))
			read_battery();
		if (on) {
			read_meter();
			if (tick % 2 == 0)
				read_distances();
		}
		tell_screen();
		fw_sleep(TICK_MS);
		O.now += TICK_MS;
	}
}

static void items_init(void)
{
	fw_flush();				/* once: nothing of the uncached parts may be left in the cache */
	for (u32 i = 0; i < ITEMS; i++) {
		struct item *t = &O.item[i];

		memset(SCRATCH, CLEAR, PLACES[i].w * PLACES[i].h);
		for (u32 k = 0; k < 3; k++) {
			t->img[k] = (struct image){ 0x0E, PLACES[i].w, PLACES[i].h, i == BATTERY ? 4 : 8, 0, 0, (u32)BITS[i][k], 0 };
			t->handle[k] = &t->img[k];
			t->img[k].size = pack_item(i, BITS[i][k]);
		}
		t->ready = NONE;
		t->shown = EMPTY;
	}
	batt_reset(&O.batt);
}

/* These run in the camera's screen task. */

static bool start(void)
{
	if (!O.task) {
		items_init();
		O.task = fw_task_create(STACK, STACK_SIZE);
	}
	return O.task > 0;
}

static void live_info(bool on)
{
	if (!start())
		on = false;
	O.enabled = on;
	if (O.task > 0)
		fw_wake(O.task);
	LABEL_STATE[0] = on ? 0x296E4F28 : 0x66664F28;	/* "(On)", "(Off" */
	LABEL_STATE[1] = on ? 0 : 0x29;
}

/* the lens list's block, read from the settings memory; NULL in a build without it */
static u32 *kept(void)
{
	u32 *(*const *link)(void) = (void *)LINK_AT;

	return link[0] ? link[0]() : NULL;
}

/* the button function: on or off, and keep it */
void osd_button(void)
{
	u32 *w;

	live_info(!O.enabled);
	O.loaded = true;
	w = kept();
	if (w) {
		w[KEPT_1] = w[KEPT_2] = O.enabled ? KEPT_ON : KEPT_OFF;
		((void (*const *)(void))LINK_AT)[1]();
	}
}

/* the row in Custom Menu A, a value chosen from its list (glue.s, osd_settings) */
void osd_choose(u32 on)
{
	if (on != O.enabled)
		osd_button();
}

/* The camera has just shown, hidden or changed its battery sign; it looks at it often. */
void osd_sign(void *panel)
{
	if (R32(CAD_STATE + 0x1C) != CAD_MAGIC || R8(CAD_STATE + 4) != 1 || !R32(CAD_STATE) || !start())
		return;
	if (!O.loaded) {
		u32 *w = kept();

		O.loaded = true;
		if (w && (w[KEPT_1] == KEPT_ON || w[KEPT_2] == KEPT_ON))
			live_info(true);
	}
	if (O.over != panel) {
		O.item[BATTERY].obj = NULL;
		item_make(BATTERY, panel);
		O.over = panel;
		fw_wake(O.task);
	}
	battery_show();
}

/* patch.py reads these numbers and keeps the room */
#define OSD_SIZE 0x220
#define CLIENT_SIZE 0x550
#define SCRATCH_SIZE 2240
_Static_assert(sizeof(struct osd) <= OSD_SIZE && sizeof(struct client) <= CLIENT_SIZE, "too large");
