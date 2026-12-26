/* feature_precap - pre-capture: photos from just before the full shutter press (E120 v1.4). Design: port/docs/precap.md.
 *
 * From fovea's sdk/lib/precap_em10ii.c (https://github.com/leanderkuehnel0/fovea, MIT, see LICENSE.fovea). Changed here: no log,
 * a number for each failure, never in Video mode, the table words replaced by code of our own, and the switch, a button function
 * that starts the task.
 *
 * Key control (a task on CPU 0): a half press held PRECAP_READY_MS past AF ready (TAKE state RdyTrig2Wait) injects the shutter
 * full press, so the stock silent H burst starts; a half release injects the release. The task follows TAKE through its history.
 * Wrappers on three words of the Base sequence's table (task HIGHLEVEL_MAIN, no blocking call):
 * - frame done holds the last PRECAP_N finished frames unrecorded in the buffer manager's list 1 (flag 0x200 of the sequence flag
 *   word around the stock method skips only the record handoff) and frees the oldest with the stock frame discard once TAKE has
 *   released its handle;
 * - commit: the first frame done after a real full press records the held frames oldest first with the stock handoff, then the
 *   stock method records its own; every later frame is stock;
 * - cancel: the frame done with the continuous stop bit, and every later one, drops all frames; the take end wrapper then calls
 *   endPaintBlack, which a burst without a record needs;
 * - take fail drops the held frames before its stock body.
 * Any failure disarms: the next wrapper call drops the held frames, our press is released once the real one is up, the table words
 * go back once nothing is in flight, and nothing is injected until the user switches off and on again.
 *
 * Compiled by regen.sh to precap.gen.s, which the builder assembles. MN103 base ISA only. */

#include "fovea_port.h"

enum { PC_NONE, PC_READY, PC_NOT_READY, PC_ERROR };	/* the sign's images, in the order of sign.py */
#define PC_EVENT 0x7E48u		/* to the live view panel; next to feature_osd's 0x7E47 */
#define PC_LOOK_MS 100u			/* how often the task compares the sign with the settings */
#define PC_AGAIN_MS 2000u		/* without an answer the message is sent again */

#define PRECAP_N 6u			/* frames held; one PRIM/THUM block must stay free */
#define PRECAP_DEEP (PRECAP_N + 1u)	/* deeper than this trips the fail-safe */
#define PRECAP_PRIO 60			/* below UI_IN, HIGHLEVEL_MAIN, REC and the library tasks */
#define PRECAP_STACK 0x1000u
#define PRECAP_POLL_MS 10

/* key control timing, ms */
#define PRECAP_READY_MS 300u		/* after RdyTrig2Wait, before the injected press */
#define PRECAP_TAKE1_MS 1000u		/* injected press to the first HsContTake1 */
#define PRECAP_SYNC_MS 200u		/* injected release to snapshot == shadow */
#define PRECAP_KRING_MS 200u		/* key ring non-empty this long: not draining */
#define PRECAP_END_MS 2000u		/* release to the end of the take */
/* burst checks, ms */
#define PRECAP_STALL_MS 2000u		/* HsContWait with PRIM free 0 while frames are held */
#define PRECAP_BACK_COMMIT_MS 30000u	/* pools, handles, +0x190, shooting flag back after a commit */
#define PRECAP_BACK_CANCEL_MS 5000u

/* keys: 0 bit = active */
#define PRECAP_TRG2 0x01u		/* key_state1 / key_shadow1: full press */
#define PRECAP_TRG1 0x02u		/* key_state0: half press */
#define PRECAP_KRING_BYTES 60u
#define PRECAP_KRING_REC 6u
#define PRECAP_KRING_FULL 8u		/* of 9 usable records */
#define PRECAP_KEY_FULL 0x101u
#define PRECAP_LVL_PRESS 0u
#define PRECAP_LVL_RELEASE 1u

/* sequence flag word */
#define PRECAP_SKIP 0x200u		/* skips the record handoff, nothing else in frame done */
#define PRECAP_SKIP_ANY 0x4200u		/* frame done's record test */
#define PRECAP_NO_PAINT 0x100u		/* endPaintBlack returns at once */

/* Base sequence object */
#define PRECAP_O_C8 0xC8u		/* != 0: the record handoff may stop the record */
#define PRECAP_O_D4 0xD4u		/* 0: discard and record decrement +0x190 */
#define PRECAP_O_PEND 0x190u		/* u16 buffers allocated, not recorded or discarded */
#define PRECAP_O_ST 0x194u		/* take state bits */
#define PRECAP_ST_STOP 0x8000u		/* continuous stop sent (TAKEPIC_CONTI_STOP 0x607EB066) */
#define PRECAP_ST_RV 0x10000u		/* recview started (startRecView 0x607ECAF6) */
#define PRECAP_O_MGR 0x208u		/* buffer manager */
#define PRECAP_O_BUF 0x210u		/* newest buffer, read by the end-of-burst recview */
#define PRECAP_O_RECCTL 0x260u		/* RecordController, 0: the record handoff returns at once */
#define PRECAP_O_SEND 0x284u		/* side list object */
#define PRECAP_S_N 0xB8u		/* its u16 count */
#define PRECAP_S_SLOTS 9u

/* buffer manager and its buffers */
#define PRECAP_M_LIST1 0x118u		/* frames done and not recorded, oldest first */
#define PRECAP_B_NEXT1 0x28u
#define PRECAP_B_STATE 0x38u		/* & 0xF */
#define PRECAP_B_TAKEN 3u		/* in list 1 */
#define PRECAP_B_HID 0xCu		/* take handle id */
#define PRECAP_B_KIND 0x10u
#define PRECAP_B_REL 0x8u		/* picture released */

/* take handles and pools */
#define PRECAP_HT_SIZE 0x14u
#define PRECAP_HT_N 0x1Du
#define PRECAP_HT_BUSY 0x12u		/* 1: TAKE owns the handle */
#define PRECAP_POOL_FREE 0x14u
#define PRECAP_POOL_TOTAL 0x18u

/* TAKE states */
#define PRECAP_ST_IDLE 0u
#define PRECAP_ST_TRIG2WAIT 5u
#define PRECAP_ST_FCSTAKE 7u
#define PRECAP_ST_STANDBY 11u
#define PRECAP_ST_STLRDY1 12u
#define PRECAP_ST_STLRDY2 13u
#define PRECAP_ST_STLTAKE 14u
#define PRECAP_ST_STLEND2 19u
#define PRECAP_ST_HSTAKE1 24u
#define PRECAP_ST_HSWAIT 28u
#define PRECAP_ST_HSRDY 29u
#define PRECAP_ST_HSEND 30u
#define PRECAP_HK_STATE 0x40u		/* take_hist kind: state entered */

/* take context */
#define PRECAP_DRIVE_H 3u
#define PRECAP_SHOCK_SILENT 2u

/* settings */
#define PRECAP_PROP_SEQ 0x8391u
#define PRECAP_PROP_H 0x85B1u
#define PRECAP_PROP_SILENT 0xF101u
#define PRECAP_PROP_NR 0xF121u
#define PRECAP_PROP_TV 0xA02Au		/* s16: -0x8000 live bulb/time, -0x7FFF live composite */
#define PRECAP_TV_BULB 0x8000u
#define PRECAP_TV_COMPOSITE 0x8001u
#define PRECAP_SEQ_NONE 0u		/* seq_kind until the first take (.data1 initial value) */
#define PRECAP_SEQ_BASE 1u		/* seq_kind of the Base sequence */
#define PRECAP_GATE_KIND 0x4520u	/* gate result for seq_kind */
#define PRECAP_GATE_TV PRECAP_PROP_TV
#define PRECAP_GATE_MOVIE 1u		/* gate result in Video mode */

