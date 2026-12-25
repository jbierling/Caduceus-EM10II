/* feature_screenshot - button function "Screenshot": what the display shows, as C:\SHOTnnnn.PNG (E120 v1.4).
 *
 * shot_key sees every key event before the screens do (glue.s). The press of a button whose Button Function is Screenshot
 * is taken out and wakes our own task, which copies the picture layers and the three menu/icon layers, puts them together
 * line by line and writes the file. The copy goes into the first block of the camera's own picture memory, borrowed through
 * the camera's own calls and only while no photo needs it. In playback, or when the block is in use, the layers are read
 * straight from the display's memory; nothing is borrowed then.
 * "SAVING" stands on the display from the press until the file is closed. It is drawn into the memory of the uppermost menu
 * layer, at a place that is all one color, so it can be taken out of the picture, and off the display, exactly.
 * Nothing is written while a USB cable is in, or later in a power-on in which one was seen: the camera's idea of the card
 * may then be out of date.
 *
 * Addresses, layer formats and the rules for the borrowed block: fenykl (sdk/lib/shot.c, shot_pix.c, arch/em10ii),
 * MIT License, Copyright (c) 2026 Josef Gajdusek. The idea of the button function and of drawing the second picture layer in its
 * own window: Olympus-EM5ii-Firmware (yogihybo), Apache License 2.0. Compiled by regen.sh to shot.gen.s. MN103 base ISA. */

typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;

#define R32(a) (*(volatile u32 *)(a))
#define R16(a) (*(volatile u16 *)(a))
#define R8(a) (*(volatile u8 *)(a))
#define UNCACHED(a) (((u32)(a) & 0x3FFFFFFFu) | 0x80000000u)
#define FAST __attribute__((noinline, optimize("O2")))
#define CACHED(a) (((u32)(a) & 0x1FFFFFFFu) | 0x60000000u)

#define FUNC_ID 0x3BFu
#define EV_KEY 0x02000000u		/* + key code; release: 0x0201.... */
#define KEY_USB 0x400u
#define PROP_FUNC 0xECC2u
#define PROP_FUNC_LENS 0xECE2u
#define PROP_DIAL_USE 0xE1E1u		/* setting 0x217: the two top buttons can be taken by it */
#define PROP_BEAUTY 0xE951u
#define PROP_OVERRIDE_ON 0xA1BE81F0u
#define PROP_OVERRIDE 0xA1BF01F4u
#define PROP_TABLE 0xA1BE81F4u

#define GUI_SUPER 0x619A3740u
#define SS_PLAY 6u
#define SS_MENU 0x11u
#define TAKE_FOCUS_PTR 0xA1C1C3ECu

#define DISP_DEVICE 0xA1C19FB8u
#define DISP_STATE 0xA1C19FC2u
#define DISP_LAYER_EN 0x9C000030u
#define DISP_LATCHED 0x9C001C38u
#define DISP_JUMP 0x9C000050u		/* bytes per line / 64 */
#define DISP_WIN 0x9C0000A4u		/* 3 words for each picture layer */
#define DISP_SCALE 0x9C000114u
#define DISP_FORMAT 0x9C000194u
#define DISP_OSD_ALPHA 0x9C0002E0u
#define OSD_SHADOW 0xA1C1A070u
#define OSD_PALETTE 0x619AE019u		/* {R, G, B, alpha 0..32}: 256 of layer 1, 32 of layer 0, 32 of layer 2 */
#define OSD_PITCH 896u
#define GPI_LAYER_VRAM 0x618C8484u
#define GPI_DRAW_BUF 0x615E6DC0u
#define GPI_HIDE 0x615E6DDCu

#define POOL_PRIM 0xA1C28708u
#define POOL_TABLE 0x6061858Cu
#define PRIM_BLOCK0 0xA33E8C00u
#define RAM_FROM 0x01200000u		/* above the program */

#define SIGN_W 84u			/* pixels, one byte each */
#define SIGN_H 22u

