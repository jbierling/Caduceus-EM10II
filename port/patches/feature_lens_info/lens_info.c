/* feature_lens_info - lens list for lenses without electronic contacts (E120 v1.4). Design: port/docs/lens_info.md.
 *
 * Storage: one 512-byte block in the unused part of the camera's settings image (port/docs/internal_storage.md). The only
 * stores to settings memory are in put_block(). The camera's own save at power-off writes the image to flash.
 * Screens: the stock menu code draws the pages from tables that patch.py builds; this file supplies the row texts, the
 * row and keyboard callbacks and the number screen for focal length and aperture. All that runs in the GUI task on CPU 0.
 * Photos: li_exif() runs in the camera's file-writing task and uses neither S nor any other shared variable.
 *
 * Compiled by regen.sh to lens_info.gen.s, which the builder assembles. MN103 base ISA only. */

typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;

#include "layout.h"

struct lens {
	char name[NAME_MAX + 1];	/* printable ASCII, NUL-terminated */
	u32 focal;			/* 1/100 mm, 0 = not set */
	u32 fnum;			/* 1/100, 0 = not set */
	u32 spare[2];
};

struct block {
	u32 magic[2];
	u16 version, size;
	u16 count, selected;		/* selected: 1..count, 0 = none */
	u32 serial, crc;		/* crc: CRC-32 of the whole block with this word 0 */
	u32 looks[2];			/* the look settings page's words (feature_still_fx/look_settings.h): 0 = never set */
	struct lens lens[LENSES];
};

/* Row texts the menu tables point at: at most 32 characters each (the stock text buffer holds 33). */
struct ui {
	char title[LENSES][TEXT];	/* list page: "1. Helios 44-2" */
	char value[LENSES][TEXT];	/* list page: "58mm F2.0" */
	char head[TEXT];		/* edit page title */
	char field[FIELDS][TEXT];	/* edit page values: name, focal length, aperture, delete */
	char kb[TEXT];			/* title of the keyboard and of the number screen */
	char list[TEXT];		/* list page title */
};

struct rect {
	u16 x, y, w, h;
};

/* What the number screen shows. The stock code passes it from the menu to the drawing side as the screen's data. */
struct wheel {
	u8 digit[DIGITS], count, cursor, fnum;
};

struct state {
	struct ui ui;
	u32 cur, field, confirm;	/* lens and field being edited; Delete pressed once */
	u32 stores, refused;		/* writes done; why the last one was refused, 0 = it was not */
	struct block db;
	struct wheel wheel;
	struct rect rect[RECTS][2];	/* the number screen's widget places; patch.py's widget records point here */
};

extern struct state S;			/* zero-filled RAM next to the tables */

/* the stock keyboard's text object */
struct text {
	u32 w[5];
	u16 *buf;			/* +20: UTF-16, max + 1 characters */
	u16 len, x;			/* +24 */
	u16 max;			/* +28 */
};

extern u32 fw_lock(void);
extern void fw_unlock(u32 token);
extern u32 fw_setting(u32 id);
/* the stock screen code: glue.s */
extern void *fw_create(const void *desc, void *group);
extern void *fw_root(void *group);
extern void fw_add(void *group, void *widget);
extern void fw_show(void *widget, u32 visible);
extern void fw_text(void *widget, const u16 *s);
extern u32 fw_method(void *obj, u32 offset, void *arg);
extern void fw_title(void *gui);
extern void fw_publish(void *data, int same_screen);
extern int fw_fetch(void *data);
extern int fw_is_wheel_data(void *message);
extern void fw_first_drawn(void);
extern void fw_paint(void);
extern const u16 *const li_widgets[WIDGETS];	/* patch.py */

#define R32(a) (*(volatile u32 *)(a))
#define R16(a) (*(volatile u16 *)(a))
#define BLOCK_WORDS (sizeof(struct block) / 4)

