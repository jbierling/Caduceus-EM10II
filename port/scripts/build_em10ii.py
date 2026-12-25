#!/usr/bin/env python3
"""build_em10ii.py - Safe builder, OE packer, MN103 base-ISA auditor & release packager for E120 v1.4."""
from __future__ import annotations

import argparse
import hashlib
import importlib.util
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
ROOT = SCRIPT_DIR.parents[1]
sys.path.insert(0, str(SCRIPT_DIR))

import e120_sections as e120sec
import module_layout as ml
import sec4_ext
import section_gate

CFG_PATH = ROOT / "port/config/e120.json"

TOOLCHAIN_CANDIDATES = [
    Path.home() / "ep7fw-toolchains/mn10300/bin",
    ROOT.parent / "fovea/toolchain/install/bin",
]


def _find_tool(name: str) -> Path:
    for d in TOOLCHAIN_CANDIDATES:
        p = d / f"mn10300-elf-{name}"
        if p.exists():
            return p
    found = shutil.which(f"mn10300-elf-{name}")
    if found:
        return Path(found)
    raise FileNotFoundError(f"mn10300-elf-{name} not found in toolchain candidates or PATH")


class _Tool:
    """A toolchain program, looked up when it is first run: --from-edits must work without the toolchain."""

    def __init__(self, name: str):
        self.name = name

    def __str__(self) -> str:
        return str(_find_tool(self.name))

    __fspath__ = __str__


AS = _Tool("as")
LD = _Tool("ld")
OBJCOPY = _Tool("objcopy")
OBJDUMP = _Tool("objdump")
NM = _Tool("nm")

OE_PERM = [1, 3, 0, 2, 6, 4, 7, 5, 11, 10, 9, 8, 13, 14, 12, 15]
OE_INV_PERM = [0] * 16
for _k, _p in enumerate(OE_PERM):
    OE_INV_PERM[_p] = _k

try:
    import numpy as _np
except ImportError:
    _np = None


def _descramble(data: bytes) -> bytes:
    n = len(data) - (len(data) % 16)
    if _np is not None and n:
        arr = _np.frombuffer(data[:n], dtype=_np.uint8).reshape(-1, 16)
        out = (arr[:, OE_PERM] ^ 0xFF).tobytes()
        return out if n == len(data) else out + data[n:]
    out = bytearray(len(data))
    for g in range(0, n, 16):
        for k in range(16):
            out[g + k] = data[g + OE_PERM[k]] ^ 0xFF
    out[n:] = data[n:]
    return bytes(out)


def _scramble(data: bytes) -> bytes:
    n = len(data) - (len(data) % 16)
    if _np is not None and n:
        arr = _np.frombuffer(data[:n], dtype=_np.uint8).reshape(-1, 16)
        out = (arr[:, OE_INV_PERM] ^ 0xFF).tobytes()
        return out if n == len(data) else out + data[n:]
    out = bytearray(len(data))
    for g in range(0, n, 16):
        for k in range(16):
            out[g + OE_PERM[k]] = data[g + k] ^ 0xFF
    out[n:] = data[n:]
    return bytes(out)


def _sum32_words(buf: bytes) -> int:
    n = len(buf) // 4
    if _np is not None and n:
        return int(_np.frombuffer(buf[: n * 4], dtype="<u4").sum(dtype=_np.uint64)) & 0xFFFFFFFF
    return sum(struct.unpack_from(f"<{n}I", buf)) & 0xFFFFFFFF


def oe_parse(raw: bytes) -> list[dict]:
    comps = []
    off = 0
    while off + 32 <= len(raw):
        hdr = raw[off : off + 32]
        if hdr[:2] not in (b"OE", b"OM", b"OA", b"OL"):
            break
        load_addr, blen, ver, flags = struct.unpack_from("<IIH2xH", hdr, 8)
        body_start = off + 32
        trl_start = body_start + blen
        if trl_start + 32 > len(raw):
            raise RuntimeError(f"Truncated OE block at {off:#x}")
        enc = raw[body_start:trl_start]
        trl = raw[trl_start : trl_start + 32]
        if hdr[:28] != trl[:28]:
            raise RuntimeError(f"OE head/tail mismatch at {off:#x}")
        dec = _descramble(enc) if flags != 0 else enc
        stored_cks = struct.unpack_from("<I", trl, 28)[0]
        total = (_sum32_words(hdr) + _sum32_words(dec) + _sum32_words(trl[:28]) + stored_cks) & 0xFFFFFFFF
        if total != 0:
            raise RuntimeError(f"OE checksum mismatch at {off:#x}: total={total:#x}")
        comps.append({
            "kind": flags,
            "load_addr": load_addr,
            "ver": ver,
            "hdr": hdr,
            "trl": trl,
            "dec": dec,
        })
        off = trl_start + 32
    return comps


def oe_build_component(hdr: bytes, dec: bytes, trl: bytes) -> bytes:
    flags = struct.unpack_from("<H", hdr, 20)[0]
    enc = _scramble(dec) if flags != 0 else dec
    s = (_sum32_words(hdr) + _sum32_words(dec) + _sum32_words(trl[:28])) & 0xFFFFFFFF
    cks = (-s) & 0xFFFFFFFF
    new_trl = trl[:28] + struct.pack("<I", cks)
    return hdr + enc + new_trl


