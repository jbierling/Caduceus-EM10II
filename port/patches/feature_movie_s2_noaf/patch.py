"""feature_movie_s2_noaf: no edits of its own. Selected together with feature_movie_s2 it leaves that module's code
out, so "Shutter records" is the camera's own hidden option: start and stop on the shutter button, no focusing on half-press."""


def build(cfg: dict, main_dec: bytes, helpers: dict) -> dict:
    return {"name": "feature_movie_s2_noaf", "edits": [], "allowlisted_sites": []}
