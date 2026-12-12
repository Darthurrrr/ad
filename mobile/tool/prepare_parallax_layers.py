"""Prepare hand-defined depth cutouts for supported full-screen scenes.

The untouched source remains the fallback. Each transparent layer contains
original pixels; the underlying image is locally inpainted behind the cutout.
Install Pillow, numpy and opencv-python-headless to reproduce the assets.
"""
from pathlib import Path
import sys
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
 'journey_moonlit': ('journey_moonlit.png', [
  [(0,0),(.16,0),(.12,.13),(.10,.34),(.07,.60),(0,.78)],
  [(.81,0),(1,0),(1,1),(.78,1),(.85,.82),(.92,.67),(.94,.36),(.90,.18)],
  [(0,.78),(.08,.71),(.15,.79),(.22,.93),(.25,1),(0,1)],
 ], [
  [(.16,.30),(.22,.22),(.27,.24),(.32,.32),(.31,.40),(.26,.49),(.19,.47)],
  [(.52,.40),(.58,.31),(.66,.30),(.72,.38),(.73,.47),(.68,.58),(.56,.55)],
  [(.75,.27),(.82,.19),(.90,.21),(.91,.35),(.88,.43),(.80,.40)],
 ]),
 'quest_moon_valley': ('quest_moon_valley.png', [
  [(0,0),(.24,0),(.15,.15),(.13,.32),(.08,.54),(.23,.67),(.25,.78),(.46,.87),(.65,.88),(.78,.72),(.91,.62),(1,.43),(1,1),(0,1)],
  [(.75,0),(1,0),(1,.52),(.94,.43),(.91,.26),(.85,.12)],
 ], [
  [(.20,.29),(.27,.12),(.34,.05),(.39,.12),(.45,.26),(.46,.40),(.39,.51),(.26,.48)],
  [(.70,.30),(.76,.20),(.84,.19),(.86,.55),(.78,.65),(.67,.61)],
 ]),
 'summon_hall': ('summon_hall.jpg', [
  [(0,0),(.30,0),(.25,.13),(.21,.42),(.29,.56),(.38,.73),(.46,.85),(.36,1),(0,1)],
  [(1,.01),(.96,.1),(.97,.58),(.89,.77),(.81,.92),(.74,1),(1,1)],
 ], [
  [(.20,.36),(.27,.25),(.33,.23),(.34,.12),(.40,.18),(.44,.26),(.48,.53),(.57,.63),(.60,.84),(.35,.83),(.30,.65)],
  [(.77,.50),(.83,.39),(.91,.42),(.96,.56),(.96,.79),(.85,.86),(.75,.85)],
 ]),
 'shop_art': ('shop_art.jpg', [
  [(0,0),(.20,0),(.21,.17),(.17,.40),(.13,.70),(.22,.85),(.38,1),(0,1)],
  [(.60,0),(1,0),(1,1),(.67,1),(.64,.86),(.64,.69),(.65,.29),(.49,.22)],
 ], [
  [(.46,.53),(.51,.52),(.52,.60),(.50,.75),(.55,.82),(.44,.82),(.47,.67)],
  [(.64,.49),(.70,.42),(.74,.37),(.76,.45),(.78,.60),(.75,.69),(.65,.69)],
 ]),
 'collection_art': ('collection_art.jpg', [
  [(.86,.28),(.93,.20),(1,.14),(1,1),(.79,1),(.81,.82),(.88,.70),(.91,.49)],
  [(0,.88),(.23,.84),(.48,.87),(.68,.87),(.78,.80),(.88,.82),(.90,1),(0,1)],
 ], [
  [(.75,.38),(.79,.31),(.84,.27),(.90,.31),(.94,.43),(.94,.68),(.87,.75),(.76,.71)],
  [(.56,.48),(.58,.42),(.61,.41),(.64,.46),(.66,.63),(.67,.72),(.56,.72)],
 ]),
 'inventory_art': ('inventory_art.jpg', [
  [(.45,0),(1,0),(1,1),(.52,1),(.52,.73),(.53,.32),(.51,.12)],
 ], [
  [(.16,.72),(.28,.61),(.47,.64),(.53,.72),(.55,.87),(.43,.96),(.20,.96),(.10,.85)],
  [(.28,.42),(.34,.37),(.42,.40),(.47,.52),(.46,.70),(.29,.72),(.24,.59)],
 ]),
 'festival_scene': ('festival_scene.jpg', [
  [(0,0),(.14,0),(.11,.2),(.08,.47),(.15,.67),(.29,.87),(.45,1),(0,1)],
  [(.66,0),(1,0),(1,1),(.78,1),(.84,.78),(.88,.52),(.87,.30),(.79,.10)],
 ], [
  [(.16,.30),(.23,.18),(.26,.11),(.32,.16),(.35,.27),(.39,.42),(.37,.55),(.22,.58)],
  [(.62,.55),(.68,.46),(.69,.36),(.72,.36),(.74,.49),(.78,.51),(.79,.63),(.63,.65)],
 ]),
 'prologue_world': ('prologue_world.png', [
  [(0,.42),(.06,.42),(.10,.60),(.24,.61),(.32,.68),(.31,.75),(.44,.75),(.65,.75),(.67,.87),(.78,1),(0,1)],
  [(.95,.42),(1,.36),(1,1),(.96,1),(.97,.83),(.93,.73)],
 ], [
  [(.13,.53),(.19,.46),(.23,.43),(.30,.50),(.36,.54),(.41,.56),(.42,.68),(.35,.75),(.21,.76),(.12,.67)],
  [(.61,.12),(.65,.04),(.69,.06),(.73,.14),(.78,.28),(.80,.42),(.75,.48),(.67,.44),(.60,.37),(.51,.32)],
  [(.64,.63),(.71,.58),(.77,.56),(.84,.57),(.89,.52),(.94,.57),(.95,.83),(.88,.91),(.74,.92),(.66,.80)],
 ]),
 'egg_opening_user': ('egg_opening_user.png', [
  [(0,0),(.30,0),(.25,.16),(.18,.20),(.12,.39),(.21,.54),(.31,.73),(.43,.78),(.62,.78),(.73,.72),(.84,.54),(.90,.35),(.82,.20),(.79,.05),(.86,0),(1,0),(1,1),(0,1)],
 ], [
  [(.15,.36),(.21,.30),(.28,.28),(.37,.31),(.45,.39),(.46,.51),(.39,.61),(.24,.58)],
  [(.52,.32),(.59,.24),(.64,.11),(.71,.07),(.79,.15),(.80,.33),(.73,.44),(.61,.51),(.53,.46)],
 ]),
 'bg_egg_reveal': ('bg_egg_reveal.png', [
  [(0,.18),(.08,.22),(.17,.35),(.25,.51),(.29,.64),(.37,.70),(.45,.77),(.50,.90),(.39,1),(0,1)],
  [(1,.14),(.92,.20),(.84,.32),(.78,.51),(.72,.66),(.65,.73),(.59,.80),(.63,1),(1,1)],
 ], [
  [(.16,.04),(.25,.08),(.31,.14),(.34,.25),(.32,.43),(.27,.53),(.24,.44),(.25,.26),(.21,.17),(.14,.12)],
  [(.82,.05),(.73,.09),(.67,.16),(.65,.29),(.68,.45),(.72,.51),(.75,.40),(.74,.23),(.78,.16),(.85,.12)],
 ]),
 'training_art': ('training_art.jpg', [
  [(0,.72),(.13,.72),(.23,.67),(.31,.69),(.39,.73),(.50,.75),(.57,.72),(.59,.54),(.62,.44),(.65,.41),(.65,.30),(.68,.23),(.70,.22),(.73,.31),(.73,.44),(.79,.44),(.83,.39),(.85,.31),(.90,.25),(.96,.19),(1,.10),(1,1),(0,1)],
 ], [
  [(.16,.55),(.19,.41),(.22,.35),(.23,.26),(.26,.17),(.29,.11),(.33,.20),(.35,.30),(.39,.37),(.40,.48),(.37,.59),(.25,.66)],
  [(.59,.31),(.62,.22),(.68,.13),(.74,.14),(.77,.22),(.77,.32),(.72,.39),(.65,.40)],
 ]),
}
# The moon and rings form a fourth, more distant plane on the Journey scene.
# All contours are approximate; source artwork is kept intact as fallback.
EXTRA_PLANES = {
    'journey_moonlit': ('moon', [[(.34,.10),(.37,.02),(.46,0),(.56,0),(.62,.04),(.61,.14),(.57,.21),(.55,.29),(.50,.33),(.44,.32),(.40,.27),(.35,.24),(.33,.18)]])
}