def audit_mn10300_code(blob: bytes, base_addr: int, label: str = "patch") -> None:
    """Enforce MN103 base ISA (no AM33/AM33-2 extensions, no clr aN, no unknown udf)."""
    if not blob:
        return
    with tempfile.NamedTemporaryFile(suffix=".bin") as f:
        f.write(blob)
        f.flush()
        for arch in ("mn10300", "am33-2"):
            res = subprocess.run(
                [str(OBJDUMP), "-b", "binary", "-m", arch, "-D", f"--adjust-vma={base_addr:#x}", f.name],
                capture_output=True, text=True, check=True,
            )
            for line in res.stdout.splitlines():
                m = re.match(r"^\s*([0-9a-f]+):\s+([0-9a-f ]+?)\t(.*)$", line)
                if not m:
                    continue
                addr_s, hex_s, insn = m.groups()
                first_byte = int(hex_s.strip().split()[0], 16)
                insn_s = insn.strip()
                if first_byte in (0xF9, 0xFB, 0xFD):
                    raise RuntimeError(
                        f"ISA AUDIT FAIL ({label}, {arch}) at 0x{addr_s}: forbidden 0x{first_byte:02x}-prefix `{insn_s}`"
                    )
                if "udf" in insn_s.lower() or insn_s.startswith(".byte"):
                    raise RuntimeError(
                        f"ISA AUDIT FAIL ({label}, {arch}) at 0x{addr_s}: non-base-ISA/udf `{insn_s}`"
                    )
                if re.match(r"^clr\s+a[0-3]\b", insn_s):
                    raise RuntimeError(
                        f"ISA AUDIT FAIL ({label}, {arch}) at 0x{addr_s}: forbidden `{insn_s}`"
                    )
                if re.match(r"^(jmp|call|calls)\s", insn_s):
                    hm = re.search(r"\b0x([0-9a-f]+)\b", insn_s)
                    if hm:
                        tgt = int(hm.group(1), 16)
                        if not (0x60021020 <= tgt < 0x61480FE0):
                            raise RuntimeError(
                                f"ISA AUDIT FAIL ({label}) at 0x{addr_s}: branch/call target 0x{tgt:08x} outside 0x100 ({insn_s})"
                            )


def assemble_asm(src_text: str, base_addr: int, syms: dict | None = None, *, audit: bool = True) -> bytes:
    """Assemble MN103 base-ISA source at base_addr (no AM33 extensions)."""
    with tempfile.TemporaryDirectory() as td:
        t = Path(td)
        (t / "mod.s").write_text(src_text)
        defs = []
        for k, v in (syms or {}).items():
            iv = int(v, 16) if isinstance(v, str) else int(v)
            defs.append(f"--defsym={k}={iv:#x}")
        as_defs = [d for d in defs if d.startswith("--defsym=ENABLE_")]
        subprocess.run([str(AS), *as_defs, "-o", str(t / "mod.o"), str(t / "mod.s")], check=True)
        subprocess.run(
            [str(LD), "-Ttext", hex(base_addr), "-e", "0", *defs, "-o", str(t / "mod.elf"), str(t / "mod.o")],
            check=True,
        )
        subprocess.run([str(OBJCOPY), "-O", "binary", str(t / "mod.elf"), str(t / "mod.bin")], check=True)
        blob = (t / "mod.bin").read_bytes()
        if audit:
            audit_mn10300_code(blob, base_addr, f"asm@{base_addr:#x}")
        return blob


def assemble_multi_asm(src_text: str, regions: dict[str, tuple[int, int]], syms: dict | None = None, *,
                       code_ranges_by_sec: dict[str, list[tuple[int, int]]] | None = None,
                       audit: bool = True) -> tuple[dict[str, bytes], dict[str, int]]:
    with tempfile.TemporaryDirectory() as td:
        t = Path(td)
        (t / "mod.s").write_text(src_text)
        defs = []
        for k, v in (syms or {}).items():
            iv = int(v, 16) if isinstance(v, str) else int(v)
            defs.append(f"--defsym={k}={iv:#x}")
        as_defs = [d for d in defs if d.startswith("--defsym=ENABLE_")]
        subprocess.run([str(AS), *as_defs, "-o", str(t / "mod.o"), str(t / "mod.s")], check=True)
        sec_flags = []
        for sec_name, (lo, _) in regions.items():
            if sec_name == ".text":
                sec_flags.extend(["-Ttext", hex(lo)])
            else:
                sec_flags.append(f"--section-start={sec_name}={lo:#x}")
        subprocess.run([str(LD), "-e", "0", *sec_flags, *defs, "-o", str(t / "mod.elf"), str(t / "mod.o")], check=True)
        out: dict[str, bytes] = {}
        for sec_name, (lo, hi) in regions.items():
            bp = t / f"sec_{sec_name.lstrip('.')}.bin"
            subprocess.run([str(OBJCOPY), "-O", "binary", "-j", sec_name, str(t / "mod.elf"), str(bp)], check=True)
            blob = bp.read_bytes()
            if lo + len(blob) > hi:
                raise RuntimeError(f"Section {sec_name} overflow: {lo:#x}..{lo+len(blob):#x} > {hi:#x}")
            out[sec_name] = blob
        nm_out = subprocess.run([str(NM), "-n", str(t / "mod.elf")], capture_output=True, text=True, check=True).stdout
        sym_map = {parts[2]: int(parts[0], 16) for line in nm_out.splitlines() if len(parts := line.split()) == 3}
        if audit:
            for sec_name, (lo, _) in regions.items():
                blob = out[sec_name]
                ranges = code_ranges_by_sec.get(sec_name, []) if code_ranges_by_sec is not None else [(lo, lo + len(blob))]
                for r_lo, r_hi in ranges:
                    if r_hi > r_lo:
                        audit_mn10300_code(blob[r_lo - lo : r_hi - lo], r_lo, f"{sec_name}@{r_lo:#x}")
        return out, sym_map


