#!/usr/bin/env python3
"""fw.py - One-shot E120 v1.4 firmware inspection tool (base 0x60021020).

  fw.py dis   ADDR [END|+LEN] [--no-atlas]
  fw.py func  ADDR [--max-bytes 0x800] [--no-atlas]
  fw.py read  ADDR LEN [--as hex|u16|s16|u32|ascii|utf16]
  fw.py find  (HEXBYTES | --ascii STR | --utf16 STR | --u32 VAL) [--max N]
  fw.py xref  ADDR [--max N]
  fw.py sym   [QUERY] [--subsystem S] [--limit N]
  fw.py sid   SID [SID ...]
  fw.py space
  fw.py batch SPEC [SPEC ...]
  fw.py info
"""
from __future__ import annotations

import argparse
import bisect
import hashlib
import json
import re
import shlex
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
ROOT = SCRIPT_DIR.parents[1]
sys.path.insert(0, str(SCRIPT_DIR))

import build_em10ii as b
import e120_sections as e120sec

SID_PROP_TABLE = 0x603AA9E0
SID_COUNT = 0x404
VALIDATOR_TABLE = 0x6038FF24
VALIDATOR_RECORDS = 0x2F1
VALIDATOR_STRIDE = 20

LINE_RE = re.compile(r"^\s*([0-9a-f]+):\t(.*)$")
INSN_LINE_RE = re.compile(r"^\s*([0-9a-f]+):\t((?:[0-9a-f]{2} )+)\s*(?:\t(\S+)\s*(.*))?$")
HEX_RE = re.compile(r"0x([0-9a-f]{6,8})\b")
DEC_RE = re.compile(r"(?<![\w(])(-?\d{9,10})(?=[,\s)]|$)")
BRANCH_RE = re.compile(r"^(b(?!set|clr|tst|sch)\w*|call|calls|jmp|jsr)$")
STOP_INSNS = {"ret", "retf", "rets", "rti", "rtm"}


def num(s: str) -> int:
    return int(s, 0)


class Context:
    def __init__(self, root: Path = ROOT):
        self.root = root
        self.cfg = json.loads((root / "port/config/e120.json").read_text())
        self.base = int(self.cfg["stock"]["main_base"], 16)
        self.size = int(self.cfg["stock"]["main_size"])
        self._data: bytes | None = None
        self._atlas_by_addr: dict[int, list[dict]] | None = None
        self._atlas_list: list[dict] | None = None
        self._val_by_sid: dict[int, dict] | None = None

    @property
    def cache_bin(self) -> Path:
        return self.root / "tmp/fwcache/E120_0100.bin"

    def data(self) -> bytes:
        if self._data is not None:
            return self._data
        cb = self.cache_bin
        if cb.exists() and cb.stat().st_size == self.size:
            raw = cb.read_bytes()
            if hashlib.sha256(raw).hexdigest() == self.cfg["stock"]["main_sha256"]:
                self._data = raw
                return raw
        _, _, by_kind = b.check_stock_and_decode(self.cfg)
        raw = by_kind[0x100]["dec"]
        cb.parent.mkdir(parents=True, exist_ok=True)
        cb.write_bytes(raw)
        self._data = raw
        return raw

    def slice_bytes(self, addr: int, n: int) -> bytes:
        o = addr - self.base
        if not 0 <= o < self.size:
            sys.exit(f"address {addr:#x} outside 0x100 [{self.base:#x}..{self.base+self.size:#x})")
        return self.data()[o : o + n]

    def load_atlas(self) -> tuple[dict[int, list[dict]], list[dict]]:
        if self._atlas_list is not None:
            return self._atlas_by_addr, self._atlas_list
        p = self.root / "port/config/e120_atlas.json"
        syms = json.loads(p.read_text()).get("symbols", []) if p.exists() else []
        by: dict[int, list[dict]] = {}
        for s in syms:
            by.setdefault(int(s["addr"], 16), []).append(s)
        self._atlas_by_addr = by
        self._atlas_list = syms
        return by, syms

    def validator_index(self) -> dict[int, dict]:
        if self._val_by_sid is not None:
            return self._val_by_sid
        d = self.data()
        off = VALIDATOR_TABLE - self.base
        idx: dict[int, dict] = {}
        for i in range(VALIDATOR_RECORDS):
            ro = off + i * VALIDATOR_STRIDE
            sid, vflags, lo_tbl, hi_tbl, flag, step = struct.unpack_from("<HHIIIi", d, ro)
            idx[sid] = {
                "rec": i,
                "sid": sid,
                "vflags": vflags,
                "lo": lo_tbl,
                "hi": hi_tbl,
                "flag": flag,
                "step": step,
            }
        self._val_by_sid = idx
        return idx


