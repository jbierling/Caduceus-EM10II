/* feature_still_fx - glow, halation, film grain and border in photos taken with a look (E120 v1.4). Design: port/docs/look_grain.md.
 *
 * The camera normally develops a raw picture to JPEG in one hardware pass, so there is no moment to change pixels. Its
 * e-Portrait mode uses two passes with the full-size YCbCr picture in memory in between. For a photo that needs an effect,
 * the hooks here send the job down that route, change the picture where the stock beauty effect would work, and let the stock
 * code go on. Whenever something is not as expected the photo is developed exactly as without this module.
 *
 * The route, the checks and the memory layout come from fenykl (sdk/lib/still_em10ii.c, sdk/docs/still.md),
 * MIT License, Copyright (c) 2026 Josef Gajdusek, where they are proven on this camera model. The halation is that of Caduceus-EM10IV (feature_halation_cpu), same numbers;
 * the strengths of the glow and the widths of the border are that port's too.
 *
 * All of it runs in the camera's REC_IMAGE task (CPU 0), one job at a time. Compiled by regen.sh to still_fx.gen.s.
 * MN103 base ISA only. */

typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;

#define R32(a) (*(volatile u32 *)(a))
#define R16(a) (*(volatile u16 *)(a))
#define R8(a) (*(volatile u8 *)(a))

/* job and shot record */
#define JOB_KIND 0x44u			/* u16: 0x1001 = the JPEG of a new photo */
#define JOB_SHOT 0xBCu
#define JOB_YC 0xD8u			/* the block with the YCbCr picture */
#define JOB_ONE_PASS 0xDFu		/* u8: 1 = develop in one pass */
#define JOB_FILE 0x110u			/* u16: 1 = JPEG */
#define SHOT_BEAUTY 0x177Au		/* u16: 1 = the stock effect worked */
#define SHOT_PICMODE 0x482Bu		/* u8 */
#define SHOT_LOOK 19175u		/* u8: look + 1, from feature_caduceus */

#define IMGWORK_MODE 0xA1C2B048u	/* u16: 0 = there is no heap for the block */
#define IMGWORK_STATE 0xA1C2B04Cu	/* u16: bit 0 reserve claimed, bit 1 heap unusable */
#define POOL_PRIM 0xA1C28708u		/* +4 blocks in use, +0x40 blocks reserved for the heap */
#define SEQ_KIND 0x615E4520u		/* u16: 1 = plain single shots */
#define TIMER 0x98900074u		/* counts down, 30 bits, one per microsecond */
#define TIME_LIMIT 8000000u		/* the camera's watchdog waits 10 s */

/* the block: a picture of at most HALF bytes, then room to work */
#define HALF 0x1E60000u
#define WORK 0x1EFB851u
#define ARENA 0x633E8C00u
#define DRAM_END 0x80000000u
#define CACHED(a) (((a) & 0x1FFFFFFFu) | 0x60000000u)

/* CAD_STATE, filled by feature_sd_loader from LOOKS.BIN */
#define CAD_STATE 0xA005FF80u
#define CAD_MAGIC 0x30323145u
#define LOOK_CLASS 45u			/* 1 = black and white */

#include "look_settings.h"
#include "look_values.h"
#define SETTINGS (NV_BLOCK_U + 24)

struct state {
	u32 jobs;			/* photo jobs seen */
	u32 job;			/* the one that gets an effect, 0 = none */
	u32 grain;			/* its level, 0..3 */
	u8 routed, passed, why, pad;	/* why: enum why of the last photo */
	u32 done;			/* photos given an effect */
	u32 halo, tint;			/* level 0..3; color 1..4, 0 = black and white: brightness only */
	u32 lit;			/* parts of the picture the halo reached, 0 = there was nothing bright, or too much */
	u32 soft;			/* glow: how much of the picture stays sharp, of 1024; 0 = no glow */
	u32 border;			/* 0 none, 1..5 white, 6..10 black */
	u32 started;			/* TIMER when the effects began, 0 = no time limit */
	u32 spent;			/* microseconds the last photo's effects took */
};

