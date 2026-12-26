"""feature_ir_swap: R<->B channel swap in dev_stage1_ccm + customizable 'IR Swap' button function."""
from __future__ import annotations

import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "scripts"))
import sec4_ext  # noqa: E402
from module_layout import SectionTailAllocator  # noqa: E402

SEC4_TAIL_START = 0x60DA4E10
SEC4_TAIL_END = 0x60DA5000
BOOT1_TAIL_START = 0x60128070
BOOT1_TAIL_END = 0x60128800

CCM_HOOK_SITE = 0x604B6B80   # mov (4,sp),a0; movhu (48,sp),d1 (5c04f8bd30)
CCM_RESUME_ADDR = 0x604B6B85

# Customizable function button support (func_val = 2357, act = 85 -> toggle CAD_STATE+0x31)
NEW_FUNC_VAL = 2357
IR_BTN_ACT = 85

BTN_CAT_HOOK = 0x6090D7FF    # mov d0,d3; clr d0; clr d2; mov 0x60b98c9c,a0 (830008fcdc9c8cb960)
BTN_CAT_RESUME = 0x6090D808
BTN_EXEC_HOOK = 0x6091A746   # cmp 84,d2; ble 0x6091a74d; ret [d2,d3,a2,a3],56 (aa54c305dff038)
BTN_EXEC_RESUME = 0x6091A74D
# "Screenshot" (feature_screenshot) uses the same longer lists: value, texts at the start of that module's region
SHOT_FUNC = 0x3BF
# "Lens Correction" (feature_lens_corr): value, action; the texts are in that module's part of the gap
LENS_FUNC, LENS_ACT = 2395, 86            # no list, table or code of the stock firmware uses the value; the next free action
# Button functions of other modules: module, value, action, name of its symbols. A selected module is built before this one and
# returns <name>_btn (called in the GUI task when the button is pressed; makes its own frame), <name>_label and <name>_help (texts).
# No list, table or code of the stock firmware uses these values and actions.
EXTRA_FUNCS = (("feature_osd", 2396, 87, "osd"), ("feature_precap", 2397, 88, "precap"))
SHOT_SIDS = (47, 48, 49, 571, 56, 572)   # not the arrow buttons: they are needed to move about in the menus

RULE_HOOK_SITE = 0x6029E62A  # movhu (a1),d0; cmp d0,d2; bge 0x6029e662; jmp 0x6029e719 (f061a2c235ccea00)
RULE_DENY_ADDR = 0x6029E662
RULE_ALLOW_ADDR = 0x6029E719

DISP_TBL_STOCK = 0x60B991B4  # 50 x 12B: { u32 val, u32 act, u32 unk }
DISP_REFS = (
    (0x6090D861, 0x6090D873),  # +0x6090d85c: mov imm32,a0 / cmp 50,d2
    (0x6090DAC3, 0x6090DAD5),  # +0x6090dac0: mov imm32,a0 / cmp 50,d1
)

VAL_TBL_BASE = 0x6038FF24
# (sid, rec_idx, expected_stock_lo, expected_u16_count)
BTN_VALIDATOR_RECS = (
    (47, 158, 0x6038EEB4, 28),   # Fn1
    (48, 159, 0x6038EEEC, 28),   # (O) REC
    (49, 160, 0x6038EF24, 28),   # Fn2
    (571, 566, 0x6038FB40, 28),  # Fn3
    (56, 163, 0x6038EF80, 29),   # L-Fn
    (51, 161, 0x6038EF5C, 9),    # Down arrow
    (53, 162, 0x6038EF6E, 9),    # Right arrow
    (573, 565, 0x6038FB08, 28),  # Virtual / unused slot 573
    (572, 567, 0x6038FB78, 28),  # Virtual / unused slot 572
    (54, 164, 0x6038EFBA, 28),   # Virtual / unused slot 54
    (55, 165, 0x6038EFF2, 28),   # Virtual / unused slot 55
)

BTN_OPT_STOCK = 0x60D70174   # 38 x 12B menu list
BTN_ROWS_BASE = 0x60D7243C   # 8 x 36B Button Function custom rows
BTN_ROW_INDICES = (0, 1, 2, 3, 4, 5, 7)

HELP_LBL_STOCK = 0x60D78A10  # 37 x 12B help option labels
HELP_ICO_STOCK = 0x60D78BCC  # 21 x 12B help option icons
HELP_DSC_STOCK = 0x60D78CC8  # 37 x 12B help option descriptions
HELP_COND_ZERO = 0x60D789A4
HELP_DESCS_BASE = 0x60D78EB8 # 15 x 28B button help descriptors