_Static_assert(sizeof(struct lens) == 48 && sizeof(struct block) == 512, "stored layout");
_Static_assert(sizeof(struct ui) == TEXT * (2 * LENSES + FIELDS + 3), "patch.py's layout");
_Static_assert(__builtin_offsetof(struct text, len) == 24 && __builtin_offsetof(struct text, max) == 28, "stock layout");
_Static_assert(__builtin_offsetof(struct state, rect) == RECT_AT - STATE_AT, "patch.py's layout");

/* --- storage --- */

/* CRC-32 over n more bytes; starts at ~0, the result is inverted at the end. */
static u32 crc_add(u32 c, const u8 *p, u32 n)
{
	while (n--) {
		c ^= *p++;
		for (int k = 8; k; k--)
			c = c & 1 ? c >> 1 ^ 0xEDB88320u : c >> 1;
	}
	return c;
}

static u32 block_crc(struct block *b)
{
	u32 kept = b->crc, c;

	b->crc = 0;
	c = ~crc_add(~0u, (const u8 *)b, sizeof(*b));
	b->crc = kept;
	return c;
}

static void block_empty(struct block *b)
{
	u32 *w = (u32 *)b;

	for (u32 i = 0; i < BLOCK_WORDS; i++)
		w[i] = 0;
	b->magic[0] = MAGIC0;
	b->magic[1] = MAGIC1;
	b->version = VERSION;
	b->size = sizeof(*b);
	b->count = LENSES;
}

/* Reads the stored list; anything that is not a whole, undamaged list counts as an empty one. */
static void db_load(void)
{
	struct block *b = &S.db;
	u32 *w = (u32 *)b;

	for (u32 i = 0; i < BLOCK_WORDS; i++)
		w[i] = R32(NV_BLOCK_C + 4 * i);
	if (b->magic[0] != MAGIC0 || b->magic[1] != MAGIC1 || b->version != VERSION || b->size != sizeof(*b) ||
	    b->count != LENSES || b->selected > LENSES || b->crc != block_crc(b)) {
		block_empty(b);
		return;
	}
	for (u32 i = 0; i < LENSES; i++)
		b->lens[i].name[NAME_MAX] = 0;
}

/* Data that is neither ours nor zeros: something else uses this place. */
static u32 foreign(void)
{
	if (R32(NV_BLOCK_C) == MAGIC0 && R32(NV_BLOCK_C + 4) == MAGIC1)
		return 0;
	for (u32 i = 0; i < BLOCK_WORDS; i++)
		if (R32(NV_BLOCK_C + 4 * i))
			return 1;
	return 0;
}

/* 0 = the settings image is where and what we expect; else the number of the check that failed. */
static u32 image_check(void)
{
	u32 obj = R32(NV_BANK_PTR);

	if (obj < NV_OBJ_LO || obj >= NV_OBJ_HI || obj & 3)
		return 1;
	if ((R32(obj) & 0xFF) != NV_ID || R32(obj + 4) != NV_SHADOW || R32(obj + 8) || R32(obj + 16) != NV_RAM ||
	    R32(obj + 20) != NV_SIZE)
		return 2;
	if (R16(NV_RAM) != NV_ID || R16(NV_SHADOW) != NV_ID)
		return 3;
	if (R16(NV_FAIL_MODE))		/* the camera refused its saved settings at this start */
		return 4;
	return foreign() ? 6 : 0;
}

/* Writes the block through both views while nothing else can run. 0 = done, 5 = a save is under way. */
static u32 put_block(const u32 *w)
{
	u32 token = fw_lock(), r = 5;

	if (R32(NV_RAM + 4) == R32(NV_SHADOW + 4)) {
		for (u32 i = 0; i < BLOCK_WORDS; i++)
			R32(NV_BLOCK_C + 4 * i) = w[i];
		for (u32 i = 0; i < BLOCK_WORDS; i++)
			R32(NV_BLOCK_U + 4 * i) = w[i];
		r = 0;
	}
	fw_unlock(token);
	return r;
}

static void db_store(void)
{
	u32 r = image_check();

	S.db.serial++;
	S.db.crc = block_crc(&S.db);
	if (!r)
		r = put_block((const u32 *)&S.db);
	S.refused = r;
	if (!r)
		S.stores++;
}