def check_stock_and_decode(cfg: dict):
    stock_path = ROOT / "firmware/stock" / cfg["stock"]["filename"]
    if not stock_path.exists():
        raise FileNotFoundError(f"Missing stock firmware: {stock_path}")
    stock_bytes = stock_path.read_bytes()
    if len(stock_bytes) != cfg["stock"]["size"]:
        raise RuntimeError(f"Stock size mismatch: {len(stock_bytes)} != {cfg['stock']['size']}")
    sha = hashlib.sha256(stock_bytes).hexdigest()
    if sha != cfg["stock"]["sha256"]:
        raise RuntimeError(f"Stock SHA-256 mismatch: {sha} != {cfg['stock']['sha256']}")
    comps = oe_parse(stock_bytes)
    rebuilt = b"".join(oe_build_component(c["hdr"], c["dec"], c["trl"]) for c in comps)
    if rebuilt != stock_bytes:
        raise RuntimeError("Stock OE round-trip reconstruction mismatch")
    by_kind = {c["kind"]: c for c in comps}
    main = by_kind[0x100]
    if len(main["dec"]) != cfg["stock"]["main_size"]:
        raise RuntimeError(f"Decoded 0x100 size mismatch: {len(main['dec'])}")
    msha = hashlib.sha256(main["dec"]).hexdigest()
    if msha != cfg["stock"]["main_sha256"]:
        raise RuntimeError(f"Decoded 0x100 SHA-256 mismatch: {msha} != {cfg['stock']['main_sha256']}")
    e120sec.verify_stock_spaces(main["dec"])
    return stock_bytes, comps, by_kind


def audit_edits_against_tails(cfg: dict, main_dec: bytes, edits: list[dict], allow_sites: set[tuple[int, int]],
                              ext_ranges: dict[int, tuple[int, int]] | None = None):
    base = int(cfg["stock"]["main_base"], 16)
    regions = []
    for r in cfg["proven_section_tails"]["regions"]:
        lo = int(r["tail_start"], 16)
        hi = int(r["loaded_end"], 16)
        sec = int(r["section"])
        if ext_ranges and sec in ext_ranges:
            hi = max(hi, ext_ranges[sec][1])
        regions.append((lo, hi, r["name"]))
    spans = []
    rows = []
    for e in edits:
        if e.get("kind", "0x100") != "0x100":
            raise RuntimeError(f"Non-0x100 component edit disallowed: {e}")
        addr = int(e["addr"], 16)
        exp = bytes.fromhex(e["expect"])
        new = bytes.fromhex(e["new"])
        if len(exp) != len(new) or not new:
            raise RuntimeError(f"Edit {e['addr']}: expect/new length mismatch")
        off = addr - base
        if not (0 <= off <= len(main_dec) - len(new)):
            raise RuntimeError(f"Edit {e['addr']}: outside decoded 0x100 range")
        if main_dec[off : off + len(exp)] != exp:
            raise RuntimeError(f"Edit {e['addr']}: stock bytes {main_dec[off:off+len(exp)].hex()} != expect {exp.hex()}")
        end = addr + len(new)
        for s_lo, s_hi, s_why in spans:
            if addr < s_hi and s_lo < end:
                raise RuntimeError(f"Overlapping edits: {addr:#x}..{end:#x} and {s_lo:#x}..{s_hi:#x} ({s_why})")
        spans.append((addr, end, e.get("why", "")))
        in_region = next((name for rlo, rhi, name in regions if addr >= rlo and end <= rhi), None)
        if in_region is not None:
            if set(exp) != {0xFF}:
                raise RuntimeError(f"Region {in_region} edit at {addr:#x} overwrites non-0xFF stock bytes!")
            placement = in_region
        else:
            if not any(addr >= alo and end <= ahi for alo, ahi in allow_sites):
                raise RuntimeError(
                    f"SECTION-TAIL POLICY VIOLATION: edit {addr:#x}..{end:#x} ({len(new)} B) "
                    f"not inside proven cave/tail and not allowlisted"
                )
            placement = "allowlisted_hook_or_data"
        rows.append({
            "addr": f"0x{addr:08x}",
            "end": f"0x{end:08x}",
            "size": len(new),
            "changed": sum(x != y for x, y in zip(exp, new)),
            "placement": placement,
            "why": e.get("why", ""),
        })
    return rows


def load_patch_module(name: str):
    p = ROOT / "port/patches" / name / "patch.py"
    if not p.exists():
        raise FileNotFoundError(f"Patch module not found: {p}")
    spec = importlib.util.spec_from_file_location(f"e120_patch_{name}", p)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


