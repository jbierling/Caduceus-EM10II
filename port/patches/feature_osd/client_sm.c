/* ---- The contrast client's steps (sdk/lib/afc_sm.c) ---- */

#define AFC_BOOT_MS 2000u	/* passive after client_init (fovea: 5000 from power-on; here the user has pressed a button) */
#define AFC_SETTLE_MS 500u	/* gates clear this long before an attach */
#define AFC_COOLDOWN_MS 1000u	/* after a detach */
#define AFC_FRAME_MS 500u	/* first frame after the attach; longest gap while attached */
#define AFC_DONE_MS 500u		/* done callback after the first frame following a stop */

/* Gates: a set bit blocks an attach and stops an attached client. */
#define AFC_G_SNAP (1u << 0)	/* no contrast_setting snapshot yet */
#define AFC_G_MF (1u << 1)	/* not manual focus */
#define AFC_G_LV (1u << 2)	/* GUI not on a stills live-view screen */
#define AFC_G_MOVIE (1u << 3)	/* movie or another mode to avoid (cnt_movie) */
#define AFC_G_HALF (1u << 4)	/* shutter button half or fully pressed */
#define AFC_G_FCS (1u << 5)	/* fcs contrast state not idle */
#define AFC_G_SLOT (1u << 6)	/* a foreign client linked in the driver */
#define AFC_G_DRV (1u << 7)	/* driver debug mode on */
#define AFC_G_OFF (1u << 8)	/* the caller disabled the client */
/* Stop reason only (afc_sm.why): frames stopped while attached (live view gone). */
#define AFC_W_STALL (1u << 9)

enum afc_state {
	AFC_IDLE,
	AFC_ATTACHING,	/* cam_request sent, no frame yet */
	AFC_ATTACHED,
	AFC_DETACHING,	/* number = 0 written, waiting for the done callback */
	AFC_OFF,		/* passive for the boot */
};

enum afc_action { AFC_NONE, AFC_ATTACH, AFC_STOP };

enum afc_err {
	AFC_E_NONE,
	AFC_E_REQ,	/* cam_request returned nonzero */
	AFC_E_NOFRAME,	/* no frame callback within FRAME_MS of the attach */
	AFC_E_NODONE,	/* frames flow after the stop, but no done callback within DONE_MS */
	AFC_E_EARLY,	/* done callback while attached, no stop requested */
	AFC_E_END,	/* afc_end */
	AFC_E_EVENT,	/* the frame callback got the error event */
	AFC_E_CORE,	/* a callback ran on another core than CPU0 */
};

/* State machine input (afc_sm.c): one poll. */
struct afc_in {
	uint32_t now;		/* ms */
	uint32_t gates;		/* AFC_G_* failing */
	uint32_t frames;	/* frame callbacks so far */
	uint32_t done;		/* done callbacks so far */
	uint32_t cb_stops;	/* frames on which the frame callback wrote number = 0 */
};

struct afc_sm {
	enum afc_state state;
	uint32_t since;		/* ms: entry into the state */
	uint32_t clear_since;	/* ms: gates clear since then */
	bool clear;
	uint32_t frames;	/* frame count at the last new frame */
	uint32_t frame_at;	/* ms of the last new frame */
	uint32_t stop_frames;	/* detaching: frame count at the stop */
	bool flowing;		/* detaching: a frame came after the stop; DONE_MS runs from flow_at */
	uint32_t flow_at;
	uint32_t done;		/* done count seen */
	uint32_t cb_stops;	/* cb_stops count seen */
	uint32_t idle_at;	/* ms of the last return to idle */
	uint32_t why;		/* gates (or W_STALL) at the last stop, 0 on an error stop */
	bool by_cb;		/* the last stop was the frame callback's */
	enum afc_err err;	/* first error; any error ends in OFF */
};

static void afc_enter(struct afc_sm *sm, enum afc_state state, uint32_t now)
{
	sm->state = state;
	sm->since = now;
}

static void afc_detach(struct afc_sm *sm, const struct afc_in *in, uint32_t why,
		       bool by_cb)
{
	sm->why = why;
	sm->by_cb = by_cb;
	sm->stop_frames = in->frames;
	sm->flowing = false;
	afc_enter(sm, AFC_DETACHING, in->now);
}

