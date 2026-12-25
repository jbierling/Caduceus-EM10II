/* ---- Depth of field (sdk/projects/main/main_dof.c) ---- */

#define DOF_INF 0xFFFFFFFFu	/* distance infinity, as obj_dst */
#define DOF_S_INF 3000000000u	/* focus distances from 3000 km count as infinity */
#define DOF_F_MAX 1000u		/* focal length mm; longer is taken as a bad read */
#define DOF_AV_MAX (16u * 256u)	/* Av APEX x 256: f/256 */

struct dof {
	uint32_t n1000;		/* f-number x 1000 */
	uint32_t hyper;		/* f * f / (N * c) mm: the hyperfocal distance minus f */
	uint32_t near, far;	/* limits in mm, far DOF_INF past the hyperfocal distance */
	uint32_t depth;		/* far - near in mm, at least 1; DOF_INF if far is */
};

/*
 * Near and far limits, as ExifTool's Composite:DOF: with H = f^2 / (N c),
 * near = s H / (H + s - f), far = s H / (H - s + f), far = inf once s - f >= H; s = inf
 * (>= DOF_S_INF) gives near = H. A far limit past 4294 km is inf. s mm (or DOF_INF), f mm, Av APEX x 256, c in um. False (d unchanged) unless
 * 1 <= f <= DOF_F_MAX, f < s, av <= DOF_AV_MAX and c >= 1.
 */

/* 2^(j / 16) in Q16, j = 0..16 */
static const uint32_t dof_exp2[17] = {
	65536, 68438, 71468, 74632, 77936, 81386, 84990, 88752, 92682,
	96785, 101070, 105545, 110218, 115098, 120194, 125515, 131072,
};

/* a * b / d rounded half-up, d > 0; DOF_INF if the quotient does not fit 32 bits */
static uint32_t dof_muldiv(uint32_t a, uint32_t b, uint32_t d)
{
	uint32_t al = a & 0xFFFF, ah = a >> 16, bl = b & 0xFFFF, bh = b >> 16;
	uint32_t ll = al * bl, lh = al * bh, hl = ah * bl;
	uint32_t mid = (ll >> 16) + (lh & 0xFFFF) + (hl & 0xFFFF);
	uint32_t lo = (ll & 0xFFFF) | mid << 16;
	uint32_t hi = ah * bh + (lh >> 16) + (hl >> 16) + (mid >> 16);
	uint32_t q = 0, r;

	lo += d / 2;
	if (lo < d / 2)
		hi++;
	if (hi >= d)
		return DOF_INF;
	r = hi;
	for (int i = 31; i >= 0; i--) {
		bool carry = r >> 31;

		r = r << 1 | (lo >> i & 1);
		if (carry || r >= d) {
			r -= d;
			q |= 1u << i;
		}
	}
	return q;
}

/* f-number x 1000 for Av in APEX x 256 (N = 2^(Av / 512)), Av <= DOF_AV_MAX. */
static uint32_t dof_n1000(uint32_t av)
{
	uint32_t k = av >> 9, j = (av >> 5) & 15, frac = av & 31;
	uint32_t m = dof_exp2[j] + ((dof_exp2[j + 1] - dof_exp2[j]) * frac + 16) / 32;

	/* 1000 * m / 2^(16 - k), k <= 8 */
	return (1000 * m + (1u << (15 - k))) >> (16 - k);
}

static bool dof_calc(struct dof *d, uint32_t s, uint32_t f, uint32_t av, uint32_t coc_um)
{
	uint32_t hyper, x;

	if (f < 1 || f > DOF_F_MAX || s <= f || av > DOF_AV_MAX || coc_um < 1)
		return false;
	d->n1000 = dof_n1000(av);
	/* f^2 / (N c) mm = f^2 * 1000 * 1000 / (n1000 * c_um), at most 1e9 */
	hyper = dof_muldiv(f * f, 1000000, d->n1000 * coc_um);
	d->hyper = hyper;
	if (s >= DOF_S_INF) {
		d->near = hyper;
		d->far = d->depth = DOF_INF;
		return true;
	}
	x = s - f;
	d->near = dof_muldiv(s, hyper, hyper + x);
	d->far = x < hyper ? dof_muldiv(s, hyper, hyper - x) : DOF_INF;
	d->depth = d->far == DOF_INF ? DOF_INF : d->far - d->near;
	/* below 1 mm */
	if (!d->depth)
		d->depth = 1;
	return true;
}