TARGETS = {
    "step3_text": ["safety_step3_text"],
    "step4_data": ["safety_step4_data"],
    "step5_noop": ["safety_step5_noop"],
    "sd_loader": ["feature_sd_loader"],
    "caduceus_art": ["safety_step3_text", "feature_sd_loader", "feature_caduceus"],
    "caduceus_cc": ["safety_step3_text", "feature_sd_loader", "feature_caduceus"],
    "caduceus_both": ["safety_step3_text", "feature_sd_loader", "feature_caduceus"],
    "panapring": ["feature_panapring"],
    "caduceus_both_full_ux": [
        "safety_step3_text", "feature_sd_loader", "feature_caduceus",
        "feature_gamma", "feature_split", "feature_art_ux_gpi", "feature_look_icon", "feature_exif_name", "feature_play_name",
        "feature_ir_swap", "feature_custom_buttons", "feature_screenshot", "feature_sharp_off", "feature_nf_look",
        "feature_aspect_pano", "feature_video_rot", "feature_still_fx",
        "feature_crash_log", "feature_panapring",
    ],
}
# all of that, the lens list in Custom Menu A and the looks' settings page (which keeps its setting in the lens
# list's block)
TARGETS["lens_info"] = [*TARGETS["caduceus_both_full_ux"], "feature_lens_info", "feature_look_page"]
# that plus the button function that turns lens corrections off; it goes before feature_ir_swap, which needs its state byte
TARGETS["lens_corr"] = [m for n in TARGETS["lens_info"]
                        for m in (("feature_lens_corr", n) if n == "feature_ir_swap" else (n,))]
# that plus "Shutter in Video"; it goes before feature_custom_buttons, which makes the menu row
TARGETS["movie_s2"] = [m for n in TARGETS["lens_corr"]
                       for m in (("feature_movie_s2", n) if n == "feature_custom_buttons" else (n,))]
# the release: that plus pre-capture and the displays in live view. Both go before feature_lens_corr and feature_ir_swap, which
# need their symbols; feature_osd passes the panel's destroy call on to feature_precap's, so it goes after it
TARGETS["precap_osd"] = [m for n in TARGETS["movie_s2"]
                         for m in (("feature_precap", "feature_osd", n) if n == "feature_lens_corr" else (n,))]
RELEASE_TARGET = "precap_osd"
RELEASE_DOCS = ("RELEASE_NOTES.md", "INSTALL.md", "USER_GUIDE.md")
STATUS_TEXT = ("emulator-tested; partly checked on one camera with nearly identical test builds "
               "(docs/RELEASE_NOTES.md lists what)")
FW_VERSION = "0.5.0"                       # shown on Setup -> Firmware; --release refuses any other tag

# Not in TARGETS, so --package-all never ships them: the recovery build (stock plus one change) that resets the camera's
# settings at every start, and a build to try on the camera.
TEST_TARGETS = {
    "force_defaults": ["recovery_force_defaults"],
}
# v0.4.1 without focusing on half-press in "Shutter in Video"
TEST_TARGETS["movie_s2_noaf"] = ["feature_movie_s2_noaf", *TARGETS["movie_s2"]]
TEST_VERSIONS = {"movie_s2_noaf": "0.3.B"}   # tells a test build apart on the firmware screen


def build_modules(cfg: dict, main_dec: bytes, mod_names: list[str], *, film_entry: str | None = None,
                  version: str = FW_VERSION):
    descriptors = ml.load_modules_config()
    ml.validate_module_set(mod_names, descriptors, film_entry=film_entry)
    helpers = {
        "assemble_asm": assemble_asm,
        "assemble_multi_asm": assemble_multi_asm,
        "audit_mn10300_code": audit_mn10300_code,
        "objdump": OBJDUMP,
        "ROOT": ROOT,
        "version": version,
        "film_entry": film_entry,
        "selected_modules": set(mod_names),
        "symbols": {},
        "boot1_alloc": ml.SectionTailAllocator(0x6005B7C0, 0x6005FA00, align=4),
        "boot1_tail_alloc": ml.SectionTailAllocator(0x60128070, 0x60128800, align=4),
        "sec1_alloc": ml.SectionTailAllocator(0x601C8F40, 0x601C9000, align=4),
        "sec2_alloc": ml.SectionTailAllocator(0x603D7B10, 0x603D8000, align=4),
        "sec4_tail_alloc": ml.SectionTailAllocator(0x60DA4E10, 0x60DA5000, align=4),
        "sec5_alloc": ml.SectionTailAllocator(0x60F8A3E0, 0x60F8A800, align=4),
        "sec6_alloc": ml.SectionTailAllocator(0x610F1E80, 0x610F2000, align=4),
    }
    all_edits: list[dict] = []
    allow_sites: set[tuple[int, int]] = set()
    built: dict[str, dict] = {}
    ext_ranges: dict[int, tuple[int, int]] = {}

    for mname in mod_names:
        mod = load_patch_module(mname)
        res = mod.build(cfg, main_dec, helpers)
        built[mname] = res
        helpers["symbols"].update(res.get("symbols", {}))
        for lo, hi in res.get("allowlisted_sites", []):
            allow_sites.add((lo, hi))
        all_edits.extend(res["edits"])
        for sec_n, rng in (res.get("ext_ranges") or {}).items():
            ext_ranges[int(sec_n)] = tuple(rng)

    ml.check_hook_ownership({m: list(res.get("allowlisted_sites", [])) for m, res in built.items()})
    all_edits, gate_allow, gate_report = section_gate.apply(
        all_edits, assemble_asm, objdump=OBJDUMP, ext_ranges=ext_ranges
    )
    allow_sites.update(gate_allow)
    reach_errs = section_gate.reach_audit(
        all_edits, OBJDUMP, [g["gate"] for g in gate_report], ext_ranges=ext_ranges
    )
    if reach_errs:
        raise RuntimeError("SECTION-ORDER REACH AUDIT FAIL:\n  " + "\n  ".join(reach_errs))

    rows = audit_edits_against_tails(cfg, main_dec, all_edits, allow_sites, ext_ranges=ext_ranges)
    ext_caps = {sec_n: max(0, hi - lo) for sec_n, (lo, hi) in ext_ranges.items()}
    ml.validate_section_capacity(cfg, rows, ext_caps=ext_caps)
    # Strip any extra keys outside om-emu patch.mjs 6 allowed fields when emitting edits
    clean_edits = []
    for e in all_edits:
        ce = {k: e[k] for k in ("kind", "addr", "expect", "new", "why", "source") if k in e}
        ce.setdefault("kind", "0x100")
        clean_edits.append(ce)
    spec = {
        "camera": "E120",
        "modules": mod_names,
        "components": ["0x100"],
        "fw_version": version,
        "edits": clean_edits,
        "allowlisted_sites": [[lo, hi] for lo, hi in sorted(allow_sites)],
        "ext_ranges": {str(n): list(r) for n, r in sorted(ext_ranges.items())},
    }
    return spec, rows


