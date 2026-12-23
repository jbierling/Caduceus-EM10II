/* feature_look_page - the settings pages of a look (E120 v1.4). Design: port/docs/look_grain.md.
 *
 * RIGHT on a look in Shooting Menu 1 > Picture Mode opens a page with eleven settings (Grain to Noise Filter) instead of the ART
 * filter's own "Filter Type / Add Effects" page, which has no meaning for a look. RIGHT on a row opens the list of its values;
 * OK takes one, "*" marks it. The stock menu code draws both pages from tables that patch.py builds. The settings apply to all
 * looks. They are two words in the lens list's block of the camera's settings memory; feature_lens_info stores them.
 *
 * All of it runs in the GUI task. Compiled by regen.sh to look_page.gen.s. MN103 base ISA only. */

typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;

#define R32(a) (*(volatile u32 *)(a))
#define R8(a) (*(volatile u8 *)(a))

#define CAD_STATE 0xA005FF80u		/* feature_sd_loader's, from LOOKS.BIN */
#define CAD_MAGIC 0x30323145u
#define LOOK_NAME 48u			/* 16 characters */

#define CAD_REFRESH (CAD_STATE + 0x17)	/* live view frames that feature_caduceus rebuilds from scratch */

#include "../feature_still_fx/look_settings.h"
#include "../feature_still_fx/look_values.h"

/* the texts the pages' tables point at */
struct state {
	char title[TEXT], value[ITEMS][TEXT];
	char list_title[TEXT], choice[BORDERS][TEXT], mark[BORDERS][4];
	u32 slot, item, refused;
};
extern struct state LP;
extern volatile u32 LIST_COUNT;		/* rows of the value page, in the stock table of row lists */

extern const u32 *li_looks_words(void);
extern u32 li_store_looks_words(u32 w0, u32 w1);

/* Stores one setting; settings that were not valid become "Look". 0 = stored */
static u32 store(u32 item, u32 v)
{
	const u32 *w = li_looks_words();
	u32 g, h, w1 = 0;

	if (item > HALO_COLOR) {
		for (u32 i = GLOW; i < ITEMS; i++)
			w1 |= (i == item ? v : setting(w, i)) << shift_of(i);
		return li_store_looks_words(w[0], w1 | word1_check(w1) << 25);
	}
	g = item == GRAIN ? v : setting(w, GRAIN);
	h = item == HALATION ? v : setting(w, HALATION);
	h |= (item == HALO_COLOR ? v : setting(w, HALO_COLOR)) << 4;
	return li_store_looks_words((h ^ 0xFF) << 24 | h << 16 | (g ^ 0xFF) << 8 | g, w[1]);
}

static const char items[ITEMS][20] = {
	"Grain", "Halation", "Halo Color", "Glow", "Shadow Tint", "Shadow Amount", "Highlight Tint", "Highlight Amount", "Sharpness",
	"Border", "Noise Filter",
};
static const char levels[VALUES][8] = { "Look", "Off", "Low", "Med", "High" };
static const char halos[VALUES][8] = { "Look", "Red", "Amber", "Warm", "Blue" };
static const char glows[VALUES][8] = { "Look", "Off", "Bloom", "Bloom+", "Clarity" };
static const char tints[VALUES][8] = { "Look", "Off", "Orange", "Green", "Blue" };
/* the twelve colors a look can have */
static const char wheel[12][8] = {
	"Yellow", "Orange", "Rust", "Red", "Pink", "Purple", "Blue", "Azure", "Cyan", "Teal", "Green", "Lime",
};

static const char *name(u32 item, u32 v)
{
	if (item == HALO_COLOR)
		return halos[v];
	if (item == GLOW)
		return glows[v];
	if (item == SHADOW_TINT || item == HIGHLIGHT_TINT)
		return tints[v];
	if (item == SHARPNESS && v == S_CAMERA)
		return "Camera";
	if (item == NOISE && v >= N_STD)
		return v == N_STD ? "Std" : "Camera";
	return levels[v];
}

/* the look in ART slot n, 0 = there is none */
static u32 look(u32 n)
{
	if (R32(CAD_STATE + 0x1C) != CAD_MAGIC || R8(CAD_STATE + 4) != 1 || n >= R8(CAD_STATE + 7) || !R32(CAD_STATE))
		return 0;
	return R32(CAD_STATE) + 64 + 64 * n;
}

/* its second record, 0 = the file has none */
static u32 extra(u32 n)
{
	return R8(CAD_STATE + 6) == 4 ? R32(CAD_STATE) + 64 + 64 * R8(CAD_STATE + 7) + 16 * n : 0;
}

static char *add(char *p, const char *s, u32 max)
{
	while (max-- && *s)
		*p++ = *s++;
	*p = 0;
	return p;
}

/* what the look itself has */
static const char *own(u32 rec, u32 ext, u32 item)
{
	u32 b;

	if (item != SHADOW_TINT && item != HIGHLIGHT_TINT)
		return name(item, look_value(rec, ext, item));
	b = ext ? split_valid(R8(ext + EXT_SPLIT + (item == HIGHLIGHT_TINT))) : 0;
	if (!b)
		return levels[V_OFF];
	b = (b & 15) + (b & 0x80 ? 6 : 0);	/* a negative strength is the opposite color */
	return wheel[b < 12 ? b : b - 12];
}

static void value(char *p, u32 item, u32 v)
{
	if (item == BORDER && v != B_OFF) {
		p = add(p, v < B_BLACK ? "White +" : "Black -", 7);
		*p++ = '0' + v - (v < B_BLACK ? 0 : 5);
		*p = 0;
	} else {
		add(p, item == BORDER ? levels[V_OFF] : name(item, v), 7);
	}
}

static void texts(void)
{
	u32 rec = look(LP.slot), ext = rec ? extra(LP.slot) : 0;
	const u32 *w = li_looks_words();
	u32 now = setting(w, LP.item);
	char *p = add(LP.title, rec ? (const char *)rec + LOOK_NAME : "Look", 16);

	if (LP.refused)
		add(p, " - NOT SAVED", 12);
	for (u32 i = 0; i < ITEMS; i++) {
		u32 v = setting(w, i);

		p = LP.value[i];
		value(p, i, v);
		if (i != BORDER && v == V_LOOK && rec) {
			p = add(p + 4, " (", 2);
			p = add(p, own(rec, ext, i), 7);
			add(p, ")", 1);
		}
	}
	p = add(LP.list_title, items[LP.item], 19);
	if (LP.refused)
		add(p, " - NOT SAVED", 12);
	LIST_COUNT = LP.item == BORDER ? BORDERS : VALUES;
	for (u32 v = 0; v < LIST_COUNT; v++) {
		value(LP.choice[v], LP.item, v);
		add(LP.mark[v], v == now ? "*" : "", 1);
	}
}

/* RIGHT on ART slot n: which page opens */
void lp_choose(u32 n, u16 *group, u16 *page)
{
	*group = GRP_SUBPAGE;
	if (!look(n)) {
		*page = STOCK_FIRST + n;
		return;
	}
	*page = PAGE_STATE;
	LP.slot = n;
	LP.refused = 0;
	texts();
}

/* RIGHT or OK on a setting: its list of values */
int lp_open(u32 item)
{
	LP.item = item;
	LP.refused = 0;
	texts();
	return ROW_OPEN;
}

/* OK on a value */
int lp_pick(u32 v)
{
	LP.refused = store(LP.item, v);
	if (R32(CAD_STATE + 0x1C) == CAD_MAGIC)
		R8(CAD_REFRESH) = 8;
	texts();
	return ROW_HANDLED;
}
