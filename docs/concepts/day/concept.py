"""Day screen (castle between nights) concept art batch for Summoned. Z-Image Turbo.

Usage:
  E:\\AI\\ComfyUI\\.venv\\Scripts\\python.exe E:\\AI\\out\\day_concepts\\concept.py [A B C D E H]
"""
import os, sys, time
sys.path.insert(0, r"E:\AI\tools")
from comfy_gen import graph, run  # noqa: E402

OUT = os.path.dirname(os.path.abspath(__file__))
SEEDS = [11, 22, 33, 44]
NO = " No people in the foreground, no text, no letters, no user interface."

SCENES = {
 "A_yard": ("A hand-painted fantasy strategy game scene: a cozy medieval castle courtyard seen from a high "
   "isometric angle at sunrise, tilt-shift miniature diorama look. Cobblestone paths, a treasury house with a "
   "gold roof and a coin sign, a barracks with training dummies and weapon racks, a small white chapel with "
   "stained glass, a stone gatehouse in the outer wall with a cracked section and wooden scaffolding being repaired, "
   "blue and white banners, morning mist, warm golden light, soft long shadows, rich colors, gouache painting, "
   "visible brush strokes, storybook illustration." + NO),
 "B_wall": ("View from the top of a castle wall walk at dawn. Stone parapet and a hanging blue banner in the near "
   "foreground at the bottom of the image. Looking down over the field outside the walls where last night's battle "
   "happened: broken arrows stuck in the grass, thin smoke, abandoned siege ladders, a dark forest edge in the distance. "
   "On the right side, below, the inner castle yard with a chapel, barracks and a treasury tower. Soft pink and gold "
   "sunrise, mist in the valley, gouache painting, visible brush strokes, painterly fantasy concept art, wide view." + NO),
 "C_table": ("Top-down view of a wooden war table in a candle-lit medieval war room. A painted parchment map of a castle "
   "and the land around it fills the table. Carved and painted wooden miniature buildings stand on the map: a treasury, "
   "a barracks, a chapel, a gatehouse. Small painted wooden figurines of knights, wax-sealed letters with red seals, "
   "a small pile of gold coins, an ink pot and quill, a brass compass. Warm candle light, rich wood and paper textures, "
   "gouache painting, visible brush strokes, painterly fantasy concept art." + NO),
 "D_cutaway": ("Side view cross-section cutaway of a medieval castle keep like a dollhouse. Many rooms are open on "
   "different floors: a treasury vault with chests of gold, a barracks with bunk beds and weapon racks, a chapel with "
   "candles, a warm bedroom with a fireplace and a canopy bed, a kitchen, a war room with a map table. Tiny people in "
   "the rooms. Battlements with banners on top, morning sky behind, gouache painting, visible brush strokes, cozy "
   "detailed 2D game art, no text, no letters."),
 "E_popup": ("A medieval castle made as a paper pop-up book diorama on a wooden desk: layered cut paper walls, towers, "
   "a chapel, a barracks and a treasury house, paper trees and paper clouds on wires, a small paper banner, folded "
   "paper hills, the open book pages visible at the bottom, soft morning window light, warm colors, handmade craft, "
   "shallow depth of field, painterly." + NO),
}
HEROINE = ("Anime style illustration, full body, a 28 year old adult woman knight standing confidently, long silver "
   "hair, calm blue eyes, white and blue armored dress, short blue cape, holding a sword pointed down, mature adult "
   "proportions, soft gouache painting, visible brush strokes, plain white background, no text.")

def main(keys):
    for key, prompt in SCENES.items():
        if keys and key[0] not in keys:
            continue
        for s in SEEDS:
            t = time.time()
            for p in run(graph(prompt, 1344, 768, s, f"day_{key}_s{s}", 8), OUT):
                print(p, f"{time.time()-t:.1f}s", flush=True)
    if not keys or "H" in keys:
        for s in SEEDS[:3]:
            for p in run(graph(HEROINE, 768, 1344, s, f"day_heroine_s{s}", 8), OUT):
                print(p, flush=True)

if __name__ == "__main__":
    main(sys.argv[1:])