def _sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def cfg_allow_sites(cfg: dict) -> set[tuple[int, int]]:
    """Return verified hook/data ranges from e120.json for toolchain-free --from-edits audit."""
    out: set[tuple[int, int]] = set()
    for hk in cfg.get("hooks", {}).values():
        a = int(hk["site"], 16)
        out.add((a, a + int(hk["length"])))
        for sa, sl in hk.get("extra_sites", []):
            ea = int(sa, 16)
            out.add((ea, ea + int(sl)))
    out.update((int(a, 16), int(a, 16) + n) for a, n in cfg.get("release_sites", {}).get("sites", []))
    return out


def emit_pkg(cfg: dict, stock_bytes: bytes, comps: list[dict], by_kind: dict,
             edits: list[dict], out_pkg: Path, *, single_0x100: bool = False) -> tuple[str, int, int]:
    base = int(cfg["stock"]["main_base"], 16)
    orig_main = by_kind[0x100]
    buf = bytearray(orig_main["dec"])
    total_changed = 0
    for e in edits:
        off = int(e["addr"], 16) - base
        exp = bytes.fromhex(e["expect"])
        new = bytes.fromhex(e["new"])
        assert buf[off : off + len(exp)] == exp
        buf[off : off + len(new)] = new
        total_changed += sum(x != y for x, y in zip(exp, new))
    patched_0100 = oe_build_component(orig_main["hdr"], bytes(buf), orig_main["trl"])

    if single_0x100:
        out_bytes = patched_0100
        expected_kinds = [0x100]
    else:
        # Full 3-block OE image (0x0100 patched + 0x0101 untouched + 0x0106 untouched),
        # matching stock size (69,599,232 B) for E120 OK+Power SD flashing.
        blobs = []
        expected_kinds = []
        for c in comps:
            if c["kind"] == 0x100:
                blobs.append(patched_0100)
            else:
                blobs.append(oe_build_component(c["hdr"], c["dec"], c["trl"]))
            expected_kinds.append(c["kind"])
        out_bytes = b"".join(blobs)
        if len(out_bytes) != len(stock_bytes):
            raise RuntimeError(f"Full E120 OE image length {len(out_bytes)} != stock {len(stock_bytes)}")

    parsed = oe_parse(out_bytes)
    if [p["kind"] for p in parsed] != expected_kinds:
        raise RuntimeError(f"OE component parse mismatch after emit: {[hex(p['kind']) for p in parsed]}")
    diff_bytes = sum(a != b for a, b in zip(orig_main["dec"], parsed[0]["dec"]))
    if diff_bytes != total_changed:
        raise RuntimeError(f"Decoded 0x100 diff count {diff_bytes} != {total_changed}")
    for c_orig, c_new in zip(comps, parsed):
        if c_new["kind"] != 0x100 and c_new["dec"] != c_orig["dec"]:
            raise RuntimeError(f"Safety violation: non-0x100 component {c_new['kind']:#x} was modified!")
    out_pkg.parent.mkdir(parents=True, exist_ok=True)
    out_pkg.write_bytes(out_bytes)
    return hashlib.sha256(out_bytes).hexdigest(), len(out_bytes), diff_bytes


def emit_stock_restore(stock_bytes: bytes, cfg: dict, out_pkg: Path) -> tuple[str, int]:
    sha = hashlib.sha256(stock_bytes).hexdigest()
    if sha != cfg["stock"]["sha256"]:
        raise RuntimeError(f"Stock restore hash mismatch: {sha}")
    out_pkg.parent.mkdir(parents=True, exist_ok=True)
    out_pkg.write_bytes(stock_bytes)
    return sha, len(stock_bytes)


