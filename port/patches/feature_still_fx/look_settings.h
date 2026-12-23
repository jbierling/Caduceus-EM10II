/* The settings that apply to all looks: written by feature_look_page, read by feature_still_fx, feature_split and, through
 * cad_look_word in feature_caduceus, by feature_sharp_off and feature_nf_look. Two words in the
 * lens list's block of the camera's settings memory.
 *
 * Word 0, offset 24. Byte 0: grain, byte 1: the same inverted. Byte 2: halation, and halo color << 4; byte 3: the same inverted.
 * A pair that does not match (a new camera: zeros) means "Look" for its settings.
 * Word 1, offset 28. Three bits each for glow, shadow tint, shadow amount, highlight tint, highlight amount, sharpness and
 * noise filter, four for the border, and seven check bits. Zero, as every earlier build left it, means "Look" for all of them
 * and no border; so does a word whose check bits are wrong. */

/* in the order of the page's rows */
enum { GRAIN, HALATION, HALO_COLOR, GLOW, SHADOW_TINT, SHADOW_AMOUNT, HIGHLIGHT_TINT, HIGHLIGHT_AMOUNT, SHARPNESS, BORDER,
       NOISE, ITEMS };
enum { V_LOOK, V_OFF, V_LOW, V_MED, V_HIGH, VALUES };	/* grain, halation, amounts; V_HIGH: "Std" for noise filter */
enum { C_LOOK, C_RED, C_AMBER, C_WARM, C_BLUE };	/* halo color */
enum { G_LOOK, G_OFF, G_BLOOM, G_BLOOM2, G_CLARITY };	/* glow */
enum { T_LOOK, T_OFF, T_ORANGE, T_GREEN, T_BLUE };	/* tints */
enum { S_LOOK, S_OFF, S_LOW, S_MED, S_CAMERA };		/* sharpness */
enum { B_OFF, B_WHITE = 1, B_BLACK = 6, BORDERS = 11 };	/* border: five widths each */
enum { N_LOOK, N_OFF, N_LOW, N_STD, N_CAMERA };		/* noise filter */

/* look record */
#define LOOK_GRAIN 24u			/* 0 none .. 3 strong; for the noise filter: 1 low, 2..5 off, 6 standard */
#define LOOK_FX 28u			/* 1 glow, 2 halation, 3 clarity */
#define LOOK_FX_LEVEL 29u		/* 1..5 */
#define LOOK_TINT 47u			/* 0 none, 1 red .. 4 blue */
/* its second record */
#define EXT_SPLIT 7u			/* shadows, highlights: low half color 0..11, high half strength -5..5 */
#define EXT_FLAGS 9u			/* 2: no sharpening */

#define WORD1_BITS 0x1FFFFFFu

/* where an item is in word 1 */
static inline u32 shift_of(u32 item)
{
	return 3 * (item == BORDER ? 7 : item == NOISE ? 6 : item - GLOW);
}

static inline u32 word1_check(u32 w)
{
	w &= WORD1_BITS;
	return (w ^ w >> 7 ^ w >> 14 ^ w >> 21) & 0x7F;
}

static u32 setting(const u32 *words, u32 item)
{
	u32 v = words[item > HALO_COLOR], top = VALUES;

	if (item > HALO_COLOR) {
		if (v >> 25 != word1_check(v))
			return V_LOOK;
		v = v >> shift_of(item) & (item == BORDER ? 15 : 7);
		if (item == BORDER)
			top = BORDERS;
		return v < top ? v : V_LOOK;
	}
	if (item != GRAIN)
		v >>= 16;
	if ((v >> 8 & 0xFF) != ((v & 0xFF) ^ 0xFF))
		return V_LOOK;
	v = item == GRAIN ? v & 0xFF : item == HALATION ? v & 0xF : v >> 4 & 0xF;
	return v < VALUES ? v : V_LOOK;
}

/* A look's split byte, 0 = none or not valid */
static inline u32 split_valid(u32 b)
{
	int s = (int)(b << 24) >> 28;

	return (b & 15) < 12 && s && s >= -5 && s <= 5 ? b : 0;
}