#define BUF_SIZE 0x4000u		/* the most malloc gives */
#define STACK_SIZE 0x2000u

extern u32 fw_open(const char *path, const char *mode);
extern int fw_close(u32 fp);
extern int fw_write(u32 buf, u32 n, u32 fp);
extern int fw_remove(const char *path);
extern int fw_mounted(void);
extern u32 fw_key(u32 code);
extern u32 fw_malloc(u32 n);
extern void fw_flush(void);
extern void fw_sleep(u32 ms);
extern int fw_wait(int ms);
extern int fw_wake(int id);
extern int fw_task(u32 stack, u32 stack_size);
extern int fw_block_get(u16 *id);
extern u32 fw_block_at(u32 id);
extern void fw_block_free(u32 id);

struct pic {				/* a picture layer, YCbCr 4:2:2 */
	u32 at, pitch;			/* 0 = not shown */
	int x, y, w, h;			/* its window on the display */
};
struct osd {
	u32 at, pitch;
	const u8 *pal;
};
struct sign {				/* the last one drawn into a buffer of the layer */
	u32 x, y;
	u32 was;			/* four pixels of what was there */
	u32 ink;			/* colors 0xiigg, ink and ground; 0 = none drawn */
};
struct state {
	int task;			/* 0 = not made yet */
	volatile u32 busy;
	u32 usb_seen, buf;		/* write buffer, never given back */
	u32 next, scanned;
	u32 written, result;		/* for tests: files written, last result (0 = written) */
	u32 lent;			/* the last one: made from a copy */
	u32 fp, out, crc, a, b;
	u32 w, h;
	struct pic pic[2];
	struct osd osd[3];		/* from the bottom to the top */
	u8 pal[320 * 4];
	u8 row[3 * 1024];
	struct sign sign[2];		/* for each buffer */
};
_Static_assert(sizeof(struct state) <= 0x1200 - 4, "patch.py: STATE_AT");
extern struct state ST;

struct key { u16 code, prop, element; };
static const struct key keys[6] = {
	{ 0x000B, PROP_FUNC, 0 },	/* Fn1 */
	{ 0x120A, PROP_FUNC, 1 },	/* movie button */
	{ 0x1209, PROP_FUNC, 2 },	/* Fn2 */
	{ 0x1224, PROP_FUNC, 4 },	/* Fn3 */
	{ 0x1225, PROP_FUNC, 5 },	/* Delete, as feature_custom_buttons passes it on */
	{ 0x2202, PROP_FUNC_LENS, 0 },	/* L-Fn */
};
/* pools that lie over the first picture block with their own bookkeeping */
static const u8 shared[13] = { 0x02, 0x03, 0x04, 0x06, 0x08, 0x1F, 0x20, 0x27, 0x2A, 0x3A, 0x3E, 0x42, 0x4F };
static const u32 crc4[16] = {
	0x00000000, 0x1DB71064, 0x3B6E20C8, 0x26D930AC, 0x76DC4190, 0x6B6B51F4, 0x4DB26158, 0x5005713C,
	0xEDB88320, 0xF00F9344, 0xD6D6A3E8, 0xCB61B38C, 0x9B64C2B0, 0x86D3D2D4, 0xA00AE278, 0xBDBDF21C,
};
static const char rd[] = "r", wr[] = "w";

static u32 prop(u32 id)
{
	u32 at = 8 * (id >> 4) + 4, p = 0;

	if (R16(PROP_OVERRIDE_ON))
		p = R32(PROP_OVERRIDE + at);
	return p ? p : R32(PROP_TABLE + at);
}

static int ram(u32 a)
{
	return !(a & 3) && (a & 0x1FFFFFFF) >= RAM_FROM;
}

static int movie(void)
{
	u32 p = R32(TAKE_FOCUS_PTR);

	return p && R8(p + 8);
}

