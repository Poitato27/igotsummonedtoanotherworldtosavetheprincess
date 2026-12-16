"""Reads pipeline.toml and pipeline.local.toml (repo root) into one dict.

Every key in pipeline.local.toml overrides the same key in pipeline.toml, table by table.
Usage from any tool:  from common.config import CFG, ROOT, out_dir
"""
from __future__ import annotations

import os
import sys
import tomllib
from pathlib import Path
from typing import Any

ROOT: Path = Path(__file__).resolve().parents[2]


def _merge(base: dict[str, Any], over: dict[str, Any]) -> dict[str, Any]:
    out = dict(base)
    for k, v in over.items():
        out[k] = _merge(out[k], v) if isinstance(v, dict) and isinstance(out.get(k), dict) else v
    return out


def load() -> dict[str, Any]:
    cfg: dict[str, Any] = {}
    for name in ("pipeline.toml", "pipeline.local.toml"):
        p = ROOT / name
        if p.exists():
            with open(p, "rb") as f:
                cfg = _merge(cfg, tomllib.load(f))
    # Environment overrides for one-off runs, e.g. COMFY_URL=http://192.168.1.5:8188
    if os.environ.get("COMFY_URL"):
        cfg.setdefault("comfy", {})["url"] = os.environ["COMFY_URL"]
    if os.environ.get("PIPELINE_OUT"):
        cfg.setdefault("paths", {})["out"] = os.environ["PIPELINE_OUT"]
    return cfg


CFG: dict[str, Any] = load()


def out_dir(*parts: str) -> Path:
    """A folder under [paths].out, created if missing."""
    p = Path(CFG["paths"]["out"]).joinpath(*parts)
    p.mkdir(parents=True, exist_ok=True)
    return p


def rel(p: Path | str) -> str:
    """Repo-relative path with forward slashes when inside the repo, else the absolute path."""
    p = Path(p).resolve()
    try:
        return p.relative_to(ROOT).as_posix()
    except ValueError:
        return str(p)


if __name__ == "__main__":
    import json
    json.dump(CFG, sys.stdout, indent=1)
    print()