enum why { W_DONE, W_NO_EFFECT, W_JOB, W_MODE, W_DRIVE, W_HEAP, W_BUSY, W_ROUTE_HEAP, W_FACE, W_PICTURE, W_WAITING, W_SLOW };

/* what rec_src_yc says about the picture */
struct desc {
	u32 addr, addr_c;
	u16 fmt, mem_w, w, h, rest[8];
};

extern struct state FX;			/* uncached */
extern u32 fw_prop(u32 id);
extern void fw_src_yc(u32 job, struct desc *d);
extern void fw_flush(void);
extern void fw_sleep(u32 ms);
/* For each word Y0 Cb Y1 Cr from p to end: adds the next word of the noise at the strength for the brighter or darker of its
 * two pixels, whichever is less. The hot loop, so in assembler. */
extern void fx_row(u32 *p, u32 *end, const u16 *step, const int *noise);

/* Called every few rows by all effects: lets the camera's other tasks run. 1 = the time is up, the photo stays without effects */
static u32 pause(void)
{
	fw_sleep(1);
	if (!FX.started)
		return 0;
	FX.spent = (FX.started - R32(TIMER)) & 0x3FFFFFFF;
	return FX.spent > TIME_LIMIT;
}

/* A black-and-white look, by its class or because all three rows of its color matrix are the same */
static u32 gray(u32 n)
{
	u32 file = R32(CAD_STATE), m = file + 64 + 64 * R8(CAD_STATE + 7) + 16 * n + 1;

	if (R8(file + 64 + 64 * n + LOOK_CLASS) == 1)
		return 1;
	return R16(file + 4) == 4 && R8(m + 2) == R8(m + 4) && R8(m) == R8(m + 5) && R8(m + 1) == R8(m + 3) &&
	       (signed char)R8(m) + (signed char)R8(m + 1) + (signed char)R8(m + 2) == 128;
}

/* Glow: part of the picture that stays as it is, of 1024; the rest is its blurred brightness, where that makes it brighter. Above 1024 the difference to the
 * blur grows instead: clarity. For the strengths 1..5. */
static const u16 bloom[5] = { 870, 768, 666, 563, 461 }, clarity[5] = { 1100, 1180, 1260, 1340, 1420 };

static u32 glow(u32 rec, u32 v)
{
	u32 fx = R8(rec + LOOK_FX), level = R8(rec + LOOK_FX_LEVEL) - 1u;

	if (v == G_LOOK)
		return level > 4 ? 0 : fx == 1 ? bloom[level] : fx == 3 ? clarity[level] : 0;
	return v == G_BLOOM ? bloom[1] : v == G_BLOOM2 ? bloom[3] : v == G_CLARITY ? clarity[2] : 0;
}

/* What this photo gets: the settings, or the look's own values where a setting says "Look" or there is none. 0 = nothing */
static u32 effects(u32 shot)
{
	u32 look = R8(shot + SHOT_LOOK), w[2] = { 0, 0 }, v[HALO_COLOR + 1], rec;

	if (!look || R32(CAD_STATE + 0x1C) != CAD_MAGIC || R8(CAD_STATE + 4) != 1 || look > R8(CAD_STATE + 7) || !R32(CAD_STATE))
		return 0;
	rec = R32(CAD_STATE) + 64 * look;
	if (R32(NV_BLOCK_U) == MAGIC0 && R32(NV_BLOCK_U + 4) == MAGIC1) {
		w[0] = R32(SETTINGS);
		w[1] = R32(SETTINGS + 4);
	}
	for (u32 i = 0; i <= HALO_COLOR; i++) {
		v[i] = setting(w, i);
		if (v[i] == V_LOOK)
			v[i] = look_value(rec, 0, i);
	}
	FX.grain = v[GRAIN] - V_OFF;
	FX.halo = v[HALATION] - V_OFF;
	FX.tint = gray(look - 1) ? 0 : v[HALO_COLOR];
	FX.soft = glow(rec, setting(w, GLOW));
	FX.border = setting(w, BORDER);
	return FX.grain | FX.halo | FX.soft | FX.border;
}