/* 1 = the event is ours and goes no further */
int shot_key(u32 event)
{
	u32 i, p, v, super = R8(GUI_SUPER);

	if (event >> 24 != 2)
		return 0;
	if (fw_key(KEY_USB) != 1)
		ST.usb_seen = 1;
	for (i = 0; i < 6 && keys[i].code != (event & 0xFFFF); i++)
		;
	if (i == 6)
		return 0;
	p = prop(keys[i].prop);
	if (!p || R16(p + 2 * keys[i].element) != FUNC_ID)
		return 0;
	p = prop(PROP_DIAL_USE);
	v = p ? R8(p) : 0;
	if (((i == 1 || i == 2) && (v == 5 || v == 6)) || (i == 1 && v == 3))
		return 0;
	if (movie() && super != SS_PLAY && super != SS_MENU)
		return 0;
	if (event >> 16 != EV_KEY >> 16 || ST.busy || ST.usb_seen)
		return 1;
	if (!ST.buf && !(ST.buf = fw_malloc(BUF_SIZE)))
		return 1;
	if (ST.task <= 0) {
		u32 stack = fw_malloc(STACK_SIZE);

		if (!stack)
			return 1;
		ST.busy = 1;		/* before the task starts */
		ST.task = fw_task(stack, STACK_SIZE);
		if (ST.task <= 0)
			ST.busy = 0;
		return 1;
	}
	ST.busy = 1;
	fw_wake(ST.task);
	return 1;
}

/* --- the file --- */

static void put(u32 v)
{
	u32 c = ST.crc ^ v;

	R8(ST.out++) = (u8)v;
	c = c >> 4 ^ crc4[c & 15];
	ST.crc = c >> 4 ^ crc4[c & 15];
}

static void put32(u32 v)
{
	put(v >> 24); put(v >> 16 & 255); put(v >> 8 & 255); put(v & 255);
}

static void chunk(u32 len, u32 type)
{
	put32(len);
	ST.crc = 0xFFFFFFFF;
	put32(type);
}

static void chunk_end(void)
{
	put32(~ST.crc);
}

static u32 out_start(void)		/* uncached, whole cache lines of our own */
{
	return UNCACHED((ST.buf + 63) & ~63u);
}

static int send(void)
{
	u32 from = out_start(), n = ST.out - from;

	ST.out = from;
	return fw_write(from, n, ST.fp) == (int)n;
}

static void path_of(char *s, u32 n)
{
	static const char form[] = "C:\\SHOT0000.PNG";
	int i;

	for (i = 0; i < 16; i++)
		s[i] = form[i];
	for (i = 10; i > 6; i--, n /= 10)
		s[i] = (char)('0' + n % 10);
}

static int exists(u32 n)
{
	char path[16];
	u32 fp;

	path_of(path, n);
	fp = fw_open(path, rd);
	if (fp)
		fw_close(fp);
	return fp != 0;
}

/* The first free number: the end of the run from 0 is searched once, then we go on from the last one. */
static u32 number(void)
{
	u32 lo, hi = 1, mid;

	if (!ST.scanned && exists(0)) {
		while (hi < 10000 && exists(hi))
			hi *= 2;
		for (lo = hi / 2, hi = hi > 10000 ? 10000 : hi; hi - lo > 1;) {
			mid = (lo + hi) / 2;
			if (exists(mid))
				lo = mid;
			else
				hi = mid;
		}
		ST.next = hi;
	}
	ST.scanned = 1;
	while (ST.next < 10000 && exists(ST.next))
		ST.next++;
	return ST.next;
}

/* --- the layers --- */

static u32 latched(u32 i)
{
	return R32(DISP_LATCHED + 4 * i);
}