/* The look settings page keeps its two words in the same block, so that there is only one writer. */
const u32 *li_looks_words(void)
{
	db_load();
	return S.db.looks;
}

/* 0 = stored, else why not */
u32 li_store_looks_words(u32 w0, u32 w1)
{
	db_load();
	S.db.looks[0] = w0;
	S.db.looks[1] = w1;
	db_store();
	return S.refused;
}

/* --- texts --- */

static char *add(char *p, const char *s, const char *end)
{
	while (*s && p < end)
		*p++ = *s++;
	*p = 0;
	return p;
}

static char *add_num(char *p, u32 v, const char *end)
{
	char d[11], *q = d + 10;

	*q = 0;
	do {
		*--q = '0' + v % 10;
		v /= 10;
	} while (v);
	return add(p, q, end);
}

/* v in 1/100 with as many decimals as it needs, but at least min */
static char *add_dec(char *p, u32 v, u32 min, const char *end)
{
	u32 f = v % 100;
	char t[4] = { '.', '0' + f / 10, '0' + f % 10, 0 };

	p = add_num(p, v / 100, end);
	if (min < 2 && t[2] == '0') {
		t[2] = 0;
		if (!f && !min)
			t[0] = 0;
	}
	return add(p, t, end);
}

static u32 is_empty(const struct lens *l)
{
	return !l->name[0] && !l->focal && !l->fnum;
}

static char *add_focal(char *p, const struct lens *l, const char *end)
{
	return l->focal ? add(add_dec(p, l->focal, 0, end), "mm", end) : p;
}

static char *add_fnum(char *p, const struct lens *l, const char *end)
{
	return l->fnum ? add_dec(add(p, "F", end), l->fnum, 1, end) : p;
}

/* Copies a name, cut to n characters with ".." when it is longer. */
static char *add_name(char *p, const char *s, u32 n, const char *end)
{
	u32 len = 0;

	while (s[len])
		len++;
	if (len <= n)
		return add(p, s, end);
	for (u32 i = 0; i < n - 2; i++)
		*p++ = s[i];
	return add(p, "..", end);
}

static void texts(void)
{
	const struct lens *l = &S.db.lens[S.cur];
	char *p, *e;

	for (u32 i = 0; i < LENSES; i++) {
		const struct lens *k = &S.db.lens[i];

		p = S.ui.value[i];
		e = p + TEXT - 1;
		*p = 0;
		p = add_focal(p, k, e);
		if (k->focal && k->fnum)
			p = add(p, " ", e);
		add_fnum(p, k, e);

		p = S.ui.title[i];
		e = p + TEXT - 1;
		*p = 0;
		if (S.db.selected == i + 1)
			p = add(p, "* ", e);
		p = add(add_num(p, i + 1, e), ". ", e);
		if (k->name[0])
			add_name(p, k->name, S.ui.value[i][0] ? 18 : 28, e);
		else
			add(p, is_empty(k) ? "---" : "(no name)", e);
	}
	p = S.ui.list;
	e = p + TEXT - 1;
	if (S.refused)
		add_num(add(p, "NOT SAVED: reason ", e), S.refused, e);
	else
		add(p, "Lens Info. Settings", e);
	p = S.ui.head;
	e = p + TEXT - 1;
	p = add_num(add(p, "Lens ", e), S.cur + 1, e);
	if (S.refused)
		add(p, " - NOT SAVED", e);
	p = S.ui.field[0];
	*p = 0;
	add_name(p, l->name, 14, p + TEXT - 1);	/* the value column is narrow */
	p = S.ui.field[1];		/* these two as on the E-M10 Mark IV: "58.0mm", "F 2.00" */
	*p = 0;
	if (l->focal)
		add(add_dec(p, l->focal, 1, p + TEXT - 1), "mm", p + TEXT - 1);
	else
		add(p, "---", p + TEXT - 1);
	p = S.ui.field[2];
	*p = 0;
	if (l->fnum)
		add_dec(add(p, "F ", p + TEXT - 1), l->fnum, 2, p + TEXT - 1);
	else
		add(p, "-.-", p + TEXT - 1);
	p = S.ui.field[3];
	*p = 0;
	if (S.confirm)
		add(p, "Press OK again", p + TEXT - 1);
}

