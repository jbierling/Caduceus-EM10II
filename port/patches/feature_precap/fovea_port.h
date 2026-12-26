/* What precap.c needs of the fovea SDK (https://github.com/leanderkuehnel0/fovea, MIT, see LICENSE.fovea) and of the E120 v1.4
 * firmware. Addresses and what is known about them: fovea's sdk/arch/em10ii/firmware.toml. The functions are in glue.s. */
#ifndef FOVEA_PORT_H
#define FOVEA_PORT_H

typedef unsigned char uint8_t;
typedef unsigned short uint16_t;
typedef unsigned int uint32_t;
typedef _Bool bool;
#define true 1
#define false 0

/* --- data --- */
#define FW_CORE_ID 0x8050u		/* u32: the core that asks */
#define FW_TIMER_NOW 0x98900074u	/* 1 MHz, 30 bits, counts down */
#define FW_SECTION_LOADED 0xA1C18044u
#define FW_PROP_OVERRIDE_VALID 0xA1BE81F0u
#define FW_PROP_TABLE 0xA1BE81F4u
#define FW_PROP_OVERRIDE 0xA1BF01F4u
#define FW_TAKE_FOCUS_PTR 0xA1C1C3ECu	/* u8 +8: movie */
#define FW_KEY_SHADOW1 0x6182FA44u	/* the shutter button's full press as it really is */
#define FW_KEY_STATE1 0xA1C1802Cu	/* as the camera has it */
#define FW_KEY_STATE0 0xA1C18030u
#define FW_KEY_RING_WR 0xA1C17C64u
#define FW_KEY_RING_RD 0xA1C17C68u
#define FW_SEQ_BASE 0x615E4910u		/* the Base sequence object */
#define FW_SEQ_BASE_VTABLE 0x60B49990u
#define FW_SEQ_FLAGS 0x615E451Cu
#define FW_SEQ_KIND 0x615E4520u
#define FW_SEQ_INFLIGHT 0x615E4530u
#define FW_SHOOTING 0x615E07A4u
#define FW_TAKE_STATE 0x6184409Cu
#define FW_TAKE_HIST 0x618442B6u
#define FW_TAKE_HIST_WR 0x618442B2u
#define FW_TAKE_HIST_OLD 0x618442B0u
#define FW_TAKE_HANDLES 0x618471A8u
#define FW_TAKE_DRIVE 0x61847904u
#define FW_TAKE_SHOCK 0x61847A82u
#define FW_POOL_PRIM 0xA1C28708u
#define FW_POOL_THUM 0xA1C2874Cu
#define FW_POOL_EXIF 0xA1C29020u
#define FW_GUI_APP 0x615E83BCu
#define FW_GUI_APP_PANEL 0x19Cu	/* the panel on screen */
#define FW_DRAM_START 0x60000000u
#define FW_DRAM_SIZE 0x20000000u

/* --- functions --- */
extern uint32_t fw_psw_get(void);
extern void fw_irq_disable_all(void);
extern void fw_irq_mask_restore(uint32_t psw);
extern void fovea_dcache_flush(void);
extern void *fw_malloc(uint32_t size);
extern void fw_free(void *p);
extern int fovea_task_sleep(int ticks);
/* starts precap_main as a task of PRECAP_PRIO: its id, < 0 on failure */
extern int fw_precap_task(void *stack, uint32_t stack_size, uint32_t priority);
extern int fw_ui_key_inject_level(uint32_t code, uint32_t level);
extern void fw_seq_discard_frame(void *seq, uint32_t dec, uint32_t keep);
extern uint32_t fw_seq_record_frame(void *seq);
extern void fw_seq_end_paint_black(void *seq);
extern void fw_rec_plan(void);
extern uint32_t fw_post(uint32_t event);	/* sends an event to the screen on show; 0: it could not */
extern uint32_t fw_take_free(void);	/* how many more frames the camera would ask for: its own check before each request */
/* the stock routines of the three replaced table words, and the entries that go into the words */
extern uint32_t fw_orig_seq_frame_done(void *seq);
extern void fw_orig_seq_take_fail(void *seq);
extern void fw_orig_seq_take_end(void *seq);
extern const uint8_t seq_frame_done_cb[], seq_take_fail_cb[], seq_take_end_cb[];

/* --- helpers --- */
#define FOVEA_CORE_ID() (*(volatile uint32_t *)FW_CORE_ID)
#define FOVEA_TIMER_MASK 0x3FFFFFFFu
#define FOVEA_TIMER_NOW() (FOVEA_TIMER_MASK - *(volatile uint32_t *)FW_TIMER_NOW)
#define FOVEA_TIMER_ELAPSED(from, to) (((to) - (from)) & FOVEA_TIMER_MASK)

static inline uint32_t fovea_rd8(uint32_t a)
{
	return *(const volatile uint8_t *)a;
}

static inline uint32_t fovea_rd16(uint32_t a)
{
	return *(const volatile uint16_t *)a;
}

static inline uint32_t fovea_rd32(uint32_t a)
{
	return *(const volatile uint32_t *)a;
}

/* a lies in the cached DRAM window or its uncached alias and is a multiple of align, a power of two */
static inline bool fovea_dram_ptr(uint32_t a, uint32_t align)
{
	return !(a & (align - 1)) && (a - FW_DRAM_START < FW_DRAM_SIZE || a - (FW_DRAM_START + 0x40000000u) < FW_DRAM_SIZE);
}

/* A property's object, 0 if unregistered: the stock lookup 0x60076078 */
static inline uint32_t fbody_prop_obj(unsigned int prop)
{
	uint32_t entry = 8u * (prop >> 4) + 4u;

	if (fovea_rd16(FW_PROP_OVERRIDE_VALID) && fovea_rd32(FW_PROP_OVERRIDE + entry))
		return fovea_rd32(FW_PROP_OVERRIDE + entry);
	return fovea_rd32(FW_PROP_TABLE + entry);
}


#endif