def disasm_raw(ctx: Context, start: int, end: int) -> list[str]:
    chunk = ctx.slice_bytes(start, end - start)
    with tempfile.NamedTemporaryFile(suffix=".bin") as f:
        f.write(chunk)
        f.flush()
        res = subprocess.run(
            [str(b.OBJDUMP), "-b", "binary", "-m", "mn10300", "-D", f"--adjust-vma={start:#x}", f.name],
            capture_output=True, text=True, check=True,
        )
    return [line for line in res.stdout.splitlines() if LINE_RE.match(line)]


def annotate_lines(ctx: Context, lines: list[str], use_atlas: bool = True) -> list[str]:
    by_addr, _ = ctx.load_atlas() if use_atlas else ({}, [])
    out = []
    for line in lines:
        m = INSN_LINE_RE.match(line)
        notes = []
        if m:
            pc = int(m.group(1), 16)
            if pc in by_addr:
                notes.extend(f"[{s['name']}]" for s in by_addr[pc])
            rest = m.group(4) or ""
            for hm in HEX_RE.finditer(rest):
                v = int(hm.group(1), 16)
                if v in by_addr:
                    notes.append(f"->{by_addr[v][0]['name']}")
            for dm in DEC_RE.finditer(rest):
                v = int(dm.group(1)) & 0xFFFFFFFF
                if v in by_addr:
                    notes.append(f"->{by_addr[v][0]['name']}({v:#x})")
                elif ctx.base <= v < ctx.base + ctx.size:
                    notes.append(f"={v:#x}")
        if notes:
            out.append(f"{line}  ; {' '.join(notes)}")
        else:
            out.append(line)
    return out


def cmd_info(ctx: Context, _args):
    _ = ctx.data()
    print(f"model=E120 base={ctx.base:#x} size={ctx.size} ({ctx.size/1048576:.2f} MiB) end={ctx.base+ctx.size:#x}")
    print(f"stock_sha256={ctx.cfg['stock']['sha256']}")
    print(f"main_sha256={ctx.cfg['stock']['main_sha256']}")


def cmd_space(ctx: Context, _args):
    d = ctx.data()
    info = e120sec.verify_stock_spaces(d)
    c_lo, c_hi = info["boot1_cave"]
    t_lo, t_hi = info["boot1_tail"]
    print(f"boot1_cave : {c_lo:#010x}..{c_hi:#010x}  {c_hi-c_lo:6d} B (resident reset-loaded)")
    print(f"boot1_tail : {t_lo:#010x}..{t_hi:#010x}  {t_hi-t_lo:6d} B (resident tail before 0x60128800)")
    for s in info["sections"]:
        ts = f"{s['tail_start']:#010x}" if s["tail_start"] else "none      "
        print(
            f"sec {s['section']} mask={s['bit_mask']:#04x} {s['dst']:#010x}..{s['loaded_end']:#010x} "
            f"tail={ts} ({s['tail_bytes']:5d} B) ext_gap_end={s['ext_gap_end']:#010x} "
            f"gap={s['ext_gap_end']-s['loaded_end']:6d} B | {s['role']}"
        )


