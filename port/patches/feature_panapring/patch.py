"""feature_panapring: Panasonic lens aperture-ring support (SSC polling + Av override)."""
from __future__ import annotations

from pathlib import Path

# Section 1 lens SSC hook sites (site_va, expected_bytes_hex, resume_or_target_symbol)
SEC1_HOOKS = [
    (0x60146478, "0004fcdcb4fdbfa1", "pana_init_clr_hook",  "Clear panapring state on lens table init"),
    (0x6014D849, "85c0fccc5000c0a1", "pana_ptr_reset_hook", "Clear panapring state on lens ctx pointer reset"),
    (0x60151AE3, "174e10f8ef02",     "pana_pkt_parse_hook", "Decode Panasonic aperture-ring 2-byte SSC field"),
    (0x601601CF, "f8c808f85101",     "pana_cmd_tx_hook",    "Set aperture-ring sub-field request bit in SSC cmd"),
    (0x601601E2, "82fca4d4df8261",   "pana_cmd_state_hook", "Clear panapring state on SSC command idle/error"),
    (0x6016028C, "dda217fffff010",   "pana_rx_len_a_hook",  "Validate extended SSC RX length before parse (site A)"),
    (0x60160BDC, "4308828b1f",       "pana_rx_done_hook",   "Clear panapring state on SSC completion/idle"),
    (0x60160C7D, "ddb10dfffff010",   "pana_rx_len_b_hook",  "Validate extended SSC RX length before parse (site B)"),
    (0x60161CC1, "9308bf00c905",     "pana_poll_req_hook",  "Enable bit 0 aperture-ring polling on Panasonic lenses"),
]

# Section 3 AE aperture override hook sites
SEC3_HOOKS = [
    (0x605B273C, "dd4844acffc00c", "pana_av_hook_273c", "Override prop_get(0x80ca) with Panasonic ring Av (site 1)"),
    (0x605B384E, "dd3633acffc00c", "pana_av_hook_384e", "Override prop_get(0x80ca) with Panasonic ring Av (site 2)"),
]

# The camera's F-number step routines (every lens): the nearest step only while a Panasonic ring sets the aperture
EV_HOOKS = [
    (0x605AD4ED, "81190cadc01b", "pana_ev_third", "Aperture value to 1/3 EV step: nearest step while the Panasonic ring is in use"),
    (0x605AD511, "81190cadc017", "pana_ev_half",  "Aperture value to 1/2 EV step: nearest step while the Panasonic ring is in use"),
    (0x605AD531, "180ca000c013", "pana_ev_full",  "Aperture value to 1 EV step: nearest step while the Panasonic ring is in use"),
]


