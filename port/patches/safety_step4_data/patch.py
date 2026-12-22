"""safety_step4_data: Pure data-cell initialization proof inside reset-copied boot1_cave."""
from __future__ import annotations

import struct

STATE_BLOCK_ADDR = 0x6005FF80  # 64 B zero-initialized state header + magic


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    blob = bytearray(64)
    # Offset +28: 'E120' sentinel proving data edit survived reset copy without code patches
    blob[28:32] = b"E120"
    return {
        "name": "safety_step4_data",
        "allowlisted_sites": [],
        "symbols": {"cad_state_block": STATE_BLOCK_ADDR},
        "edits": [
            {
                "kind": "0x100",
                "addr": f"0x{STATE_BLOCK_ADDR:08x}",
                "expect": "ff" * len(blob),
                "new": bytes(blob).hex(),
                "why": "Zero-initialized Caduceus state block + 'E120' sentinel in boot1_cave",
            }
        ],
    }