/* The parts of the display as they are now; 0 = a display we do not know (HDMI) */
static int layers(void)
{
	static const u8 slot[3] = { 2, 1, 0 }, hidden[3] = { 8, 0, 4 };		/* GPI layers 2, 0, 1 */
	static const u16 pal[3] = { 288, 256, 0 };
	u32 dev = R32(DISP_DEVICE), en = R32(DISP_LAYER_EN), hide = R16(GPI_HIDE), i, n, n0, x0, y0;

	ST.w = R32(DISP_WIN) & 0xFFFF;
	ST.h = R32(DISP_WIN + 8) & 0xFFFF;
	x0 = R32(DISP_WIN) >> 16;
	y0 = R32(DISP_WIN + 4) >> 16;
	if (R8(DISP_STATE) != 2 || !((dev == 1 && ST.w == 720 && ST.h == 480) || (dev == 6 && ST.w == 1024 && ST.h == 768)))
		return 0;
	for (i = 0; i < 2; i++) {
		struct pic *p = &ST.pic[i];
		u32 win = DISP_WIN + 12 * i, a = latched(i);

		p->pitch = 64 * R32(DISP_JUMP + 4 * i);
		p->x = (int)(R32(win) >> 16) - (int)x0;
		p->y = (int)(R32(win + 4) >> 16) - (int)y0;
		p->w = (int)(R32(win) & 0xFFFF);
		p->h = (int)(R32(win + 8) & 0xFFFF);
		p->at = 0;
		if ((en & (i ? 0x10 : 0x20)) && a && ram(a) && !(R32(DISP_FORMAT + 4 * i) >> 20 & 15) &&
		    !(R32(DISP_SCALE + 4 * i) & 0x11) && p->pitch >= 2 * (u32)p->w && p->pitch <= 8192)
			p->at = UNCACHED(a);
	}
	for (i = 0; i < 3; i++) {
		struct osd *o = &ST.osd[i];
		u32 a = R32(OSD_SHADOW + 4 * slot[i]), g = R32(DISP_OSD_ALPHA + 4 * (2 - slot[i])) & 0x1FF;
		const volatile u8 *s = (const volatile u8 *)(OSD_PALETTE + 4 * pal[i]);
		u8 *d = &ST.pal[4 * pal[i]];

		o->at = a && ram(a) && !(hide >> hidden[i] & 1) ? UNCACHED(a) : 0;
		o->pitch = OSD_PITCH;
		o->pal = d;
		for (n = i == 2 ? 256 : 32; n; n--, s += 4, d += 4) {
			d[0] = s[0]; d[1] = s[1]; d[2] = s[2];
			n0 = s[3] + (s[3] > 15);			/* 31 is opaque too */
			d[3] = (u8)((n0 < 32 ? n0 : 32) * (g < 256 ? g : 256) >> 8);
		}
	}
	return 1;
}

/* After the menu system has finished a picture the display goes on showing the old one for a moment. */
static void wait_shown(void)
{
	u32 i, h;

	for (i = 0; i < 50; i++) {
		h = R32(GPI_LAYER_VRAM + 4 * (2 + (~R8(GPI_DRAW_BUF) & 1)));
		if (!ram(h) || !h || !((R32(h) ^ R32(OSD_SHADOW)) & 0x1FFFFFFF))
			return;
		fw_sleep(1);
	}
}

/* --- the sign --- */

static u32 sign_word(const struct sign *g, u32 x, u32 y)		/* four pixels of it */
{
	static const u8 font[7][6] = {		/* SAVING, 5 x 7, drawn twice as large; the highest bit is on the left */
		{ 0x0E, 0x0E, 0x11, 0x0E, 0x11, 0x0E }, { 0x11, 0x11, 0x11, 0x04, 0x19, 0x11 }, { 0x10, 0x11, 0x11, 0x04, 0x19, 0x10 },
		{ 0x0E, 0x1F, 0x11, 0x04, 0x15, 0x17 }, { 0x01, 0x11, 0x11, 0x04, 0x13, 0x11 }, { 0x11, 0x11, 0x0A, 0x04, 0x13, 0x11 },
		{ 0x0E, 0x11, 0x04, 0x0E, 0x11, 0x0F },
	};
	u32 i, v = 0, c, cy = (y - 4) / 2;

	for (i = 0; i < 4; i++) {
		c = (x + i - 6) / 2;
		c = cy < 7 && c < 36 && c % 6 < 5 && font[cy][c / 6] >> (4 - c % 6) & 1 ? g->ink >> 8 : g->ink & 255;
		v |= c << 8 * i;
	}
	return v;
}