/* --- row callbacks: the result is the menu's (1 = handled here, 4 = open the page, keyboard or number screen of the row's record) --- */

/* the row "Lens Info. Settings" in Custom Menu A */
int li_open(void)
{
	db_load();
	S.cur = 0;
	S.confirm = 0;
	S.refused = 0;
	texts();
	return ROW_OPEN;
}

/* RIGHT on a lens: edit it */
int li_edit(u32 n)
{
	S.cur = n;
	S.confirm = 0;
	texts();
	return ROW_OPEN;
}

/* OK on a lens: make it the lens in use, or none if it already is; an empty place opens for editing */
int li_select(u32 n)
{
	if (is_empty(&S.db.lens[n]))
		return li_edit(n);
	S.db.selected = S.db.selected == n + 1 ? 0 : n + 1;
	db_store();
	texts();
	return ROW_HANDLED;
}

/* a row of the edit page */
int li_field(u32 f)
{
	static const char *const names[] = { "Lens Name", "Focal Length", "Aperture Value" };
	struct lens *l = &S.db.lens[S.cur];
	u32 again = S.confirm;

	S.confirm = 0;
	if (f < 3) {
		S.field = f;
		add(S.ui.kb, names[f], S.ui.kb + TEXT - 1);
		texts();
		return ROW_OPEN;
	}
	if (is_empty(l)) {
		texts();
		return ROW_HANDLED;
	}
	if (!again) {
		S.confirm = 1;
	} else {
		u32 *w = (u32 *)l;

		for (u32 i = 0; i < sizeof(*l) / 4; i++)
			w[i] = 0;
		if (S.db.selected == S.cur + 1)
			S.db.selected = 0;
		db_store();
	}
	texts();
	return ROW_HANDLED;
}

/* --- keyboard callbacks --- */

/* the keyboard opens: its text object gets the lens name */
int li_kb_load(struct text *t)
{
	const char *s = S.db.lens[S.cur].name;
	u32 n = 0;

	t->max = NAME_MAX;
	for (; s[n]; n++)
		t->buf[n] = (u8)s[n];
	t->buf[n] = 0;
	t->len = n;
	return 1;
}

/* a field has its new value: store the list */
static void changed(void)
{
	if (is_empty(&S.db.lens[S.cur]) && S.db.selected == S.cur + 1)
		S.db.selected = 0;
	db_store();
	texts();
}

/* END on the keyboard: checks and stores the name */
int li_kb_done(struct text *t)
{
	struct lens *l = &S.db.lens[S.cur];
	const u16 *s = t->buf;
	u32 n = 0, k = 0;

	while (*s == ' ')
		s++;
	for (; s[n] && n < NAME_MAX; n++) {
		u32 c = s[n];

		l->name[n] = c >= 0x20 && c < 0x7F ? c : '?';
		if (c != ' ')
			k = n + 1;
	}
	for (; k <= NAME_MAX; k++)
		l->name[k] = 0;
	changed();
	return 1;
}

/* --- number screen: "0058.0 mm" or "F 02.00" in digit boxes, like the E-M10 Mark IV's ---
 * It takes the place of a stock digit screen that this camera never opens: a menu controller (keys), a GUI class (what is
 * shown) and a group of widgets (how it looks). The stock classes stay; patch.py points their hooks here. */

/* the controller's key handlers (stock layout) */
struct controller {
	u32 w[11];
	void *up, *down, *left, *right, *main_dial, *sub_dial, *other;	/* +44 */
	u32 w2[2];
	u16 id, cells;			/* cells: how many digit objects the stock code has to free */
};
_Static_assert(__builtin_offsetof(struct controller, cells) == 82, "stock layout");

extern u8 li_up_cb[], li_down_cb[], li_left_cb[], li_right_cb[], li_main_cb[], li_sub_cb[], li_wheel_key_cb[];

