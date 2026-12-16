# ComfyUI link

The repo does not contain ComfyUI or any model. It contains the **workflows** and the **settings** that tie the
game to the local install, and a small client that sends a workflow to ComfyUI's HTTP API, waits and downloads
the result. That keeps the install free to update and the repo small, while every image stays reproducible
from the repo plus the log.

## Pieces

| File | Role |
|---|---|
| `pipeline.toml` | Where ComfyUI lives (`root`, `url`, its Python, the start script) and which model file each workflow uses. `pipeline.local.toml` overrides it per machine. |
| `tools/comfy/client.py` | Loads a workflow, sets inputs by node title, runs it, downloads the images. Standard library only. |
| `tools/comfy/doctor.py` | Checks server, models and every node the workflows use. Run after any ComfyUI update. |
| `tools/comfy/workflows/*.json` | The graphs, in ComfyUI's **API format**. |
| `tools/comfy/workflows/ui/VN_Illustrious_txt2img_hires.json` | Jorn's original editor workflow (the base of `illustrious_txt2img.json`), to open in the ComfyUI editor. |

## Workflows

| Workflow | Model | Used by |
|---|---|---|
| `illustrious_txt2img.json` | WAI-Illustrious (SDXL) + optional LoRA, 28 steps euler a, CFG 5.5, clip skip 2, latent hires (bislerp, 0.45 denoise), BiRefNet cut-out branch, ESRGAN anime x4 + Lanczos final-size branch | `gen.py` (concept, portrait, companion, background, cg, card) |
| `illustrious_img2img.json` | Same model, img2img | `paintover.py` (Blender renders into the house style) |
| `klein_edit.json` | FLUX.2 klein 4B, reference edit, 4 steps | `edit.py` (expressions, time of day, weather, damage, studio, LoRA dataset) |
| `zimage_turbo.json` | Z-Image Turbo, 8 steps | `gen.py studio_ref` (neutral 3D references) |
| `trellis2.json` | TRELLIS.2 | `template3d.py` (3D shape template for Blender) |

`gen.py` switches branches off per recipe: no LoRA, no hires, no cut-out, no final upscale. It removes those
nodes and prunes everything no output needs, so the graph sent is exactly what ran (its hash is logged).

## The title contract

Tools find nodes by their **title** (`_meta.title`), never by id. Titles start with `@`:

| Title | Node | Set by the tools |
|---|---|---|
| `@checkpoint` | CheckpointLoaderSimple | model from `pipeline.toml` |
| `@lora` | LoraLoader | file and strength, or removed |
| `@positive`, `@negative` | CLIPTextEncode | the built prompts |
| `@size` | EmptyLatentImage / EmptySD3LatentImage | width, height |
| `@base` | KSampler (first pass) | seed, steps, cfg (and denoise for img2img) |
| `@hires_scale`, `@hires` | LatentUpscaleBy, KSampler | factor, seed + 1, or removed |
| `@bg_model`, `@cutout`, `@save_cutout` | BiRefNet branch | model, or removed |
| `@upscaler`, `@final_size`, `@save_final` | ESRGAN + ImageScale branch | model, final size, or removed |
| `@image` | LoadImage | uploaded source (img2img, klein) |
| `@save` | SaveImage | filename prefix |
| klein: `@unet`, `@text_encoder`, `@vae`, `@seed`, `@steps`, `@ref_scale` | | models, seed, steps, working megapixels |

`trellis2.json` is the one exception: it is the built-in template exported as is, patched by node id in
`template3d.py` exactly as Flagship's `trellis_gen.py` did.

### Changing a workflow

1. In ComfyUI, load the `.json` (drag it in; the editor reads API-format files) or rebuild it from
   `ui/VN_Illustrious_txt2img_hires.json`.
2. Change what you want. Keep the `@` titles on the nodes the tools set (right click > Title).
3. Export with **Workflow > Export (API)** over the same file name. Run `doctor.py`, then one `gen.py ... --n 1`.
4. Commit it. Images made before keep their old graph hash in the log, so it is always clear which version made what.

### Adding a workflow

Export it in API format to `tools/comfy/workflows/<name>.json`, give the nodes you set `@` titles, then either
add a recipe with `workflow = "<name>"` in `style.toml` (when it has the txt2img titles) or write a small tool
next to `edit.py` that uses `client.load_workflow`, `set_input`, `run` and `provenance.record`.

## Running ComfyUI and the voice model on one GPU

The 4080 has 16 GB. Illustrious, klein and Qwen3-TTS each fit, not together. Bake voice while ComfyUI is idle
(ComfyUI unloads models on its own after a while; or restart it). TRELLIS.2 needs most of the card: close other
GPU work first. Blender sprite renders are small and run alongside.

## Troubleshooting

- `Cannot reach ComfyUI`: start it; check `[comfy].url`.
- `doctor.py` FAIL on a model: the file name in `pipeline.toml` differs from what ComfyUI lists (shown).
- FAIL on a node: ComfyUI is older than the workflow (BiRefNet nodes `LoadBackgroundRemovalModel` and
  `RemoveBackground` are core nodes in ComfyUI 0.4x). Update ComfyUI or swap the branch.
- `ComfyUI error` with a node id: run `gen.py ... --dry` to print the exact graph, load it in the editor.