enum { PLAIN, STANDS, DRAW, ERASE };

/* PLAIN: is it all one color there? STANDS: is the sign there, whole? ERASE: only where it still stands */
static int sign_do(u32 at, u32 pitch, const struct sign *g, int what)
{
	u32 x, y;

	if (!g->ink)
		return 0;
	at += g->y * pitch + g->x;
	for (y = 0; y < SIGN_H; y++, at += pitch)
		for (x = 0; x < SIGN_W; x += 4) {
			u32 w = what == PLAIN ? g->was : sign_word(g, x, y);

			if (what == DRAW)
				R32(at + x) = w;
			else if (what == ERASE) {
				if (R32(at + x) == w)
					R32(at + x) = g->was;
			} else if (R32(at + x) != w)
				return 0;
		}
	return 1;
}

static int sign_fits(u32 a, struct sign *g)
{
	g->was = R32(a + g->y * OSD_PITCH + g->x);
	return g->was == (g->was & 255) * 0x01010101u && sign_do(a, OSD_PITCH, g, PLAIN);
}

static u32 sign_colors(void)		/* a white and a black that cover what is below; 0 = none */
{
	const volatile u8 *c = (const volatile u8 *)OSD_PALETTE;
	u32 i, ink = 0, ground = 0;

	for (i = 0; i < 256; i++, c += 4) {
		if (c[3] < 31)
			continue;
		if (!ink && c[0] > 200 && c[1] > 200 && c[2] > 200)
			ink = i;
		if (!ground && c[0] < 40 && c[1] < 40 && c[2] < 40)
			ground = i;
	}
	return ink && ground ? ink << 8 | ground : 0;
}

/* One of the two buffers of the uppermost menu layer; 0 = not as we know it */
static u32 sign_buffer(u32 b)
{
	u32 h = R32(GPI_LAYER_VRAM + 4 * (2 + b)), a = h && ram(h) ? R32(h) : 0;

	return a && ram(a) ? UNCACHED(a) : 0;
}

/* Called again and again while we work: the camera changes between the two buffers and may draw another screen */
static void sign_show(void)
{
	struct sign g;
	u32 a = R32(OSD_SHADOW), b, k;

	if (!a || !ram(a))
		return;
	a = UNCACHED(a);
	b = a != sign_buffer(0);
	if (b && a != sign_buffer(1))
		return;
	for (k = 0; k < 2; k++)
		if (sign_do(a, OSD_PITCH, &ST.sign[k], STANDS)) {	/* perhaps the camera has copied it from the other one */
			if (ST.sign[k].x != ST.sign[b].x || ST.sign[k].y != ST.sign[b].y)
				sign_do(a, OSD_PITCH, &ST.sign[b], ERASE);
			ST.sign[b] = ST.sign[k];
			return;
		}
	for (k = 0; k < 2; k++)
		sign_do(a, OSD_PITCH, &ST.sign[k], ERASE);
	if (!(k = sign_colors()))
		return;
	g = ST.sign[ST.sign[b].ink ? b : b ^ 1];	/* where it was before, if that can be */
	if (g.ink) {
		g.ink = k;
		if (sign_fits(a, &g))
			goto found;
	}
	g.ink = k;
	for (g.y = 4; g.y + SIGN_H <= 480; g.y += 12)		/* else from the top right corner on */
		for (g.x = (ST.w == 1024 ? 640 : 720) - SIGN_W - 8; g.x < 720; g.x -= 32)
			if (sign_fits(a, &g))
				goto found;
	return;
found:
	ST.sign[b] = g;
	sign_do(a, OSD_PITCH, &g, DRAW);
}