/* the heap that holds the block; without it the camera would develop into address 0 and freeze */
static u32 heap_ready(void)
{
	return R16(IMGWORK_MODE) && !(R16(IMGWORK_STATE) & 2);
}

/* At most the photo's own raw picture may be in memory, and not in a block the heap is about to claim: the camera waits for
 * those without end. */
static u32 memory_free(void)
{
	u32 used = R32(POOL_PRIM + 4), reserve = R32(POOL_PRIM + 0x40);

	if (R16(IMGWORK_STATE) & 1)
		used &= ~reserve;
	else if (used & reserve)
		return 0;
	return !(used & (used - 1));
}

static u32 refuse(u32 job)
{
	u32 shot = R32(job + JOB_SHOT);

	if (R16(job + JOB_FILE) != 1 || R8(job + JOB_ONE_PASS) == 1 || !shot)
		return W_JOB;
	if (!effects(shot))
		return W_NO_EFFECT;
	if (R8(shot + SHOT_PICMODE) != 2)
		return W_MODE;
	/* sequential shooting; AE, flash and focus bracketing; everything with a sequence of its own */
	if (fw_prop(0x8391) || fw_prop(0x85F1) || fw_prop(0x96C1) || fw_prop(0x96E2) || R16(SEQ_KIND) != 1)
		return W_DRIVE;
	if (!heap_ready())
		return W_HEAP;
	return memory_free() ? W_WAITING : W_BUSY;
}

/* a job starts */
void fx_exec(u32 job)
{
	FX.job = 0;
	FX.routed = FX.passed = 0;
	if (R16(job + JOB_KIND) != 0x1001)
		return;
	FX.jobs++;
	FX.why = refuse(job);
	if (FX.why == W_WAITING)
		FX.job = job;
}

/* "Two passes?" - asked before the block is allocated and several times after; all answers must agree. 1 = yes */
u32 fx_route(u32 job)
{
	/* every job of the task is at the same address, so one of another kind may follow ours there */
	if (job != FX.job || !job || R16(job + JOB_KIND) != 0x1001 || R8(job + JOB_ONE_PASS) == 1)
		return 0;
	if (!FX.routed) {
		if (!heap_ready()) {
			FX.job = 0;
			FX.why = W_ROUTE_HEAP;
			return 0;
		}
		FX.routed = 1;
	}
	return 1;
}

/* --- grain --- */

#define SIDE 128u			/* a noise tile is SIDE x SIDE pixels */
#define PAIRS (SIDE / 2)
#define TILES 8u			/* one of these, at random, for each SIDE x SIDE pixels of the picture */
#define EDGE 4u				/* the first rows and columns come from the same random numbers in all tiles: no seams */
#define STEPS 8u			/* strengths of each tile: 0 (none) to 7 */

struct work {
	int noise[TILES][SIDE][STEPS][PAIRS];	/* what to add to a word Y0 Cb Y1 Cr: n0 + (n1 << 16) */
	u16 step[256];			/* byte offset of the strength for each brightness */
	signed char white[TILES][SIDE][SIDE];
	short blur[SIDE][SIDE];
};
_Static_assert(sizeof(struct work) + 63 <= WORK, "fits behind the picture");

static u32 next(u32 r)
{
	r ^= r << 13;
	r ^= r >> 17;
	return r ^ r << 5;
}

/* Largest change that strength s of a level makes to a pixel: three standard deviations of the grain. */
static int limit(u32 grain, u32 s)
{
	return ((grain == 1 ? 10 : grain == 2 ? 18 : 30) * s + 3) / 7;
}