/* ---- Distances as text (sdk/projects/main/main_fmt.c) ---- */

#define FMT_DIST_INF 0xFFFFFFFFu	/* distance "~" */
#define FMT_DIST_SIZE 8		/* buffer size for fmt_dist, NUL included */

/*
 * Distance in mm as text, the number (3 significant digits, at most 4 characters) and the
 * unit: "35mm", "25.0cm", "1.40m", "12.3m", "450m", "1.25km", "450km", "4290km";
 * FMT_DIST_INF gives "~" (drawn as the infinity sign), 0 gives "".
 * Rounds half-up, carrying across units (9995 mm -> "10.0 m"). Writes at most
 * FMT_DIST_SIZE bytes to buf and returns the string length.
 */

struct fmt_unit {
	const char *name;
	int8_t dec;		/* digits after the point, -1: append a zero */
};

/* Indexed by the decimal exponent of the last shown digit in mm, for 3 digits. */
static const struct fmt_unit fmt_units[] = {
	{ "cm", 1 }, { "m", 2 }, { "m", 1 }, { "m", 0 },
	{ "km", 2 }, { "km", 1 }, { "km", 0 }, { "km", -1 },
};

static char *fmt_str(char *p, const char *s)
{
	while (*s)
		*p++ = *s++;
	return p;
}

static int fmt_end(char *buf, char *p)
{
	*p = 0;
	return p - buf;
}

/* q in 100..999 with the point placed before the last dec digits */
static char *fmt_digits(char *p, uint32_t q, int dec)
{
	char d[3];
	int i;

	for (i = 2; i >= 0; i--) {
		d[i] = '0' + q % 10;
		q /= 10;
	}
	for (i = 0; i < 3; i++) {
		if (i == 3 - dec)
			*p++ = '.';
		*p++ = d[i];
	}
	if (dec < 0)
		*p++ = '0';
	return p;
}

static int fmt_dist(char *buf, uint32_t mm)
{
	const struct fmt_unit *unit;
	uint32_t step = 1, q, r;
	int e = 0;
	char *p = buf;

	if (mm == 0)
		return fmt_end(buf, p);
	if (mm == FMT_DIST_INF)
		return fmt_end(buf, fmt_str(p, "~"));
	if (mm < 100) {
		if (mm >= 10)
			*p++ = '0' + mm / 10;
		*p++ = '0' + mm % 10;
		return fmt_end(buf, fmt_str(p, "mm"));
	}
	while (mm / step >= 1000) {
		step *= 10;
		e++;
	}
	q = mm / step;
	r = mm % step;
	if (2 * r >= step)
		q++;
	if (q == 1000) {
		q = 100;
		e++;
	}
	unit = &fmt_units[e];
	p = fmt_digits(p, q, unit->dec);
	return fmt_end(buf, fmt_str(p, unit->name));
}

/* ---- Battery charge (sdk/projects/main/main_batt.c) ---- */

/*
 * Pack voltage per A/D count. One multimeter point: 7.999 V open circuit read 819-821 at boot,
 * before live view; the offset is unknown and taken as 0. A second point replaces this by a
 * line through both.
 * E-M10 II: uncalibrated, the E-PL3's scale and sag. Its firmware's raw battery constants match
 * the E-PL3's: AC detection at vbat16 > 0x30F on both (source detect 0x60077A36), and the periodic
 * rec thresholds {th50, th1} in vbat8 (table 0x60112080, row 0, middle temperature class) are
 * 0xB1/0x97 against the E-PL3's 0xAB/0x9E, a least-squares scale factor of 0.9999.
 */
#define BATT_UV_PER_COUNT 9770u
#define BATT_CELLS 2u
/* Live view reads about 7 counts below open circuit (boot 821-823, live view 812-816 [camera]) */
#define BATT_LV_SAG 7u
#define BATT_MEDIAN 5u		/* samples: rejects the AF dips (5 more counts, < 2 s) */
#define BATT_EMA_SHIFT 3u		/* time constant 8 samples */
#define BATT_EMA_FRAC 4u		/* fraction bits of the filtered value */
#define BATT_HYST 10u		/* permille the charge must move past the shown % */
#define BATT_NONE 0xFFu