for scene, (source, front_polys, middle_polys) in SCENES.items():
    # These scenes have newer broad depth reconstructions; never replace
    # them with the older cutout-based version by running this legacy tool.
    if scene in {'sunlit_valley', 'sakura_valley', 'underwater', 'journey_moonlit', 'quest_moon_valley', 'summon_hall', 'shop_art', 'collection_art', 'inventory_art', 'festival_scene', 'prologue_world', 'egg_opening_user'}:
        print(scene, 'uses prepare_home_depth.py; skipped')
        continue
    if len(sys.argv) > 1 and scene not in sys.argv[1:]:
        continue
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
    planes = []
    if scene in EXTRA_PLANES:
        name, polys = EXTRA_PLANES[scene]
        planes.append((name, mask(polys).filter(ImageFilter.GaussianBlur(7))))
    planes.extend([('middle', middle), ('front', front)])
    alpha = planes[0][1]
    for _, layer_alpha in planes[1:]:
        alpha = ImageChops.lighter(alpha, layer_alpha)
    removed = alpha.point(lambda value: 255 if value == 255 else 0)
    rgb = np.array(im)
    # Radius-limited inpainting hides only the narrow exposed gap when tilting.
    restored = cv2.inpaint(cv2.cvtColor(rgb,cv2.COLOR_RGB2BGR), np.array(removed), 5, cv2.INPAINT_TELEA)
    Image.fromarray(cv2.cvtColor(restored,cv2.COLOR_BGR2RGB)).save(DEST / f'{scene}_far.png', optimize=True)
    for name, alpha in planes:
        layer = im.convert('RGBA'); layer.putalpha(alpha)
        layer.paste((0,0,0,0), mask=alpha.point(lambda value: 255 if value == 0 else 0))
        layer.save(DEST / f'{scene}_{name}.png', optimize=True)
    back = Image.open(DEST / f'{scene}_far.png').convert('RGBA')
    for name, _ in planes:
        back.alpha_composite(Image.open(DEST / f'{scene}_{name}.png'))
    assert ImageChops.difference(im, back.convert('RGB')).getbbox() is None, scene
    print(scene, im.size, 'original pixels restored exactly when layers align')
