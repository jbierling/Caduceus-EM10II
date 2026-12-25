/* The focus meter's own contrast client: sharpness numbers in manual focus, where the camera computes none. After fovea's
 * sdk/lib/afc.c and arch/em10ii/fovea_body.h (MIT); how it works: port/docs/osd.md.
 *
 * It asks the camera for the numbers with a copy of the settings the autofocus uses in S-AF or C-AF. Nothing of the camera's own
 * is changed. It lets go at once on a half-press, in movies, in menus and when anything looks wrong. */

#define SET_SIZE 0x228u
#define SET_INFO 0x18Cu			/* parameters; the driver writes the rest */
#define SET_NUMBER 0x00u		/* u16 frames: 0xFFFF endless, 0 = let go at the next frame */
#define SET_UPDATE 0x08u
#define SET_ALL 0x60FFFu		/* the update bits the camera's autofocus sets */
#define SET_VDIV 0x7Cu
#define SET_AREA_ADD 0x8Au
#define SET_CNT_DMA 0x8Cu
#define SET_FC_DMA 0x90u
#define REQ_SIZE 0x88u
#define REQ_SETTING 0x1Cu
#define EV_ERR 0x200u
#define EV_ALL (0x001u | 0x002u | EV_ERR)
#define DMA_WORDS 1152u
#define DMA_FC 640u			/* the part with the values autofocus evaluates */
#define DMA_FILL 0xA5A5A5A5u
#define GRID 9u
#define ROW_WORDS 16u
#define SNAP_MS 500u

/* written by the callbacks, which run in an interrupt on CPU0 */
struct client_cb {
	u32 calls, done, cb_stops, err, stop;
};
struct client {
	struct afc_sm sm;
	volatile struct client_cb cb;
	u32 ms, last_us, rem_us, snap_ms, gates, attaches;
	bool snapped;
	u8 snap[SET_SIZE] __attribute__((aligned(4)));
	u8 setting[SET_SIZE] __attribute__((aligned(4)));	/* the attached copy */
	u32 req[REQ_SIZE / 4];
};
extern struct client C;
extern u8 SCRATCH[];
extern u32 C_DMA[DMA_WORDS];			/* lines of its own, used uncached only */
extern volatile u32 C_OTHER_CORE;		/* uncached */

static bool af_mf(void)
{
	u32 tf = R32(TAKE_FOCUS_PTR);

	return tf && R8(tf + 6) == 1;
}

static bool af_half(void)
{
	return R8(TRG_HALF) == 1;
}

static bool af_movie(void)
{
	u32 tf = R32(TAKE_FOCUS_PTR);

	return !tf || R8(tf + 8);
}

static u32 client_dma(void)
{
	return UNCACHED(C_DMA);
}

static void set_number(u32 v)
{
	*(volatile u16 *)(C.setting + SET_NUMBER) = (u16)v;
}

static bool other_core(void)
{
	if (R32(CORE_ID) == 0)
		return false;
	C_OTHER_CORE++;
	return true;
}

/* From the interrupt: counters, and letting go. The driver reads the number right after this. */
void client_frame(u32 events)
{
	if (other_core())
		return;
	C.cb.calls++;
	if (events & EV_ERR)
		C.cb.err++;
	if (C.cb.stop || af_half()) {
		set_number(0);
		C.cb.cb_stops++;
	}
}

void client_done(void)
{
	if (!other_core())
		C.cb.done++;
}

/* The autofocus's settings while it runs in stills live view with the 9 x 9 grid, else 0 */
static u32 fcs_setting(void)
{
	u32 tf = R32(TAKE_FOCUS_PTR), ctx = R32(FCS_CTX), set = ctx + 0xD24u;

	if (!tf || !ctx || R8(FCS_STATE) != 2 || af_half() || af_mf() || af_movie())
		return 0;
	if (R8(FCS_PATTERN) != 0 || R8(FCS_COLS) != GRID || R8(FCS_ROWS) != GRID ||
	    (u32)R16(set + SET_VDIV) - R8(set + SET_AREA_ADD) != GRID)
		return 0;
	if (R16(set + SET_NUMBER) != 0xFFFF || R32(set + SET_CNT_DMA) != R32(FCS_CNT_BUF) ||
	    R32(set + SET_FC_DMA) != R32(FCS_FC_BUF) || R32(ctx + 0xC2Cu + REQ_SETTING) != set)
		return 0;
	return set;
}

