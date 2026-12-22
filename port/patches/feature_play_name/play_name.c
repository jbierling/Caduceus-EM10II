/* feature_play_name - the look's name on the playback information screen (E120 v1.4).
 *
 * Photos taken with a look carry "Caduceus <name>" in the EXIF tag UserComment (feature_exif_name). The camera's playback
 * knows only its own picture modes and shows "Vivid" or "Natural" for them. While it reads a photo's EXIF data, pn_read
 * looks for that text and keeps the name in one of eight slots. The slot's number travels next to the picture mode through
 * the two records on the way to the screen (glue.s), and the screen asks for the text number 0x7C01..0x7C08 instead of the
 * one of the picture mode; feature_art_ux_gpi's text hook gives the slot's text for it. Photos without the text, and
 * movies, are shown as before. Compiled by regen.sh to play_name.gen.s. MN103 base ISA only. */

typedef unsigned short u16;
typedef unsigned int u32;

#define SLOTS 8u
#define CHARS 15u		/* and a zero: the longest name in LOOKS.BIN */
#define EXIF_IFD 3u
#define USER_COMMENT 0x9286u
#define TEXT_AT 8u		/* after the character code */
#define MARK 0xCA00u

/* the camera's own reader: element i of a tag of the photo being read, 0 when there is none */
extern u32 fw_tag(u32 ifd, u32 tag, u32 i);

struct state {
	u32 read;		/* MARK + slot of the photo read last, 0 = no look */
	u32 shown;		/* text number for the record on the screen, 0 = the camera's own */
	u32 next;
	u32 spare;
	u16 name[SLOTS][CHARS + 1];
};
extern struct state PN;

static const char prefix[] = "Caduceus ";

void pn_read(void)
{
	u16 name[CHARS + 1];
	u32 i, c, n = 0, slot;

	PN.read = 0;
	for (i = 0; prefix[i]; i++)
		if (fw_tag(EXIF_IFD, USER_COMMENT, TEXT_AT + i) != (u32)prefix[i])
			return;
	for (; n < CHARS; n++) {
		c = fw_tag(EXIF_IFD, USER_COMMENT, TEXT_AT + i + n);
		if (c < 0x20 || c > 0x7e)
			break;
		name[n] = (u16)c;
	}
	while (n && name[n - 1] == ' ')
		n--;
	if (!n)
		return;
	for (i = n; i <= CHARS; i++)
		name[i] = 0;
	for (slot = 0; slot < SLOTS; slot++) {
		for (i = 0; i <= CHARS && PN.name[slot][i] == name[i]; i++)
			;
		if (i > CHARS)
			goto found;
	}
	slot = PN.next % SLOTS;
	PN.next = slot + 1;
	for (i = 0; i <= CHARS; i++)
		PN.name[slot][i] = name[i];
found:
	PN.read = MARK + 1 + slot;
}
