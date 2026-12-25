#!/usr/bin/env python3
"""Pre-flight verifier and safe SD card stager for Caduceus-EM10II releases.

Verifies `SHA256SUMS.txt`, validates all 3 OE updater components (0x0100, 0x0101,
0x0106) and their OE checksums, validates `EM10MOD/LOOKS.BIN` (`EP7B` v3/v4 CRC),
and optionally stages either the Stock Restore SD card (`--stage-restore`) or
the Caduceus Flash/Runtime SD card (`--sd-root ... --confirm-restore-card-ready`).
"""

from __future__ import annotations

import argparse
import hashlib
import json
import shutil
import struct
import sys
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))

from build_em10ii import (  # noqa: E402
    CFG_PATH,
    ROOT,
    oe_parse,
)

LOOKS_MAGIC = b"EP7B"
EXPECTED_STOCK_SIZE = 69_599_232


def load_cfg() -> dict:
    return json.loads(CFG_PATH.read_text(encoding="utf-8"))


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        while chunk := f.read(1024 * 1024):
            h.update(chunk)
    return h.hexdigest()


def verify_oe_package(bin_path: Path, expected_label: str, stock_bin: Path | None = None) -> None:
    data = bin_path.read_bytes()
    if len(data) != EXPECTED_STOCK_SIZE:
        raise SystemExit(
            f"{expected_label}: expected {EXPECTED_STOCK_SIZE:,} B, got {len(data):,} B ({bin_path})"
        )
    comps = {c["kind"]: c["dec"] for c in oe_parse(data)}
    expected_cids = {0x0100, 0x0101, 0x0106}
    if set(comps.keys()) != expected_cids:
        raise SystemExit(
            f"{expected_label}: unexpected OE components {[hex(c) for c in sorted(comps)]}"
        )

    if stock_bin is not None and stock_bin.is_file():
        stock_comps = {c["kind"]: c["dec"] for c in oe_parse(stock_bin.read_bytes())}
        for cid in (0x0101, 0x0106):
            if comps[cid] != stock_comps[cid]:
                raise SystemExit(
                    f"{expected_label}: non-code OE block 0x{cid:04X} differs from stock!"
                )
        diff_cnt = sum(a != b for a, b in zip(comps[0x0100], stock_comps[0x0100]))
        if diff_cnt == 0:
            raise SystemExit(f"{expected_label}: 0x0100 block has 0 modified bytes vs stock!")
        print(
            f"[OK] {expected_label}: 3 OE blocks valid, checksums=0, "
            f"0x0101/0x0106 stock-identical, 0x0100 diff={diff_cnt} B"
        )
    else:
        print(f"[OK] {expected_label}: 3 OE blocks valid, checksums=0 ({len(data):,} B)")


def verify_looks_bin(looks_path: Path) -> None:
    import zlib

    data = looks_path.read_bytes()
    if len(data) < 64:
        raise SystemExit(f"LOOKS.BIN too short ({len(data)} B): {looks_path}")
    magic, ver, hdr_len, fw_build, payload_len, stored_crc = struct.unpack_from("<4sHHIII", data, 0)
    if magic != LOOKS_MAGIC:
        raise SystemExit(f"LOOKS.BIN bad magic {magic!r}, expected {LOOKS_MAGIC!r}")
    if ver not in (3, 4) or hdr_len != 64:
        raise SystemExit(f"LOOKS.BIN unsupported header ver={ver} hdr_len={hdr_len}")
    n, rec_len, _res, ext_crc, ext_len = struct.unpack_from("<HHIIH", data, 24)
    if not (1 <= n <= 32) or rec_len != 64 or payload_len != 64 * n:
        raise SystemExit(f"LOOKS.BIN malformed record table: n={n} rec_len={rec_len} payload={payload_len}")
    v3_end = 64 + payload_len
    expected_ext = (n * ext_len) if ver == 4 else 0
    if len(data) != v3_end + expected_ext:
        raise SystemExit(f"LOOKS.BIN size mismatch: got {len(data)} B, expected {v3_end + expected_ext} B")
    calc_crc = zlib.crc32(data[:16] + data[20:v3_end]) & 0xFFFFFFFF
    if stored_crc != calc_crc:
        raise SystemExit(f"LOOKS.BIN CRC32 mismatch: stored=0x{stored_crc:08X} calc=0x{calc_crc:08X}")
    if ver == 4:
        calc_ext_crc = zlib.crc32(data[v3_end:]) & 0xFFFFFFFF
        if ext_crc != calc_ext_crc:
            raise SystemExit(f"LOOKS.BIN ext CRC32 mismatch: stored=0x{ext_crc:08X} calc=0x{calc_ext_crc:08X}")
    print(f"[OK] LOOKS.BIN: magic=EP7B v{ver} fw={fw_build}, count={n}, {len(data):,} B, CRC32=0x{calc_crc:08X}")