enum precap_mode { PRECAP_M_HOLD, PRECAP_M_COMMIT, PRECAP_M_CANCEL };

/* Wrapper call kinds: frame done held or dropped, frame done that commits, take fail. */
enum precap_kind { PRECAP_K_HOLD, PRECAP_K_COMMIT, PRECAP_K_FAIL };

/* Why a frame done passes to stock, PRECAP_GO if it does not. */
enum precap_why {
	PRECAP_GO, PRECAP_P_OFF, PRECAP_P_RING, PRECAP_P_AFTER, PRECAP_P_MODE, PRECAP_P_NR,
	PRECAP_P_SEQ, PRECAP_P_MGR, PRECAP_P_IDLE, PRECAP_P_FLAGS, PRECAP_P_REC, PRECAP_P_SIDE,
};

/* Why pre-capture switched itself off; the menu text shows the number, "(E19)" */
enum precap_fail {
	PRECAP_F_NONE,
	PRECAP_F_FLAGS,		/* 1 flag word changed */
	PRECAP_F_HEAD,		/* 2 list head changed */
	PRECAP_F_FREE,		/* 3 discard did not free */
	PRECAP_F_POOLS,		/* 4 pools not back after the burst */
	PRECAP_F_STALL,		/* 5 no free picture block for 2 s */
	PRECAP_F_STATE,		/* 6 take state outside the silent H path */
	PRECAP_F_HANDLE,	/* 7 take handle not freed */
	PRECAP_F_SLOT,		/* 8 table word changed by someone else, or restoring failed */
	PRECAP_F_SIDE,		/* 9 side list grew */
	PRECAP_F_WALK,		/* 10 list 1 malformed */
	PRECAP_F_BAD,		/* 11 list head without its handle or picture */
	PRECAP_F_DEEP,		/* 12 too many frames held */
	PRECAP_F_HELD,		/* 13 held frames left */
	PRECAP_F_USED,		/* 14 take handles not free after the burst */
	PRECAP_F_FLAG,		/* 15 shooting flag left at 1 */
	PRECAP_F_REC,		/* 16 recording the held frames */
	PRECAP_F_PEND,		/* 17 +0x190 not back to 0 */
	PRECAP_F_PASS,		/* 18 a stock pass with held frames */
	PRECAP_F_INSTALL,	/* 19 table words not stock, or replacing them failed */
	PRECAP_F_K_PRESS,	/* 20 the firmware refused our press */
	PRECAP_F_K_BEFORE,	/* 21 frames held before our press */
	PRECAP_F_K_TAKE1,	/* 22 no first take 1 s after our press */
	PRECAP_F_K_RELEASE,	/* 23 the firmware refused our release */
	PRECAP_F_K_SYNC,	/* 24 the key state does not follow the button */
	PRECAP_F_K_END,		/* 25 the take did not end 2 s after the stop */
	PRECAP_F_K_STATE,	/* 26 unexpected take state while our press is held */
	PRECAP_F_K_RING,	/* 27 key ring full */
	PRECAP_F_K_DRAIN,	/* 28 key ring not draining */
	PRECAP_F_TASK,		/* 29 the task did not start */
};

/* Outcome of the commit, or of one record in it. */
enum precap_cres {
	PRECAP_C_OK, PRECAP_C_REC, PRECAP_C_FLAGS, PRECAP_C_HEAD, PRECAP_C_BUSY, PRECAP_C_STAYED,
	PRECAP_C_STATE, PRECAP_C_PEND, PRECAP_C_ORDER
};

/* Drop outcome of one head. */
enum { PRECAP_D_OK, PRECAP_D_BUSY, PRECAP_D_BAD };

/* Key control: idle: waiting for a half press; wait: half down, waiting for AF ready; pass: the
   owner pressed the full press first, stock; run: our press held; stop: our release out or the
   burst stopped, waiting for the take to end; abort: release our press if it is still held. */
enum precap_cst { PRECAP_C_IDLE, PRECAP_C_WAIT, PRECAP_C_PASS, PRECAP_C_RUN, PRECAP_C_STOP,
		  PRECAP_C_ABORT };

/* One wrapper call, for its own checks. */
struct precap_call {
	uint32_t head;		/* list-1 head at entry */
	uint32_t cur;		/* frame done: the frame just done */
	uint32_t send;		/* side list object */
	uint32_t st;		/* sequence +0x194 at entry */
	uint32_t f0, f1;	/* flag word before / after the stock call */
	uint16_t s0, s1;	/* side list count before / after */
	uint8_t kind, why, fail, mode;
};

struct precap_keys {
	uint32_t shadow, snap, k0, wr, rd;
};

/* The current burst as TAKE's history shows it. */
struct precap_burst {
	bool on, ring, in_wait, wait_flag;
	uint32_t wait_t, holds0;
};

struct precap_ctl {
	enum precap_cst st;
	bool need_up, rdy, take1, rel_ours, real_down, sync;
	uint32_t st_t, rdy_t, inj_t, rel_t, kring_t, commits, tend0;
};

#define PRECAP_SLOTS 3u

struct precap_state {
	/* task -> wrappers: slots armed, our burst, real full press seen; NR prop */
	volatile bool armed, ring, commit;
	volatile uint32_t nr;
	/* wrappers -> task: first fail, frames held, ring mode, take end calls, calls in progress */
	volatile uint32_t fail, h, mode, tends, depth;
	/* this burst: frames left to the stock record, dropped, held frames recorded */
	volatile uint32_t kept, gone, committed;
	volatile uint32_t holds;	/* frames held since the start */
	/* any task -> task */
	volatile bool want;
	volatile uint32_t offs;		/* fovea_precap_enable(false) calls */
	/* task */
	int task;
	bool installed;
	volatile bool failed;
	uint32_t offs_seen;
	uint32_t ms, us, t_last;	/* own ms clock */
	uint32_t hrd;			/* take history read index */
	struct precap_keys k;
	struct precap_burst b;
	struct precap_ctl c;
	bool check;			/* the end check of the last pre-capture burst runs */
	uint32_t check_t;
	volatile uint32_t last_fail;	/* shown in the menu text */
	uint32_t current[PRECAP_SLOTS];	/* our entry while it is in the table word, else 0 */
	/* the sign: which image it has (GUI task), and the task's message about it */
	volatile uint32_t shown;
	volatile bool posted;
	uint32_t look_t, post_t;
};

extern struct precap_state precap;	/* zero-filled RAM next to the code, 0x100 bytes */
_Static_assert(sizeof(struct precap_state) <= 0x100, "patch.py keeps 0x100 bytes");

/* 1: feature_caduceus has the camera plan its photo memory for a look as for Natural. Looks sit in the ART places, and for those the
   camera sets 8 of its 12 raw picture blocks aside: four frames would then use up the rest and end the burst's requests, and
   everything held is dropped. Only bursts are taken with it, and those get no effect that needs the large block. */
extern volatile uint32_t precap_plan;

/* the live view information panel that has our sign, 0 = none (glue.s) */
extern volatile uint32_t pc_sign_panel;

/* called from glue.s */
unsigned int precap_frame_done(void *seq);
void precap_take_fail(void *seq);
void precap_take_end(void *seq);
void precap_main(void);
void pc_toggle(void);
uint32_t pc_sign(char *text, uint32_t item);

/* the compiler clears structures with it */
void *memset(void *to, int value, unsigned int n);
void *memset(void *to, int value, unsigned int n)
{
	for (uint8_t *p = to; n; n--)
		*p++ = (uint8_t)value;
	return to;
}

