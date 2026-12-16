# Workflows

API-format ComfyUI graphs. Tools find nodes by title (`@...`), so you can open a file in ComfyUI, change it and
**Export (API)** over it as long as the titled nodes keep their titles. Full table: `docs/pipelines/comfyui.md`.

| File | Titles the tools set |
|---|---|
| `illustrious_txt2img.json` | `@checkpoint @lora @positive @negative @size @base @hires_scale @hires @save @bg_model @save_cutout @upscaler @final_size @save_final` |
| `illustrious_img2img.json` | `@checkpoint @lora @positive @negative @image @base @save` |
| `zimage_turbo.json` | `@unet @text_encoder @vae @positive @size @base @save` |
| `klein_edit.json` | `@unet @text_encoder @vae @image @positive @seed @steps @ref_scale @save` |
| `trellis2.json` | patched by node id (built-in template, see `tools/art/template3d.py`) |
| `ui/VN_Illustrious_txt2img_hires.json` | editor-format original of the Illustrious workflow, for the ComfyUI editor |
