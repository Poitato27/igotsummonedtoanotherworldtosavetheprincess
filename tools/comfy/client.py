"""Small client for a local ComfyUI server: load a workflow from the repo, fill it, run it, download the images.

Standard library only, so it runs in ComfyUI's own venv (pipeline.toml [comfy].python).

Workflows live in tools/comfy/workflows/*.json in ComfyUI's API format. The tools find nodes by their
title ("_meta.title"), never by node id, so a workflow can be opened in ComfyUI, changed and saved again
with "Export (API)" as long as the titled nodes keep their titles. The titles each workflow needs are listed
in tools/comfy/workflows/README.md.
"""
from __future__ import annotations

import copy
import hashlib
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from common.config import CFG, ROOT  # noqa: E402

WORKFLOWS: Path = ROOT / "tools" / "comfy" / "workflows"
Graph = dict[str, dict[str, Any]]


def host() -> str:
    return str(CFG["comfy"]["url"]).rstrip("/")


def _call(path: str, data: dict[str, Any] | None = None, timeout: float = 30) -> bytes:
    req = urllib.request.Request(host() + path, data=json.dumps(data).encode() if data is not None else None,
                                 headers={"Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return r.read()
    except urllib.error.HTTPError as e:
        raise SystemExit(f"ComfyUI {path}: HTTP {e.code}\n{e.read().decode(errors='replace')[:4000]}")
    except urllib.error.URLError as e:
        raise SystemExit(f"Cannot reach ComfyUI at {host()} ({e.reason}). Start it with: {CFG['comfy'].get('start', 'start-comfy.bat')}")


def get_json(path: str) -> Any:
    return json.loads(_call(path))


# ---------------------------------------------------------------- workflows

def load_workflow(name: str) -> Graph:
    p = WORKFLOWS / (name if name.endswith(".json") else name + ".json")
    g: Graph = json.loads(p.read_text(encoding="utf-8"))
    g.pop("_about", None)
    return g


def node(g: Graph, title: str) -> dict[str, Any]:
    for n in g.values():
        if n.get("_meta", {}).get("title") == title:
            return n
    raise KeyError(f"workflow has no node titled {title!r}")


def node_id(g: Graph, title: str) -> str:
    for k, n in g.items():
        if n.get("_meta", {}).get("title") == title:
            return k
    raise KeyError(f"workflow has no node titled {title!r}")


def has(g: Graph, title: str) -> bool:
    return any(n.get("_meta", {}).get("title") == title for n in g.values())


def set_input(g: Graph, title: str, key: str, value: Any) -> None:
    n = node(g, title)
    if key not in n["inputs"]:
        raise KeyError(f"node {title!r} has no input {key!r}")
    n["inputs"][key] = value


def rewire(g: Graph, old: list[Any], new: list[Any]) -> None:
    """Every input that reads output `old` ([node_id, index]) reads `new` instead."""
    for n in g.values():
        for k, v in n["inputs"].items():
            if isinstance(v, list) and len(v) == 2 and v[0] == old[0] and v[1] == old[1]:
                n["inputs"][k] = list(new)


def remove(g: Graph, title: str) -> None:
    g.pop(node_id(g, title), None)


def prune(g: Graph) -> None:
    """Drops every node that no output node depends on (after an output was removed)."""
    outputs = [k for k, n in g.items() if n["class_type"] in ("SaveImage", "PreviewImage", "SaveGLB", "Save3D")
               or n["class_type"].startswith("Save")]
    keep: set[str] = set()
    stack = list(outputs)
    while stack:
        k = stack.pop()
        if k in keep or k not in g:
            continue
        keep.add(k)
        for v in g[k]["inputs"].values():
            if isinstance(v, list) and len(v) == 2 and isinstance(v[0], str):
                stack.append(v[0])
    for k in list(g):
        if k not in keep:
            del g[k]


def graph_hash(g: Graph) -> str:
    """Hash of the exact graph sent (inputs included): identical hash = identical render settings."""
    return hashlib.sha256(json.dumps(g, sort_keys=True).encode()).hexdigest()[:16]


# ---------------------------------------------------------------- running

def upload(path: Path | str) -> str:
    """Uploads an image to ComfyUI's input folder; returns the name to put in a LoadImage node."""
    path = Path(path)
    b = uuid.uuid4().hex
    body = (f"--{b}\r\nContent-Disposition: form-data; name=\"image\"; filename=\"{path.name}\"\r\n"
            f"Content-Type: image/png\r\n\r\n").encode() + path.read_bytes() + \
        f"\r\n--{b}\r\nContent-Disposition: form-data; name=\"overwrite\"\r\n\r\ntrue\r\n--{b}--\r\n".encode()
    req = urllib.request.Request(host() + "/upload/image", data=body,
                                 headers={"Content-Type": f"multipart/form-data; boundary={b}"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return str(json.loads(r.read())["name"])


def run(g: Graph, out_dir: Path, timeout_s: float = 1800) -> dict[str, list[Path]]:
    """Queues the graph, waits, downloads every saved image. Returns {save node title: [files]}."""
    out_dir.mkdir(parents=True, exist_ok=True)
    pid = json.loads(_call("/prompt", {"prompt": g, "client_id": "princess-pipeline"}))["prompt_id"]
    t0 = time.time()
    while True:
        hist = json.loads(_call(f"/history/{pid}"))
        if pid in hist:
            break
        if time.time() - t0 > timeout_s:
            raise SystemExit(f"ComfyUI job {pid} took longer than {timeout_s} s")
        time.sleep(0.5)
    entry = hist[pid]
    status = entry.get("status", {})
    if status.get("status_str") == "error":
        raise SystemExit("ComfyUI error:\n" + json.dumps(status.get("messages", status), indent=1)[:6000])
    saved: dict[str, list[Path]] = {}
    for nid, outp in entry.get("outputs", {}).items():
        title = g.get(nid, {}).get("_meta", {}).get("title", nid)
        for img in outp.get("images", []):
            if img.get("type") == "temp":
                continue
            q = urllib.parse.urlencode({"filename": img["filename"], "subfolder": img["subfolder"], "type": img["type"]})
            dst = out_dir / img["filename"]
            dst.write_bytes(_call(f"/view?{q}", timeout=120))
            saved.setdefault(title, []).append(dst)
    return saved


def system_info() -> dict[str, Any]:
    try:
        s = get_json("/system_stats")
        return {"comfyui": s.get("system", {}).get("comfyui_version", "?"),
                "gpu": ", ".join(d.get("name", "?") for d in s.get("devices", []))}
    except SystemExit:
        return {}


def object_info(cls: str) -> dict[str, Any]:
    return dict(get_json(f"/object_info/{cls}").get(cls, {}))


def choices(cls: str, inp: str) -> list[str]:
    """The file names ComfyUI offers for a loader input, e.g. choices('CheckpointLoaderSimple', 'ckpt_name')."""
    info = object_info(cls)
    for section in ("required", "optional"):
        spec = info.get("input", {}).get(section, {}).get(inp)
        if spec:
            first = spec[0]
            if isinstance(first, list):
                return [str(x) for x in first]
            if isinstance(first, str) and first == "COMBO" and len(spec) > 1:
                return [str(x) for x in spec[1].get("options", [])]
    return []


def clone(g: Graph) -> Graph:
    return copy.deepcopy(g)