static void make_tile(struct work *k, u32 n, u32 grain)
{
	int scale[STEPS];

	/* 1 4 6 4 1 both ways: grains about two pixels wide */
	for (u32 y = 0; y < SIDE; y++) {
		const signed char *p = k->white[n][y];

		for (u32 x = 0; x < SIDE; x++)
			k->blur[y][x] = p[x] + p[(x + 4) % SIDE] + 4 * (p[(x + 1) % SIDE] + p[(x + 3) % SIDE]) +
					6 * p[(x + 2) % SIDE];
	}
	/* the result's standard deviation is 5170: 3 of them become the strength's limit. 271 / 2^22 = 1 / 15477 */
	for (u32 s = 0; s < STEPS; s++)
		scale[s] = limit(grain, s) * 271;
	for (u32 y = 0; y < SIDE; y++) {
		const short *a = k->blur[y], *b = k->blur[(y + 1) % SIDE], *c = k->blur[(y + 2) % SIDE],
			    *d = k->blur[(y + 3) % SIDE], *e = k->blur[(y + 4) % SIDE];

		for (u32 x = 0; x < SIDE; x++) {
			int v = a[x] + e[x] + 4 * (b[x] + d[x]) + 6 * c[x], *out = &k->noise[n][y][0][x / 2];

			v = v > 15477 ? 15477 : v < -15477 ? -15477 : v;
			for (u32 s = 0; s < STEPS; s++, out += PAIRS) {
				int m = (v * scale[s] + (1 << 21)) >> 22;

				*out = x & 1 ? *out + m * 65536 : m;
			}
		}
	}
}

static u32 make_noise(struct work *k, u32 grain, u32 r)
{
	for (u32 i = 0; i < sizeof(k->white) / 4; i++) {
		r = next(r);
		((u32 *)k->white)[i] = r * 0x9E3779B1u;
	}
	for (u32 n = 0; n < TILES; n++) {
		for (u32 y = 0; n && y < SIDE; y++)
			for (u32 x = 0; x < (y < EDGE ? SIDE : EDGE); x++)
				k->white[n][y][x] = k->white[0][y][x];
		make_tile(k, n, grain);
		pause();
	}
	/* full strength in the middle tones, less towards white and black, never past either end */
	for (int y = 0; y < 256; y++) {
		int s = y > 150 ? 7 - (y - 150) / 18 : y < 40 ? 3 + y / 10 : 7, room = y < 128 ? y : 255 - y;

		while (limit(grain, s) > room)
			s--;
		k->step[y] = s * sizeof(k->noise[0][0][0]);
	}
	return r;
}

/* base: YCbCr 4:2:2 as Y0 Cb Y1 Cr, pitch bytes per row. Only Y changes. */
void fx_grain(u32 base, u32 pitch, u32 size, struct work *k, u32 grain, u32 seed)
{
	u32 pairs = (size & 0xFFFF) / 2, h = size >> 16, r = make_noise(k, grain, seed ? seed : 1);

	for (u32 y = 0; y < h; y += SIDE) {
		u32 rows = h - y < SIDE ? h - y : SIDE;

		if (pause())
			return;
		for (u32 x = 0; x < pairs; x += PAIRS) {
			u32 n = pairs - x < PAIRS ? pairs - x : PAIRS;

			r = next(r);
			for (u32 i = 0; i < rows; i++) {
				u32 *p = (u32 *)(base + (y + i) * pitch) + x;

				fx_row(p, p + n, k->step, k->noise[(r >> 8) % TILES][i][0]);
			}
		}
	}
}

/* --- halation: light from very bright places spreads into what is around them ---
 * Cells of 64 x 64 pixels collect the brightness above BRIGHT from every fourth row, a filter spreads it to the neighbours, and
 * the result, interpolated between the cells, moves each pixel towards white and the color. White stays white. */

#define BRIGHT 224
#define CELL_MAX 248u

