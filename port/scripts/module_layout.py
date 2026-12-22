#!/usr/bin/env python3
"""module_layout.py - Section-tail allocator and dependency/capacity checks for Caduceus-EM10II."""
from __future__ import annotations

import json
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MODULES_JSON = ROOT / "port/config/modules.json"


class LayoutError(RuntimeError):
    pass


@dataclass
class Placement:
    name: str
    addr: int
    size: int


@dataclass
class SectionTailAllocator:
    """Monotonic bump allocator over a 0xFF section tail/cave/extension window."""
    start: int
    end: int
    align: int = 4
    head_guard: int = 0
    tail_guard: int = 0
    cursor: int = field(init=False)
    placements: list[Placement] = field(default_factory=list)

    def __post_init__(self) -> None:
        self.cursor = self.start + self.head_guard

    @property
    def free(self) -> int:
        return max(0, (self.end - self.tail_guard) - self.cursor)

    def allocate(self, name: str, size: int, *, align: int | None = None) -> int:
        if size <= 0:
            raise LayoutError(f"invalid allocation size {size} for {name}")
        a = align or self.align
        addr = (self.cursor + a - 1) & ~(a - 1)
        limit = self.end - self.tail_guard
        if addr + size > limit:
            raise LayoutError(
                f"allocator {self.start:#x}..{self.end:#x} overflow for {name} "
                f"({size} B at {addr:#x} > limit {limit:#x}; free={self.free} B)"
            )
        self.placements.append(Placement(name=name, addr=addr, size=size))
        self.cursor = addr + size
        return addr


def load_modules_config(path: Path = MODULES_JSON) -> dict:
    data = json.loads(path.read_text())
    return data.get("modules", data)


def validate_descriptors(descriptors: dict) -> None:
    for name, desc in descriptors.items():
        for dep in desc.get("depends_on", []):
            if dep not in descriptors:
                raise LayoutError(f"{name}: dependency {dep!r} is not a known module")
        for conflict in desc.get("conflicts", []):
            if conflict not in descriptors:
                raise LayoutError(f"{name}: conflict {conflict!r} is not a known module")
        if not desc.get("sections"):
            continue
        for sec in desc["sections"]:
            if not isinstance(sec, int) or sec < 0:
                raise LayoutError(f"{name}: invalid section {sec!r}")
        if "estimated_bytes" not in desc:
            raise LayoutError(f"{name}: missing estimated_bytes")


def validate_module_set(selected: list[str], descriptors: dict, *, film_entry: str | None = None) -> None:
    validate_descriptors(descriptors)
    for name in selected:
        if name not in descriptors:
            raise LayoutError(f"unknown module: {name!r}")
    if len(set(selected)) != len(selected):
        raise LayoutError(f"duplicate modules in selection: {selected}")

    sel = set(selected)
    for name in selected:
        desc = descriptors[name]
        for dep in desc.get("depends_on", []):
            if dep not in sel:
                raise LayoutError(f"{name}: missing dependency {dep!r}")
        for conflict in desc.get("conflicts", []):
            if conflict in sel:
                raise LayoutError(f"{name}: conflicts with selected module {conflict!r}")

    if "feature_caduceus" in sel:
        modes = descriptors["feature_caduceus"].get("entry_modes", [])
        if film_entry not in modes:
            raise LayoutError(f"feature_caduceus: film_entry must be one of {modes}, got {film_entry!r}")
    elif film_entry is not None:
        raise LayoutError("--film-entry requires feature_caduceus in selected module set")


def check_hook_ownership(claims: dict[str, list[tuple[int, int]]]) -> None:
    """Fail closed when two modules claim overlapping stock hook/data ranges."""
    claimed: list[tuple[int, int, str]] = []
    for mname, spans in claims.items():
        for lo, hi in spans:
            for olo, ohi, oname in claimed:
                if lo < ohi and olo < hi:
                    raise LayoutError(
                        f"hook collision: {mname} claims {lo:#x}..{hi:#x}, "
                        f"already claimed by {oname} {olo:#x}..{ohi:#x}"
                    )
            claimed.append((lo, hi, mname))


def section_usage(rows: list[dict]) -> dict[str, int]:
    """Sum written bytes per placement region from audit rows."""
    out: dict[str, int] = {}
    for row in rows:
        placement = row.get("placement", "")
        if placement == "allowlisted_hook_or_data":
            continue
        out[placement] = out.get(placement, 0) + int(row.get("size", 0))
    return out


def validate_section_capacity(cfg: dict, rows: list[dict], *, ext_caps: dict[int, int] | None = None) -> None:
    caps: dict[str, int] = {}
    for r in cfg["proven_section_tails"]["regions"]:
        caps[r["name"]] = int(r["bytes"])
    if ext_caps:
        for sec_num, extra in ext_caps.items():
            key = f"section_{sec_num}_tail"
            caps[key] = caps.get(key, 0) + extra
    for placement, used in sorted(section_usage(rows).items()):
        cap = caps.get(placement)
        if cap is None:
            raise LayoutError(f"edit placed in unknown placement {placement!r}")
        if used > cap:
            raise LayoutError(f"{placement}: {used} B written exceeds {cap} B capacity")