def _release_readme(cfg: dict, tag: str, fw_version: str) -> str:
    return f"""Caduceus for the Olympus OM-D E-M10 Mark II (E120) - {tag}
====================================================================

Firmware screen : CadOS {fw_version}
Entry UX        : both (Color Creator 0..29 + ART Filters)
Status          : {STATUS_TEXT}
Stock base      : {cfg['stock']['filename']} (E120 v1.4)
Stock SHA-256   : {cfg['stock']['sha256']}

SAFETY
------
Unofficial, experimental firmware modification. Flashing can brick the camera or
lose data. Provided "as is", without warranty. Never flash a build for another body.
Keep a dedicated Stock Restore SD card before attempting any hardware flash.

CARD LAYOUT
-----------
DCOLYMP/E1209999.BIN          patched E120 v1.4 firmware (full 3-block OE image)
restore/DCOLYMP/E1209999.BIN  untouched stock E120 v1.4 firmware (to restore stock)
EM10MOD/LOOKS.BIN             starter 32-look EP7B v4 pack (2,624 B)
docs/                         release notes, installation, user guide

FLASH (OK + Power)
------------------
1. Battery 100%. Verify SHA256SUMS.txt on your computer before copying.
2. Copy DCOLYMP/ and EM10MOD/ to a FAT32 SD card root (next to DCIM).
3. Camera off. Hold OK and switch power ON; keep holding OK until the orange card
   access LED lights steady, then release OK.
4. LED solid = writing flash. NEVER power off, open battery door, or pull card.
5. Wait until firmware screen / LED signals completion (~2 min), then power OFF.
6. Delete DCOLYMP/E1209999.BIN from the card before normal shooting.
7. Verify Setup -> Firmware shows "CadOS" and "{fw_version}".
8. Keep EM10MOD/LOOKS.BIN on every card you shoot with: without it the camera
   uses its stock ART filters.

RESTORE TO STOCK
----------------
Copy restore/DCOLYMP/E1209999.BIN to DCOLYMP/E1209999.BIN on the card and flash
using the exact OK + Power procedure above to restore stock v1.4.
"""


def write_release_tree(cfg: dict, stock_bytes: bytes, comps: list[dict], by_kind: dict,
                       spec: dict, dist_dir: Path, *, tag: str, rows: list[dict]) -> dict:
    dcolymp = dist_dir / "DCOLYMP"
    restore = dist_dir / "restore/DCOLYMP"
    em10mod = dist_dir / "EM10MOD"
    for d in (dcolymp, restore, em10mod):
        d.mkdir(parents=True, exist_ok=True)

    patch_bin = dcolymp / cfg["stock"]["card_name"]
    pkg_sha, pkg_len, diff_b = emit_pkg(cfg, stock_bytes, comps, by_kind, spec["edits"], patch_bin)
    rest_bin = restore / cfg["stock"]["card_name"]
    rest_sha, rest_len = emit_stock_restore(stock_bytes, cfg, rest_bin)

    looks_bin = em10mod / "LOOKS.BIN"
    subprocess.run(
        [sys.executable, str(ROOT / "port/scripts/make_starter_looks.py"), "--out", str(looks_bin)],
        check=True, capture_output=True, text=True,
    )
    looks_sha = _sha256(looks_bin)

    fw_ver = spec["fw_version"]
    (dist_dir / "README.txt").write_text(_release_readme(cfg, tag, fw_ver))

    docs = []
    for name in RELEASE_DOCS:
        (dist_dir / "docs").mkdir(exist_ok=True)
        shutil.copyfile(ROOT / "docs" / name, dist_dir / "docs" / name)
        docs.append(name)

    usage = ml.section_usage(rows)
    gap_b = sum(r["size"] for r in rows if "gap" in r["placement"])
    build_info = (
        f"camera: E120\n"
        f"model_name: {cfg['model_name']}\n"
        f"tag: {tag}\n"
        f"firmware_version: {fw_ver}\n"
        f"verification_status: {STATUS_TEXT}\n"
        f"modules: {', '.join(spec.get('modules', []))}\n"
        f"edits_count: {len(spec['edits'])}\n"
        f"changed_bytes_0x100: {diff_b}\n"
        f"section_usage: {json.dumps(usage)}\n"
        f"inter_section_gap_bytes: {gap_b}\n"
        f"stock_sha256: {cfg['stock']['sha256']}\n"
        f"DCOLYMP/E1209999.BIN: {pkg_sha} ({pkg_len} B)\n"
        f"restore/DCOLYMP/E1209999.BIN: {rest_sha} ({rest_len} B)\n"
        f"EM10MOD/LOOKS.BIN: {looks_sha}\n"
    )
    (dist_dir / "BUILD_INFO.txt").write_text(build_info)

    sums = (
        f"{pkg_sha}  DCOLYMP/{cfg['stock']['card_name']}\n"
        f"{rest_sha}  restore/DCOLYMP/{cfg['stock']['card_name']}\n"
        f"{looks_sha}  EM10MOD/LOOKS.BIN\n"
        f"{_sha256(dist_dir / 'BUILD_INFO.txt')}  BUILD_INFO.txt\n"
        f"{_sha256(dist_dir / 'README.txt')}  README.txt\n"
    ) + "".join(f"{_sha256(dist_dir / 'docs' / n)}  docs/{n}\n" for n in docs)
    (dist_dir / "SHA256SUMS.txt").write_text(sums)
    return {
        "dist": str(dist_dir),
        "patch_bin": str(patch_bin),
        "patch_sha": pkg_sha,
        "patch_len": pkg_len,
        "restore_sha": rest_sha,
        "restore_len": rest_len,
        "looks_sha": looks_sha,
        "diff_bytes": diff_b,
    }