SCP_ID_SITES = (
    (0x60A01723, 0x60A01727, 0x60D46358),
    (0x60A065A3, 0x60A065A7, 0x60D48924),
)
SCP_TY_SITES = (
    (0x60A01737, 0x60A0173B, 0x60D46480),
    (0x60A065B6, 0x60A065BA, 0x60D48A4C),
)


def _pad4(data: bytes) -> bytes:
    rem = len(data) & 3
    return data if rem == 0 else data + b"\xff" * (4 - rem)


def _make_jmp_pad(assemble_asm, site: int, tgt: int, total_len: int) -> bytes:
    blob = assemble_asm("    .text\n    jmp TGT\n", site, syms={"TGT": tgt}, audit=False)
    if len(blob) != 5 or total_len < 5:
        raise RuntimeError(f"feature_ir_swap: expected 5 B jmp at {site:#x}, got {len(blob)}")
    return blob + b"\xcb" * (total_len - 5)


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    boot_alloc = helpers["boot1_alloc"]
    boot_tail_alloc = helpers.setdefault(
        "boot1_tail_alloc", SectionTailAllocator(BOOT1_TAIL_START, BOOT1_TAIL_END, align=4)
    )
    sec2_alloc = helpers["sec2_alloc"]
    sec4_tail_alloc = helpers.setdefault(
        "sec4_tail_alloc", SectionTailAllocator(SEC4_TAIL_START, SEC4_TAIL_END, align=4)
    )

    gap_alloc = SectionTailAllocator(*sec4_ext.REGIONS["ir_swap_extra"], align=4)   # only with functions of EXTRA_FUNCS
    edits: list[dict] = []
    allow: list[tuple[int, int]] = []

    def at(va: int, n: int) -> bytes:
        off = va - base
        return main_dec[off : off + n]

    def u16(va: int) -> int:
        return struct.unpack_from("<H", main_dec, va - base)[0]

    def u32(va: int) -> int:
        return struct.unpack_from("<I", main_dec, va - base)[0]

    def patch(va: int, new: bytes, why: str, expect: bytes | None = None) -> None:
        cur = at(va, len(new))
        if expect is not None and cur != expect:
            raise AssertionError(f"feature_ir_swap: mismatch at {va:#x}: got {cur.hex()}, expected {expect.hex()}")
        edits.append({"kind": "0x100", "addr": f"0x{va:08x}", "expect": cur.hex(), "new": new.hex(), "why": why})
        allow.append((va, va + len(new)))

    def alloc_blob(alloc, name: str, data: bytes, why: str, align: int = 4) -> int:
        padded = _pad4(data)
        addr = alloc.allocate(name, len(padded), align=align)
        edits.append({
            "kind": "0x100",
            "addr": f"0x{addr:08x}",
            "expect": "ff" * len(padded),
            "new": padded.hex(),
            "why": f"feature_ir_swap: {why}",
            "is_data": True,
        })
        return addr

    # ---- 1) Assemble Sec 3 CCM hook, Sec 4 Button hooks, Sec 2 Rule hook ----
    n_extra = sum(f[0] in helpers.get("selected_modules", ()) for f in EXTRA_FUNCS)
    ccm_at = boot_alloc.allocate("ir_swap_code", 96, align=4)
    btn_max, rule_max = 136 + 20 * n_extra, 160 + 8 * n_extra
    btn_at = sec4_tail_alloc.allocate("ir_btn_code", btn_max, align=4)
    rule_at = sec2_alloc.allocate("ir_rule_code", rule_max, align=4)

    lens = "feature_lens_corr" in helpers.get("selected_modules", ())
    lens_syms = {"ENABLE_LENS_CORR": 1, "LENS_FUNC_VAL": LENS_FUNC, "LENS_BTN_ACT": LENS_ACT,
                 "LENS_CORR_OFF": int(helpers["symbols"]["lens_corr_off"], 16) & 0x1FFFFFFF | 0xA0000000,
                 "LENS_CORR_CHANGED": int(helpers["symbols"]["lc_changed"], 16)} if lens else {}
    extras = [f for f in EXTRA_FUNCS if f[0] in helpers.get("selected_modules", ())]
    extra_sym = {(n, k): int(str(helpers["symbols"][f"{n}_{k}"]), 16) for _, _, _, n in extras for k in ("btn", "label", "help")}
    src = (Path(__file__).resolve().parent / "ir_swap.s").read_text()
    for mark, line in (("CAT", "    cmp   {act},d0\n    beq   .Lcat_ir\n"), ("EXEC", "    cmp   {act},d2\n    beq   .Lexec_{name}\n"),
                       ("CALLS", ".Lexec_{name}:\n    calls EXTRA_{name}\n    bra   .Lexec_done\n"),
                       ("RULE", "    cmp   {val},d0\n    beq   .Lrule_ours\n")):
        if src.count(f"/* EXTRA_{mark} */\n") != 1:
            raise RuntimeError(f"feature_ir_swap: no place for EXTRA_{mark}")
        src = src.replace(f"/* EXTRA_{mark} */\n", "".join(
            line.format(act=act, val=val, name=n) for _, val, act, n in extras))
    secs, out_syms = helpers["assemble_multi_asm"](
        src,
        regions={
            ".text": (ccm_at, ccm_at + 96),
            ".text_btn": (btn_at, btn_at + btn_max),
            ".text_rule": (rule_at, rule_at + rule_max),
        },
        syms={
            "CAD_STATE": 0xA005FF80,
            "RESUME_CCM": CCM_RESUME_ADDR,
            "RESUME_BTN_CAT": BTN_CAT_RESUME,
            "RESUME_BTN_EXEC": BTN_EXEC_RESUME,
            "RULE_DENY": RULE_DENY_ADDR,
            "RULE_ALLOW": RULE_ALLOW_ADDR,
            **lens_syms,
            **{f"EXTRA_{n}": extra_sym[n, "btn"] for *_, n in extras},
        },
        audit=True,
    )
    for sec_at, sec_name, why in (
        (ccm_at, ".text", "IR R<->B matrix channel swap in dev_stage1_ccm"),
        (btn_at, ".text_btn", "Customizable button category & toggle hooks (act=85)"),
        (rule_at, ".text_rule", "Button UI visibility rule allow hook (val=2357)"),
    ):
        blob = secs[sec_name]
        edits.append({
            "kind": "0x100",
            "addr": f"0x{sec_at:08x}",
            "expect": "ff" * len(blob),
            "new": blob.hex(),
            "why": f"{why} ({len(blob)} B)",
        })

    asm = helpers["assemble_asm"]
    patch(CCM_HOOK_SITE, _make_jmp_pad(asm, CCM_HOOK_SITE, out_syms["ir_swap_hook"], 5),
          "Hook dev_stage1_ccm pack 0x604b6b80 -> ir_swap_hook", expect=bytes.fromhex("5c04f8bd30"))
    patch(BTN_CAT_HOOK, _make_jmp_pad(asm, BTN_CAT_HOOK, out_syms["ir_btn_cat_hook"], 9),
          "Hook btn category 0x6090d7ff -> ir_btn_cat_hook", expect=bytes.fromhex("830008fcdc9c8cb960"))
    patch(BTN_EXEC_HOOK, _make_jmp_pad(asm, BTN_EXEC_HOOK, out_syms["ir_btn_exec_hook"], 7),
          "Hook btn exec 0x6091a746 -> ir_btn_exec_hook", expect=bytes.fromhex("aa54c305dff038"))
    patch(RULE_HOOK_SITE, _make_jmp_pad(asm, RULE_HOOK_SITE, out_syms["ir_rule_allow_hook"], 8),
          "Hook mode visibility filter 0x6029e62a -> ir_rule_allow_hook", expect=bytes.fromhex("f061a2c235ccea00"))

    # ---- 2) Dispatch table 0x60b991b4 (50 -> 51 entries: val 2357 -> act 85; one more for Lens Correction) ----
    disp_51 = at(DISP_TBL_STOCK, 50 * 12) + struct.pack("<III", NEW_FUNC_VAL, IR_BTN_ACT, 69)
    if lens:
        disp_51 += struct.pack("<III", LENS_FUNC, LENS_ACT, 69)
    for _, val, act, _ in extras:
        disp_51 += struct.pack("<III", val, act, 69)
    more = lens + len(extras)               # rows after IR Swap's own
    disp_at = alloc_blob(boot_tail_alloc, "ir_btn_disp_tbl", disp_51, f"{51 + more}-entry button dispatch map")
    for ptr_va, cnt_va in DISP_REFS:
        patch(ptr_va, struct.pack("<I", disp_at), f"{ptr_va:#x} -> ir_btn_disp_tbl",
              expect=struct.pack("<I", DISP_TBL_STOCK))
        patch(cnt_va, bytes([51 + more]), f"{cnt_va:#x} count 50 -> {51 + more}", expect=b"\x32")

    shot = "feature_screenshot" in helpers.get("selected_modules", ())
    shot_label = sec4_ext.REGIONS["feature_screenshot"][0]
    shot_desc = shot_label + len(b"Screenshot\0")

    def with_more(cells: bytes, fmt: str, *cell: int, text: str = "") -> bytes:
        if lens:
            cells += struct.pack(fmt, LENS_FUNC, *cell)
        for _, val, _, n in extras:         # the last number of a cell is the text, where there is one
            cells += struct.pack(fmt, val, *cell[:-1], extra_sym[n, text] if text else cell[-1])
        return cells

    def with_shot(cells: bytes, text: int) -> bytes:
        return cells + struct.pack("<IHHI", SHOT_FUNC, 5, 0, text) if shot else cells

    # ---- 3) Section 2 VALIDATOR_TABLE (SIDs 47,48,49,571,56,51,53 + virtual 573,572,54,55) ----
    vlist_cache: dict[tuple[int, ...], int] = {}
    for sid, rec_idx, exp_lo, exp_len in BTN_VALIDATOR_RECS:
        rec_va = VAL_TBL_BASE + rec_idx * 20
        assert (u32(rec_va), u32(rec_va + 4), u32(rec_va + 12)) == (0x800000 | sid, exp_lo, 0x20000 | (exp_len * 2))
        arr = list(struct.unpack(f"<{exp_len}H", at(exp_lo, exp_len * 2)))
        if sid == 572 and "feature_custom_buttons" in helpers.get("selected_modules", ()):
            arr[26] = 774
        extra = [NEW_FUNC_VAL] + ([LENS_FUNC] if lens else []) + [f[1] for f in extras] + ([SHOT_FUNC] if shot and sid in SHOT_SIDS else [])
        idx = arr.index(2000) if 2000 in arr else len(arr)
        new_arr = arr[:idx] + extra + arr[idx:]
        key = tuple(new_arr)
        if key not in vlist_cache:
            raw = struct.pack(f"<{len(new_arr)}H", *new_arr)
            vlist_cache[key] = alloc_blob(sec2_alloc, f"ir_vlist_s{sid}", raw,
                                           f"Button SID {sid} {len(new_arr)}-val list", align=2)
        new_lo = vlist_cache[key]
        new_flag = 0x20000 | (len(new_arr) * 2)
        patch(rec_va + 4, struct.pack("<I", new_lo), f"VREC sid {sid} lo -> {len(new_arr)} vals")
        patch(rec_va + 12, struct.pack("<I", new_flag), f"VREC sid {sid} flag -> {new_flag:#x}")

    # ---- 4) Button UI strings & tables (Button Function picker, Help guide, SCP/LV map) ----
    # The label is in feature_sd_loader's state block, next to the switch, so a reload of section 4 cannot part the two.
    # Uncached, as ir_swap.s writes it.
    str_blob = b"Toggle IR channel swap (R<->B).\x00"
    str_at = alloc_blob(sec4_tail_alloc, "ir_btn_strs", str_blob, "IR Swap UI strings")
    s_label = 0xA005FF80 + 0x32
    s_desc = str_at
    lens_label, lens_desc = (int(helpers["symbols"][f"lens_corr_{n}"], 16) for n in ("label", "help")) if lens else (0, 0)

    btn_opts_at = alloc_blob(boot_tail_alloc, "ir_btn_opts",
                             with_shot(with_more(at(BTN_OPT_STOCK, 38 * 12) + struct.pack("<IHHI", NEW_FUNC_VAL, 5, 0, s_label),
                                                 "<IHHI", 5, 0, lens_label, text="label"), shot_label),
                             "Button Function option list")
    btn_opts_n = 39 + shot + more
    for idx in BTN_ROW_INDICES:
        row_va = BTN_ROWS_BASE + idx * 36
        patch(row_va + 12, struct.pack("<I", btn_opts_at), f"btn_row[{idx}] opts -> {btn_opts_n} entries",
              expect=struct.pack("<I", BTN_OPT_STOCK))
        patch(row_va + 16, struct.pack("<I", btn_opts_n), f"btn_row[{idx}] cnt 38 -> {btn_opts_n}",
              expect=struct.pack("<I", 38))

    help_lbl_at = alloc_blob(gap_alloc if extras else boot_tail_alloc, "ir_help_lbl",
                             with_shot(with_more(at(HELP_LBL_STOCK, 37 * 12) + struct.pack("<IHHI", NEW_FUNC_VAL, 5, 0, s_label),
                                                 "<IHHI", 5, 0, lens_label, text="label"), shot_label),
                             "Help labels")
    help_ico_at = alloc_blob(boot_tail_alloc, "ir_help_ico",
                             with_more(at(HELP_ICO_STOCK, 21 * 12) + struct.pack("<IHHI", NEW_FUNC_VAL, 3, 4100, HELP_COND_ZERO),
                                       "<IHHI", 3, 4100, HELP_COND_ZERO),
                             "Help 22-entry icons (RID 4100)")
    help_dsc_at = alloc_blob(boot_alloc, "ir_help_dsc",
                             with_shot(with_more(at(HELP_DSC_STOCK, 37 * 12) + struct.pack("<IHHI", NEW_FUNC_VAL, 5, 0, s_desc),
                                                 "<IHHI", 5, 0, lens_desc, text="help"), shot_desc),
                             "Help descriptions")
    help_n = 38 + shot + more
    for i in range(15):
        h_va = HELP_DESCS_BASE + i * 28
        patch(h_va + 0, struct.pack("<HH", 22 + more, help_n), f"help[{i}] counts ({22 + more}, {help_n})",
              expect=struct.pack("<HH", 21, 37))
        patch(h_va + 8, struct.pack("<I", help_lbl_at), f"help[{i}] lbl -> 38",
              expect=struct.pack("<I", HELP_LBL_STOCK))
        patch(h_va + 12, struct.pack("<I", help_ico_at), f"help[{i}] ico -> 22",
              expect=struct.pack("<I", HELP_ICO_STOCK))
        patch(h_va + 16, struct.pack("<I", help_dsc_at), f"help[{i}] dsc -> 38",
              expect=struct.pack("<I", HELP_DSC_STOCK))
        if i < 14:
            patch(h_va + 26, struct.pack("<H", help_n), f"help[{i}] +0x1a cnt 37 -> {help_n}",
                  expect=struct.pack("<H", 37))

    # 0x60d46358 == 0x60d48924 (37 x 8B) and 0x60d46480 == 0x60d48a4c (37 x 8B)
    scp_id_at = alloc_blob(boot_alloc, "ir_scp_id",
                           with_more(at(0x60D46358, 37 * 8) + struct.pack("<II", NEW_FUNC_VAL, 20), "<II", 20),
                           "SCP/LV 38-entry icon id map")
    scp_ty_at = alloc_blob(boot_alloc, "ir_scp_ty",
                           with_more(at(0x60D46480, 37 * 8) + struct.pack("<II", NEW_FUNC_VAL, 0), "<II", 0),
                           "SCP/LV 38-entry type map")
    for ptr_va, cnt_va, exp_tbl in SCP_ID_SITES:
        patch(ptr_va, struct.pack("<I", scp_id_at), f"{ptr_va:#x} -> scp_id_at", expect=struct.pack("<I", exp_tbl))
        patch(cnt_va, bytes([0x85, 38 + more]), f"{cnt_va:#x} mov 37,d1 -> mov {38 + more},d1", expect=b"\x85\x25")
    for ptr_va, cnt_va, exp_tbl in SCP_TY_SITES:
        patch(ptr_va, struct.pack("<I", scp_ty_at), f"{ptr_va:#x} -> scp_ty_at", expect=struct.pack("<I", exp_tbl))
        patch(cnt_va, bytes([0x85, 38 + more]), f"{cnt_va:#x} mov 37,d1 -> mov {38 + more},d1", expect=b"\x85\x25")

    return {
        "name": "feature_ir_swap",
        "edits": edits,
        "allowlisted_sites": allow,
        "symbols": {
            "ir_swap_hook": hex(out_syms["ir_swap_hook"]),
            "ir_swap_apply": hex(out_syms["ir_swap_apply"]),
            "ir_btn_cat_hook": hex(out_syms["ir_btn_cat_hook"]),
            "ir_btn_exec_hook": hex(out_syms["ir_btn_exec_hook"]),
            "ir_rule_allow_hook": hex(out_syms["ir_rule_allow_hook"]),
            "ir_btn_disp_tbl": hex(disp_at),
            "ir_btn_opts": hex(btn_opts_at),
            "ir_btn_opts_n": hex(btn_opts_n),
        },
    }
