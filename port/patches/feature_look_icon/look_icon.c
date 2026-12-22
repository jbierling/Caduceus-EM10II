/* feature_look_icon - two letters of the look's name in place of the "ART 1".."ART 14" symbols (E120 v1.4).
 *
 * "Velvia 50" shows as "V5" in Shooting Menu 1, in live view, in the control panels and in the mode dial's badge. The camera
 * draws all symbols with one routine. A hook there builds a picture of the same size for the symbols of ART slots that hold
 * a look and gives it to the stock drawing code. Everything else, and everything without LOOKS.BIN, is drawn as before.
 * The rule for the letters is that of Caduceus-EM10IV (feature_art_ux).
 *
 * All of it runs in the GUI task. Compiled by regen.sh to look_icon.gen.s. MN103 base ISA only. */

typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;

#define R32(a) (*(volatile u32 *)(a))
#define R8(a) (*(volatile u8 *)(a))

#define CAD_STATE 0xA005FF80u		/* feature_sd_loader's, from LOOKS.BIN */
#define CAD_MAGIC 0x30323145u
#define LOOK_NAME 48u			/* 16 characters */
#define SYMBOLS R32(0x615F3D14)		/* the camera's table: a pointer to a struct pic for each symbol number */
#define SLOTS 14u

enum { CLEAR = 0, WHITE = 4, BLACK = 16 };	/* the camera's palette */

/* the stock picture header; format 10 = 8 bits a pixel, runs of equal pixels, u16 offsets of the rows in front */
struct pic {
	u16 format, w, h, bits, flags, zero;
	u32 size;
	const void *data;
	u32 clear;
};

/* symbol numbers of ART 1..14: menu 44x32, live view and panels 50x38, large 64x48, mode badge 54x54 */
extern const u16 symbols[4 * SLOTS];
#define BADGE 3u

/* 36 characters 0-9 A-Z, 7 rows of 5 points, made smooth by patch.py at 3 and 4 times the size */
extern const u16 font3[36][21];
extern const u32 font4[36][28];

struct state {
	struct pic pic;
	u32 drawn;
	union {
		u16 row[64];
		u8 b[DATA];
	} d;
};
extern struct state IC;

extern u32 fw_blit(void *canvas, const struct pic *p, int x, int y, const void *data, int cw, int ch);

/* 0..35, or -1 */
static int glyph(u32 c)
{
	if (c - '0' < 10)
		return c - '0';
	c &= ~32u;
	return c - 'A' < 26 ? (int)(c - 'A' + 10) : -1;
}

/* The first letter, then the first letter of the second word, or the second letter if there is no such word. */
static int letters(const u8 *name, int *g)
{
	int v;
	u32 i = 1;

	g[0] = glyph(name[0]);
	if (g[0] < 0)
		return 0;
	g[1] = glyph(name[1]);
	while (i < 15 && name[i] && name[i] != ' ')
		i++;
	while (i < 15 && name[i] == ' ')
		i++;
	v = i < 16 && name[i] ? glyph(name[i]) : -1;
	if (v >= 0)
		g[1] = v;
	return g[1] < 0 ? 1 : 2;
}

static u32 points(int g, int row, u32 big)
{
	if (row < 0 || row >= (int)(big ? 28 : 21))
		return 0;
	return big ? font4[g][row] : font3[g][row];
}

static u32 build(u32 w, u32 h, u32 badge, const int *g, u32 n)
{
	u32 big = w >= 54, size = big ? 4 : 3, step = 6 * size, gw = 5 * size, x0 = (w - (n * step - size)) / 2;
	int y0 = (h - 7 * size) / 2;
	u8 line[64], *p = IC.d.b + 2 * h, *end = IC.d.b + DATA;

	for (u32 y = 0; y < h; y++) {
		int r = (int)y - y0;
		u32 back = CLEAR, x;

		for (x = 0; x < w; x++) {
			if (badge)
				back = x - 2 < w - 4 && y - 2 < h - 4 &&
				       !((x == 2 || x == w - 3) && (y == 2 || y == h - 3)) ? WHITE : CLEAR;
			line[x] = back;
		}
		for (u32 k = 0; k < n; k++) {
			u32 in = points(g[k], r, big) << 1, round = in | points(g[k], r - 1, big) << 1 | points(g[k], r + 1, big) << 1;

			round |= round << 1 | round >> 1;	/* a black line around, seen on a bright scene */
			for (u32 b = 0; b < gw + 2; b++) {
				u32 bit = 1u << (gw + 1 - b), at = x0 + k * step + b - 1;

				if (in & bit)
					line[at] = badge ? BLACK : WHITE;
				else if (!badge && (round & bit))
					line[at] = BLACK;
			}
		}
		IC.d.row[y] = p - IC.d.b;
		for (x = 0; x < w;) {
			u32 run = 1;

			while (x + run < w && line[x + run] == line[x])
				run++;
			if (p + 3 > end)
				return 0;
			*p++ = 0x80 | run;
			*p++ = line[x];
			x += run;
		}
		*p++ = 0;
	}
	return p - IC.d.b;
}

/* The stock routine is about to draw the picture *at at x, y. 1 = drawn here instead */
u32 ic_draw(const struct pic *const *at, void *canvas, int x, int y, int cw, int ch)
{
	u32 id = ((u32)at - SYMBOLS) / 4, rec;
	const struct pic *stock = *at;
	int g[2], n;

	if ((u32)at < SYMBOLS || (u32)at & 3 || id > 0xFFFF || !stock)
		return 0;
	for (u32 k = 0; k < 4 * SLOTS; k++) {
		if (symbols[k] != id)
			continue;
		if (R32(CAD_STATE + 0x1C) != CAD_MAGIC || R8(CAD_STATE + 4) != 1 || k % SLOTS >= R8(CAD_STATE + 7) || !R32(CAD_STATE))
			return 0;
		rec = R32(CAD_STATE) + 64 + 64 * (k % SLOTS);
		n = letters((const u8 *)rec + LOOK_NAME, g);
		if (!n || stock->w < 44 || stock->w > 64 || stock->h < 32 || stock->h > 60)
			return 0;
		IC.pic.format = 10;
		IC.pic.w = stock->w;
		IC.pic.h = stock->h;
		IC.pic.bits = 8;
		IC.pic.flags = 1;
		IC.pic.zero = 0;
		IC.pic.data = IC.d.b;
		IC.pic.clear = CLEAR;
		IC.pic.size = build(stock->w, stock->h, k / SLOTS == BADGE, g, n);
		if (!IC.pic.size)
			return 0;
		IC.drawn++;
		fw_blit(canvas, &IC.pic, x, y, IC.d.b, cw, ch);
		return 1;
	}
	return 0;
}