def package_all(cfg: dict, stock_bytes: bytes, comps: list[dict], by_kind: dict) -> None:
    builds_dir = ROOT / "build"
    sha_lines: list[str] = []
    audit_lines = [
        "# E120 v1.4 Binary & Section-Tail Audit Report",
        "",
        f"- **Stock Input:** `firmware/stock/{cfg['stock']['filename']}` (`{cfg['stock']['size']:,}` B, SHA-256 `{cfg['stock']['sha256']}`)",
        f"- **Component `0x100` Base / Size:** `{cfg['stock']['main_base']}` / `{cfg['stock']['main_size']:,}` B",
        "- **Inter-Section Gap Rule:** **0 B permitted in uncopied inter-section gaps without explicit extension.**",
        "- **ISA Rule:** **MN103 base ISA only (`0` AM33 extensions, `0` `clr aN`, `0` out-of-range branches).**",
        "- **Bootloader / Lang (`0x0101`, `0x0106`):** verified strictly byte-identical to stock.",
        "",
    ]

    rest_path = builds_dir / "restore/E1209999.BIN"
    rest_sha, rest_len = emit_stock_restore(stock_bytes, cfg, rest_path)
    sha_lines.append(f"{rest_sha}  restore/E1209999.BIN")

    for target, mods in TARGETS.items():
        fe = "art-mode" if target == "caduceus_art" else "color-wheel" if target == "caduceus_cc" else "both" if "feature_caduceus" in mods else None
        spec, rows = build_modules(cfg, by_kind[0x100]["dec"], mods, film_entry=fe)
        spec2, _ = build_modules(cfg, by_kind[0x100]["dec"], mods, film_entry=fe)
        if json.dumps(spec, sort_keys=True) != json.dumps(spec2, sort_keys=True):
            raise RuntimeError(f"Non-deterministic build output for {target}")
        tdir = builds_dir / target
        tdir.mkdir(parents=True, exist_ok=True)
        ep = tdir / "edits.json"
        ep.write_text(json.dumps(spec, indent=2) + "\n")
        pkg_p = tdir / cfg["stock"]["card_name"]
        pkg_sha, pkg_len, diff_b = emit_pkg(cfg, stock_bytes, comps, by_kind, spec["edits"], pkg_p)
        sha_lines.append(f"{_sha256(ep)}  {target}/edits.json")
        sha_lines.append(f"{pkg_sha}  {target}/{cfg['stock']['card_name']}")

        gap_b = sum(r["size"] for r in rows if "gap" in r["placement"])
        audit_lines += [
            f"## Target `{target}` ({', '.join(mods)})",
            f"- **Package:** `build/{target}/{cfg['stock']['card_name']}` (`{pkg_len:,}` B, SHA-256 `{pkg_sha}`)",
            f"- **0x0100 Modified:** `{len(rows)}` spans, `{diff_b}` bytes modified, `{gap_b}` B in inter-section gaps; `0x0101`/`0x0106` untouched.",
            "- **Determinism / Base-ISA / OE Checksum Audits:** PASS.",
            "",
        ]

    (builds_dir / "SHA256SUMS.txt").write_text("\n".join(sha_lines) + "\n")
    audit_path = ROOT / "port/docs/test_logs/binary_audit.md"
    audit_path.parent.mkdir(parents=True, exist_ok=True)
    audit_path.write_text("\n".join(audit_lines) + "\n")
    print(f"Packaged all {len(TARGETS)} targets + stock restore -> {builds_dir / 'SHA256SUMS.txt'} & {audit_path}")