/* The table words of the Base sequence that are replaced while the option is on */
static const struct {
	uint32_t address, expected;
	const uint8_t *ours;
} precap_slots[PRECAP_SLOTS] = {
	{ 0x60B4A720u, 0x607E1CB0u, seq_frame_done_cb },
	{ 0x60B4A74Cu, 0x607E2083u, seq_take_fail_cb },
	{ 0x60B4AA90u, 0x607E646Cu, seq_take_end_cb },
};

static const uint32_t precap_pools[] = { FW_POOL_PRIM, FW_POOL_THUM, FW_POOL_EXIF };

#define PRECAP_POOLS (sizeof(precap_pools) / sizeof(precap_pools[0]))

/* Settings props of the gate: element 0 must equal (ne 0) or differ from (ne 1) v. */
static const struct {
	uint16_t prop;
	uint8_t ne, v;
} precap_gate_props[] = {
	{ PRECAP_PROP_SEQ, 0, 1 },	/* sequential */
	{ PRECAP_PROP_H, 0, 2 },	/* H */
	{ PRECAP_PROP_SILENT, 0, 1 },	/* silent */
	{ 0x83A1, 0, 0 },		/* flash off (else drive L) */
	{ PRECAP_PROP_NR, 0, 0 },	/* long-exposure NR off: on or Auto triple PRIM per handle */
	{ 0xC021, 1, 2 },		/* no C-AF or C-AF+TR */
	{ 0x85F1, 0, 0 },		/* no AE / HDR bracketing */
	{ 0x96C1, 0, 0 },		/* no flash bracketing */
	{ 0x96E2, 0, 0 },		/* no focus bracketing */
	{ 0xDE11, 0, 0 },		/* no interval */
	{ 0xE951, 0, 0 },		/* the 12-block PRIM pool */
	{ 0xC222, 1, 2 },		/* not handle alloc mode 1 (other pools) */
};

#define PRECAP_GATE_PROPS (sizeof(precap_gate_props) / sizeof(precap_gate_props[0]))
#define PRECAP_SELECTED 3u		/* the first three: silent sequential H selected */

/* --- reads --- */

/* Element 0 of a property, read as the firmware's getter does; ~0 when not registered. */
static uint32_t precap_prop(unsigned int id)
{
	uint32_t p = fbody_prop_obj(id);

	if ((id & 7u) == 4u)
		return fovea_dram_ptr(p, 4) ? fovea_rd32(p) : ~0u;
	if ((id & 7u) == 2u)
		return fovea_dram_ptr(p, 2) ? fovea_rd16(p) : ~0u;
	return fovea_dram_ptr(p, 1) ? fovea_rd8(p) : ~0u;
}

/* The first n gate props; 0 if they hold, else the prop that does not. */
static uint32_t precap_gate_n(unsigned int n)
{
	for (unsigned int i = 0; i < n; i++) {
		uint32_t v = precap_prop(precap_gate_props[i].prop);

		if (v == ~0u || (v == precap_gate_props[i].v) == precap_gate_props[i].ne)
			return precap_gate_props[i].prop;
	}
	return 0;
}

/* The settings gate: 0 if pre-capture may run, else the prop (or PRECAP_GATE_KIND) that fails. */
static uint32_t precap_gate(void)
{
	uint32_t g = precap_gate_n(PRECAP_GATE_PROPS), tv, kind;

	if (g)
		return g;
	/* not in fovea: Video mode, where "Shutter in Video" makes a full press record */
	tv = fovea_rd32(FW_TAKE_FOCUS_PTR);
	if (!fovea_dram_ptr(tv, 1) || fovea_rd8(tv + 8u))
		return PRECAP_GATE_MOVIE;
	tv = precap_prop(PRECAP_PROP_TV);
	if (tv == ~0u || tv == PRECAP_TV_BULB || tv == PRECAP_TV_COMPOSITE)
		return PRECAP_GATE_TV;
	kind = fovea_rd16(FW_SEQ_KIND);
	if (kind != PRECAP_SEQ_NONE && kind != PRECAP_SEQ_BASE)
		return PRECAP_GATE_KIND;
	return 0;
}

static uint32_t precap_ht(uint32_t id)
{
	return FW_TAKE_HANDLES + PRECAP_HT_SIZE * id;
}

static bool precap_pools_full(void)
{
	for (unsigned int i = 0; i < PRECAP_POOLS; i++)
		if (fovea_rd16(precap_pools[i] + PRECAP_POOL_FREE) !=
		    fovea_rd16(precap_pools[i] + PRECAP_POOL_TOTAL))
			return false;
	return true;
}

static uint32_t precap_handles_used(void)
{
	uint32_t n = 0;

	for (uint32_t i = 0; i < PRECAP_HT_N; i++)
		n += fovea_rd16(precap_ht(i)) != 0;
	return n;
}

static void precap_keys_read(struct precap_keys *k)
{
	*k = (struct precap_keys){
		.shadow = fovea_rd16(FW_KEY_SHADOW1),
		.snap = fovea_rd16(FW_KEY_STATE1),
		.k0 = fovea_rd8(FW_KEY_STATE0),
		.wr = fovea_rd32(FW_KEY_RING_WR),
		.rd = fovea_rd32(FW_KEY_RING_RD),
	};
}

static uint32_t precap_kring_n(const struct precap_keys *k)
{
	uint32_t d = k->wr >= k->rd ? k->wr - k->rd : k->wr + PRECAP_KRING_BYTES - k->rd;

	return d / PRECAP_KRING_REC;
}

static bool precap_real_full(void)
{
	return !(precap.k.shadow & PRECAP_TRG2);
}

static bool precap_snap_full(void)
{
	return !(precap.k.snap & PRECAP_TRG2);
}

static bool precap_half_down(void)
{
	return !(precap.k.k0 & PRECAP_TRG1);
}

/* --- wrappers: HIGHLEVEL_MAIN, no blocking call --- */

static void precap_disarm(uint32_t fail)
{
	precap.armed = false;
	if (!precap.fail)
		precap.fail = fail;
}

/* Stores the flag word with our bit set or cleared; returns the word before. */
static uint32_t precap_flags_swap(bool set)
{
	volatile uint32_t *w = (volatile uint32_t *)FW_SEQ_FLAGS;
	uint32_t psw = fw_psw_get(), v;

	fw_irq_disable_all();
	v = *w;
	*w = set ? v | PRECAP_SKIP : v & ~PRECAP_SKIP;
	fw_irq_mask_restore(psw);
	return v;
}

static bool precap_seq_ok(uint32_t s)
{
	return fovea_dram_ptr(s, 4) && s == fovea_rd32(FW_SEQ_BASE) &&
	       fovea_rd32(s) == FW_SEQ_BASE_VTABLE;
}

static bool precap_buf_ok(uint32_t b)
{
	return fovea_dram_ptr(b, 4) &&
	       (fovea_rd32(b + PRECAP_B_STATE) & 0xFu) == PRECAP_B_TAKEN;
}

/* Entry n - 1 of list 1 when the first n entries are buffers in state 3, else 0. */
static uint32_t precap_walk(uint32_t mgr, uint32_t n)
{
	uint32_t b = fovea_rd32(mgr + PRECAP_M_LIST1), last = 0;

	for (uint32_t i = 0; i < n; i++) {
		if (!precap_buf_ok(b))
			return 0;
		last = b;
		b = fovea_rd32(b + PRECAP_B_NEXT1);
	}
	return last;
}