struct glow {
	int v, step;			/* strength at the first pair and its change per pair, times 64 */
	int y, cb, cr;
};
/* The hot loop, in assembler: pairs Y0 Cb Y1 Cr from p to end */
extern void fx_glow(u32 *p, u32 *end, struct glow *g);

static const u8 halo_gain[3] = { 112, 176, 240 };
static const signed char halo_color[5][3] = {	/* Y, Cb, Cr: none, red, amber, warm, blue */
	{ 48, 0, 0 }, { 48, -24, 72 }, { 56, -48, 48 }, { 56, -36, 30 }, { 48, 48, -20 },
};

/* 1 2 1 filter, twice */
static void spread(u8 *p, u32 n, u32 stride)
{
	for (u32 pass = 0; pass < 2; pass++) {
		u32 before = 0;
		u8 *q = p;

		for (u32 i = 0; i < n; i++, q += stride) {
			u32 here = *q, after = i + 1 < n ? q[stride] : 0;

			*q = (before + 2 * here + after + 2) / 4;
			before = here;
		}
	}
}

/* base, pitch, size as for fx_grain. Returns the number of cells that glow; 0 = the picture is unchanged */
u32 fx_halo(u32 base, u32 pitch, u32 size, u8 *cells, u32 level, u32 tint)
{
	u32 pairs = (size & 0xFFFF) / 2, h = size >> 16, gw = (pairs + 31) / 32, gh = (h + 63) / 64, lit = 0;
	struct glow g;

	for (u32 i = 0; i < gw * gh; i++)
		cells[i] = 0;
	for (u32 y = 2; y < h; y += 4) {
		const u32 *p = (const u32 *)(base + y * pitch);
		u8 *c = cells + y / 64 * gw;

		if (y % 256 == 2 && pause())
			return 0;

		for (u32 x = 0; x < pairs; x += 32, c++) {
			u32 n = pairs - x < 32 ? pairs - x : 32, sum = *c;

			for (u32 i = 0; i < n && sum < CELL_MAX; i++) {
				int v = (int)(p[x + i] & 0xFF) - BRIGHT;

				if (v > 0)
					sum += v / 4;
			}
			*c = sum > CELL_MAX ? CELL_MAX : sum;
		}
	}
	for (u32 y = 0; y < gh; y++)
		spread(cells + y * gw, gw, 1);
	for (u32 x = 0; x < gw; x++)
		spread(cells + x, gh, gw);
	for (u32 i = 0; i < gw * gh; i++) {
		u32 v = cells[i] * 21 / 8;

		v = v > 255 ? 255 : v;
		v = (511 - v) * v / 256 * halo_gain[level - 1] / 256;
		cells[i] = v;
		lit += v >= 16;
	}
	if (lit * 3 > gw * gh)			/* a bright sky all over: that is no halo */
		return 0;
	if (!lit)
		return 0;
	g.y = halo_color[tint][0];
	g.cb = halo_color[tint][1];
	g.cr = halo_color[tint][2];
	for (u32 y = 0; y < h; y++) {
		u32 row = y < 32 ? 0 : (y - 32) / 64, t = y < 32 ? 0 : (y - 32) % 64, *p = (u32 *)(base + y * pitch);
		const u8 *a = cells + row * gw, *b = row + 1 < gh ? a + gw : a;
		int left = (a[0] * (64 - t) + b[0] * t) / 64;

		if (!(y % 64) && pause())
			return lit;

		/* strip k lies between the middles of the cells k - 1 and k */
		for (u32 k = 0; k <= gw; k++) {
			int right = k < gw ? (int)(a[k] * (64 - t) + b[k] * t) / 64 : left;
			u32 from = k ? 32 * k - 16 : 0, to = 32 * k + 16;

			if (to > pairs)
				to = pairs;
			if ((left | right) && from < to) {
				g.step = 2 * (right - left);
				g.v = left * 64 + (k ? 0 : 16 * g.step);
				fx_glow(p + from, p + to, &g);
			}
			left = right;
		}
	}
	return lit;
}