def main():
    ap = argparse.ArgumentParser(description="Build & audit Caduceus-EM10II E120 v1.4 firmware patches")
    ap.add_argument("--module", choices=sorted([*TARGETS, *TEST_TARGETS]), help="Predefined build target")
    ap.add_argument("--modules", help="Comma-separated explicit module list")
    ap.add_argument("--film-entry", default="both", choices=["art-mode", "color-wheel", "both"])
    ap.add_argument("--emit-edits", nargs="?", const="", help="Write om-emu compatible edits.json")
    ap.add_argument("--from-edits", help="Audit & pack a frozen edits.json")
    ap.add_argument("--release", metavar="TAG", help="Build a release bundle (port/releases/<TAG>/ + dist/<TAG>/)")
    ap.add_argument("--package-all", action="store_true", help="Build, audit, and package all targets + binary_audit.md")
    ap.add_argument("--package", action="store_true", help="Emit patched E1209999.BIN (full 3-block OE)")
    ap.add_argument("--pkg-0x100-only", action="store_true", help="Emit 0x0100-only OE slice instead of full 3-block image")
    ap.add_argument("--dist", help="Release tree directory (for --release or --from-edits)")
    ap.add_argument("--out", help="Output .BIN path (defaults to build/<target>/E1209999.BIN)")
    ap.add_argument("--verify-determinism", action="store_true", help="Build twice and verify identical bytes")
    args = ap.parse_args()

    cfg = json.loads(CFG_PATH.read_text())
    stock_bytes, comps, by_kind = check_stock_and_decode(cfg)
    main_dec = by_kind[0x100]["dec"]

    if args.package_all:
        package_all(cfg, stock_bytes, comps, by_kind)
        return

    if args.release:
        tag = args.release
        if tag != f"v{FW_VERSION}":
            raise SystemExit(f"--release {tag}: this source is v{FW_VERSION}; an earlier release is never rebuilt over its files")
        mod_names = list(TARGETS[RELEASE_TARGET])
        spec, rows = build_modules(cfg, main_dec, mod_names, film_entry="both")
        spec2, _ = build_modules(cfg, main_dec, mod_names, film_entry="both")
        if json.dumps(spec, sort_keys=True) != json.dumps(spec2, sort_keys=True):
            raise RuntimeError("Non-deterministic release build output!")
        rel_dir = ROOT / "port/releases" / tag
        rel_dir.mkdir(parents=True, exist_ok=True)
        ep = rel_dir / "edits.json"
        ep.write_text(json.dumps(spec, indent=2) + "\n")
        dist_dir = Path(args.dist) if args.dist else ROOT / "dist" / tag
        rel_out = write_release_tree(cfg, stock_bytes, comps, by_kind, spec, dist_dir, tag=tag, rows=rows)
        manifest = {
            "version": tag.lstrip("v"),
            "camera": "E120",
            "model_name": cfg["model_name"],
            "firmware_version": cfg["firmware_version"],
            "option": "Option A (Pure Flash/ROM-Patch Port, full 3-block OE with 0x0100 patched only)",
            "verification_status": STATUS_TEXT,
            "target": RELEASE_TARGET,
            "film_entry": "both",
            "modules": mod_names,
            "stock_bin_sha256": cfg["stock"]["sha256"],
            "stock_main_0x100_sha256": cfg["stock"]["main_sha256"],
            "edits_json_sha256": _sha256(ep),
            "packaged_e1209999_sha256": rel_out["patch_sha"],
            "packaged_e1209999_bytes": rel_out["patch_len"],
            "edits_count": len(spec["edits"]),
            "changed_bytes": rel_out["diff_bytes"],
            "boot1_cave_used_bytes": ml.section_usage(rows).get("boot1_cave", 0),
            "inter_section_gap_bytes": sum(r["size"] for r in rows if "gap" in r["placement"]),
        }
        (rel_dir / "MANIFEST.json").write_text(json.dumps(manifest, indent=2) + "\n")
        print(f"Release {tag} ready -> {dist_dir} ({rel_out['patch_len']:,} B, sha256={rel_out['patch_sha']})")
        return

    if args.from_edits:
        spec = json.loads(Path(args.from_edits).read_text())
        edits = spec["edits"]
        ext = {int(n): tuple(r) for n, r in (spec.get("ext_ranges") or {}).items()}
        if any(n != 4 or r[0] != sec4_ext.STOCK_END or r[1] not in {e for _, e in sec4_ext.REGIONS.values()} for n, r in ext.items()):
            raise RuntimeError(f"from-edits: section extension not known to this source: {ext}")
        rows = audit_edits_against_tails(cfg, main_dec, edits, cfg_allow_sites(cfg), ext_ranges=ext)
        ml.validate_section_capacity(cfg, rows, ext_caps={n: hi - lo for n, (lo, hi) in ext.items()})
        print(f"from-edits audit OK (cfg allowlist): {len(edits)} edits, {sum(r['changed'] for r in rows)} bytes changed")
        if args.dist:
            dist_dir = Path(args.dist)
            tag = Path(args.from_edits).parent.name
            rel_out = write_release_tree(cfg, stock_bytes, comps, by_kind, spec, dist_dir, tag=tag, rows=rows)
            print(f"Built release tree {dist_dir} ({rel_out['patch_len']:,} B, sha256={rel_out['patch_sha']})")
        if args.package:
            out_p = Path(args.out) if args.out else ROOT / "build/from_edits/E1209999.BIN"
            sha, sz, chg = emit_pkg(cfg, stock_bytes, comps, by_kind, edits, out_p, single_0x100=args.pkg_0x100_only)
            print(f"wrote {out_p} ({sz} B, changed={chg} B, sha256={sha})")
        return

    if args.modules:
        mod_names = [m.strip() for m in args.modules.split(",") if m.strip()]
    elif args.module:
        mod_names = list((TARGETS | TEST_TARGETS)[args.module])
    else:
        print("Specify --module, --modules, --release, --package-all, or --from-edits", file=sys.stderr)
        sys.exit(2)

    fe = args.film_entry if "feature_caduceus" in mod_names else None
    if args.module == "caduceus_art":
        fe = "art-mode"
    elif args.module == "caduceus_cc":
        fe = "color-wheel"
    elif args.module in ("caduceus_both", "caduceus_both_full_ux"):
        fe = "both"

    version = TEST_VERSIONS.get(args.module, FW_VERSION)
    spec, rows = build_modules(cfg, main_dec, mod_names, film_entry=fe, version=version)
    if args.verify_determinism:
        spec2, _ = build_modules(cfg, main_dec, mod_names, film_entry=fe, version=version)
        if json.dumps(spec, sort_keys=True) != json.dumps(spec2, sort_keys=True):
            raise RuntimeError("Non-deterministic build output!")

    total_chg = sum(r["changed"] for r in rows)
    usage = ml.section_usage(rows)
    print(f"Build OK ({mod_names}, film_entry={fe}): {len(spec['edits'])} edits, {total_chg} B changed, usage={usage}")

    if args.emit_edits is not None:
        ep = Path(args.emit_edits) if args.emit_edits else ROOT / f"build/{args.module or 'custom'}/edits.json"
        ep.parent.mkdir(parents=True, exist_ok=True)
        ep.write_text(json.dumps(spec, indent=2) + "\n")
        print(f"wrote {os.path.relpath(ep, ROOT)}")

    if args.package:
        out_p = Path(args.out) if args.out else ROOT / f"build/{args.module or 'custom'}/E1209999.BIN"
        sha, sz, chg = emit_pkg(cfg, stock_bytes, comps, by_kind, spec["edits"], out_p, single_0x100=args.pkg_0x100_only)
        print(f"wrote {out_p} ({sz} B, changed={chg} B, sha256={sha})")


if __name__ == "__main__":
    main()