/* Take handle id of a list-1 head in state 3 that still holds its picture and handle, else 0. */
static uint32_t precap_head_id(uint32_t buf)
{
	uint32_t id;

	if (!precap_buf_ok(buf))
		return 0;
	id = fovea_rd32(buf + PRECAP_B_HID);
	if (id - 1u >= PRECAP_HT_N - 1u || fovea_rd8(buf + PRECAP_B_KIND) ||
	    fovea_rd32(buf + PRECAP_B_REL) || !fovea_rd16(precap_ht(id)))
		return 0;
	return id;
}

/* Frees the list-1 head if TAKE has released its take handle. */
static uint32_t precap_drop(uint32_t s, uint32_t mgr, struct precap_call *c)
{
	uint32_t buf = fovea_rd32(mgr + PRECAP_M_LIST1), id, x;

	id = precap_head_id(buf);
	if (!id)
		return PRECAP_D_BAD;
	x = fovea_rd16(precap_ht(id) + PRECAP_HT_BUSY);
	if (x == 1u)
		return PRECAP_D_BUSY;
	if (x)
		return PRECAP_D_BAD;
	fw_seq_discard_frame((void *)s, fovea_rd32(s + PRECAP_O_D4) == 0, 0);
	if (fovea_rd32(mgr + PRECAP_M_LIST1) == buf) {
		c->fail = PRECAP_F_FREE;
		return PRECAP_D_BAD;
	}
	precap.h--;
	precap.gone++;
	/* as the stock no-record branch without recview (0x607EAEDE) */
	*(volatile uint32_t *)(s + PRECAP_O_BUF) = 0;
	if (fovea_rd16(precap_ht(id))) {
		c->fail = PRECAP_F_HANDLE;
		return PRECAP_D_BAD;
	}
	return PRECAP_D_OK;
}

/* Drops heads until at most target frames are held; a busy head waits for a later call. */
static void precap_trim(uint32_t s, uint32_t mgr, uint32_t target, struct precap_call *c)
{
	while (precap.h > target) {
		uint32_t k = precap_drop(s, mgr, c);

		if (k == PRECAP_D_OK)
			continue;
		if (k == PRECAP_D_BUSY)
			return;
		if (!c->fail)
			c->fail = PRECAP_F_BAD;
		return;
	}
}

/* Drops every held frame before a stock call, so that the stock method sees the list as in a
   stock burst. */
static void precap_flush(uint32_t s, struct precap_call *c)
{
	uint32_t mgr;

	if (!precap.h || !precap_seq_ok(s))
		return;
	mgr = fovea_rd32(s + PRECAP_O_MGR);
	if (!fovea_dram_ptr(mgr, 4) || !precap_walk(mgr, precap.h)) {
		c->fail = PRECAP_F_WALK;
		return;
	}
	precap_trim(s, mgr, 0, c);
	if (precap.h && !c->fail)
		c->fail = PRECAP_F_HELD;
}

/* The ring mode for one frame-done call of our burst: the first frame done after the commit
   flag commits, one with the stop bit before it cancels; both are final. */
static uint32_t precap_mode_next(struct precap_call *c)
{
	if (precap.mode == PRECAP_M_COMMIT || precap.mode == PRECAP_M_CANCEL)
		return precap.mode;
	if (precap.commit) {
		c->kind = PRECAP_K_COMMIT;
		return PRECAP_M_COMMIT;
	}
	return c->st & PRECAP_ST_STOP ? PRECAP_M_CANCEL : PRECAP_M_HOLD;
}

/* The arm decision for one frame-done call. */
static uint32_t precap_check(uint32_t s, struct precap_call *c)
{
	uint32_t send;

	if (!precap.armed)
		return PRECAP_P_OFF;
	if (!precap.ring)
		return PRECAP_P_RING;
	if (c->mode == PRECAP_M_COMMIT && c->kind != PRECAP_K_COMMIT)
		return PRECAP_P_AFTER;
	if (fovea_rd8(FW_TAKE_DRIVE) != PRECAP_DRIVE_H ||
	    fovea_rd8(FW_TAKE_SHOCK) != PRECAP_SHOCK_SILENT)
		return PRECAP_P_MODE;
	if (precap.nr != 0)
		return PRECAP_P_NR;
	if (!precap_seq_ok(s))
		return PRECAP_P_SEQ;
	if (!fovea_dram_ptr(fovea_rd32(s + PRECAP_O_MGR), 4))
		return PRECAP_P_MGR;
	if (c->kind == PRECAP_K_COMMIT)
		return PRECAP_GO;
	if (!fovea_rd16(FW_SEQ_INFLIGHT))
		return PRECAP_P_IDLE;
	if (fovea_rd32(FW_SEQ_FLAGS) & PRECAP_SKIP_ANY)
		return PRECAP_P_FLAGS;
	if (!fovea_rd32(s + PRECAP_O_RECCTL) || fovea_rd32(s + PRECAP_O_C8))
		return PRECAP_P_REC;
	send = fovea_rd32(s + PRECAP_O_SEND);
	c->send = send;
	if (!send)
		return PRECAP_GO;
	if (!fovea_dram_ptr(send, 4))
		return PRECAP_P_SIDE;
	c->s0 = fovea_rd16(send + PRECAP_S_N);
	if (c->s0 >= PRECAP_S_SLOTS)
		return PRECAP_P_SIDE;
	return PRECAP_GO;
}

static void precap_call_done(const struct precap_call *c)
{
	if (c->fail)
		precap_disarm(c->fail);
}

/* Records the list-1 head, a held frame, with the stock handoff. A head that left list 1 is no
   longer held, whatever the other checks say. */
static uint32_t precap_record(uint32_t s, uint32_t mgr)
{
	uint32_t buf = fovea_rd32(mgr + PRECAP_M_LIST1), id = precap_head_id(buf);
	uint32_t p0, p1, state, next, res = PRECAP_C_OK;

	if (!id)
		return PRECAP_C_HEAD;
	if (fovea_rd16(precap_ht(id) + PRECAP_HT_BUSY))
		return PRECAP_C_BUSY;
	p0 = fovea_rd16(s + PRECAP_O_PEND);
	fw_seq_record_frame((void *)s);
	p1 = fovea_rd16(s + PRECAP_O_PEND);
	state = fovea_rd32(buf + PRECAP_B_STATE) & 0xFu;
	next = fovea_rd32(mgr + PRECAP_M_LIST1);
	if (next == buf)
		res = PRECAP_C_STAYED;
	else if (state == PRECAP_B_TAKEN)
		res = PRECAP_C_STATE;
	else if (p1 + 1u != p0)
		res = PRECAP_C_PEND;
	if (next != buf)
		precap.h--;
	if (res == PRECAP_C_OK)
		precap.committed++;
	return res;
}

/* Records every held frame, oldest first; the frame just done must then be the head. */
static uint32_t precap_commit(uint32_t s, uint32_t mgr, const struct precap_call *c)
{
	if (!precap.h)
		return PRECAP_C_OK;
	if (!fovea_rd32(s + PRECAP_O_RECCTL) || fovea_rd32(s + PRECAP_O_C8))
		return PRECAP_C_REC;
	if (fovea_rd32(FW_SEQ_FLAGS) & PRECAP_SKIP_ANY)
		return PRECAP_C_FLAGS;
	while (precap.h) {
		uint32_t k = precap_record(s, mgr);

		if (k != PRECAP_C_OK)
			return k;
	}
	if (fovea_rd32(mgr + PRECAP_M_LIST1) != c->cur)
		return PRECAP_C_ORDER;
	return PRECAP_C_OK;
}