static void sign_hide(void)
{
	u32 i, a;

	if (!ST.sign[0].ink && !ST.sign[1].ink)
		return;
	for (i = 0; i < 8; i++) {		/* twice: the camera may just be copying one buffer to the other */
		a = sign_buffer(i & 1);
		if (a)
			sign_do(a, OSD_PITCH, &ST.sign[i >> 1 & 1], ERASE);
		if (i == 3)
			fw_sleep(60);
	}
	ST.sign[0].ink = ST.sign[1].ink = 0;
}

/* May the first picture block be used now? own = we hold it already */
static int block_ok(u32 own)
{
	u32 i, d, p = prop(PROP_BEAUTY);

	if (!p || R8(p) || movie() || R8(GUI_SUPER) == SS_PLAY)
		return 0;
	for (i = 0; i < 13; i++) {
		d = R32(POOL_TABLE + 8 * shared[i]);
		if (!d || R16(d + 0x14) != R16(d + 0x18))
			return 0;
	}
	return own || !(R32(POOL_PRIM + 4) & ~R32(POOL_PRIM + 0x40));
}

static u32 copy(u32 to, u32 from, u32 pitch, u32 bytes, u32 rows)
{
	from = CACHED(from);
	for (; rows; rows--, from += pitch, to += bytes) {
		const u32 *s = (const u32 *)from;
		volatile u32 *d = (volatile u32 *)to;
		u32 n;

		for (n = bytes / 4; n; n--)
			*d++ = *s++;
	}
	return to;
}

/* Copies the shown layers into the block and points the layers at the copy. */
static void copy_all(u32 to)
{
	u32 i, tries, a, last, changes, draw, end;
	struct pic *p = &ST.pic[0];

	for (tries = 0; p->at && tries < 3; tries++) {		/* live view: start at a new picture */
		a = latched(0);
		for (i = 0; i < 100 && latched(0) == a; i++)
			fw_sleep(1);
		a = last = latched(0);
		if (!a || !ram(a))
			break;
		fw_flush();
		for (i = changes = 0; i < ST.h; i++) {
			copy(to + 2 * ST.w * i, a + p->pitch * i, 0, 2 * ST.w, 1);
			if (latched(0) != last) {
				last = latched(0);
				changes++;
			}
		}
		if (changes < 2 || tries == 2) {
			p->at = to;
			p->pitch = 2 * ST.w;
			break;
		}
	}
	end = to + 2 * ST.w * ST.h;
	p = &ST.pic[1];
	if (p->at && !(p->w & 1) && p->w <= 1024 && p->h <= 768) {
		fw_flush();
		a = p->at;
		p->at = end;
		end = copy(end, a, p->pitch, 2 * (u32)p->w, (u32)p->h);
		p->pitch = 2 * (u32)p->w;
	}
	for (tries = 0; tries < 5; tries++) {
		wait_shown();
		draw = R8(GPI_DRAW_BUF);
		fw_flush();
		a = end;
		for (i = 0; i < 3; i++)
			if (ST.osd[i].at)
				a = copy(a, R32(OSD_SHADOW + 4 * (2 - i)), OSD_PITCH, 720, 480);
		if (R8(GPI_DRAW_BUF) == draw)
			break;
	}
	for (i = 0; i < 3; i++)
		if (ST.osd[i].at) {
			ST.osd[i].at = end;
			ST.osd[i].pitch = 720;
			if (i == 2) {
				sign_do(end, 720, &ST.sign[0], ERASE);
				sign_do(end, 720, &ST.sign[1], ERASE);
			}
			end += 720 * 480;
		}
	fw_flush();
}

/* --- a line of the picture --- */

static u8 clamp(int v)
{
	return (u8)(v < 0 ? 0 : v > 0xFFFFFF ? 255 : v >> 16);
}

