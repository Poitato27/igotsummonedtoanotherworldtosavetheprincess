# Provenance and review

GDD §9: keep a workflow and seed log for every shipped image, review every image by hand.

## What is recorded

**Every generation** (gen.py, edit.py, paintover.py, template3d.py, render_sprites.py) appends one JSON line to
`tools/art/log/generations.jsonl` (commit it) and writes the same record as `<file>.json` beside each output:

- tool, recipe, name, time, repo commit
- workflow file and **graph hash** (the exact graph sent: every node and input)
- checkpoint, LoRA and strength, seed (hires pass: seed + 1), size, steps, CFG, denoise
- subject, full positive and negative prompt
- for edits, paintovers and templates: the **parent** image's path, hash and its own record, so a shipped
  night variant of a paintover of a Blender render traces back to the build script
- ComfyUI version and GPU
- every output file's SHA-256

Same graph hash + same seed + same ComfyUI and model files = the same image. PNGs saved by ComfyUI also embed the
workflow in their metadata (drag one into ComfyUI to reload it).

**Every shipped image** has an entry in `art/provenance.json`, written only by `promote.py`:

```json
"art/units/royal_archer.png": {
  "sha256": "...",
  "from": {"path": "E:\\AI\\out\\princess\\portrait\\royal_archer\\royal_archer_734221_cutout.png", "sha256": "..."},
  "resize": null,
  "provenance": { the full generation record },
  "review": {"by": "Jorn", "at": "2026-12-20T14:03:11+01:00", "passed": [ the six questions ]}
}
```

## Review

`promote.py` asks six questions and refuses unless every answer is yes:

1. Every person reads as an adult (face, proportions, body, clothing)?
2. No child-coded items or settings?
3. Not explicit, and nothing the content rules ban?
4. No real person's likeness, logo, signature or watermark?
5. No visible anatomy errors at the size the game shows it?
6. Matches the house style and palette?

`--yes` answers for you, for images you reviewed in a batch on a contact sheet. Files made by hand or in Blender
without a sidecar are promoted with `--source "how it was made"`.

## Check

```
python tools\art\check_art.py
```

Fails (exit code 1) on any image in `art/` that was not promoted, was changed after promotion, or lost its file.
Run it before every build; it is a good pre-commit hook. Folders of code-drawn art are exempt (`EXEMPT` in the
script: `art/shaders/`, `art/fonts/`, `art/ui/drawn/`).

Voice lines carry their own record: `tools/voice/baked.json` (what each file was baked from), `ref/` (the locked
voices) and `audio/vo/vo_manifest.json`.
