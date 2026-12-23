/* What a look itself asks for; see look_settings.h. */
/* What "Look" stands for with this look, never V_LOOK. ext: its second record, 0 = the file has none.
 * As on the E-M10 Mark IV: a glow with a color is a halation too. Not for tints (any color is possible) and the border. */
static u32 look_value(u32 rec, u32 ext, u32 item)
{
	u32 v = *(volatile u8 *)(rec + LOOK_GRAIN), fx = *(volatile u8 *)(rec + LOOK_FX), tint = *(volatile u8 *)(rec + LOOK_TINT);

	if (item == GRAIN)
		return V_OFF + (v > 5 ? 0 : v > 3 ? 3 : v);
	if (item == NOISE)
		return v == 1 ? N_LOW : v - 2 < 4 ? N_OFF : v == 6 ? N_STD : N_CAMERA;
	if (item == SHARPNESS)
		return ext && *(volatile u8 *)(ext + EXT_FLAGS) & 2 ? S_OFF : S_CAMERA;
	if (item == SHADOW_AMOUNT || item == HIGHLIGHT_AMOUNT) {
		int s = 0;

		if (ext)
			s = (int)(split_valid(*(volatile u8 *)(ext + EXT_SPLIT + (item == HIGHLIGHT_AMOUNT))) << 24) >> 28;
		return V_OFF + (u32)((s < 0 ? -s : s) + 1) / 2;
	}
	if (tint > C_BLUE)
		tint = 0;
	if (item == HALO_COLOR)
		return tint ? tint : C_RED;
	v = *(volatile u8 *)(rec + LOOK_FX_LEVEL);
	if (v - 1 > 4)
		return V_OFF;
	if (item == GLOW)
		return fx == 3 ? G_CLARITY : fx != 1 ? G_OFF : v > 2 ? G_BLOOM2 : G_BLOOM;
	return fx == 2 || (fx == 1 && tint) ? V_LOW + (v - 1) / 2 : V_OFF;
}