static enum afc_action afc_stop(struct afc_sm *sm, const struct afc_in *in,
				       uint32_t why)
{
	afc_detach(sm, in, why, false);
	return AFC_STOP;
}

/*
 * Waiting for the done callback. The driver detaches at the next frame, so the timeout runs only
 * once a frame came after the stop: with live view off the stop stays pending until frames resume.
 */
static void afc_detaching(struct afc_sm *sm, const struct afc_in *in, bool done)
{
	uint32_t now = in->now;

	if (done) {
		sm->idle_at = now;
		afc_enter(sm, sm->err == AFC_E_NONE ? AFC_IDLE : AFC_OFF, now);
		return;
	}
	if (!sm->flowing) {
		if (in->frames == sm->stop_frames)
			return;
		sm->flowing = true;
		sm->flow_at = now;
	}
	if (now - sm->flow_at < AFC_DONE_MS)
		return;
	if (sm->err == AFC_E_NONE)
		sm->err = AFC_E_NODONE;
	afc_enter(sm, AFC_OFF, now);
}

static enum afc_action afc_sm_fail(struct afc_sm *sm, const struct afc_in *in,
					  enum afc_err err)
{
	if (sm->err == AFC_E_NONE)
		sm->err = err;
	switch (sm->state) {
	case AFC_ATTACHING:
	case AFC_ATTACHED:
		return afc_stop(sm, in, 0);
	case AFC_IDLE:
		afc_enter(sm, AFC_OFF, in->now);
		return AFC_NONE;
	default:
		return AFC_NONE;	/* a detaching client ends in OFF */
	}
}

static void afc_sm_init(struct afc_sm *sm, const struct afc_in *in)
{
	*sm = (struct afc_sm){ .state = AFC_IDLE, .since = in->now,
				      .frames = in->frames, .frame_at = in->now, .done = in->done,
				      .cb_stops = in->cb_stops, .idle_at = in->now };
}

/* Gates clear for SETTLE_MS, past the boot delay and the cooldown. */
static bool afc_may_attach(const struct afc_sm *sm, uint32_t now)
{
	return now >= AFC_BOOT_MS && sm->clear && now - sm->clear_since >= AFC_SETTLE_MS &&
	       now - sm->idle_at >= AFC_COOLDOWN_MS;
}

static enum afc_action afc_sm_step(struct afc_sm *sm, const struct afc_in *in)
{
	uint32_t now = in->now;
	bool fresh = in->frames != sm->frames;
	bool done = in->done != sm->done;
	bool cb_stop = in->cb_stops != sm->cb_stops;

	if (in->gates)
		sm->clear = false;
	else if (!sm->clear) {
		sm->clear = true;
		sm->clear_since = now;
	}
	if (fresh) {
		sm->frames = in->frames;
		sm->frame_at = now;
	}
	sm->done = in->done;
	sm->cb_stops = in->cb_stops;

	switch (sm->state) {
	case AFC_IDLE:
		if (!afc_may_attach(sm, now))
			return AFC_NONE;
		afc_enter(sm, AFC_ATTACHING, now);
		return AFC_ATTACH;
	case AFC_ATTACHING:
	case AFC_ATTACHED:
		/* The frame callback stopped it; its done callback may already be here. */
		if (cb_stop) {
			afc_detach(sm, in, in->gates, true);
			afc_detaching(sm, in, done);
			return AFC_NONE;
		}
		if (done) {
			if (sm->err == AFC_E_NONE)
				sm->err = AFC_E_EARLY;
			afc_enter(sm, AFC_OFF, now);
			return AFC_NONE;
		}
		if (in->gates)
			return afc_stop(sm, in, in->gates);
		if (sm->state == AFC_ATTACHING) {
			if (fresh)
				afc_enter(sm, AFC_ATTACHED, now);
			else if (now - sm->since >= AFC_FRAME_MS)
				return afc_sm_fail(sm, in, AFC_E_NOFRAME);
			return AFC_NONE;
		}
		/* Frames stopped (live view went away before the GUI state did): a stop, pending. */
		if (now - sm->frame_at >= AFC_FRAME_MS)
			return afc_stop(sm, in, AFC_W_STALL);
		return AFC_NONE;
	case AFC_DETACHING:
		afc_detaching(sm, in, done);
		return AFC_NONE;
	default:
		return AFC_NONE;
	}
}