/* the screen opens: digits of the present value */
void li_wheel_open(struct controller *c)
{
	struct wheel *w = &S.wheel;
	const struct lens *l = &S.db.lens[S.cur];
	u32 v;

	c->cells = 0;			/* the digits are kept here instead */
	c->up = li_up_cb;
	c->down = li_down_cb;
	c->left = li_left_cb;
	c->right = li_right_cb;
	c->main_dial = li_main_cb;
	c->sub_dial = li_sub_cb;
	c->other = li_wheel_key_cb;
	w->fnum = S.field == 2;
	w->count = w->fnum ? 4 : 5;
	w->cursor = w->fnum ? 1 : 2;
	v = w->fnum ? l->fnum : l->focal / 10;
	for (u32 i = w->count; i--; v /= 10)
		w->digit[i] = v % 10;
}

/* The first digit of the focal length only goes as far as the limit's first digit. */
static void turn(int up)
{
	struct wheel *w = &S.wheel;
	u8 *d = &w->digit[w->cursor];
	u32 max = !w->fnum && !w->cursor ? FOCAL_MAX / 100000 : 9;

	if (up)
		*d = *d >= max ? 0 : *d + 1;
	else
		*d = *d ? *d - 1u : max;
}

static void move(int right)
{
	struct wheel *w = &S.wheel;

	if (right && w->cursor + 1 < w->count)
		w->cursor++;
	else if (!right && w->cursor)
		w->cursor--;
}

int li_arrow(u32 turns, int forward)
{
	if (turns)
		turn(forward);
	else
		move(forward);
	return 1;
}

/* One dial changes the digit, the other one moves; the camera's dial setting says which. The two count in opposite ways. */
int li_dial(u32 sub, int steps)
{
	return li_arrow((fw_setting(170) == 22) ^ sub, sub ? steps >= 0 : steps <= 0);
}

/* any other key: 2 = close after storing, 3 = close without, 0 = not ours */
int li_wheel_key(u32 key)
{
	struct wheel *w = &S.wheel;
	struct lens *l = &S.db.lens[S.cur];
	u32 v = 0;

	if (key == 0x900E || key == 0x9749)
		return 3;
	if (key != 0x900C && key != 0x972B)
		return 0;
	for (u32 i = 0; i < w->count; i++)
		v = v * 10 + w->digit[i];
	if (w->fnum)
		l->fnum = v;
	else
		l->focal = v > FOCAL_MAX / 10 ? FOCAL_MAX : v * 10;	/* 2000.1 becomes 2000.0 */
	changed();
	return 2;
}

/* the GUI class draws: hands the data over and has the screen painted when it is new */
void li_wheel_draw(u8 *gui)
{
	u8 *data = gui + 1164;
	int *same = (int *)(gui + 4);

	*same = R32(0x615F4B4C) == WHEEL_SCREEN;
	R32(0x615F4B4C) = WHEEL_SCREEN;
	for (u32 i = 0; i < sizeof(S.wheel); i++)
		data[i] = ((const u8 *)&S.wheel)[i];
	fw_title(gui);
	fw_publish(data, *same);
	if (!*same)
		fw_paint();
}

/* a widget has two places: on a screen 640 wide, and 40 further right on one 720 wide */
static void put_rect(u32 n, u32 x, u32 y, u32 w, u32 h)
{
	S.rect[n][0] = (struct rect){ x, y, w, h };
	S.rect[n][1] = (struct rect){ x + 40, y, w, h };
}

/* places of the widgets: sizes and distances of the stock dpi screen's */
static void place(void)
{
	u32 fnum = S.wheel.fnum, x = fnum ? 222 : 164, point = 0;

	for (u32 i = 0; i < DIGITS; i++, x += 52) {
		if (i == (fnum ? 2 : 4)) {
			point = x - 9;
			x += 14;
		}
		put_rect(i, x, 211, 44, 58);
		put_rect(DIGITS + i, x + 6, 192, 31, 13);
		put_rect(2 * DIGITS + i, x + 6, 275, 31, 13);
		put_rect(3 * DIGITS + i, x + 6, 224, 32, 32);
	}
	put_rect(4 * DIGITS, 190, 224, 32, 32);		/* F */
	put_rect(4 * DIGITS + 1, point, 224, 24, 32);
	put_rect(4 * DIGITS + 2, x, 224, 44, 32);	/* mm */
}

