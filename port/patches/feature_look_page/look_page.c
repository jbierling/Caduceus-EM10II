/* feature_look_page - the settings pages of a look (E120 v1.4). Design: port/docs/look_grain.md.
 *
 * RIGHT on a look in Shooting Menu 1 > Picture Mode opens a page with Grain, Halation and Halo Color instead of the ART
 * filter's own "Filter Type / Add Effects" page, which has no meaning for a look. RIGHT on a row opens the list of its values;
 * OK takes one, "*" marks it. The stock menu code draws both pages from tables that patch.py builds. The settings apply to all
 * looks. They are one word in the lens list's block of the camera's settings memory; feature_lens_info stores it.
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

#include "../feature_still_fx/look_settings.h"

/* the texts the pages' tables point at */
struct state {
	char title[TEXT], value[ITEMS][TEXT];
	char list_title[TEXT], choice[VALUES][TEXT], mark[VALUES][4];
	u32 slot, item, refused;
};
extern struct state LP;

extern u32 li_looks_word(void);
extern u32 li_store_looks_word(u32 w);

/* the word with one setting changed; settings that were not valid become "Look" */
static u32 with_setting(u32 w, u32 item, u32 v)
{
	u32 g = setting(w, GRAIN), h = setting(w, HALATION), c = setting(w, HALO_COLOR);

	if (item == GRAIN)
		g = v;
	else if (item == HALATION)
		h = v;
	else
		c = v;
	h |= c << 4;
	return (h ^ 0xFF) << 24 | h << 16 | (g ^ 0xFF) << 8 | g;
}

static const char items[ITEMS][12] = { "Grain", "Halation", "Halo Color" };
static const char levels[VALUES][6] = { "Look", "Off", "Low", "Med", "High" };
static const char colors[VALUES][6] = { "Look", "Red", "Amber", "Warm", "Blue" };

static const char *name(u32 item, u32 v)
{
	return item == HALO_COLOR ? colors[v] : levels[v];
}

/* the look in ART slot n, 0 = there is none */
static u32 look(u32 n)
{
	if (R32(CAD_STATE + 0x1C) != CAD_MAGIC || R8(CAD_STATE + 4) != 1 || n >= R8(CAD_STATE + 7) || !R32(CAD_STATE))
		return 0;
	return R32(CAD_STATE) + 64 + 64 * n;
}

static char *add(char *p, const char *s, u32 max)
{
	while (max-- && *s)
		*p++ = *s++;
	*p = 0;
	return p;
}

static void texts(void)
{
	u32 rec = look(LP.slot), w = li_looks_word(), now = setting(w, LP.item);
	char *p = add(LP.title, rec ? (const char *)rec + LOOK_NAME : "Look", 16);

	if (LP.refused)
		add(p, " - NOT SAVED", 12);
	for (u32 i = 0; i < ITEMS; i++) {
		u32 v = setting(w, i);

		p = add(LP.value[i], name(i, v), 6);
		if (v == V_LOOK && rec) {
			p = add(p, " (", 2);
			p = add(p, name(i, look_value(rec, i)), 6);
			add(p, ")", 1);
		}
	}
	p = add(LP.list_title, items[LP.item], 12);
	if (LP.refused)
		add(p, " - NOT SAVED", 12);
	for (u32 v = 0; v < VALUES; v++) {
		add(LP.choice[v], name(LP.item, v), 6);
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
	LP.refused = li_store_looks_word(with_setting(li_looks_word(), LP.item, v));
	texts();
	return ROW_HANDLED;
}
