"""Prepare hand-defined depth cutouts for the three home scenes.

The untouched source remains the fallback. Each transparent layer contains
original pixels; the underlying image is locally inpainted behind the cutout.
Install Pillow, numpy and opencv-python-headless to reproduce the assets.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageChops, ImageFilter
import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / 'assets/parallax'
DEST.mkdir(exist_ok=True)
# Normalized polygon contours: foreground foliage/rocks, then middle structures.
SCENES = {
 'sunlit_valley': ('sunlit_valley.png', [
  [(0,0),(.37,0),(.28,.08),(.19,.15),(.10,.30),(.13,.49),(.23,.62),(.25,.72),(0,.82)],
  [(0,.84),(.10,.80),(.23,.87),(.36,.95),(.55,1),(0,1)],
  [(.79,1),(.89,.83),(.95,.75),(1,.64),(1,1)],
 ], [
  [(.76,.25),(.84,.23),(.86,.18),(.91,.20),(.96,.23),(1,.18),(1,.69),(.94,.70),(.83,.67),(.75,.64),(.71,.59)],
  [(.42,.59),(.48,.56),(.62,.55),(.70,.59),(.67,.66),(.52,.65),(.45,.64)],
 ]),
 'sakura_valley': ('sakura_valley.jpg', [
  [(0,.20),(.04,.24),(.10,.30),(.15,.41),(.15,.58),(.10,.68),(0,.78)],
  [(1,.20),(.95,.25),(.89,.31),(.85,.43),(.85,.57),(.91,.68),(1,.78)],
  [(0,.84),(.10,.77),(.17,.78),(.27,.88),(.32,1),(0,1)],
  [(1,.80),(.90,.78),(.82,.82),(.75,1),(1,1)],
 ], [
  [(.65,.53),(.69,.50),(.70,.39),(.72,.40),(.73,.46),(.76,.48),(.76,.61),(.65,.62)],
  [(.77,.52),(.87,.51),(.88,.55),(.86,.57),(.85,.66),(.78,.66)],
 ]),
 'underwater': ('underwater.png', [
  [(0,0),(.17,0),(.15,.10),(.09,.18),(.05,.32),(0,.43)],
  [(0,.42),(.08,.43),(.13,.53),(.20,.64),(.24,.81),(.32,.90),(.38,1),(0,1)],
  [(1,.39),(.95,.43),(.91,.54),(.86,.64),(.80,.76),(.76,.88),(.71,1),(1,1)],
 ], [
  [(.13,.23),(.24,.17),(.29,.19),(.32,.31),(.31,.51),(.26,.61),(.20,.64),(.13,.56)],
  [(.79,.17),(.91,.19),(1,.27),(1,.44),(.92,.47),(.89,.57),(.80,.56),(.77,.43)],
 ]),
}
for scene, (source, front_polys, middle_polys) in SCENES.items():
    im = Image.open(ROOT / 'assets/backgrounds' / source).convert('RGB')
    w, h = im.size
    def mask(polygons):
        out = Image.new('L', (w,h))
        draw = ImageDraw.Draw(out)
        for poly in polygons:
            draw.polygon([(round(x*(w-1)),round(y*(h-1))) for x,y in poly], fill=255)
        return out
    front_solid = mask(front_polys)
    middle_solid = ImageChops.subtract(mask(middle_polys), front_solid)
    # Feather the contours to avoid straight, hard seams while the device moves.
    front = front_solid.filter(ImageFilter.GaussianBlur(7))
    middle = middle_solid.filter(ImageFilter.GaussianBlur(7))
    # Keep original pixels under translucent boundaries: at rest both layers
    # blend back to the exact source without a visible seam.
    alpha = ImageChops.lighter(front, middle)
    removed = alpha.point(lambda value: 255 if value == 255 else 0)
    rgb = np.array(im)
    # Radius-limited inpainting hides only the narrow exposed gap when tilting.
    restored = cv2.inpaint(cv2.cvtColor(rgb,cv2.COLOR_RGB2BGR), np.array(removed), 5, cv2.INPAINT_TELEA)
    Image.fromarray(cv2.cvtColor(restored,cv2.COLOR_BGR2RGB)).save(DEST / f'{scene}_far.png', optimize=True)
    for name, alpha in [('middle',middle),('front',front)]:
        layer = im.convert('RGBA'); layer.putalpha(alpha)
        layer.paste((0,0,0,0), mask=alpha.point(lambda value: 255 if value == 0 else 0))
        layer.save(DEST / f'{scene}_{name}.png', optimize=True)
    back = Image.open(DEST / f'{scene}_far.png').convert('RGBA')
    back.alpha_composite(Image.open(DEST / f'{scene}_middle.png'))
    back.alpha_composite(Image.open(DEST / f'{scene}_front.png'))
    assert ImageChops.difference(im, back.convert('RGB')).getbbox() is None, scene
    print(scene, im.size, 'original pixels restored exactly when layers align')