struct batt {
	uint16_t win[BATT_MEDIAN];	/* last samples, counts */
	uint8_t n;			/* samples in win */
	uint8_t next;			/* win index of the next sample */
	uint8_t shown;			/* percentage, BATT_NONE before the first sample */
	uint32_t ema;			/* filtered counts << BATT_EMA_FRAC */
};

struct batt_point {
	uint16_t mv;		/* open-circuit cell voltage */
	uint16_t permille;
};

/*
 * Rest voltage of one Li-ion cell (LiCoO2 or NMC on graphite) over its charge, rounded to the
 * shape of the generic curve that battery-management application notes publish: about 4.15 V at
 * rest after a full charge, a flat plateau from 3.7 to 3.9 V over most of the charge and a steep
 * knee below 3.6 V. Generic values, no specific cell's data. 0 % is 3.2 V (6.4 V per pack at rest):
 * under the camera's load the pack is then at the 6.2-6.4 V where the camera shuts down.
 */
static const struct batt_point batt_curve[] = {
	{ 3200, 0 },
	{ 3500, 50 },
	{ 3620, 100 },
	{ 3700, 200 },
	{ 3740, 300 },
	{ 3780, 400 },
	{ 3820, 500 },
	{ 3870, 600 },
	{ 3920, 700 },
	{ 3980, 800 },
	{ 4060, 900 },
	{ 4150, 1000 },
};

#define BATT_POINTS (sizeof(batt_curve) / sizeof(batt_curve[0]))

/* Open-circuit cell voltage in mV for a filtered value (counts << BATT_EMA_FRAC). */
static uint32_t batt_cell_mv(uint32_t ema)
{
	uint32_t div = (1000u << BATT_EMA_FRAC) * BATT_CELLS;

	return (ema * BATT_UV_PER_COUNT + div / 2) / div;
}

/* State of charge in permille, clamped to 0..1000. */
static uint32_t batt_soc(uint32_t cell_mv)
{
	const struct batt_point *lo, *hi;
	unsigned int i;

	if (cell_mv <= batt_curve[0].mv)
		return batt_curve[0].permille;
	for (i = 1; i < BATT_POINTS; i++)
		if (cell_mv < batt_curve[i].mv)
			break;
	if (i == BATT_POINTS)
		return batt_curve[BATT_POINTS - 1].permille;
	lo = &batt_curve[i - 1];
	hi = &batt_curve[i];
	return lo->permille + (cell_mv - lo->mv) * (uint32_t)(hi->permille - lo->permille) /
	       (uint32_t)(hi->mv - lo->mv);
}

static void batt_reset(struct batt *b)
{
	b->n = 0;
	b->next = 0;
	b->shown = BATT_NONE;
	b->ema = 0;
}

/* Median of the samples in win (insertion sort of a copy). */
static uint32_t batt_median(const struct batt *b)
{
	uint16_t s[BATT_MEDIAN];

	for (unsigned int i = 0; i < b->n; i++) {
		unsigned int j = i;

		for (; j > 0 && s[j - 1] > b->win[i]; j--)
			s[j] = s[j - 1];
		s[j] = b->win[i];
	}
	return s[b->n / 2];
}

/* Adds one live-view sample (raw counts) and returns the percentage to show, 0..100. */
static unsigned int batt_add(struct batt *b, uint32_t counts)
{
	uint32_t m, permille, at;

	b->win[b->next] = (uint16_t)(counts + BATT_LV_SAG);
	b->next = (uint8_t)((b->next + 1) % BATT_MEDIAN);
	if (b->n < BATT_MEDIAN)
		b->n++;
	m = batt_median(b) << BATT_EMA_FRAC;
	if (b->shown == BATT_NONE)
		b->ema = m;
	else if (m >= b->ema)
		b->ema += (m - b->ema) >> BATT_EMA_SHIFT;
	else
		b->ema -= (b->ema - m) >> BATT_EMA_SHIFT;
	permille = batt_soc(batt_cell_mv(b->ema));
	at = b->shown * 10u;
	if (b->shown == BATT_NONE || permille > at + BATT_HYST ||
	    permille + BATT_HYST < at)
		b->shown = (uint8_t)((permille + 5) / 10);
	return b->shown;
}