/* --- glow and clarity: each pixel's brightness moves towards the blurred picture, or away from it ---
 * The blur is the mean brightness of cells of 32 x 32 pixels (16, 8 for small pictures) from four rows of each, spread to the
 * cells around it and interpolated between them. Clarity spreads it to the neighbours; glow about 3 percent of the picture's
 * width, as squares, so that a small bright light still counts next to a dark place, as light itself does, and it never makes a
 * pixel darker. Color stays. Reading and writing the whole picture takes the camera about two
 * seconds whatever is done with it, so there is one pass and as little work per pixel as possible. */

struct soft {
	const int *at;			/* blur times its share, times 65536, at the middle of each cell */
	u32 strips, bytes, shift;	/* strips between two middles; bytes of the picture in each; log2 of its pairs / 2 */
	const void *own;		/* what each brightness of the pixel itself adds: u8 for glow, u16 for clarity. A table:
					 * multiplying is slow */
	const u8 *limit;		/* -LOWEST .. 383 kept within 0..255 */
};
#define LOWEST 128
/* The hot loops, in assembler: from the middle of the first cell to that of the last whole strip, with a new v for every second
 * pair. Glow: Y = own[Y] + (v >> 16) where that is more than Y; both parts are rounded so that they never add up to more than 255 and even areas stay.
 * Clarity: Y = limit[own[Y] + (v >> 16)] */
extern void fx_bloom(u32 *p, const struct soft *g);
extern void fx_clarity(u32 *p, const struct soft *g);
/* The sum of the first Y of all pairs */
extern u32 fx_sum(const u32 *p, const u32 *end);

/* 1 2 1 filter, twice; the edges repeat */
static void smooth(u16 *p, u32 n, u32 stride)
{
	for (u32 pass = 0; pass < 2; pass++) {
		u32 before = *p;
		u16 *q = p;

		for (u32 i = 0; i < n; i++, q += stride) {
			u32 here = *q, after = i + 1 < n ? q[stride] : here;

			*q = (before + 2 * here + after + 2) / 4;
			before = here;
		}
	}
}

#define REACH 4u			/* cells to each side in one pass of box */
#define MOST 1024u			/* cells in a row or column: at most 0x2000 / 8 */

/* the mean of 2 * REACH + 1 values; the edges repeat */
static void box(const u32 *a, u32 *b, u32 n)
{
	u32 sum = a[0] * (REACH + 1);

	for (u32 i = 1; i <= REACH; i++)
		sum += a[i < n ? i : n - 1];
	for (u32 i = 0; i < n; i++) {
		b[i] = sum / (2 * REACH + 1);
		sum += a[i + REACH + 1 < n ? i + REACH + 1 : n - 1] - a[i > REACH ? i - REACH : 0];
	}
}

static u32 root(u32 v)
{
	u32 r = 0;

	for (u32 bit = 1u << 28; bit; bit >>= 2) {
		if (v >= r + bit) {
			v -= r + bit;
			r += 2 * bit;
		}
		r >>= 1;
	}
	return r;
}

struct wide_work {
	u32 a[MOST], b[MOST], square[];
};

/* Three times box both ways, on the squares: at most 9 * (255 * 64)^2, which fits */
static void wide(u16 *cells, u32 gw, u32 gh, struct wide_work *k)
{
	for (u32 y = 0; y < gh; y++) {
		for (u32 x = 0; x < gw; x++)
			k->a[x] = (u32)cells[y * gw + x] * cells[y * gw + x];
		box(k->a, k->b, gw);
		box(k->b, k->a, gw);
		box(k->a, k->square + y * gw, gw);
	}
	for (u32 x = 0; x < gw; x++) {
		for (u32 y = 0; y < gh; y++)
			k->a[y] = k->square[y * gw + x];
		box(k->a, k->b, gh);
		box(k->b, k->a, gh);
		box(k->a, k->b, gh);
		for (u32 y = 0; y < gh; y++)
			cells[y * gw + x] = root(k->b[y]);
	}
}