def _make_padded_jmp(assemble_asm, site: int, target: int, slot_len: int) -> bytes:
    jmp = assemble_asm("    .text\n    jmp TGT\n", site, syms={"TGT": target}, audit=False)
    if len(jmp) != 5:
        raise RuntimeError(f"feature_panapring: expected 5 B jmp at {site:#x}, got {len(jmp)}")
    if slot_len < 5:
        raise RuntimeError(f"feature_panapring: slot_len {slot_len} < 5 at {site:#x}")
    return jmp + (b"\xCB" * (slot_len - 5))


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    base = int(cfg["stock"]["main_base"], 16)
    alloc = helpers["boot1_alloc"]

    # 20 B zero-initialized state struct in boot0-copied SDRAM, accessed via 0xA005xxxx uncached alias
    state_at = alloc.allocate("panapring_state", 20, align=4)
    state_u = state_at | 0x40000000

    sec3_max = 336
    sec1_max = 1152
    ev_max = 112
    sec3_at = alloc.allocate("panapring_sec3_code", sec3_max, align=4)
    sec1_at = alloc.allocate("panapring_sec1_code", sec1_max, align=4)
    ev_at = alloc.allocate("panapring_ev_code", ev_max, align=4)

    src = (Path(__file__).resolve().parent / "panapring.s").read_text()
    secs, out_syms = helpers["assemble_multi_asm"](
        src,
        regions={
            ".text": (sec3_at, sec3_at + sec3_max),
            ".text_sec1": (sec1_at, sec1_at + sec1_max),
            ".text_ev": (ev_at, ev_at + ev_max),
        },
        syms={
            "PANA_RING_AV":     state_u + 0x00,
            "PANA_VALID":       state_u + 0x04,
            "PANA_LENS_PTR":    state_u + 0x08,
            "PANA_LENS_INFO":   state_u + 0x0C,
            "PANA_LENS_MAKER":  state_u + 0x10,
            "PROP_GET":         0x60076B84,
            "LENS_GET_CTX":     0x6014D92A,
            "LENS_GET_CTX2":    0x6014D958,
            "LENS_IS_PANA":     0x60150089,
            "LENS_GET_INFO":    0x601500CD,
            "SSC_PARSE_PKT":    0x60151A2E,
            "SSC_DECODE_U16":   0x601734A2,
            "MODE_GET":         0x6029946A,
            "SUBMODE_GET":      0x605B49AF,
            "RESUME_INIT_CLR":  0x60146480,
            "RESUME_PTR_RESET": 0x6014D851,
            "RESUME_PKT_PARSE": 0x60151AE9,
            "RESUME_CMD_TX":    0x601601D5,
            "RESUME_CMD_STATE": 0x601601E9,
            "RESUME_RX_LEN_A":  0x60160293,
            "BAIL_RX_LEN_A":    0x601602B9,
            "RESUME_RX_DONE":   0x60160BE1,
            "RESUME_RX_LEN_B":  0x60160C84,
            "RESUME_POLL_NULL": 0x60161CC7,
            "RESUME_POLL_OK":   0x60161CCA,
            "RESUME_AV_273C":   0x605B2743,
            "RESUME_AV_384E":   0x605B3855,
        },
        audit=True,
    )
    sec3_blob = secs[".text"]
    sec1_blob = secs[".text_sec1"]
    ev_blob = secs[".text_ev"]

    edits = [
        {
            "kind": "0x100",
            "addr": f"0x{state_at:08x}",
            "expect": "ff" * 20,
            "new": "00" * 20,
            "why": f"Panapring uncached state struct (20 B @ {state_u:#x})",
        },
        {
            "kind": "0x100",
            "addr": f"0x{sec3_at:08x}",
            "expect": "ff" * len(sec3_blob),
            "new": sec3_blob.hex(),
            "why": f"Panapring Sec 3 prop_get(0x80ca) Av override ({len(sec3_blob)} B)",
        },
        {
            "kind": "0x100",
            "addr": f"0x{sec1_at:08x}",
            "expect": "ff" * len(sec1_blob),
            "new": sec1_blob.hex(),
            "why": f"Panapring Sec 1 lens-SSC handshake & ring decode ({len(sec1_blob)} B)",
        },
        {
            "kind": "0x100",
            "addr": f"0x{ev_at:08x}",
            "expect": "ff" * len(ev_blob),
            "new": ev_blob.hex(),
            "why": f"Panapring F-number steps ({len(ev_blob)} B)",
        },
    ]

    allow_sites: list[tuple[int, int]] = []

    for site, exp_hex, sym_name, why in SEC1_HOOKS + SEC3_HOOKS + EV_HOOKS:
        exp = bytes.fromhex(exp_hex)
        actual = main_dec[site - base : site - base + len(exp)]
        assert actual == exp, f"unexpected bytes at {site:#x}: {actual.hex()} != {exp_hex}"
        patched = _make_padded_jmp(helpers["assemble_asm"], site, out_syms[sym_name], len(exp))
        edits.append({
            "kind": "0x100",
            "addr": f"0x{site:08x}",
            "expect": exp.hex(),
            "new": patched.hex(),
            "why": why,
        })
        allow_sites.append((site, site + len(exp)))

    return {
        "name": "feature_panapring",
        "edits": edits,
        "allowlisted_sites": allow_sites,
        "symbols": {
            "panapring_state": hex(state_u),
            "pana_prop_av_wrap": hex(out_syms["pana_prop_av_wrap"]),
            "pana_av_hook_273c": hex(out_syms["pana_av_hook_273c"]),
            "pana_av_hook_384e": hex(out_syms["pana_av_hook_384e"]),
            "pana_pkt_parse_hook": hex(out_syms["pana_pkt_parse_hook"]),
            "pana_poll_req_hook": hex(out_syms["pana_poll_req_hook"]),
            "pana_cmd_tx_hook": hex(out_syms["pana_cmd_tx_hook"]),
        },
    }