/* through SCRATCH, which only the task uses, between its drawings */
static void client_snap(void)
{
	u32 set;

	if (C.ms - C.snap_ms < SNAP_MS)
		return;
	set = fcs_setting();
	if (!set)
		return;
	C.snap_ms = C.ms;
	for (u32 i = 0; i < SET_INFO; i++)
		SCRATCH[i] = R8(set + i);
	for (u32 i = 0; i < SET_INFO; i++)
		if (SCRATCH[i] != R8(set + i))
			return;			/* being changed: next time */
	memcpy(C.snap, SCRATCH, SET_INFO);
	C.snapped = true;
}

/* A client of someone else in the driver's list; more nodes than its pool of 2 counts as one */
static bool client_foreign(void)
{
	u32 unit = R32(CNT_UNIT), n = unit ? R32(unit + 4) : 0;

	for (u32 i = 0; n; i++) {
		if (i == 2 || (R32(n) & 0x1FFFFFFFu) != ((u32)C.setting & 0x1FFFFFFFu))
			return true;
		n = R32(n + 0xCu);
	}
	return false;
}

static u32 client_gates(bool enable, bool lv)
{
	return (C.snapped ? 0 : AFC_G_SNAP) | (af_mf() ? 0 : AFC_G_MF) | (lv ? 0 : AFC_G_LV) |
	       (af_movie() ? AFC_G_MOVIE : 0) | (af_half() ? AFC_G_HALF : 0) | (R8(FCS_STATE) ? AFC_G_FCS : 0) |
	       (client_foreign() ? AFC_G_SLOT : 0) | (enable ? 0 : AFC_G_OFF);
}

static bool client_attach(void)
{
	u32 dma = client_dma();
	u8 *req = (u8 *)C.req;

	memcpy(C.setting, C.snap, SET_INFO);
	memset(C.setting + SET_INFO, 0, SET_SIZE - SET_INFO);
	set_number(0xFFFF);
	R32(C.setting + SET_UPDATE) = SET_ALL;
	R32(C.setting + SET_CNT_DMA) = dma;
	R32(C.setting + SET_FC_DMA) = dma + 4 * DMA_FC;
	for (u32 i = 0; i < DMA_WORDS; i++)
		R32(dma + 4 * i) = DMA_FILL;
	memset(C.req, 0, sizeof(C.req));
	*(u16 *)req = 7;
	req[2] = 1;
	R32(req + REQ_SETTING) = (u32)C.setting;
	R32(req + 0x38) = (u32)client_done_cb;
	R32(req + 0x4C) = (u32)client_frame_cb;
	R32(req + 0x6C) = EV_ALL;
	C.cb.stop = 0;
	C.attaches++;
	return fw_cam_request(C.req) == 0;
}

static void client_stop(void)
{
	C.cb.stop = 1;
	set_number(0);
}

static struct afc_in client_in(void)
{
	return (struct afc_in){ .now = C.ms, .gates = C.gates, .frames = C.cb.calls, .done = C.cb.done, .cb_stops = C.cb.cb_stops };
}

static void client_init(void)
{
	struct afc_in in = client_in();

	C.last_us = timer_now();
	C.snap_ms = -SNAP_MS;
	afc_sm_init(&C.sm, &in);
}

/* Every tick: a copy of the settings when there is one to take, then attach, stay or let go */
static void client_poll(bool enable, bool lv)
{
	enum afc_state from = C.sm.state;
	enum afc_action a;
	struct afc_in in;
	u32 now = timer_now();

	C.rem_us += (now - C.last_us) & TIMER_MASK;
	C.last_us = now;
	C.ms += C.rem_us / 1000;
	C.rem_us %= 1000;
	client_snap();
	C.gates = client_gates(enable, lv);
	in = client_in();
	if (C.sm.err == AFC_E_NONE && (C_OTHER_CORE || C.cb.err))
		a = afc_sm_fail(&C.sm, &in, C_OTHER_CORE ? AFC_E_CORE : AFC_E_EVENT);
	else
		a = afc_sm_step(&C.sm, &in);
	if (a == AFC_ATTACH && !client_attach())
		a = afc_sm_fail(&C.sm, &in, AFC_E_REQ);
	if (a == AFC_STOP || (C.sm.state == AFC_OFF && (from == AFC_ATTACHING || from == AFC_ATTACHED)))
		client_stop();
}
