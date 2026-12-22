/* The word with the settings that apply to all looks: written by feature_look_page, read by feature_still_fx. It is in the lens
 * list's block of the camera's settings memory, offset 24. Byte 0: grain, byte 1: the same inverted. Byte 2: halation, and halo
 * color << 4; byte 3: the same inverted. A pair that does not match (a new camera: zeros) means "Look" for its settings. */

enum { GRAIN, HALATION, HALO_COLOR, ITEMS };
enum { V_LOOK, V_OFF, V_LOW, V_MED, V_HIGH, VALUES };	/* grain, halation */
enum { C_LOOK, C_RED, C_AMBER, C_WARM, C_BLUE };	/* halo color */

/* look record */
#define LOOK_GRAIN 24u			/* 0 none .. 3 strong */
#define LOOK_FX 28u			/* 1 glow, 2 halation, 3 clarity */
#define LOOK_FX_LEVEL 29u		/* 1..5 */
#define LOOK_TINT 47u			/* 0 none, 1 red .. 4 blue */

static u32 setting(u32 w, u32 item)
{
	u32 v = item == GRAIN ? w : w >> 16;

	if ((v >> 8 & 0xFF) != ((v & 0xFF) ^ 0xFF))
		return V_LOOK;
	v = item == GRAIN ? v & 0xFF : item == HALATION ? v & 0xF : v >> 4 & 0xF;
	return v < VALUES ? v : V_LOOK;
}

/* What "Look" stands for with this look, never V_LOOK. As on the E-M10 Mark IV: a glow with a color is a halation too. */
static u32 look_value(u32 rec, u32 item)
{
	u32 v = *(volatile u8 *)(rec + LOOK_GRAIN), fx = *(volatile u8 *)(rec + LOOK_FX), tint = *(volatile u8 *)(rec + LOOK_TINT);

	if (item == GRAIN)
		return V_OFF + (v > 3 ? 3 : v);
	if (tint > C_BLUE)
		tint = 0;
	if (item == HALO_COLOR)
		return tint ? tint : C_RED;
	v = *(volatile u8 *)(rec + LOOK_FX_LEVEL);
	if (v - 1 > 4 || !(fx == 2 || (fx == 1 && tint)))
		return V_OFF;
	return V_LOW + (v - 1) / 2;
}
