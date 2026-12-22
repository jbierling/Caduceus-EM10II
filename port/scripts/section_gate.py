#!/usr/bin/env python3
"""section_gate.py - Section load-order audit and automatic gate insertion for E120.

On E120 (TruePic VII), boot0 copies 0x60030000..0x60128800 before tasks start.
Sections 1..8 are loaded asynchronously in order by section_load/section_wait:
  section 1 (0x60130000..0x601c9000) -> bit 0 (0x01) @ u8 0xA1C18044
  section 2 (0x60210000..0x603d8000) -> bit 1 (0x02) @ u8 0xA1C18044
  section 3 (0x603f0000..0x60662000) -> bit 2 (0x04) @ u8 0xA1C18044
  section 4 (0x60673000..0x60da5000) -> bit 3 (0x08) @ u8 0xA1C18044
  section 5 (0x60e10000..0x60f8a800) -> bit 4 (0x10) @ u8 0xA1C18044
  section 6 (0x61010000..0x610f2000) -> bit 5 (0x20) @ u8 0xA1C18044
  section 7 (0x61100000..0x61104000) -> bit 6 (0x40) @ u8 0xA1C18044
  section 8 (0x61104000..0x61104000) -> bit 7 (0x80) @ u8 0xA1C18044

Any control transfer from resident head (sec 0) or an earlier section into a
later-loaded section MUST pass through a section gate (placed in <= site_sec)
checking u8 @(0xA1C18044) & (1 << (target_sec - 1)), falling back cleanly
to the displaced stock instruction(s) if the target section is not yet loaded.
"""
from __future__ import annotations

import re
import struct
import subprocess
import tempfile
from pathlib import Path

from e120_sections import MAIN_BASE, RESIDENT_BOOT1_CAVE, RESIDENT_BOOT1_TAIL, SECTION_LOADED_FLAG

HEAD_END = 0x60130000

# Loaded section ranges (stock bounds); extensions are passed dynamically.
STOCK_SECTIONS = {
    1: (0x60130000, 0x601C9000),
    2: (0x60210000, 0x603D8000),
    3: (0x603F0000, 0x60662000),
    4: (0x60673000, 0x60DA5000),
    5: (0x60E10000, 0x60F8A800),
    6: (0x61010000, 0x610F2000),
    7: (0x61100000, 0x61100000),
    8: (0x61104000, 0x61104000),
}

# Verified E120 boot load order: 0 -> 1 -> 2 -> 3 -> 4 -> 5 -> 6 -> 7 (-> 8)
RANK = {0: 0, 1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 6, 7: 7, 8: 8}

# Populated by Phase 1/3 modules if any stock hook uses displaced-instruction gating
GATE_TEMPLATES: dict[int, tuple[str, str, str]] = {}
PTR_TEMPLATES: dict[int, tuple[str, int]] = {}


def section_of(addr: int, ext_ranges: dict[int, tuple[int, int]] | None = None) -> int:
    if MAIN_BASE <= addr < HEAD_END:
        return 0
    if ext_ranges:
        for sec, (lo, hi) in ext_ranges.items():
            if lo <= addr < hi:
                return sec
    for sec, (lo, hi) in STOCK_SECTIONS.items():
        if lo <= addr < hi:
            return sec
    # Resident .data1 copied by boot0 at 0x600211eb..0x60021274 belongs to sec >= 1
    if HEAD_END <= addr < 0x61480FE0:
        return 8
    return -1


def loads_later(target_sec: int, site_sec: int) -> bool:
    if target_sec <= 0 or site_sec < 0:
        return False
    return RANK[target_sec] > RANK[site_sec]


def _branch_target(addr: int, new: bytes) -> int | None:
    if len(new) >= 5 and new[0] in (0xDC, 0xDD):
        return (addr + struct.unpack("<i", new[1:5])[0]) & 0xFFFFFFFF
    if len(new) >= 3 and new[0] in (0xCC, 0xCD):
        return (addr + struct.unpack("<h", new[1:3])[0]) & 0xFFFFFFFF
    return None


def _is_patch_space(addr: int, ext_ranges: dict[int, tuple[int, int]] | None = None) -> bool:
    if RESIDENT_BOOT1_CAVE[0] <= addr < RESIDENT_BOOT1_CAVE[1]:
        return True
    if RESIDENT_BOOT1_TAIL[0] <= addr < RESIDENT_BOOT1_TAIL[1]:
        return True
    tails = [
        (0x601C8F40, 0x601C9000),
        (0x603D7B10, 0x603D8000),
        (0x60661FD0, 0x60662000),
        (0x60DA4E10, 0x60DA5000),
        (0x60F8A3E0, 0x60F8A800),
        (0x610F1E80, 0x610F2000),
    ]
    if any(lo <= addr < hi for lo, hi in tails):
        return True
    if ext_ranges:
        return any(lo <= addr < hi for lo, hi in ext_ranges.values())
    return False


def _hook_edges(edits: list[dict], ext_ranges: dict[int, tuple[int, int]] | None = None):
    for e in edits:
        new = bytes.fromhex(e["new"])
        exp = bytes.fromhex(e["expect"])
        if len(new) > 12 or not exp or set(exp) == {0xFF}:
            continue
        site = int(e["addr"], 16)
        if _is_patch_space(site, ext_ranges):
            continue
        t = _branch_target(site, new)
        if t is not None and _is_patch_space(t, ext_ranges):
            yield e, "jmp", site, t
            continue
        if len(new) == 4:
            v = struct.unpack("<I", new)[0]
            if _is_patch_space(v, ext_ranges) or site in PTR_TEMPLATES:
                yield e, "ptr", site, v


