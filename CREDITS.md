# Credits

Everything the game ships that was made by other people or with other people's models. Rule for anything new:
free for use in a commercial game, listed here with author, source and licence.

## Tools and models used to make assets

Outputs of these are used in the game; the models themselves are not shipped.

| Name | By | Licence | Used for |
|---|---|---|---|
| [ComfyUI](https://github.com/comfyanonymous/ComfyUI) | Comfy Org and contributors | GPL-3.0 (tool only) | running the image workflows |
| WAI-Illustrious (SDXL, Illustrious XL family) | WAI0731 / OnomaAI (base) | Fair AI Public License 1.0-SD (no claim on outputs; CreativeML Open RAIL++-M use rules) | all game art |
| [FLUX.2 klein 4B](https://huggingface.co/black-forest-labs) | Black Forest Labs | Apache 2.0 | edits: expressions, time of day, weather, damage states |
| [BiRefNet](https://github.com/ZhengPeng7/BiRefNet) | Zheng Peng et al. | MIT | cut-outs |
| [Real-ESRGAN](https://github.com/xinntao/Real-ESRGAN) (x4plus anime 6B) | Xintao Wang et al. | BSD-3-Clause | upscaling |
| Z-Image Turbo | Tongyi-MAI (Alibaba) | Apache 2.0 | studio references for Blender (not shipped) |
| [TRELLIS.2](https://github.com/microsoft/TRELLIS) | Microsoft | MIT | 3D shape templates for Blender (not shipped) |
| [Blender](https://www.blender.org) | Blender Foundation | GPL (outputs are free to use) | building and structure sprites |
| [Qwen3-TTS](https://github.com/QwenLM/Qwen3-TTS) 1.7B | Qwen team (Alibaba) | Apache 2.0 | all voice lines (voices designed from text, no real person) |
| [Whisper](https://github.com/openai/whisper) small | OpenAI | MIT | checking voice lines |
| [FFmpeg](https://ffmpeg.org) | FFmpeg developers | LGPL/GPL (tool only) | encoding sound files, loudness check |
| [AI Toolkit](https://github.com/ostris/ai-toolkit) | Ostris | MIT | training companion LoRAs (LoRAs not shipped) |

## Sound

Every sound, music loop and ambience loop in `audio/sfx`, `audio/music` and `audio/ambience` is made from
code by `tools/audio/` (our own work, no samples, no AI). `audio/audio_manifest.json` records the source
and licence of each file; anything added later with `tools/audio/add.py` gets a line here too.

| Sound | Made with | By | Licence |
|---|---|---|---|
| All current sounds and music (`source: "code"` in the manifest) | `tools/audio/` (numpy, ffmpeg to encode) | made for this game | ours |

## Engine

| Name | By | Licence |
|---|---|---|
| [Godot Engine](https://godotengine.org) 4 | Godot Engine contributors | MIT |

## Made for this game

All code and shaders, all Blender models, all prompts, voice designs and line scripts.