struct soft_work {
	u16 clarity[256];
	u8 limit[LOWEST + 384], bloom[256];
	u32 sum[MOST];			/* one row of cells */
	int at[MOST], down[MOST];	/* the blur's part at the middle of each cell for the present row, and its change per row */
	u16 cells[];
};

/* n pairs with the same blur, by the same rules */
static void even(u32 *p, u32 n, const struct soft_work *k, int v)
{
	const u8 *limit = k->limit + LOWEST;

	for (u8 *y = (u8 *)p, *end = (u8 *)(p + n); y < end; y += 2) {
		u32 new = limit[k->clarity[*y] + (v >> 16)];

		if (v < 0 || new > *y)
			*y = new;
	}
}

/* base, pitch, size as for fx_grain; share: struct state's soft, not 0 */
void fx_soft(u32 base, u32 pitch, u32 size, struct soft_work *work, u32 share)
{
	u16 *cells = work->cells;
	u32 w = size & 0xFFFF, h = size >> 16, pairs = w / 2, k = w > 2400 ? 5 : w > 1200 ? 4 : 3;	/* cells of 1 << k pixels */
	u32 half = 1u << (k - 1), gw = (pairs + half - 1) >> (k - 1), gh = (h + 2 * half - 1) >> k, apart = half / 2, last;
	int blur = 1024 - (int)share, *at = work->at, *down = work->down;
	struct soft g;

	if (pairs < 2 * half)			/* no such picture */
		return;
	for (int y = 0; y < 256; y++) {
		work->clarity[y] = (y * share + 512) >> 10;
		work->bloom[y] = work->clarity[y];	/* right for glow only */
	}
	for (int y = -LOWEST; y < 384; y++)
		work->limit[y + LOWEST] = y < 0 ? 0 : y > 255 ? 255 : y;
	g.at = at;
	g.strips = (pairs - half / 2) / half;	/* whole ones; not more than gw - 1 */
	g.bytes = half * 4;
	g.shift = k - 2;
	g.own = blur > 0 ? (const void *)work->bloom : work->clarity;
	g.limit = work->limit + LOWEST;
	last = half / 2 + g.strips * half;
	for (u32 cy = 0; cy < gh; cy++) {
		u32 top = cy << k, end = top + 2 * half < h ? top + 2 * half : h, rows = (end - top + apart - 1) / apart;

		if (!(cy % 4) && pause())
			return;
		for (u32 cx = 0; cx < gw; cx++)
			work->sum[cx] = 0;
		for (u32 y = top; y < end; y += apart) {
			const u32 *p = (const u32 *)(base + y * pitch), *stop = p + pairs;

			for (u32 cx = 0; cx < gw; cx++, p += half)
				work->sum[cx] += fx_sum(p, p + half < stop ? p + half : stop);
		}
		for (u32 cx = 0; cx < gw; cx++) {
			u32 n = cx + 1 < gw ? half : pairs - cx * half;

			cells[cy * gw + cx] = work->sum[cx] * 64 / (n * rows);
		}
	}
	if (blur > 0) {
		wide(cells, gw, gh, (struct wide_work *)(((u32)(cells + gw * gh) + 3) & ~3u));
	} else {
		for (u32 y = 0; y < gh; y++)
			smooth(cells + y * gw, gw, 1);
		for (u32 x = 0; x < gw; x++)
			smooth(cells + x, gh, gw);
	}
	for (u32 y = 0; y < h; y++) {
		u32 *p = (u32 *)(base + y * pitch);

		if (!(y % 64) && pause())
			return;
		/* rows between the middles of two rows of cells: from the first one's blur to the second one's */
		if (!y || y % (2 * half) == half) {
			const u16 *c = cells + (y ? y >> k : 0) * gw, *d = y && (y >> k) + 1 < gh ? c + gw : c;

			for (u32 x = 0; x < gw; x++) {
				at[x] = c[x] * blur + 32767;
				down[x] = (d[x] - c[x]) * blur >> k;
			}
		} else {
			for (u32 x = 0; x < gw; x++)
				at[x] += down[x];
		}
		even(p, half / 2, work, at[0]);
		if (blur > 0)
			fx_bloom(p + half / 2, &g);
		else
			fx_clarity(p + half / 2, &g);
		even(p + last, pairs - last, work, at[g.strips]);
	}
}

