# Proposed GDD changes (pipelines)

Against GDD v1.1. Replace each section's text with the block below.

## §7 Adult layer: companions > "Voice" paragraph (replaces "Voice (barks, text only, no VO)")

**Voice (barks, voiced):** per companion 6 omen lines (her 5 eligible omens + 1 generic, also used on a no-omen
night), 10 A Quiet Word lines, 3 An Old Friend lines, 4 night-result lines (won, won close, lost, boss won),
2 run-end lines, 5 heart-up lines, 4 Spend-time lines = 34. One named siege antagonist speaks one line before
each boss assault and one after each companion's heart 3. All lines are voiced with locally generated voices
(Qwen3-TTS, Apache 2.0) designed from written descriptions, never cloned from a real person; subtitles always
show. Barks are ≤ 2 lines and stay up for max(3 s × the display-time setting, line length + 0.5 s); never modal
in prep or combat. The portrait blinks, changes expression and moves its mouth with the line. A lost run plays
her run-lost line and keeps all affection earned. Explicit-pack lines are voiced with the same voices and ship
only in the content pack.

Asset budget line: "≈ 31 barks" becomes "34 voiced barks (+1 antagonist line for her heart 3), 8 expressions
plus blink and mouth frames".

## §8 Technical architecture > folder tree (add)

```
  audio/           # vo/<speaker>/<key>.ogg + vo_manifest.json (baked), music, sfx, ambience
  tools/           # asset pipelines, not exported (.gdignore): comfy/, art/, blender/, voice/, common/
  scripts/
    presentation/  # AliveBackground, PortraitAnimator, VoLibrary (no sim access)
```

## §9 Art pipeline (replaces the section)

- **Tools in the repo, models on the dev PC.** ComfyUI and its models stay in the local install;
  `pipeline.toml` points to it and the repo holds the workflows (API format), recipes, scripts and docs
  (`docs/pipelines/`). Every step runs from a terminal.
- **Models:** WAI-Illustrious (SDXL) for all game art, workflow `illustrious_txt2img` (the
  `VN_Illustrious_txt2img_hires` graph: 28 steps, CFG 5.5, clip skip 2, ×1.5 latent hires); FLUX.2 klein 4B
  for edits that must keep the subject (expressions, time of day, weather, damage, LoRA datasets); BiRefNet
  cut-outs; RealESRGAN anime ×4 for final size; Z-Image Turbo and TRELLIS.2 only as references for Blender.
- **Sizes:** portraits 832×1216 → 1248×1824 + cut-out; backgrounds and CGs 1344×832 → 2560×1600 (2× the
  1280×800 reference screen); card art 1152×896 → 1440×1120.
- **Units:** fixed subject tags + seed per unit; enemy factions are klein recolours of one template set.
  **Companions:** one design reference → klein dataset (20–30 images) → one LoRA each (AI Toolkit, rank 16, on
  the same checkpoint); 8 expressions + blink + mouth frames from the approved portrait.
- **Buildings and structures:** concept → klein studio shot → TRELLIS.2 template → Blender build script →
  sprites of every state (levels, damaged, broken) from one fixed orthographic camera (35°, 96 px/m at 2×),
  day and night lighting → Illustrious paintover at 0.25–0.4 denoise with the render's alpha kept.
- **Ambience:** every background in dawn/day/dusk/night/siege-night and omen weather variants from one base;
  a hand-painted RGBA motion mask (sway, flicker, shimmer) drives a shader; Reduced motion turns it off.
- **One fixed style prefix** (`tools/art/style.toml`); the palette is shared with Blender.
- **Provenance:** every generation logs workflow, graph hash, model, LoRA, seed, prompt and parent; every
  shipped image is promoted with a 6-question hand review (adult reading, no child-coded items, content rules,
  no real likeness, anatomy, style); a check fails the build on any unreviewed image in `art/`. Never use
  real-person LoRAs or voices.
- **Readability:** UI text ≥ 12 px at 1280×800. Gold and Crowns use different icon shapes. Structure HP shows as
  segmented bars on the structure; castle HP is a fixed banner. Board tokens carry star pips, a trophy/Vow pip
  and a cost-coloured ring, so readability never depends on portrait detail at token size.

## §10 Settings and accessibility

**Audio** (replaces): master, music, SFX, UI, ambience and **voice** sliders (0–100); mute when the window loses
focus. Subtitles for voiced barks are always on.

**Accessibility** (add to the reduced-motion item): reduced motion also stops background sway, flicker and
shimmer, portrait breathing and ambient particles; time-of-day crossfades stay.

## §11 Milestones (adds)

- **M3:** voice pipeline used for the first companion's 34 lines and her expressions (asset work, no new system).
- **M6:** voices for all companions and the antagonist; LoRA per companion.
- **M7 art pass:** backgrounds with time-of-day and weather variants and motion masks; structure sprites for all
  states.

Estimate: pipelines are built (this change); per companion ≈ 1.5 days of asset work (LoRA 0.5, expressions 0.25,
voice 0.5, CGs 0.25) inside the existing M6 budget. Voice adds ≈ 0.5 wk total across M3/M6 (Est. for D-row).

## §12 Decisions log (new rows)

| # | Decision | Section | Check |
|---|---|---|---|
| D-P1 | Barks are voiced (local TTS, designed voices, Apache 2.0), subtitles always on; Voice slider added. Est. 0.5 wk. | §7, §10 | `tools/voice/check.py --unwritten` passes before M6 ends; 2 of 3 testers say the companion "felt present" (M3 check) |
| D-P2 | Buildings and structures are Blender-built sprites from one fixed camera, painted over in the house style. | §9 | All states of a structure share one canvas and anchor (sprite.json); no visible jump when a tower is damaged |
| D-P3 | Backgrounds come in times of day and omen weather from one base, with a motion mask. | §9 | Crossfade shows no moved shapes (contact-sheet review); moving areas < 5% of the image |
| D-P4 | Every shipped image passes the 6-question review; `check_art.py` gates the build. | §9 | Zero unreviewed images in any build |

## Questions this settles

| Question | Answer | Why |
|---|---|---|
| Which voice tool? | Qwen3-TTS 1.7B, designed voices | Apache 2.0, voice from words (no real voice needed), already installed and proven on Flagship; F5/XTTS/Fish are non-commercial |
| Voice loudness? | -18 LUFS per line, ≤ -1 dBTP; mix on the Voice bus | ASWG-R001 portable target; Deck is the reference device |
| How do barks fit a 3 s box when voiced? | Box stays for the line + 0.5 s | Cutting a voice line mid-word reads as a bug |
| Lip sync? | Two-frame mouth flap from a baked loudness track | No runtime audio analysis, deterministic, costs one klein edit per companion |
| How to keep companions consistent? | klein dataset from one design → LoRA (AI Toolkit, rank 16, lr 7e-5, 2,500 steps) | Published Illustrious character settings; training on the art's own checkpoint |
| How do LoRA licences work? | LoRAs stay private tools, not shipped | Fair AI Public License 1.0-SD (Illustrious family) puts no claim on outputs; obligations apply to distributed derivative models |
| 3D in game or sprites? | Sprites from Blender | 2D anime game; consistent states and footprint without a 3D renderer |
| Background ratio? | 1344×832 first pass | Closest SDXL bucket to 16:10 (1280×800) |
| Where do images live before shipping? | `E:\AI\out\princess`, outside git | Repo holds picks only; the log keeps every seed |