def cmd_dis(ctx: Context, args):
    start = num(args.addr)
    if args.end is None:
        end = start + 0x40
    elif args.end.startswith("+"):
        end = start + num(args.end[1:])
    else:
        end = num(args.end)
    for line in annotate_lines(ctx, disasm_raw(ctx, start, end), not args.no_atlas):
        print(line)


def cmd_func(ctx: Context, args):
    start = num(args.addr)
    end = start + num(args.max_bytes)
    lines = disasm_raw(ctx, start, end)
    kept = []
    max_branch = start
    for line in lines:
        kept.append(line)
        m = INSN_LINE_RE.match(line)
        if not m:
            continue
        pc = int(m.group(1), 16)
        mnem = (m.group(3) or "").lower()
        rest = m.group(4) or ""
        if mnem.startswith("b") or mnem == "jmp":
            hm = re.search(r"\b0x([0-9a-f]+)\b", rest)
            if hm:
                tgt = int(hm.group(1), 16)
                if start <= tgt < end:
                    max_branch = max(max_branch, tgt)
        if mnem in STOP_INSNS and pc >= max_branch:
            break
    for line in annotate_lines(ctx, kept, not args.no_atlas):
        print(line)


def cmd_read(ctx: Context, args):
    addr = num(args.addr)
    n = num(args.len)
    raw = ctx.slice_bytes(addr, n)
    if args.as_fmt == "hex":
        for i in range(0, len(raw), 16):
            print(f"{addr+i:#010x}: {raw[i:i+16].hex(' ')}")
    elif args.as_fmt == "u32":
        for i in range(0, len(raw) - 3, 4):
            v = struct.unpack_from("<I", raw, i)[0]
            print(f"{addr+i:#010x}: {v:#010x} ({v})")
    elif args.as_fmt in ("u16", "s16"):
        fmt = "<H" if args.as_fmt == "u16" else "<h"
        for i in range(0, len(raw) - 1, 2):
            v = struct.unpack_from(fmt, raw, i)[0]
            print(f"{addr+i:#010x}: {v}")
    elif args.as_fmt == "ascii":
        print(repr(raw.decode("latin1")))
    elif args.as_fmt == "utf16":
        print(repr(raw.decode("utf-16-le", errors="replace")))


def cmd_find(ctx: Context, args):
    d = ctx.data()
    if args.ascii is not None:
        pat = args.ascii.encode("latin1")
    elif args.utf16 is not None:
        pat = args.utf16.encode("utf-16-le")
    elif args.u32 is not None:
        pat = struct.pack("<I", num(args.u32) & 0xFFFFFFFF)
    else:
        pat = bytes.fromhex(args.pattern)
    pos = 0
    count = 0
    while count < args.max:
        idx = d.find(pat, pos)
        if idx < 0:
            break
        print(f"{ctx.base + idx:#010x}")
        pos = idx + 1
        count += 1


def cmd_xref(ctx: Context, args):
    tgt = num(args.addr)
    d = ctx.data()
    pat = struct.pack("<I", tgt)
    hits = []
    pos = 0
    while len(hits) < args.max:
        idx = d.find(pat, pos)
        if idx < 0:
            break
        hits.append(("abs32", ctx.base + idx))
        pos = idx + 1
    # Scan rel16/rel32 call/jmp/calls (0xcc/0xcd disp16, 0xdc/0xdd disp32, 0xfc ff/fd disp32)
    b_idx = 0
    n = len(d)
    while b_idx < n - 6 and len(hits) < args.max:
        op = d[b_idx]
        if op in (0xCC, 0xCD):
            rel = struct.unpack_from("<h", d, b_idx + 1)[0]
            if ctx.base + b_idx + rel == tgt:
                hits.append(("rel16", ctx.base + b_idx))
        elif op in (0xDC, 0xDD):
            rel = struct.unpack_from("<i", d, b_idx + 1)[0]
            if ctx.base + b_idx + rel == tgt:
                hits.append(("rel32", ctx.base + b_idx))
        elif op == 0xFC and d[b_idx + 1] in (0xFF, 0xFE):
            rel = struct.unpack_from("<i", d, b_idx + 2)[0]
            if ctx.base + b_idx + rel == tgt:
                hits.append(("calls32", ctx.base + b_idx))
        b_idx += 1
    for kind, a in hits[: args.max]:
        print(f"{kind:8s} {a:#010x}")