/* The widget group makes its widgets: as the stock groups do, with our list and our places. */
int li_wheel_create(u32 *group)
{
	place();
	for (u32 i = 1; i < WIDGETS; i++) {
		void *w = fw_create(li_widgets[i], group);
		u32 kind = fw_method(fw_root(group), 4, 0) & 0xFFFF;

		if (kind == 257 || kind == 258) {	/* a television: the stock code's scale and offset */
			short r[4];
			const short *t = (const short *)0x615E83C0;
			int x, y;

			fw_method(w, 52, r);
			x = (t[0] * r[0] >> 12) + t[2];
			y = (t[1] * r[1] >> 12) + t[3];
			r[2] += x - r[0];
			r[3] += y - r[1];
			r[0] = x;
			r[1] = y;
			fw_method(w, 44, r);
		}
		fw_add(group, w);
		group[GROUP_CHILDREN / 4 + i] = (u32)w;
		fw_method(w, 148, group);
	}
	return 1;
}

static void show(u32 *group)
{
	static const u16 texts[3][3] = { { 'F' }, { '.' }, { 'm', 'm' } };
	const struct wheel *d = (const struct wheel *)((u8 *)group + GROUP_DATA);
	void **w = (void **)((u8 *)group + GROUP_CHILDREN);

	for (u32 i = 0; i < DIGITS; i++) {
		u32 there = i < d->count, here = i == d->cursor;
		u16 t[2] = { there ? '0' + d->digit[i] : 0, 0 };

		fw_show(w[W_BOX + i], there && !here);
		fw_show(w[W_MARK + i], here);
		fw_show(w[W_UP + i], here);
		fw_show(w[W_DOWN + i], here);
		fw_text(w[W_DIGIT + i], t);
	}
	fw_text(w[W_TEXT], d->fnum ? texts[0] : texts[0] + 1);
	fw_text(w[W_TEXT + 1], texts[1]);
	fw_text(w[W_TEXT + 2], d->fnum ? texts[2] + 2 : texts[2]);
}

void li_wheel_first(u32 *group)
{
	if (fw_fetch((u8 *)group + GROUP_DATA))
		show(group);
	fw_first_drawn();
}

void li_wheel_update(u32 *group, void *message)
{
	if (fw_is_wheel_data(message) && fw_fetch((u8 *)group + GROUP_DATA))
		show(group);
}

/* --- photos --- */

/* The camera's record of a photo's EXIF values (offsets: port/docs/lens_info.md, section 5) */
#define REC_MAX_APERTURE 2372		/* rational, APEX */
#define REC_FOCAL 2388			/* rational, mm */
#define REC_FNUMBER 2396		/* rational */
#define REC_LENS_SPEC 2448		/* 4 rationals: shortest and longest focal length, their F-numbers; 0/0 = unknown */
#define REC_LENS_MODEL 2480		/* char[32] */
#define REC_OLY_LENS_TYPE 2806		/* u16[3], maker note from here on: all 0 without an electronic lens */
#define REC_OLY_LENS_MODEL 2844		/* char[32] */
#define REC_OLY_APERTURES 2880		/* u16[2], 256 x APEX: at the shortest and the longest focal length */
#define REC_OLY_FOCALS 2884		/* u16[2], mm */
#define REC_OLY_MAX_APERTURE 2890	/* u16, 256 x APEX */

/* Copies the marked lens out of settings memory. 0 = no lens is marked or the list is damaged. Reads the uncached view, each
 * word once: a change by the other task in the middle shows as a wrong checksum. */