def verify_dist_tree(dist_dir: Path) -> dict[str, str]:
    sums_path = dist_dir / "SHA256SUMS.txt"
    if not sums_path.is_file():
        raise SystemExit(f"Missing {sums_path}")

    cfg = load_cfg()
    stock_sha = cfg["stock"]["sha256"]

    expected_hashes: dict[str, str] = {}
    for line in sums_path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line:
            continue
        digest, rel = line.split(None, 1)
        rel = rel.strip()
        target = dist_dir / rel
        if not target.is_file():
            raise SystemExit(f"Missing release file referenced in SHA256SUMS.txt: {target}")
        actual = sha256_file(target)
        if actual != digest:
            raise SystemExit(f"SHA-256 mismatch for {rel}: expected {digest}, got {actual}")
        expected_hashes[rel] = actual
        print(f"[OK] SHA-256 {rel}: {actual}")

    restore_bin = dist_dir / "restore" / "DCOLYMP" / "E1209999.BIN"
    if restore_bin.is_file():
        if sha256_file(restore_bin) != stock_sha:
            raise SystemExit("restore/DCOLYMP/E1209999.BIN does not match stock E120 v1.4 hash!")
        verify_oe_package(restore_bin, "restore/DCOLYMP/E1209999.BIN")

    stock_ref: Path | None = restore_bin if restore_bin.is_file() else None
    if stock_ref is None:
        stock_candidate = ROOT / "firmware" / cfg["stock"]["filename"]
        if stock_candidate.is_file():
            stock_ref = stock_candidate

    verify_oe_package(dist_dir / "DCOLYMP" / "E1209999.BIN", "DCOLYMP/E1209999.BIN", stock_ref)
    looks = dist_dir / "EM10MOD" / "LOOKS.BIN"
    if looks.is_file():
        verify_looks_bin(looks)
    return expected_hashes


def stage_to_sd(dist_dir: Path, sd_root: Path, stage_restore: bool, hashes: dict[str, str]) -> None:
    if not sd_root.is_dir():
        raise SystemExit(f"SD root does not exist or is not mounted: {sd_root}")

    dcolymp = sd_root / "DCOLYMP"
    dcolymp.mkdir(parents=True, exist_ok=True)
    dst_bin = dcolymp / "E1209999.BIN"

    if stage_restore:
        src_bin = dist_dir / "restore" / "DCOLYMP" / "E1209999.BIN"
        expected_hash = load_cfg()["stock"]["sha256"]
        label = "Stock Restore (v1.4)"
    else:
        src_bin = dist_dir / "DCOLYMP" / "E1209999.BIN"
        expected_hash = hashes["DCOLYMP/E1209999.BIN"]
        label = "Caduceus Patched Firmware"

    shutil.copyfile(src_bin, dst_bin)
    written_hash = sha256_file(dst_bin)
    if written_hash != expected_hash:
        raise SystemExit(f"Post-copy SD verification FAILED for {dst_bin}!")
    print(f"[STAGED] {label} -> {dst_bin} (sha256={written_hash})")

    if not stage_restore:
        em10mod = sd_root / "EM10MOD"
        em10mod.mkdir(parents=True, exist_ok=True)
        src_looks = dist_dir / "EM10MOD" / "LOOKS.BIN"
        dst_looks = em10mod / "LOOKS.BIN"
        shutil.copyfile(src_looks, dst_looks)
        written_looks_hash = sha256_file(dst_looks)
        if written_looks_hash != hashes["EM10MOD/LOOKS.BIN"]:
            raise SystemExit(f"Post-copy SD verification FAILED for {dst_looks}!")
        print(f"[STAGED] Starter LOOKS.BIN -> {dst_looks} (sha256={written_looks_hash})")


def main() -> int:
    ap = argparse.ArgumentParser(description="Verify and stage Caduceus-EM10II release tree onto SD card.")
    ap.add_argument("--dist", default="dist/v0.5.0", help="Release directory (default: dist/v0.5.0)")
    ap.add_argument("--verify-only", action="store_true", help="Only verify release integrity and exit")
    ap.add_argument("--sd-root", help="Mounted FAT32 SD card mountpoint")
    ap.add_argument("--stage-restore", action="store_true", help="Stage stock v1.4 restore E1209999.BIN instead of patched firmware")
    ap.add_argument(
        "--confirm-restore-card-ready",
        action="store_true",
        help="Required confirmation before writing patched firmware onto an SD card",
    )
    args = ap.parse_args()

    dist_dir = Path(args.dist).resolve()
    hashes = verify_dist_tree(dist_dir)

    if args.verify_only or not args.sd_root:
        print("Release pre-flight verification PASSED.")
        return 0

    if not args.stage_restore and not args.confirm_restore_card_ready:
        raise SystemExit(
            "Refusing to stage patched firmware without --confirm-restore-card-ready.\n"
            "First prepare a separate Stock Restore SD card using --stage-restore --sd-root <RESTORE_SD>."
        )

    stage_to_sd(dist_dir, Path(args.sd_root).resolve(), args.stage_restore, hashes)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
