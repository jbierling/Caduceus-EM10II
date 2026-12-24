"""feature_crash_log: NMI crash state capture to 0xA0000100 (+ CRASH.BIN flush via sd_loader)."""
from __future__ import annotations

NMI_VECTOR = 0x60030008  # mov 0x6006d990,a0; jmp (a0) (8 bytes)
STOCK_NMI_HANDLER = 0x6006D990
CRASH_BUF_UNCACHED = 0xA0000100
CAD_STATE_UNCACHED = 0xA005FF80


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    alloc = helpers["boot1_alloc"]
    code_at = alloc.allocate("crash_nmi_code", 256, align=4)

    src = (
        "    .text\n"
        "    .global _start\n"
        "    .global nmi_crash_hook\n"
        "    .global crash_record_fill\n"
        "_start:\n"
        "nmi_crash_hook:\n"
        "    add  -20,sp\n"
        "    mov  d0,(4,sp)\n"
        "    mov  d1,(8,sp)\n"
        "    mov  a1,(12,sp)\n"
        "    mov  mdr,d0\n"              # before the call below, which puts its own return address there
        "    mov  d0,(16,sp)\n"
        "    mov  (20,sp),d0\n"          # NMI saved PSW
        "    mov  (24,sp),d1\n"          # NMI saved PC
        "    mov  sp,a1\n"
        "    add  20,a1\n"               # original SP
        "    call crash_record_fill,[d2,d3],12\n"
        "    mov  (16,sp),d0\n"
        "    mov  d0,(CRASH_MDR)\n"
        "    mov  (4,sp),d0\n"
        "    mov  (8,sp),d1\n"
        "    mov  (12,sp),a1\n"
        "    add  20,sp\n"
        "    mov  STOCK_NMI,a0\n"
        "    jmp  (a0)\n"
        "\n"
        "/* crash_record_fill(d0=psw, d1=pc, a1=sp_val) -> fills 0xA0000100..0xA0000120; the hook adds mdr at +16 */\n"
        "crash_record_fill:\n"
        "    mov  CRASH_BUF,a0\n"
        "    mov  0x48535243,d2\n"
        "    mov  d2,(0,a0)\n"
        "    mov  d0,(4,a0)\n"
        "    mov  d1,(8,a0)\n"
        "    mov  a1,(12,a0)\n"
        "    mov  CAD_STATE,a1\n"
        "    mov  (28,a1),d2\n"
        "    cmp  E120_MAGIC,d2\n"
        "    bne  1f\n"
        "    mov  d1,(24,a1)\n"
        "    mov  (16,a1),d2\n"
        "    mov  d2,(20,a0)\n"
        "1:\n"
        "    ret  [d2,d3],12\n"
    )
    secs, out_syms = helpers["assemble_multi_asm"](
        src,
        regions={".text": (code_at, code_at + 256)},
        syms={
            "CRASH_BUF": CRASH_BUF_UNCACHED,
            "CRASH_MDR": CRASH_BUF_UNCACHED + 16,
            "CAD_STATE": CAD_STATE_UNCACHED,
            "E120_MAGIC": 0x30323145,
            "STOCK_NMI": STOCK_NMI_HANDLER,
        },
        audit=True,
    )
    code_blob = secs[".text"]

    exp = bytes.fromhex("fcdc90d90660f0f4")
    actual = main_dec[NMI_VECTOR - base : NMI_VECTOR - base + 8]
    assert actual == exp, f"unexpected NMI bytes at {NMI_VECTOR:#x}: {actual.hex()}"
    jmp_blob = helpers["assemble_asm"](
        "    .text\n    jmp TGT\n    nop\n    nop\n    nop\n",
        NMI_VECTOR,
        syms={"TGT": out_syms["nmi_crash_hook"]},
        audit=False,
    )
    assert len(jmp_blob) == 8

    return {
        "name": "feature_crash_log",
        "edits": [
            {
                "kind": "0x100",
                "addr": f"0x{code_at:08x}",
                "expect": "ff" * len(code_blob),
                "new": code_blob.hex(),
                "why": f"NMI crash dump capturer -> 0x{CRASH_BUF_UNCACHED:08x} ({len(code_blob)} B)",
            },
            {
                "kind": "0x100",
                "addr": f"0x{NMI_VECTOR:08x}",
                "expect": exp.hex(),
                "new": jmp_blob.hex(),
                "why": "Hook NMI vector 0x60030008 -> nmi_crash_hook",
            },
        ],
        "allowlisted_sites": [(NMI_VECTOR, NMI_VECTOR + 8)],
        "symbols": {
            "nmi_crash_hook": hex(out_syms["nmi_crash_hook"]),
            "crash_record_fill": hex(out_syms["crash_record_fill"]),
        },
    }