static u32 marked(struct lens *out)
{
	u32 crc = ~0u, stored = 0, first = 0, bad = 0;

	for (u32 i = 0; i < BLOCK_WORDS; i++) {
		u32 w = R32(NV_BLOCK_U + 4 * i);

		if (i == 0)
			bad = w ^ MAGIC0;
		else if (i == 1)
			bad |= w ^ MAGIC1;
		else if (i == 2)
			bad |= w ^ (VERSION | sizeof(struct block) << 16);
		else if (i == 3) {
			u32 sel = w >> 16;

			if (bad || (w & 0xFFFF) != LENSES || !sel || sel > LENSES)
				return 0;
			first = __builtin_offsetof(struct block, lens) / 4 + (sel - 1) * (sizeof(struct lens) / 4);
		} else if (i == __builtin_offsetof(struct block, crc) / 4) {
			stored = w;
			w = 0;
		} else if (i - first < sizeof(struct lens) / 4) {
			((u32 *)out)[i - first] = w;
		}
		crc = crc_add(crc, (const u8 *)&w, 4);
	}
	out->name[NAME_MAX] = 0;
	return stored == ~crc;
}

/* log2(v) in 1/4096, for v from 1 to 65535 */
static u32 log2_4096(u32 v)
{
	u32 r = 15, f = 0;

	for (; !(v & 0x8000); r--)
		v <<= 1;
	for (u32 i = 0; i < 12; i++) {
		v = v * v >> 15;
		f <<= 1;
		if (v & 0x10000) {
			v >>= 1;
			f |= 1;
		}
	}
	return r << 12 | f;
}

/* 256 x APEX aperture value, 2 log2 F, of an F-number in 1/100; below F1.0 it would be negative: 0 */
static u32 apex256(u32 fnum)
{
	u32 l = log2_4096(fnum) + 4;

	return l > 27213 ? (l - 27213) / 8 : 0;		/* 27213 = 4096 log2(100) */
}

/* v in 1/100 as a rational with the smallest denominator of 1, 10 and 100 that holds it, but at least min */
static void put_rational(u8 *p, u32 v, u32 min)
{
	u32 den = 100;

	while (den > min && v % 10 == 0) {
		v /= 10;
		den /= 10;
	}
	((u32 *)p)[0] = v;
	((u32 *)p)[1] = den;
}

static void put_text(u8 *p, const char *s)
{
	for (u32 i = 0; i <= NAME_MAX; i++)
		p[i] = *s ? *s++ : 0;
}

/* A new photo's values are complete and about to be written to its file. If no electronic lens reported itself, the marked
 * lens fills the lens fields; what is not set in the list stays as the camera left it. A second file of the same shot
 * (JPEG and ORF) finds the values already there. */
void li_exif(u8 *rec)
{
	const u16 *type = (const u16 *)(rec + REC_OLY_LENS_TYPE);
	struct lens l;

	if (*(u32 *)(rec + REC_FOCAL) || type[0] || type[1] || type[2] || rec[REC_LENS_MODEL] > ' ' ||
	    rec[REC_OLY_LENS_MODEL] > ' ' || !marked(&l))
		return;
	if (l.name[0]) {
		put_text(rec + REC_LENS_MODEL, l.name);
		put_text(rec + REC_OLY_LENS_MODEL, l.name);
	}
	if (l.focal) {
		u16 *f = (u16 *)(rec + REC_OLY_FOCALS);

		put_rational(rec + REC_FOCAL, l.focal, 1);
		put_rational(rec + REC_LENS_SPEC, l.focal, 1);
		put_rational(rec + REC_LENS_SPEC + 8, l.focal, 1);
		f[0] = f[1] = (l.focal + 50) / 100;
	}
	if (l.fnum) {
		u16 *a = (u16 *)(rec + REC_OLY_APERTURES);
		u32 av = apex256(l.fnum), *m = (u32 *)(rec + REC_MAX_APERTURE);

		put_rational(rec + REC_FNUMBER, l.fnum, 10);
		put_rational(rec + REC_LENS_SPEC + 16, l.fnum, 10);
		put_rational(rec + REC_LENS_SPEC + 24, l.fnum, 10);
		m[0] = av;
		m[1] = 256;
		a[0] = a[1] = av;
		*(u16 *)(rec + REC_OLY_MAX_APERTURE) = av;
	}
}