/* The first frame done after the commit flag records the held frames; the stock method then
   records the frame just done, now the list-1 head. A failed commit drops what is still held. */
static unsigned int precap_commit_call(void *seq, uint32_t mgr, struct precap_call *c)
{
	unsigned int r;

	precap.mode = PRECAP_M_COMMIT;
	if (precap_commit((uint32_t)seq, mgr, c) != PRECAP_C_OK) {
		c->fail = PRECAP_F_REC;
		precap_trim((uint32_t)seq, mgr, 0, c);
	}
	if (precap.h && !c->fail)
		c->fail = PRECAP_F_HELD;
	precap.kept++;
	r = fw_orig_seq_frame_done(seq);
	precap_call_done(c);
	return r;
}

/* A stock call. Frames still held (disarmed, or an unexpected pass) are dropped first. */
static unsigned int precap_pass(void *seq, struct precap_call *c)
{
	unsigned int r;

	if (precap.h) {
		precap_flush((uint32_t)seq, c);
		if (!c->fail && c->why != PRECAP_P_OFF)
			c->fail = PRECAP_F_PASS;
	}
	precap.kept++;
	r = fw_orig_seq_frame_done(seq);
	precap_call_done(c);
	return r;
}

static unsigned int precap_frame_done_cpu0(void *seq)
{
	uint32_t s = (uint32_t)seq, mgr = 0, target, inflight;
	struct precap_call c = { .kind = PRECAP_K_HOLD };
	unsigned int r;

	if (fovea_dram_ptr(s, 4))
		c.st = fovea_rd32(s + PRECAP_O_ST);
	c.mode = (uint8_t)precap_mode_next(&c);
	c.why = (uint8_t)precap_check(s, &c);
	if (c.why == PRECAP_GO) {
		mgr = fovea_rd32(s + PRECAP_O_MGR);
		c.head = fovea_rd32(mgr + PRECAP_M_LIST1);
		c.cur = precap_walk(mgr, precap.h + 1u);
		if (!c.cur) {
			c.fail = PRECAP_F_WALK;
			c.why = PRECAP_P_MGR;
		}
	}
	if (c.why != PRECAP_GO)
		return precap_pass(seq, &c);
	if (c.kind == PRECAP_K_COMMIT)
		return precap_commit_call(seq, mgr, &c);
	precap.mode = c.mode;
	c.f0 = precap_flags_swap(true);
	r = fw_orig_seq_frame_done(seq);
	c.f1 = precap_flags_swap(false);
	if (c.send)
		c.s1 = fovea_rd16(c.send + PRECAP_S_N);
	if (c.f1 != (c.f0 | PRECAP_SKIP))
		c.fail = PRECAP_F_FLAGS;
	else if (fovea_rd32(s + PRECAP_O_SEND) != c.send || c.s1 != c.s0)
		c.fail = PRECAP_F_SIDE;
	if (fovea_rd32(mgr + PRECAP_M_LIST1) != c.head) {
		c.fail = PRECAP_F_HEAD;
		precap_call_done(&c);
		return r;
	}
	precap.h++;
	precap.holds++;
	/* no request left: nothing will end this burst through the ring */
	inflight = fovea_rd16(FW_SEQ_INFLIGHT);
	target = !inflight || c.mode == PRECAP_M_CANCEL ? 0 : PRECAP_N;
	/* not in fovea: the last request is out and the camera has no memory for another one, which it would ask for next. The oldest
	   frame makes room; without that all of them would go with the last request */
	if (target && inflight == 1u && precap.h <= target && !fw_take_free())
		target = precap.h - 1u;
	precap_trim(s, mgr, target, &c);
	if (!c.fail && precap.h > PRECAP_DEEP)
		c.fail = PRECAP_F_DEEP;
	if (!c.fail && !target && precap.h && (!inflight || c.mode == PRECAP_M_CANCEL))
		c.fail = PRECAP_F_HELD;
	precap_call_done(&c);
	return r;
}

unsigned int precap_frame_done(void *seq)
{
	unsigned int r;

	if (FOVEA_CORE_ID() != 0)
		return fw_orig_seq_frame_done(seq);
	precap.depth++;
	r = precap_frame_done_cpu0(seq);
	precap.depth--;
	return r;
}

/* Take fail: drop every held frame first, so the stock body discards the failed request. */
void precap_take_fail(void *seq)
{
	struct precap_call c = { .kind = PRECAP_K_FAIL };

	if (FOVEA_CORE_ID() != 0) {
		fw_orig_seq_take_fail(seq);
		return;
	}
	precap.depth++;
	precap_flush((uint32_t)seq, &c);
	fw_orig_seq_take_fail(seq);
	precap_call_done(&c);
	precap.depth--;
}

/* Whether a burst end without a file still needs endPaintBlack (read after the stock end proc). */
static bool precap_paint_needed(uint32_t s, uint32_t sh)
{
	return precap_seq_ok(s) && !precap.kept && !precap.committed && precap.gone && !precap.h &&
	       sh == 1u && !(fovea_rd32(s + PRECAP_O_ST) & PRECAP_ST_RV) &&
	       !(fovea_rd32(FW_SEQ_FLAGS) & PRECAP_NO_PAINT);
}

/* Take end proc: in a burst that recorded nothing no recview starts to clear the shooting flag,
   so endPaintBlack follows the stock body. The last wrapper call of a burst. */
void precap_take_end(void *seq)
{
	if (FOVEA_CORE_ID() != 0) {
		fw_orig_seq_take_end(seq);
		return;
	}
	precap.depth++;
	fw_orig_seq_take_end(seq);
	if (precap_paint_needed((uint32_t)seq, fovea_rd32(FW_SHOOTING))) {
		fw_seq_end_paint_black(seq);
	}
	precap.tends++;
	precap.depth--;
}

/* --- task: fail-safe --- */

static void precap_enter(enum precap_cst cst, uint32_t t);

/* Every fail-safe ends here: the wrappers disarm, the key control releases our press, the slots
   go back once nothing is in flight and nothing is injected until the option is cycled. */
static void precap_failsafe(uint32_t fail)
{
	struct precap_state *st = &precap;

	precap_disarm(fail);
	if (st->failed)
		return;
	st->failed = true;
	st->last_fail = fail;
	if (st->c.st == PRECAP_C_RUN || st->c.st == PRECAP_C_WAIT)
		precap_enter(PRECAP_C_ABORT, st->ms);
}

/* --- task: bursts --- */

static void precap_burst_start(void)
{
	struct precap_state *st = &precap;
	struct precap_burst *b = &st->b;

	*b = (struct precap_burst){
		.on = true, .ring = st->ring, .holds0 = st->holds,
	};
	if (!b->ring)
		st->kept = st->gone = st->committed = 0;
}

static void precap_burst_end(uint32_t t)
{
	struct precap_state *st = &precap;
	struct precap_burst *b = &st->b;

	b->on = false;
	if (!b->ring)
		return;
	st->check = true;
	st->check_t = t;
}

/* A take state outside the silent H path while frames are held trips the fail-safe. */
static bool precap_state_ok(uint32_t s)
{
	switch (s) {
	case 12: case 13: case 14:		/* StlRdy1, StlRdy2, StlTake */
	case 18: case 19:			/* StlEnd1, StlEnd2 */
	/* HsContTake1..4, Wait, Rdy, End. Not in fovea: 25, HsContTake2, where the camera waits when H fps is 5 */
	case 24: case 25: case 26: case 27: case 28: case 29: case 30:
		return true;
	default:
		return s < PRECAP_ST_STLRDY1;
	}
}

