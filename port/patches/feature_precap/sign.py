"""The sign of feature_precap: letters and image format of feature_lens_corr/sign.py, with the letters it lacks."""
from __future__ import annotations

import importlib.util
from pathlib import Path

_spec = importlib.util.spec_from_file_location("precap_sign_base", Path(__file__).resolve().parents[1] / "feature_lens_corr/sign.py")
base = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(base)

W, H = base.W, base.H
_RING = base._RING
base.LETTERS.update({
    "P": [[(0, 1), *base._BOWL]],
    "A": [[(0, 1), (0.5, 0), (1, 1)], [(0.18, 0.65), (0.82, 0.65)]],
    "T": [[(0, 0), (1, 0)], [(0.5, 0), (0.5, 1)]],
    "U": [[(0, 0), (0, 0.65), (0.08, 0.87), (0.28, 0.99), (0.5, 1), (0.72, 0.99), (0.92, 0.87), (1, 0.65), (1, 0)]],
    "D": [[(0, 0), (0, 1), (0.45, 1), (0.8, 0.9), (1, 0.65), (1, 0.35), (0.8, 0.1), (0.45, 0), (0, 0)]],
    "Y": [[(0, 0), (0.5, 0.5), (1, 0)], [(0.5, 0.5), (0.5, 1)]],
    "-": [[(0.2, 0.52), (0.8, 0.52)]],
    ":": [[(0.5, 0.3), (0.5, 0.32)], [(0.5, 0.86), (0.5, 0.88)]],
})
TEXTS = ("PRE-CAPTURE", "PRE: NOT READY", "PRE: ERROR")   # PC_READY, PC_NOT_READY, PC_ERROR in precap.c


def images() -> list[bytes]:
    """The empty image (switched off), then one for each text"""
    return [base.pack(bytes([base.CLEAR]) * (W * H)), *(base.pack(base.draw(t)) for t in TEXTS)]
