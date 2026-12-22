"""E120 v1.4 settings memory (MODE bank), as checked on a camera: port/docs/internal_storage.md."""

RAM, RAM_U, SHADOW, SIZE, BANK_ID = 0x61B3CAC0, 0xA1B3CAC0, 0xA1E92C00, 0x20000, 0x2C
BLOCK = 0x1C000                          # image offset of our reserve, in the part stock does not use (0x15A44..0x1FFF4)
BANK_PTR = 0x61B5EB10
OBJ_LO, OBJ_HI = 0xA1BE8164, 0xA1BE8164 + 5 * 28
FAIL_FLAGS = 0xA1BF83F0                  # u16 BKRAM, u16 EEROM, u16 MODE