/* ---- Focus meter: area and scale (sdk/projects/main/main_fmeter.c) ---- */

#define FMETER_CELLS 10u
#define FMETER_ROW_WORDS 16u	/* u32 per grid row in a channel (g_area_H_size) */
#define FMETER_AREA_NONE (-1)	/* no valid target: the centre area */

/*
 * Absolute scale: lit = (log2(v) + offset - LO) * 10 / (HI - LO), rounded, clamped to 0..10; log2 in
 * 1/256 units (FMETER_LOG2_ONE). Camera runs (2026-10-16), HPF3 of
 * the area: framing log2 ~10.5-18.5, mostly 13-16, blank wall 15.1, sharp framing after S-AF lock
 * 18.8-19.0: the wall shows 5 cells, a sharp contrasty subject 10.
 */
#define FMETER_LOG2_ONE 256
#define FMETER_LO (11 * FMETER_LOG2_ONE)
#define FMETER_HI (19 * FMETER_LOG2_ONE)
/*
 * Half-height grid patterns (4..7, 0x13..0x16: 23 instead of 45 lines per area), used by the S-AF
 * scan, read ~1.5 log2 lower than framing (pattern 0xD) on the same scene; the HPF3 cut-off alone
 * (1600 vs 2400 at pattern 0xD, blank wall) changed it by 0.1.
 */
#define FMETER_HALF_OFFSET (3 * FMETER_LOG2_ONE / 2)
#define FMETER_PEAK_MS 1500u	/* the peak cell stays this long */
#define FMETER_STALE_MS 500u	/* no new frame this long: the statistics stopped */
#define FMETER_HOLD_MS 3000u	/* last bar kept after the data and the half-press end */

struct fmeter_in {
	bool fresh;		/* a new frame since the last step; v and key are valid */
	uint32_t v;		/* the area's value */
	uint8_t pattern;	/* grid pattern */
	bool half;		/* shutter half-pressed */
	bool hide;		/* no statistics source (MF without the own client): hidden at once */
};

struct fmeter_bar {
	bool shown;
	uint8_t lit;		/* cells lit */
	uint8_t peak;		/* peak-hold cell number (1..10) above lit, 0 if none */
	bool green;		/* all cells lit: drawn green */
};

struct fmeter {
	int32_t level;		/* last value's log2 with the pattern offset, 1/256 units */
	uint32_t last_fresh;	/* ms of the last new frame */
	uint32_t last_busy;	/* ms of the last new frame or half-press */
	uint32_t hold_at;	/* ms at which hold was reached */
	uint8_t hold;		/* highest cell count within FMETER_PEAK_MS */
	bool live;		/* frames arrive */
	struct fmeter_bar bar;
};

/* Word offset of area in a channel. */
static unsigned int fmeter_word(unsigned int area, unsigned int cols)
{
	return area / cols * FMETER_ROW_WORDS + area % cols;
}

/* The grid area to meter: with all targets the one with the largest h3, else area (the AF target's); without one the centre. */
static unsigned int fmeter_area(const uint32_t *h3, unsigned int cols, unsigned int rows, bool all,
			      int area)
{
	unsigned int areas = cols * rows, best = 0;
	uint32_t max = 0;

	if (!all) {
		if (area >= 0 && (unsigned int)area < areas)
			return (unsigned int)area;
		return rows / 2 * cols + cols / 2;
	}
	for (unsigned int i = 0; i < areas; i++) {
		uint32_t x = h3[fmeter_word(i, cols)];

		if (x > max) {
			max = x;
			best = i;
		}
	}
	return best;
}

/* log2(v) in 1/256 units, the fraction linear in the mantissa (error < 0.09); 0 for v 0. */
static int32_t fmeter_log2(uint32_t v)
{
	int32_t e = 0;
	uint32_t frac;

	if (!v)
		return 0;
	for (uint32_t x = v; x > 1; x >>= 1)
		e++;
	frac = e >= 8 ? v >> (e - 8) : v << (8 - e);
	return e * FMETER_LOG2_ONE + (int32_t)(frac & 0xFFu);
}