static bool precap_holding(void)
{
	return precap.b.on && precap.holds != precap.b.holds0;
}

static void precap_stall_check(uint32_t t)
{
	struct precap_burst *b = &precap.b;

	if (!b->on || !b->in_wait || b->wait_flag || t - b->wait_t < PRECAP_STALL_MS)
		return;
	if (fovea_rd16(FW_POOL_PRIM + PRECAP_POOL_FREE) || !precap_holding())
		return;
	b->wait_flag = true;
	precap_failsafe(PRECAP_F_STALL);
}

/* After a pre-capture burst nothing may be held and the pools, handles, +0x190 and the shooting
   flag must be back: PRECAP_BACK_COMMIT_MS after a commit (developments), PRECAP_BACK_CANCEL_MS
   after a cancel. A burst that starts before carries the check to its own end. */
static void precap_back_check(uint32_t t)
{
	struct precap_state *st = &precap;
	uint32_t s = fovea_rd32(FW_SEQ_BASE), sh = fovea_rd32(FW_SHOOTING), pend = ~0u, used;
	uint32_t wait = st->mode == PRECAP_M_CANCEL ? PRECAP_BACK_CANCEL_MS : PRECAP_BACK_COMMIT_MS;

	if (!st->check || st->b.on)
		return;
	if (precap_seq_ok(s))
		pend = fovea_rd16(s + PRECAP_O_PEND);
	used = precap_handles_used();
	if (precap_pools_full() && !used && !st->h && !sh && !pend) {
		st->check = false;
		return;
	}
	if (t - st->check_t < wait)
		return;
	st->check = false;
	if (st->h)
		precap_failsafe(PRECAP_F_HELD);
	else if (used)
		precap_failsafe(PRECAP_F_USED);
	else if (!precap_pools_full())
		precap_failsafe(PRECAP_F_POOLS);
	else if (sh)
		precap_failsafe(PRECAP_F_FLAG);
	else
		precap_failsafe(PRECAP_F_PEND);
}

/* --- task: key control --- */

static void precap_enter(enum precap_cst cst, uint32_t t)
{
	struct precap_state *st = &precap;

	st->c.st = cst;
	st->c.st_t = t;
	if (cst != PRECAP_C_IDLE)
		return;
	st->c.need_up = true;
	st->ring = false;
	st->commit = false;
}

/* Our burst: a fresh ring for the wrappers. Set before the injection, so that no frame done of
   the burst can miss it. The last burst's summary and end checks read the counters reset here. */
static void precap_ring_start(void)
{
	struct precap_state *st = &precap;

	st->mode = PRECAP_M_HOLD;
	st->kept = st->gone = st->committed = 0;
	st->commit = false;
	st->c.tend0 = st->tends;
	st->ring = true;
}

/* The only key write: one shutter full press level into the UI_IN key ring. Refused unless
   UI_IN is idle (ring empty, so the snapshot it copies is current), the snapshot agrees with the
   producer shadow on every other kind-1 bit and the full press bits fit: press with real and
   snapshot up, release with real up and snapshot down (never while the real press is down).
   0 queued, < 0 refused, > 0 the firmware refused. */
static int precap_inject(uint32_t level)
{
	struct precap_keys k;
	uint32_t fit;

	precap_keys_read(&k);
	fit = level == PRECAP_LVL_PRESS ? k.shadow & k.snap : k.shadow & ~k.snap;
	if (k.wr != k.rd || ((k.shadow ^ k.snap) & ~PRECAP_TRG2) || !(fit & PRECAP_TRG2))
		return -1;
	return fw_ui_key_inject_level(PRECAP_KEY_FULL, level) ? 1 : 0;
}

/* Release our press; the snapshot must then follow the shadow within PRECAP_SYNC_MS. */
static int precap_release(uint32_t t)
{
	struct precap_state *st = &precap;
	int r = precap_inject(PRECAP_LVL_RELEASE);

	if (r)
		return r;
	st->c.rel_ours = true;
	st->c.rel_t = t;
	st->c.sync = true;
	return 0;
}

static void precap_sync_check(uint32_t t)
{
	struct precap_state *st = &precap;

	if (!st->c.sync)
		return;
	if (st->k.snap == st->k.shadow) {
		st->c.sync = false;
		return;
	}
	if (t - st->c.rel_t <= PRECAP_SYNC_MS)
		return;
	st->c.sync = false;
	precap_failsafe(PRECAP_F_K_SYNC);
}

/* Slots in, wrappers armed, no fail-safe and the option on. */
static bool precap_ready(void)
{
	return precap.installed && precap.armed && !precap.failed && precap.want;
}

static void precap_idle(uint32_t t)
{
	struct precap_state *st = &precap;
	uint32_t g;

	if (st->c.need_up) {
		if (!precap_half_down() && !precap_real_full())
			st->c.need_up = false;
		return;
	}
	if (!precap_half_down() || precap_real_full() || precap_snap_full())
		return;
	g = precap_gate();
	if (!precap_ready() || g) {
		st->c.need_up = true;
		return;
	}
	st->c.take1 = st->c.rel_ours = false;
	st->c.commits = 0;
	precap_enter(PRECAP_C_WAIT, t);
}

static void precap_wait(uint32_t t)
{
	struct precap_state *st = &precap;
	uint32_t g;
	int r;

	if (!precap_half_down()) {
		precap_enter(PRECAP_C_IDLE, t);
		return;
	}
	if (precap_real_full()) {
		precap_enter(PRECAP_C_PASS, t);
		return;
	}
	g = precap_gate();
	if (!precap_ready() || g) {
		precap_enter(PRECAP_C_IDLE, t);
		return;
	}
	if (!st->c.rdy || t - st->c.rdy_t < PRECAP_READY_MS ||
	    fovea_rd16(FW_TAKE_STATE) != PRECAP_ST_TRIG2WAIT)
		return;
	if (st->h) {
		precap_failsafe(PRECAP_F_K_BEFORE);
		return;
	}
	precap_ring_start();
	r = precap_inject(PRECAP_LVL_PRESS);
	if (r) {
		st->ring = false;
		if (r > 0)
			precap_failsafe(PRECAP_F_K_PRESS);
		return;
	}
	st->c.inj_t = t;
	st->c.kring_t = t;
	st->c.real_down = false;
	precap_enter(PRECAP_C_RUN, t);
}

static void precap_pass_st(uint32_t t)
{
	if (!precap_half_down() && !precap_real_full())
		precap_enter(PRECAP_C_IDLE, t);
}

/* The commit flag for the wrapper, unless the burst was already stopped (OK, Fn1, a tilt):
   that burst is a cancel. */
static void precap_commit_set(void)
{
	uint32_t s = fovea_rd32(FW_SEQ_BASE);
	uint32_t bits = precap_seq_ok(s) ? fovea_rd32(s + PRECAP_O_ST) : 0;

	if (!(bits & PRECAP_ST_STOP))
		precap.commit = true;
}

/* A real full press while ours is held is a commit; it posts no event. */
static void precap_commits(void)
{
	struct precap_state *st = &precap;
	bool real = precap_real_full();

	if (st->c.st != PRECAP_C_RUN || real == st->c.real_down)
		return;
	st->c.real_down = real;
	if (!real)
		return;
	st->c.commits++;
	if (st->c.commits == 1u && st->ring)
		precap_commit_set();
}

