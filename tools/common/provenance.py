"""Provenance: where every image and voice line came from, and who checked it.

Two records, both in git:
- tools/art/log/generations.jsonl: one line per generated candidate (append-only), written by the generators.
  Also mirrored as a sidecar <image>.json next to each candidate so promote.py can find it from the file alone.
- art/provenance.json: one entry per file shipped in art/, written only by promote.py, checked by check_art.py.

GDD §9: keep a workflow and seed log for every shipped image, and review every image by hand.
"""
from __future__ import annotations

import datetime as dt
import hashlib
import json
import subprocess
from pathlib import Path
from typing import Any

from common.config import ROOT

GEN_LOG: Path = ROOT / "tools" / "art" / "log" / "generations.jsonl"
SHIPPED: Path = ROOT / "art" / "provenance.json"


def now() -> str:
    return dt.datetime.now().astimezone().isoformat(timespec="seconds")


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def git_commit() -> str:
    try:
        out = subprocess.run(["git", "-C", str(ROOT), "rev-parse", "--short", "HEAD"], capture_output=True, text=True, timeout=10)
        dirty = subprocess.run(["git", "-C", str(ROOT), "status", "--porcelain", "--untracked-files=no"],
                               capture_output=True, text=True, timeout=10).stdout.strip()
        return out.stdout.strip() + ("+dirty" if dirty else "") if out.returncode == 0 else "?"
    except (OSError, subprocess.SubprocessError):
        return "?"


def record(entry: dict[str, Any], files: list[Path]) -> dict[str, Any]:
    """Appends a generation to the log and writes a sidecar next to every output file."""
    entry = {"time": now(), "repo_commit": git_commit(), **entry,
             "files": [{"path": str(p), "sha256": sha256(p)} for p in files]}
    GEN_LOG.parent.mkdir(parents=True, exist_ok=True)
    with open(GEN_LOG, "a", encoding="utf-8") as f:
        f.write(json.dumps(entry, ensure_ascii=False) + "\n")
    for p in files:
        Path(str(p) + ".json").write_text(json.dumps(entry, indent=1, ensure_ascii=False), encoding="utf-8")
    return entry


def sidecar(path: Path) -> dict[str, Any] | None:
    s = Path(str(path) + ".json")
    if s.exists():
        return dict(json.loads(s.read_text(encoding="utf-8")))
    digest = sha256(path)
    if GEN_LOG.exists():   # fall back to the log, matched by file hash
        for line in GEN_LOG.read_text(encoding="utf-8").splitlines():
            e = json.loads(line)
            if any(f.get("sha256") == digest for f in e.get("files", [])):
                return dict(e)
    return None


def load_shipped() -> dict[str, Any]:
    if SHIPPED.exists():
        return dict(json.loads(SHIPPED.read_text(encoding="utf-8")))
    return {}


def save_shipped(data: dict[str, Any]) -> None:
    SHIPPED.parent.mkdir(parents=True, exist_ok=True)
    SHIPPED.write_text(json.dumps(dict(sorted(data.items())), indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