static bool fmeter_half_height(uint8_t pattern)
{
	return (pattern >= 0x4u && pattern <= 0x7u) || (pattern >= 0x13u && pattern <= 0x16u);
}

static int32_t fmeter_level(uint32_t v, uint8_t pattern)
{
	int32_t l = fmeter_log2(v);

	return fmeter_half_height(pattern) ? l + FMETER_HALF_OFFSET : l;
}

static uint8_t fmeter_lit(int32_t level)
{
	const uint32_t span = FMETER_HI - FMETER_LO;

	if (level <= FMETER_LO)
		return 0;
	if (level >= FMETER_HI)
		return FMETER_CELLS;
	return (uint8_t)(((uint32_t)(level - FMETER_LO) * FMETER_CELLS + span / 2) / span);
}

static void fmeter_sample(struct fmeter *m, const struct fmeter_in *in, uint32_t now)
{
	struct fmeter_bar *b = &m->bar;

	m->live = true;
	m->last_fresh = now;
	m->level = fmeter_level(in->v, in->pattern);
	b->shown = true;
	b->lit = fmeter_lit(m->level);
	b->green = b->lit == FMETER_CELLS;
	if (b->lit >= m->hold || now - m->hold_at >= FMETER_PEAK_MS) {
		m->hold = b->lit;
		m->hold_at = now;
	}
	b->peak = m->hold > b->lit ? m->hold : 0;
}

/* One step at now ms; m->bar is the bar to show. */
static void fmeter_step(struct fmeter *m, const struct fmeter_in *in, uint32_t now)
{
	if (in->hide) {
		m->live = false;
		m->bar.shown = false;
		return;
	}
	if (in->fresh || in->half)
		m->last_busy = now;
	if (in->fresh) {
		fmeter_sample(m, in, now);
		return;
	}
	if (m->live && now - m->last_fresh >= FMETER_STALE_MS)
		m->live = false;
	/* S-AF stops the statistics at lock until ~1 s after the release: the last bar stays */
	if (!m->live && now - m->last_busy >= FMETER_HOLD_MS)
		m->bar.shown = false;
}

/* ---- Focus distance: outliers (sdk/projects/main/feat_focus_filter.c) ---- */

#define FOCUS_HIDDEN 0u		/* sample without a lens or without a value */
#define FOCUS_JUMP 5u		/* a change by this factor or more needs a second tick */

struct focus_filter {
	uint32_t shown;		/* value on screen, FOCUS_HIDDEN if none; set by the caller */
	uint32_t pending;	/* a jump seen once, waiting for its second tick; 0 if none */
	uint32_t unstable;	/* ticks whose two reads differed */
	uint32_t held;		/* jumps held back for a tick */
};

/*
 * One tick: a and b are the two reads of obj_dst in mm (FOCUS_HIDDEN without a lens), show
 * the option. Returns true with *out set when the element is to change from f->shown; the caller
 * sets f->shown = *out once it is drawn.
 */

/* The parser stores the raw le16 before the x5 value: a one-read outlier at exactly 1/5. */
static bool focus_jump(uint32_t from, uint32_t to)
{
	if (from == FOCUS_HIDDEN)
		return false;
	return to / FOCUS_JUMP >= from || from / FOCUS_JUMP >= to;
}

static bool focus_filter(struct focus_filter *f, uint32_t a, uint32_t b, bool show,
		       uint32_t *out)
{
	uint32_t v = show ? a : FOCUS_HIDDEN;

	if (show && a != b) {
		f->unstable++;
		f->pending = 0;
		return false;
	}
	if (v == f->shown) {
		f->pending = 0;
		return false;
	}
	if (v != FOCUS_HIDDEN && focus_jump(f->shown, v) && v != f->pending) {
		f->held++;
		f->pending = v;
		return false;
	}
	/* a confirmed jump stays pending until drawn, so a refused render is retried as confirmed */
	if (v != f->pending)
		f->pending = 0;
	*out = v;
	return true;
}