def cmd_sym(ctx: Context, args):
    _, syms = ctx.load_atlas()
    q = (args.query or "").lower()
    cnt = 0
    for s in syms:
        if q and q not in s["name"].lower() and q not in s.get("notes", "").lower():
            continue
        if args.subsystem and s.get("subsystem") != args.subsystem:
            continue
        print(f"{s['addr']} {s['status']:8s} {s['subsystem']:8s} {s['name']:24s} ; {s.get('notes','')}")
        cnt += 1
        if cnt >= args.limit:
            break


def cmd_sid(ctx: Context, args):
    d = ctx.data()
    v_idx = ctx.validator_index()
    for s_str in args.sids:
        sid = num(s_str)
        prop_info = ""
        if 0 <= sid < SID_COUNT:
            poff = (SID_PROP_TABLE - ctx.base) + sid * 4
            prop, elem = struct.unpack_from("<HH", d, poff)
            prop_info = f"prop={prop:#06x} elem={elem}"
        v = v_idx.get(sid)
        v_info = f"rec={v['rec']} vflags={v['vflags']:#x} p1={v['lo']:#010x} p2={v['hi']:#010x} flag={v['flag']:#x} step={v['step']}" if v else "no validator"
        print(f"sid {sid:4d}: {prop_info} | {v_info}")


def build_parser():
    ap = argparse.ArgumentParser(prog="fw.py")
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("info")
    sub.add_parser("space")
    p_dis = sub.add_parser("dis")
    p_dis.add_argument("addr")
    p_dis.add_argument("end", nargs="?")
    p_dis.add_argument("--no-atlas", action="store_true")

    p_fn = sub.add_parser("func")
    p_fn.add_argument("addr")
    p_fn.add_argument("--max-bytes", default="0x800")
    p_fn.add_argument("--no-atlas", action="store_true")

    p_rd = sub.add_parser("read")
    p_rd.add_argument("addr")
    p_rd.add_argument("len")
    p_rd.add_argument("--as", dest="as_fmt", default="hex", choices=["hex", "u16", "s16", "u32", "ascii", "utf16"])

    p_fd = sub.add_parser("find")
    p_fd.add_argument("pattern", nargs="?")
    p_fd.add_argument("--ascii")
    p_fd.add_argument("--utf16")
    p_fd.add_argument("--u32")
    p_fd.add_argument("--max", type=int, default=40)

    p_xr = sub.add_parser("xref")
    p_xr.add_argument("addr")
    p_xr.add_argument("--max", type=int, default=40)

    p_sym = sub.add_parser("sym")
    p_sym.add_argument("query", nargs="?")
    p_sym.add_argument("--subsystem")
    p_sym.add_argument("--limit", type=int, default=50)

    p_sid = sub.add_parser("sid")
    p_sid.add_argument("sids", nargs="+")

    p_bat = sub.add_parser("batch")
    p_bat.add_argument("specs", nargs="+")
    return ap


DISPATCH = {
    "info": cmd_info,
    "space": cmd_space,
    "dis": cmd_dis,
    "func": cmd_func,
    "read": cmd_read,
    "find": cmd_find,
    "xref": cmd_xref,
    "sym": cmd_sym,
    "sid": cmd_sid,
}


def main():
    ap = build_parser()
    args = ap.parse_args()
    ctx = Context()
    if args.cmd == "batch":
        for spec in args.specs:
            print(f"=== {spec} ===")
            sub_args = ap.parse_args(shlex.split(spec))
            DISPATCH[sub_args.cmd](ctx, sub_args)
    else:
        DISPATCH[args.cmd](ctx, args)


if __name__ == "__main__":
    main()