static void precap_run(uint32_t t)
{
	struct precap_state *st = &precap;
	int r;

	if (!st->c.take1 && t - st->c.inj_t > PRECAP_TAKE1_MS) {
		precap_failsafe(PRECAP_F_K_TAKE1);
		return;
	}
	if (precap_half_down() || precap_real_full())
		return;
	if (!precap_snap_full()) {
		precap_enter(PRECAP_C_STOP, t);
		return;
	}
	r = precap_release(t);
	if (r > 0)
		precap_failsafe(PRECAP_F_K_RELEASE);
	else if (!r)
		precap_enter(PRECAP_C_STOP, t);
}

/* Our press, if still held, goes once the real press is up and UI_IN is idle; while the real
   press is down its stock release ends the burst. */
static void precap_abort(uint32_t t)
{
	struct precap_state *st = &precap;

	if (!precap_snap_full() || st->c.rel_ours) {
		precap_enter(PRECAP_C_STOP, t);
		return;
	}
	if (precap_real_full()) {
		st->c.st_t = t;
		return;
	}
	if (!precap_release(t)) {
		precap_enter(PRECAP_C_STOP, t);
		return;
	}
	if (t - st->c.st_t <= PRECAP_END_MS)
		return;
	precap_enter(PRECAP_C_IDLE, t);
}

/* The ring flags stay until the take end call of the burst (the wrappers' last call), so that a
   late frame done after the stop still sees them. */
static void precap_stop(uint32_t t)
{
	struct precap_state *st = &precap;
	bool over = !st->b.on && fovea_rd16(FW_TAKE_STATE) < PRECAP_ST_STLRDY1;
	bool tend = !st->ring || !st->installed || st->tends != st->c.tend0;

	if (over && tend) {
		precap_enter(PRECAP_C_IDLE, t);
		return;
	}
	if (t - st->c.st_t <= PRECAP_END_MS)
		return;
	if (over) {
		precap_enter(PRECAP_C_IDLE, t);
		return;
	}
	precap_failsafe(PRECAP_F_K_END);
	precap_enter(PRECAP_C_IDLE, t);
}

/* Key ring full or a record pending for PRECAP_KRING_MS while our press is held. */
static void precap_kring_check(uint32_t t)
{
	struct precap_state *st = &precap;
	uint32_t n = precap_kring_n(&st->k);

	if (!n) {
		st->c.kring_t = t;
		return;
	}
	if (n >= PRECAP_KRING_FULL)
		precap_failsafe(PRECAP_F_K_RING);
	else if (t - st->c.kring_t > PRECAP_KRING_MS)
		precap_failsafe(PRECAP_F_K_DRAIN);
}

static void precap_ctl(uint32_t t)
{
	precap_sync_check(t);
	if (precap.c.st == PRECAP_C_RUN)
		precap_kring_check(t);
	switch (precap.c.st) {
	case PRECAP_C_IDLE:
		precap_idle(t);
		break;
	case PRECAP_C_WAIT:
		precap_wait(t);
		break;
	case PRECAP_C_PASS:
		precap_pass_st(t);
		break;
	case PRECAP_C_RUN:
		precap_run(t);
		break;
	case PRECAP_C_ABORT:
		precap_abort(t);
		break;
	case PRECAP_C_STOP:
		precap_stop(t);
		break;
	}
}

/* Take states while our press is held, HsContEnd apart. */
static bool precap_run_state(uint32_t s)
{
	return s == PRECAP_ST_TRIG2WAIT || s == PRECAP_ST_FCSTAKE || s == PRECAP_ST_STANDBY ||
	       s == PRECAP_ST_STLRDY1 || s == PRECAP_ST_STLRDY2 ||
	       (s >= PRECAP_ST_HSTAKE1 && s <= PRECAP_ST_HSRDY);
}

static void precap_ctl_state(uint32_t s, uint32_t t)
{
	struct precap_state *st = &precap;

	st->c.rdy = s == PRECAP_ST_TRIG2WAIT;
	if (st->c.rdy)
		st->c.rdy_t = t;
	if (st->c.st != PRECAP_C_RUN)
		return;
	if (s == PRECAP_ST_HSTAKE1)
		st->c.take1 = true;
	if (s == PRECAP_ST_HSEND) {
		if (st->c.commits && !precap_real_full()) {
			precap_enter(PRECAP_C_STOP, t);
			return;
		}
		/* OK, Fn1 or a tilt: the producer resend posts the full release; a cancel */
		st->c.rel_t = t;
		st->c.sync = true;
		precap_enter(PRECAP_C_ABORT, t);
		return;
	}
	if (!precap_run_state(s))
		precap_failsafe(PRECAP_F_K_STATE);
}

static void precap_state_entered(uint32_t s, uint32_t t)
{
	struct precap_burst *b = &precap.b;

	b->in_wait = false;
	if (precap_holding() && !precap_state_ok(s))
		precap_failsafe(PRECAP_F_STATE);
	if (s == PRECAP_ST_HSWAIT && b->on) {
		b->in_wait = true;
		b->wait_flag = false;
		b->wait_t = t;
	}
	if (s == PRECAP_ST_STLTAKE || s == PRECAP_ST_HSTAKE1) {
		if (!b->on)
			precap_burst_start();
	}
	if ((s == PRECAP_ST_STLEND2 || s < PRECAP_ST_STLRDY1) && b->on)
		precap_burst_end(t);
	precap_ctl_state(s, t);
}

/* --- task: pollers --- */

/* Read twice: a set that changed between the reads is taken on a later poll. */
static void precap_keys_poll(void)
{
	struct precap_keys k, k2;

	precap_keys_read(&k);
	precap_keys_read(&k2);
	if (k.shadow == k2.shadow && k.snap == k2.snap && k.k0 == k2.k0 && k.wr == k2.wr && k.rd == k2.rd)
		precap.k = k;
}

/* The state entries of TAKE's history ring since the last poll. */
static void precap_hist(uint32_t t)
{
	struct precap_state *st = &precap;
	uint32_t w = fovea_rd16(FW_TAKE_HIST_WR) & 0xFFu, o = fovea_rd16(FW_TAKE_HIST_OLD) & 0xFFu;
	uint32_t n = (w - st->hrd) & 0xFFu, valid = (w - o) & 0xFFu;

	if (n > valid) {
		st->hrd = o;
		n = valid;
	}
	for (; n; n--, st->hrd = (st->hrd + 1u) & 0xFFu) {
		if (fovea_rd8(FW_TAKE_HIST + 2u * st->hrd) == PRECAP_HK_STATE)
			precap_state_entered(fovea_rd8(FW_TAKE_HIST + 2u * st->hrd + 1u), t);
	}
}

/* A wrapper's fail reaches the task here. */
static void precap_fail_poll(void)
{
	if (precap.fail && !precap.failed)
		precap_failsafe(precap.fail);
}

/* The slot words while installed: anything but our stub is a fail-safe. */
static void precap_slot_watch(void)
{
	if (!precap.installed)
		return;
	for (unsigned int i = 0; i < PRECAP_SLOTS; i++) {
		uint32_t w = fovea_rd32(precap_slots[i].address);

		if (!precap.current[i] || w == precap.current[i])
			continue;
		precap_failsafe(PRECAP_F_SLOT);
		if (w == precap_slots[i].expected)
			precap.current[i] = 0;
	}
}

/* --- task: install / restore --- */

/* A plain store with interrupts off; the cache is written back before and after, so the word in memory changes too (fovea's
   sdk/lib/slots.c). 0 = done */
static int precap_slot_swap(unsigned int i, uint32_t from, uint32_t to)
{
	volatile uint32_t *word = (volatile uint32_t *)precap_slots[i].address;
	int result = -1;
	uint32_t psw;

	fovea_dcache_flush();
	psw = fw_psw_get();
	fw_irq_disable_all();
	if (*word == from) {
		*word = to;
		result = *word == to ? 0 : -2;
	}
	fw_irq_mask_restore(psw);
	fovea_dcache_flush();
	return result;
}