def apply(edits: list[dict], assemble_asm, *, objdump: Path | None = None,
          ext_ranges: dict[int, tuple[int, int]] | None = None,
          gate_pool: tuple[int, int] = (0x6005FA00, 0x60060000)):
    """Rewrite unsafe early->late hooks through section gates in resident boot1 pool."""
    new_edits = list(edits)
    allow: set[tuple[int, int]] = set()
    report: list[dict] = []

    used = sorted((int(e["addr"], 16), int(e["addr"], 16) + len(bytes.fromhex(e["new"]))) for e in edits)
    cur = gate_pool[0]
    for ulo, uhi in used:
        if ulo < gate_pool[1] and uhi > gate_pool[0]:
            cur = max(cur, (uhi + 4 + 3) & ~3)

    for e, kind, site, target in _hook_edges(edits, ext_ranges):
        s_sec = section_of(site, ext_ranges)
        t_sec = section_of(target, ext_ranges)
        if not loads_later(t_sec, s_sec):
            continue
        if kind == "jmp" and site in GATE_TEMPLATES:
            name, fallback_asm, resume_asm = GATE_TEMPLATES[site]
            mask = 1 << (t_sec - 1)
            src = (
                f"    .text\n"
                f"gate_entry:\n"
                f"    movbu ({SECTION_LOADED_FLAG:#x}),d0\n"
                f"    and {mask},d0\n"
                f"    bne 1f\n"
                f"    {fallback_asm}\n"
                f"1:\n"
                f"    jmp GATE_TARGET\n"
            )
            blob = assemble_asm(src, cur, syms={"GATE_TARGET": target})
            if cur + len(blob) > gate_pool[1]:
                raise RuntimeError(f"Gate pool overflow for {name} at {site:#x}")
            new_edits.append({
                "kind": "0x100",
                "addr": f"0x{cur:08x}",
                "expect": "ff" * len(blob),
                "new": blob.hex(),
                "why": f"section_gate({name}, sec{s_sec}->sec{t_sec})",
            })
            # Retarget site jump to gate
            if len(bytes.fromhex(e["new"])) >= 5 and bytes.fromhex(e["new"])[0] in (0xDC, 0xDD):
                op = bytes.fromhex(e["new"])[0]
                disp = cur - site
                patched = bytes([op]) + struct.pack("<i", disp) + bytes.fromhex(e["new"])[5:]
                e["new"] = patched.hex()
                e["why"] = e.get("why", "") + f" [gated@{cur:#x}]"
            else:
                raise RuntimeError(f"Unsupported gated hook form at {site:#x}")
            report.append({"site": site, "gate": cur, "target": target, "name": name})
            cur = (cur + len(blob) + 3) & ~3
        else:
            raise RuntimeError(
                f"SECTION-ORDER AUDIT FAIL: hook at {site:#x} (sec {s_sec}) -> {target:#x} (sec {t_sec}) "
                f"may execute before sec {t_sec} loads, and no gate template is registered"
            )
    return new_edits, allow, report


def _dis_calls_jmps(blob: bytes, base: int, objdump: Path):
    with tempfile.NamedTemporaryFile(suffix=".bin") as f:
        f.write(blob)
        f.flush()
        res = subprocess.run(
            [str(objdump), "-b", "binary", "-m", "mn10300", "-D", f"--adjust-vma={base:#x}", f.name],
            capture_output=True, text=True, check=True,
        )
    edges = []
    for line in res.stdout.splitlines():
        m = re.match(r"^\s*([0-9a-f]+):\s+(?:[0-9a-f]{2} )+\s+(\S+)\s+(.*)$", line)
        if not m:
            continue
        pc = int(m.group(1), 16)
        mnem, rest = m.group(2), m.group(3)
        if mnem in ("call", "calls", "jmp") or mnem.startswith("b"):
            hm = re.search(r"\b0x([0-9a-f]+)\b", rest)
            if hm:
                edges.append((pc, int(hm.group(1), 16)))
    return edges


def reach_audit(edits: list[dict], objdump: Path, gate_addrs: list[int],
                ext_ranges: dict[int, tuple[int, int]] | None = None) -> list[str]:
    """Verify no ungated edit code calls into a section loaded later than its entry site."""
    errors: list[str] = []
    gate_set = set(gate_addrs)
    code_by_addr: dict[int, bytes] = {}
    for e in edits:
        a = int(e["addr"], 16)
        exp = bytes.fromhex(e["expect"])
        if set(exp) == {0xFF} and not e.get("is_data"):
            code_by_addr[a] = bytes.fromhex(e["new"])

    for e, kind, site, target in _hook_edges(edits, ext_ranges):
        if target in gate_set:
            continue
        s_sec = section_of(site, ext_ranges)
        # Walk direct code chunks starting at target (only within same chunk)
        for chunk_addr, blob in code_by_addr.items():
            if chunk_addr <= target < chunk_addr + len(blob):
                for pc, dst in _dis_calls_jmps(blob, chunk_addr, objdump):
                    d_sec = section_of(dst, ext_ranges)
                    if loads_later(d_sec, s_sec) and not _is_patch_space(dst, ext_ranges):
                        errors.append(
                            f"hook {site:#x} (sec {s_sec}) -> {target:#x} transfers at {pc:#x} to {dst:#x} (sec {d_sec})"
                        )
    return errors
