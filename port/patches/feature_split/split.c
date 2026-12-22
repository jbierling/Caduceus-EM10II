/* feature_split - split toning: a look's colors for shadows and highlights (E120 v1.4).
 *
 * The camera brings red, green and blue to their final brightness with three curves of 256 numbers from 0 to 1023, normally
 * three times the same one. For a look with split toning the hook in glue.s hands over the three pointers after the camera
 * chose the curve, and split_tone puts three bent copies in their place. Live view and photos use the same stage, so both
 * get it. Anything unexpected leaves the pointers alone.
 *
 * Formula and color table: Caduceus for the OM-3 (androidfanman) and its port to the E-M5 Mark II (yogihybo,
 * Olympus-EM5ii-Firmware, cc_profiles/cc_stub.s), Apache License 2.0. Compiled by regen.sh to split.gen.s. MN103 base ISA only. */

typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;

#define R32(a) (*(volatile u32 *)(a))
#define R8(a) (*(volatile u8 *)(a))

/* CAD_STATE, filled by feature_sd_loader from LOOKS.BIN: +0 file, +6 version, +7 number of looks */
#define CAD_STATE 0xA005FF80u
#define EXT_SPLIT 7u			/* the look's second record: shadows, highlights; low half color 0..11, high half -5..5 */

#define POINTS 256u
#define TOP 1023

/* the look this development uses, or -1; feature_caduceus's resolve_look */
extern int fw_look(u32 ctx);

struct set {
	const u16 *src;			/* the camera's curve it was made from */
	u32 word;			/* shadows | highlights << 8, 0 = not valid */
	u16 curve[3][POINTS];
};
struct state {
	u32 last;			/* the set in use */
	u32 built;
	struct set set[2];
};
extern struct state ST;

/* change per step of strength for red, green, blue */
static const signed char wheel[12][3] = {
	{ 7, 7, -57 }, { 26, -4, -47 }, { 37, -12, -33 }, { 43, -18, -18 }, { 39, -26, 29 }, { 17, -19, 53 },
	{ -11, -5, 56 }, { -33, 9, 39 }, { -43, 18, 18 }, { -45, 24, -5 }, { -36, 25, -36 }, { -13, 17, -55 },
};

static u32 valid(u32 b)
{
	int s = (int)(b << 24) >> 28;

	return (b & 15) < 12 && s && s >= -5 && s <= 5 ? b : 0;
}

static int factor(u32 b, u32 channel)
{
	return b ? wheel[b & 15][channel] * ((int)(b << 24) >> 28) : 0;
}

void split_tone(u32 ctx, const u16 **slot)
{
	const u16 *src = slot[0];
	struct set *s;
	int look;
	u32 n, i, word;

	if (slot[1] != src || slot[2] != src || !src)
		return;
	look = fw_look(ctx);
	if (look < 0 || R8(CAD_STATE + 6) != 4)
		return;
	n = R32(CAD_STATE) + 64 + 64 * R8(CAD_STATE + 7) + 16 * (u32)look + EXT_SPLIT;
	word = valid(R8(n)) | valid(R8(n + 1)) << 8;
	if (!word)
		return;
	for (i = 0; i < 2; i++)
		if (ST.set[i].word == word && ST.set[i].src == src)
			goto use;
	/* Never into the set in use: the camera keeps what it made from a curve as long as the address stays the same. */
	i = !ST.last;
	s = &ST.set[i];
	s->word = 0;
	for (u32 c = 0; c < 3; c++) {
		int ks = factor(word & 0xFF, c), kh = factor(word >> 8, c), max = 0;

		for (n = 0; n < POINTS; n++) {
			int t = src[n] > TOP ? TOP : src[n], r = TOP - t;

			t += (ks * (((t * r >> 10) * r) >> 10) + kh * (((t * t >> 10) * r) >> 10)) >> 8;
			t = t < max ? max : t > TOP ? TOP : t;		/* never falling */
			max = t;
			s->curve[c][n] = (u16)t;
		}
	}
	s->src = src;
	*(volatile u32 *)&s->word = word;
	ST.built++;
use:
	ST.last = i;
	for (n = 0; n < 3; n++)
		slot[n] = ST.set[i].curve[n];
}