/* --- border: painted over the edges of the picture, so its size stays --- */

void fx_border(u32 base, u32 pitch, u32 size, u32 border)
{
	static const u16 width[5] = { 983, 1966, 2949, 3932, 4915 };	/* of the short side, / 65536: 1.5 to 7.5 % */
	u32 w = (size & 0xFFFF) / 2, h = size >> 16, black = border >= B_BLACK;
	u32 color = black ? 0x80008000u : 0x80FF80FFu, side = 2 * w < h ? 2 * w : h;
	u32 b = side * width[border - (black ? B_BLACK : B_WHITE)] >> 16;

	b = b ? b : 1;
	for (u32 y = 0; y < h; y++) {
		u32 *p = (u32 *)(base + y * pitch), n = y < b || y >= h - b ? w : (b + 1) / 2;

		for (u32 x = 0; x < n; x++)
			p[x] = p[w - 1 - x] = color;
	}
}

/* 0 = the picture in the block is not what we expect */
static u32 picture(u32 job, struct desc *d)
{
	u32 at = R32(job + JOB_YC), c = CACHED(at);

	if (!at)
		return 0;
	fw_src_yc(job, d);
	return d->addr == at && !d->addr_c && d->fmt == 0x302 && !(at & 3) && d->mem_w <= 0x2000 && d->h <= 0x2000 && d->w &&
	       d->h && !((d->mem_w | d->w) & 1) && d->w <= d->mem_w && d->mem_w * 2u * d->h <= HALF && c >= ARENA &&
	       HALF + WORK <= DRAM_END - c;
}

/* The stock face detection has run with result r and wrote *found. found = 1 makes the camera go on to the effect and the
 * second pass; 0 makes it develop the untouched raw picture in one pass. */
u32 fx_face(u32 job, volatile u16 *found, u32 r)
{
	struct desc d;
	u32 at, size, room;

	if (job != FX.job || !job || !FX.routed)
		return r;
	*found = 0;
	if (r & 0xFFFF) {
		FX.why = W_FACE;
		return 0;
	}
	if (!picture(job, &d)) {
		FX.why = W_PICTURE;
		return 0;
	}
	at = CACHED(d.addr);
	fw_flush();			/* nothing of the block may be left in the cache from before */
	size = d.w | (u32)d.h << 16;
	room = (at + HALF + 63) & ~63u;
	FX.started = R32(TIMER) | 1;
	if (FX.soft)
		fx_soft(at, d.mem_w * 2u, size, (struct soft_work *)room, FX.soft);
	FX.lit = FX.halo ? fx_halo(at, d.mem_w * 2u, size, (u8 *)room, FX.halo, FX.tint) : 0;
	if (FX.grain)
		fx_grain(at, d.mem_w * 2u, size, (struct work *)room, FX.grain, R32(TIMER));
	if (FX.border)
		fx_border(at, d.mem_w * 2u, size, FX.border);
	fw_flush();			/* the encoder reads memory, not the cache */
	size = pause();
	FX.started = 0;
	if (size) {
		FX.why = W_SLOW;
		return 0;
	}
	*found = 1;
	FX.passed = 1;
	FX.why = W_DONE;
	FX.done++;
	return 0;
}

/* 1 = our photo: leave the stock beauty effect out, but mark it as done like it does itself */
u32 fx_beauty(u32 job)
{
	if (job != FX.job || !job || !FX.passed)
		return 0;
	FX.passed = 0;
	R16(R32(job + JOB_SHOT) + SHOT_BEAUTY) = 1;
	return 1;
}