static FAST void pic_line(const struct pic *p, int y)
{
	const volatile u32 *s;
	int x = p->x & ~1, n = p->w >> 1;
	u8 *d;

	y -= p->y;
	if (!p->at || y < 0 || y >= p->h)
		return;
	s = (const volatile u32 *)(p->at + p->pitch * (u32)y);
	for (; n && x < 0; n--, x += 2)
		s++;
	for (d = &ST.row[3 * x]; n && x < (int)ST.w; n--, x += 2) {
		u32 v = *s++, k;
		int cb = (int)(v >> 8 & 255) - 128, cr = (int)(v >> 24) - 128;
		int r = 91881 * cr + 32768, g = 32768 - 22554 * cb - 46802 * cr, b = 116130 * cb + 32768;

		for (k = 0; k < 2; k++, v >>= 16) {
			int l = (int)(v & 255) << 16;

			*d++ = clamp(l + r); *d++ = clamp(l + g); *d++ = clamp(l + b);
		}
	}
}

/* A line of the uppermost menu layer, straight from the display's memory, without our sign */
static const u8 *unsigned_line(u32 *to, u32 from, u32 y)
{
	const struct sign *g;
	u32 x;

	for (x = 0; x < 720; x += 4)
		to[x / 4] = R32(from + x);
	for (g = ST.sign; g < ST.sign + 2; g++)
		for (x = 0; g->ink && y - g->y < SIGN_H && x < SIGN_W; x += 4)
			if (to[(g->x + x) / 4] == sign_word(g, x, y - g->y))
				to[(g->x + x) / 4] = g->was;
	return (const u8 *)to;
}

/* One layer over the line. Most of a layer is one see-through color, so equal neighbors are skipped fast. */
static FAST void osd_line(const struct osd *o, u32 y)
{
	const volatile u8 *s;
	const u8 *pal = o->pal;
	u32 evf = ST.w == 1024, colors = pal == ST.pal ? 256 : 32, x8 = 0, step = evf ? 5 : 8, clear = 256;
	u8 *d = ST.row, *end = d + 3 * ST.w;
	u32 line[180];

	if (!o->at)
		return;
	if (evf)
		y = y * 5 >> 3;
	s = (const volatile u8 *)(o->at + o->pitch * y);
	if (!ST.lent && colors == 256)
		s = unsigned_line(line, (u32)s, y);
	for (; d < end; d += 3, x8 += step) {
		u32 i = s[x8 >> 3], a, k;
		const u8 *c;

		if (i == clear)
			continue;
		c = pal + 4 * i;
		if (i >= colors || !c[3]) {
			clear = i;
			continue;
		}
		a = c[3];
		if (a == 32) {
			d[0] = c[0]; d[1] = c[1]; d[2] = c[2];
			continue;
		}
		k = 32 - a;
		d[0] = (u8)((c[0] * a + d[0] * k + 16) >> 5);
		d[1] = (u8)((c[1] * a + d[1] * k + 16) >> 5);
		d[2] = (u8)((c[2] * a + d[2] * k + 16) >> 5);
	}
}

static void head(void)
{
	static const u8 sig[8] = { 0x89, 'P', 'N', 'G', 13, 10, 26, 10 };
	static const u32 regs[10] = { DISP_DEVICE, DISP_LAYER_EN, DISP_LATCHED, DISP_LATCHED + 4, DISP_WIN + 12, DISP_WIN + 16,
		DISP_WIN + 20, DISP_SCALE + 4, DISP_FORMAT + 4, GUI_SUPER };
	static const char key[8] = "Comment";
	u32 i, k, v;

	for (i = 0; i < 8; i++)
		put(sig[i]);
	chunk(13, 0x49484452);			/* IHDR */
	put32(ST.w); put32(ST.h);
	put(8); put(2); put(0); put(0); put(0);
	chunk_end();
	chunk(8 + 90, 0x74455874);		/* tEXt: the display's settings, to find out about a wrong picture */
	for (i = 0; i < 8; i++)
		put((u32)key[i]);
	for (i = 0; i < 10; i++) {
		v = R32(regs[i]);
		for (k = 0; k < 8; k++, v <<= 4)
			put((v >> 28) + (v >> 28 < 10 ? '0' : 'a' - 10));
		put(' ');
	}
	chunk_end();
}