static int precap_slot_replace(unsigned int i)
{
	uint32_t ours = (uint32_t)precap_slots[i].ours;
	int result = precap_slot_swap(i, precap_slots[i].expected, ours);

	if (!result)
		precap.current[i] = ours;
	return result;
}

static int precap_slot_restore(unsigned int i)
{
	int result;

	if (!precap.current[i])
		return 0;
	result = precap_slot_swap(i, precap.current[i], precap_slots[i].expected);
	if (!result)
		precap.current[i] = 0;
	return result;
}

/* Nothing of ours or the firmware's in flight: the slots may change. */
static bool precap_quiet(void)
{
	struct precap_state *st = &precap;

	return !st->h && !st->ring && !st->depth &&
	       (st->c.st == PRECAP_C_IDLE || st->c.st == PRECAP_C_PASS ||
		st->c.st == PRECAP_C_WAIT) &&
	       !fovea_rd16(FW_TAKE_STATE) && !fovea_rd16(FW_SEQ_INFLIGHT) &&
	       !fovea_rd32(FW_SHOOTING);
}

static void precap_plan_set(uint32_t natural)
{
	precap_plan = natural;
	fw_rec_plan();
}

static void precap_restore(void)
{
	struct precap_state *st = &precap;
	int r[PRECAP_SLOTS];

	st->armed = false;
	for (unsigned int i = 0; i < PRECAP_SLOTS; i++)
		r[i] = precap_slot_restore(i);
	st->installed = false;
	precap_plan_set(0);
	if (r[0] || r[1] || r[2])
		precap_failsafe(PRECAP_F_SLOT);
}

static void precap_install(void)
{
	struct precap_state *st = &precap;
	uint32_t obj = fovea_rd32(FW_SEQ_BASE);
	uint32_t vt = fovea_dram_ptr(obj, 4) ? fovea_rd32(obj) : 0;
	bool stock = true;
	int r[PRECAP_SLOTS];

	for (unsigned int i = 0; i < PRECAP_SLOTS; i++)
		stock &= fovea_rd32(precap_slots[i].address) == precap_slots[i].expected;
	/* section 4 holds the vtable and the wrapped code */
	if (!(fovea_rd8(FW_SECTION_LOADED) & 8u) || vt != FW_SEQ_BASE_VTABLE)
		return;
	if (!stock) {
		precap_failsafe(PRECAP_F_INSTALL);
		return;
	}
	precap_plan_set(1);
	st->fail = PRECAP_F_NONE;
	st->armed = true;
	/* the fail and end wrappers first: with nothing held or dropped they only pass through */
	r[1] = precap_slot_replace(1);
	r[2] = r[1] ? 0 : precap_slot_replace(2);
	r[0] = r[1] || r[2] ? 0 : precap_slot_replace(0);
	st->installed = true;
	if (r[0] || r[1] || r[2])
		precap_failsafe(PRECAP_F_INSTALL);
}

/* Slots in while the option is on and silent sequential H is selected, out otherwise or after a
   fail-safe, both only while nothing is in flight. Cycling the option clears a fail-safe once the
   slots are out. */
static void precap_slots_poll(void)
{
	struct precap_state *st = &precap;
	bool selected = !precap_gate_n(PRECAP_SELECTED);

	if (st->offs != st->offs_seen && !st->installed && st->c.st == PRECAP_C_IDLE) {
		st->offs_seen = st->offs;
		st->failed = false;
		st->fail = PRECAP_F_NONE;
	}
	if (!precap_quiet())
		return;
	if (st->installed && (!st->want || !selected || st->failed)) {
		precap_restore();
		return;
	}
	if (!st->installed && st->want && selected && !st->failed)
		precap_install();
}

/* --- task --- */

static uint32_t precap_clock(void)
{
	struct precap_state *st = &precap;
	uint32_t now = FOVEA_TIMER_NOW();

	st->us += FOVEA_TIMER_ELAPSED(st->t_last, now);
	st->t_last = now;
	st->ms += st->us / 1000u;
	st->us %= 1000u;
	return st->ms;
}

/* Which image the sign should have. */
static uint32_t pc_image(void)
{
	if (!precap.want)
		return PC_NONE;
	if (precap.failed)
		return PC_ERROR;
	return precap_gate() ? PC_NOT_READY : PC_READY;
}

/* Not in fovea: the sign follows the settings. Only the GUI task may change it, so it gets a message, which glue.s takes. */
static void pc_watch(uint32_t t)
{
	struct precap_state *st = &precap;
	uint32_t app;

	if (t - st->look_t < PC_LOOK_MS)
		return;
	st->look_t = t;
	app = fovea_rd32(FW_GUI_APP);
	if (!pc_sign_panel || !fovea_dram_ptr(app, 4) || fovea_rd32(app + FW_GUI_APP_PANEL) != pc_sign_panel ||
	    st->shown == pc_image())
		return;
	if (st->posted && t - st->post_t < PC_AGAIN_MS)
		return;
	st->posted = true;
	st->post_t = t;
	if (!fw_post(PC_EVENT))
		st->posted = false;
}

static void precap_poll(void)
{
	struct precap_state *st = &precap;
	uint32_t t = precap_clock();

	st->nr = precap_prop(PRECAP_PROP_NR);
	precap_keys_poll();
	precap_commits();
	precap_hist(t);
	precap_stall_check(t);
	precap_back_check(t);
	precap_slot_watch();
	precap_fail_poll();
	precap_ctl(t);
	precap_slots_poll();
	pc_watch(t);
}

void precap_main(void)
{
	precap.t_last = FOVEA_TIMER_NOW();
	precap.hrd = fovea_rd16(FW_TAKE_HIST_WR) & 0xFFu;
	precap.c.need_up = true;
	for (;;) {
		precap_poll();
		fovea_task_sleep(PRECAP_POLL_MS);
	}
}

/* --- the button function and the sign: GUI task --- */

/* The task starts with the first press: until then the camera runs nothing of this. 0 = it runs */
static int precap_start(void)
{
	void *stack;

	if (precap.task > 0)
		return 0;
	stack = fw_malloc(PRECAP_STACK);
	if (!stack)
		return -1;
	precap.task = fw_precap_task(stack, PRECAP_STACK, PRECAP_PRIO);
	if (precap.task > 0)
		return 0;
	fw_free(stack);
	return -1;
}

/* The button: on and off. Off also clears a failure. */
void pc_toggle(void)
{
	if (FOVEA_CORE_ID() != 0)
		return;
	if (precap.want) {
		precap.offs++;
		precap.want = false;
	} else if (precap_start()) {
		precap.last_fail = PRECAP_F_TASK;
	} else {
		precap.last_fail = PRECAP_F_NONE;
		precap.want = true;
	}
}

/* The image for the sign, if there is one now (item), and the text in the menu. */
uint32_t pc_sign(char *text, uint32_t item)
{
	uint32_t e = precap.last_fail, sign = pc_image();

	precap.posted = false;
	if (item)
		precap.shown = sign;
	*text++ = '(';
	if (sign == PC_ERROR || (!precap.want && e == PRECAP_F_TASK)) {
		*text++ = 'E';
		*text++ = '0' + e / 10u;
		*text++ = '0' + e % 10u;
	} else {
		*text++ = 'O';
		if (precap.want) {
			*text++ = 'n';
		} else {
			*text++ = 'f';
			*text++ = 'f';
		}
	}
	*text++ = ')';
	*text = 0;
	return sign;
}