/* put for the whole line, with the picture's own checksum */
static FAST void put_row(void)
{
	const u8 *s = ST.row, *end = s + 3 * ST.w;
	volatile u8 *to = (volatile u8 *)ST.out;
	u32 c = ST.crc, a = ST.a, b = ST.b;

	while (s < end) {
		u32 v = *s++;

		*to++ = (u8)v;
		a += v;
		b += a;
		c ^= v;
		c = c >> 4 ^ crc4[c & 15];
		c = c >> 4 ^ crc4[c & 15];
	}
	ST.out = (u32)to;
	ST.crc = c;
	ST.a = a % 65521;
	ST.b = b % 65521;
}

/* 0 = written */
static int write_file(u32 lent)
{
	u32 line = 3 * ST.w + 1, per = (BUF_SIZE - 64 - 32) / line, y = 0, n, i;

	ST.out = out_start();
	head();
	if (!send())
		return 1;
	ST.a = 1;
	ST.b = 0;
	while (y < ST.h) {
		n = ST.h - y < per ? ST.h - y : per;
		if (ST.usb_seen || !fw_mounted() || (lent && !block_ok(1)))
			return 2;
		i = n * line;
		chunk((y ? 0 : 2) + 5 + i + (y + n == ST.h ? 4 : 0), 0x49444154);	/* IDAT, not compressed */
		if (!y) {
			put(0x78);
			put(1);
		}
		put(y + n == ST.h);
		put(i & 255); put(i >> 8); put(~i & 255); put(~i >> 8 & 255);
		for (; n; n--, y++) {
			for (i = 0; i < 3 * ST.w; i++)
				ST.row[i] = 0;
			pic_line(&ST.pic[0], (int)y);
			pic_line(&ST.pic[1], (int)y);
			for (i = 0; i < 3; i++)
				osd_line(&ST.osd[i], y);
			put(0);
			ST.b += ST.a;
			put_row();
		}
		if (y == ST.h)
			put32(ST.b << 16 | ST.a);
		chunk_end();
		if (y == ST.h) {
			chunk(0, 0x49454E44);						/* IEND */
			chunk_end();
		}
		if (!send())
			return 3;
		sign_show();
		fw_sleep(1);			/* the rest of the camera gets its turn */
	}
	return 0;
}

static int shoot(void)
{
	char path[16];
	u32 n, lent = 0;
	u16 id = 0;
	int r;

	fw_flush();				/* nothing of the write buffer left in the cache */
	if (!fw_mounted())
		return 10;
	wait_shown();
	if (!layers())
		return 12;
	sign_show();				/* at once; then the picture, before anything that takes time */
	if (block_ok(0) && !fw_block_get(&id)) {
		if ((id & 255) == 1 && fw_block_at(id) == PRIM_BLOCK0) {
			lent = 1;
			copy_all(PRIM_BLOCK0);
		} else
			fw_block_free(id);
	}
	ST.lent = lent;
	n = number();
	path_of(path, n);
	if (n > 9999)
		r = 11;
	else if (!(ST.fp = fw_open(path, wr)))
		r = 13;
	else {
		r = write_file(lent);
		if (fw_close(ST.fp) && !r)
			r = 14;
		if (r && !ST.usb_seen && fw_mounted())
			fw_remove(path);
	}
	if (lent)
		fw_block_free(id);
	sign_hide();				/* the file is closed: the card can be taken out */
	if (r)
		return r;
	ST.next = n + 1;
	ST.written++;
	return 0;
}

void shot_task(void)
{
	for (;;) {
		ST.result = (u32)shoot();
		ST.busy = 0;
		fw_wait(-1);
	}
}
