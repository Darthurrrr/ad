"""Rebuild broad depth planes from original art and AI-repaired rear plates.

The original full images are never overwritten.  At neutral alignment, layer
composites are pixel-identical to them.  Repairs live only under opaque planes,
so generated pixels are visible solely when a plane moves out of the way.
Requires Pillow, numpy and opencv-python-headless. Inspect on real devices.
"""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter,ImageChops
import numpy as np
import cv2
import sys
ROOT=Path(__file__).resolve().parents[1]
DEST=ROOT/'assets/parallax'
# Contours divide complete foreground frames and near ground from the middle
# landscape (not just moving a handful of objects). The rest is the far plane.
SCENES={
'sunlit_valley': ('sunlit_valley.png',[
 [(0,0),(.38,0),(.34,.06),(.25,.12),(.18,.19),(.12,.30),(.13,.45),(.19,.55),(.25,.62),(.28,.70),(0,.78)],
 [(.76,.30),(.83,.27),(.84,.22),(.89,.20),(.93,.25),(1,.16),(1,1),(.70,1),(.76,.79),(.80,.68),(.77,.58),(.73,.48)],
 [(0,.71),(.12,.69),(.22,.72),(.32,.74),(.44,.76),(.58,.76),(.68,.73),(.78,.70),(1,.69),(1,1),(0,1)],
 ],[(0,.42),(.17,.37),(.25,.33),(.30,.28),(.31,.20),(.32,.15),(.33,.11),(.34,.17),(.35,.14),(.36,.15),(.38,.12),(.39,.07),(.40,.15),(.42,.12),(.43,.16),(.45,.18),(.47,.22),(.49,.28),(.55,.34),(.61,.37),(.65,.42),(.70,.44),(.75,.40),(.80,.35),(.84,.30),(.91,.29),(1,.28),(1,1),(0,1)]),
'sakura_valley': ('sakura_valley.jpg',[
 [(0,.18),(.04,.22),(.09,.28),(.14,.38),(.14,.52),(.12,.61),(.16,.70),(.21,.78),(.28,.86),(.33,1),(0,1)],
 [(1,.20),(.96,.24),(.91,.29),(.86,.37),(.86,.53),(.89,.62),(.86,.70),(.81,.78),(.76,.88),(.73,1),(1,1)],
 [(0,.80),(.16,.77),(.24,.78),(.30,.76),(.36,.72),(.45,.71),(.57,.71),(.66,.74),(.74,.78),(.85,.77),(1,.79),(1,1),(0,1)],
 ],[(0,.39),(.08,.36),(.15,.34),(.19,.27),(.20,.19),(.22,.15),(.23,.21),(.24,.18),(.26,.21),(.27,.17),(.28,.10),(.29,.17),(.31,.20),(.32,.18),(.33,.24),(.36,.32),(.42,.37),(.46,.39),(.51,.44),(.58,.47),(.66,.43),(.69,.39),(.70,.32),(.71,.42),(.75,.45),(.82,.40),(.87,.34),(.92,.26),(1,.22),(1,1),(0,1)]),
'underwater': ('underwater.png',[
 [(0,0),(.18,0),(.17,.12),(.12,.20),(.08,.31),(0,.40)],
 [(0,.34),(.08,.36),(.15,.44),(.21,.56),(.24,.68),(.32,.77),(.36,1),(0,1)],
 [(1,.32),(.94,.35),(.89,.46),(.84,.57),(.78,.69),(.72,.77),(.68,1),(1,1)],
 [(0,.81),(.16,.78),(.28,.80),(.39,.84),(.50,.85),(.61,.83),(.73,.80),(.85,.77),(1,.79),(1,1),(0,1)],
 ],[(0,.34),(.10,.32),(.13,.24),(.17,.23),(.18,.18),(.22,.16),(.25,.20),(.29,.25),(.31,.32),(.37,.42),(.43,.44),(.48,.39),(.53,.34),(.57,.27),(.58,.19),(.60,.12),(.61,.16),(.63,.07),(.64,.03),(.66,.10),(.68,.08),(.69,.15),(.71,.20),(.73,.29),(.76,.32),(.80,.28),(.82,.22),(.86,.19),(.91,.24),(1,.29),(1,1),(0,1)]),
 'journey_moonlit': ('journey_moonlit.png',[
  [(0,0),(.18,0),(.16,.08),(.12,.17),(.13,.31),(.15,.43),(.12,.53),(.17,.65),(.25,.75),(.32,.88),(.38,1),(0,1)],
  [(.80,0),(1,0),(1,1),(.70,1),(.77,.88),(.84,.75),(.88,.62),(.91,.46),(.90,.30),(.94,.15)],
  [(0,.79),(.12,.78),(.21,.83),(.31,.92),(.40,1),(0,1)],
  [(.64,1),(.75,.92),(.84,.82),(.94,.77),(1,.76),(1,1)],
 ],[(0,.48),(.10,.48),(.14,.42),(.16,.36),(.16,.26),(.20,.22),(.25,.22),(.29,.27),(.31,.36),(.35,.41),(.42,.44),(.50,.46),(.53,.42),(.54,.35),(.59,.32),(.64,.30),(.69,.35),(.72,.43),(.75,.45),(.77,.37),(.76,.27),(.78,.21),(.82,.18),(.87,.20),(.89,.27),(.91,.40),(.96,.39),(1,.40),(1,1),(0,1)]),
 'quest_moon_valley': ('quest_moon_valley.png',[
  [(0,0),(.23,0),(.16,.12),(.12,.27),(.11,.42),(.16,.56),(.24,.68),(.35,.79),(.47,.86),(.63,.86),(.77,.73),(.86,.60),(.91,.42),(.88,.27),(.83,.11),(.77,0),(1,0),(1,1),(0,1)],
 ],[(0,.37),(.13,.28),(.19,.23),(.22,.16),(.24,.11),(.25,.16),(.28,.12),(.30,.06),(.32,.14),(.34,.10),(.35,.15),(.40,.19),(.45,.25),(.47,.34),(.55,.40),(.65,.42),(.73,.34),(.80,.28),(.87,.25),(1,.26),(1,1),(0,1)]),
 'summon_hall': ('summon_hall.jpg',[
  [(0,0),(.29,0),(.28,.15),(.24,.27),(.25,.43),(.33,.57),(.44,.70),(.50,.81),(.42,1),(0,1)],
  [(.95,0),(1,0),(1,1),(.77,1),(.84,.82),(.91,.70),(.95,.51)],
  [(0,.82),(.18,.78),(.30,.80),(.45,.87),(.59,.87),(.74,.82),(.88,.80),(1,.79),(1,1),(0,1)],
 ],[(0,.43),(.15,.36),(.22,.33),(.28,.32),(.34,.28),(.36,.20),(.39,.16),(.43,.16),(.46,.21),(.50,.33),(.54,.45),(.60,.52),(.68,.57),(.76,.52),(.80,.44),(.85,.38),(.91,.37),(1,.31),(1,1),(0,1)]),
 'shop_art': ('shop_art.jpg',[
  [(0,0),(.19,0),(.18,.23),(.17,.49),(.20,.66),(.28,.82),(.37,1),(0,1)],
  [(.43,.24),(.50,.23),(.58,.18),(.64,.12),(.71,.07),(.80,0),(1,0),(1,1),(.55,1),(.54,.88),(.55,.68),(.55,.38),(.51,.33)],
  [(0,.84),(.18,.80),(.32,.78),(.42,.79),(.55,.81),(.70,.79),(1,.75),(1,1),(0,1)],
 ],[(0,.43),(.12,.37),(.18,.33),(.26,.34),(.35,.39),(.41,.45),(.48,.48),(.56,.44),(.62,.37),(.68,.34),(.74,.37),(.80,.40),(.89,.38),(1,.34),(1,1),(0,1)]),
 'collection_art': ('collection_art.jpg',[
  [(.91,.20),(.96,.15),(1,.11),(1,1),(.69,1),(.75,.85),(.82,.72),(.86,.56)],
  [(0,.77),(.16,.74),(.31,.72),(.43,.72),(.56,.70),(.66,.69),(.75,.72),(.84,.75),(1,.73),(1,1),(0,1)],
 ],[(0,.51),(.14,.50),(.29,.51),(.40,.50),(.50,.46),(.56,.42),(.61,.40),(.66,.41),(.70,.37),(.73,.33),(.75,.30),(.79,.30),(.82,.34),(.85,.35),(.88,.31),(.91,.29),(1,.25),(1,1),(0,1)]),
 'festival_scene': ('festival_scene.jpg',[
  [(0,.10),(.04,.15),(.09,.24),(.14,.37),(.14,.52),(.12,.62),(.17,.73),(.26,.84),(.33,1),(0,1)],
  [(.63,0),(1,0),(1,1),(.76,1),(.80,.82),(.86,.69),(.89,.53),(.88,.38),(.88,.23),(.80,.10)],
  [(0,.78),(.16,.77),(.31,.75),(.45,.76),(.56,.74),(.69,.72),(.80,.75),(1,.77),(1,1),(0,1)],
 ],[(0,.39),(.08,.36),(.15,.34),(.19,.27),(.20,.19),(.22,.15),(.23,.21),(.24,.18),(.26,.21),(.27,.17),(.28,.10),(.29,.17),(.31,.20),(.32,.18),(.33,.24),(.36,.32),(.42,.37),(.46,.39),(.51,.44),(.58,.47),(.66,.43),(.69,.33),(.71,.33),(.73,.41),(.80,.42),(.87,.34),(.92,.26),(1,.22),(1,1),(0,1)]),
 'prologue_world': ('prologue_world.png',[
  [(0,.40),(.06,.40),(.10,.53),(.15,.62),(.24,.62),(.31,.66),(.31,.73),(.42,.75),(.54,.76),(.66,.74),(.67,.84),(.76,1),(0,1)],
  [(.96,.40),(1,.37),(1,1),(.96,1),(.97,.83),(.93,.73)],
 ],[(0,.37),(.10,.35),(.18,.40),(.24,.45),(.28,.46),(.31,.40),(.37,.38),(.44,.38),(.47,.32),(.51,.29),(.56,.32),(.59,.29),(.61,.22),(.63,.13),(.65,.06),(.67,.16),(.69,.15),(.71,.22),(.74,.25),(.78,.32),(.80,.40),(.84,.50),(.92,.46),(1,.40),(1,1),(0,1)]),
 'egg_opening_user': ('egg_opening_user.png',[
  [(0,0),(.29,0),(.26,.13),(.20,.24),(.17,.40),(.23,.53),(.31,.67),(.42,.76),(.58,.76),(.70,.70),(.81,.54),(.85,.40),(.80,.24),(.76,.10),(.79,0),(1,0),(1,1),(0,1)],
 ],[(0,.43),(.13,.38),(.18,.33),(.23,.30),(.28,.30),(.35,.32),(.42,.37),(.48,.42),(.55,.39),(.59,.34),(.62,.25),(.63,.18),(.65,.12),(.68,.09),(.72,.13),(.76,.20),(.78,.27),(.82,.32),(.90,.34),(1,.30),(1,1),(0,1)]),
 'inventory_art': ('inventory_art.jpg',[
  [(.45,0),(1,0),(1,1),(.51,1),(.52,.80),(.53,.60),(.53,.38),(.52,.16)],
 ],[(0,.51),(.14,.51),(.28,.51),(.40,.50),(.49,.50),(.58,.49),(.70,.50),(.85,.49),(1,.48),(1,1),(0,1)]),
}

def mask(w,h,polys):
 m=Image.new('L',(w,h));d=ImageDraw.Draw(m)
 for poly in polys:d.polygon([(round(x*(w-1)),round(y*(h-1))) for x,y in poly],fill=255)
 return m.filter(ImageFilter.GaussianBlur(2.5))

def repaired(original, plate, opaque):
 # Do not alter any pixel through a translucent edge at rest. Ease the
 # repair inwards beneath the opaque part, avoiding a hard cut on movement.
 solid=(np.asarray(opaque)==255).astype('uint8')
 distance=cv2.distanceTransform(solid,cv2.DIST_L2,3)
 weight=np.clip((distance-1)/20,0,1)[...,None]
 return Image.fromarray(np.rint(np.asarray(original,dtype=np.float32)*(1-weight)+np.asarray(plate,dtype=np.float32)*weight).clip(0,255).astype('uint8'),'RGB')

for scene,(source,front_polys,middle_poly) in SCENES.items():
 if scene in ('sunlit_valley','underwater','sakura_valley','quest_moon_valley','shop_art','journey_moonlit','inventory_art'):
  print(scene,'uses its dedicated contour generator; skipped')
  continue
 if len(sys.argv)>1 and scene not in sys.argv[1:]: continue
 original=Image.open(ROOT/'assets/backgrounds'/source).convert('RGB');w,h=original.size
 plate_name={'sunlit_valley':'sunlit','sakura_valley':'sakura'}.get(scene,scene)
 plate=Image.open(ROOT/'assets/parallax_sources'/f'{plate_name}_backplate.png').convert('RGB').resize((w,h),Image.Resampling.LANCZOS)
 front=mask(w,h,front_polys);middle=mask(w,h,[middle_poly]);
 union=ImageChops.lighter(front,middle)
 moon=None
 if scene=='journey_moonlit':
  moon=Image.open(DEST/f'{scene}_moon.png').convert('RGBA')
  assert moon.size==(w,h)
  union=ImageChops.lighter(union,moon.getchannel('A'))
 far=repaired(original,plate,union)
 mid_rgb=repaired(original,plate,front)
 mid=mid_rgb.convert('RGBA');mid.putalpha(middle)
 fg=original.convert('RGBA');fg.putalpha(front)
 # Fully transparent pixels do not need to retain a hidden copy of the art.
 mid.paste((0,0,0,0),mask=middle.point(lambda a:255 if a==0 else 0))
 fg.paste((0,0,0,0),mask=front.point(lambda a:255 if a==0 else 0))
 far.save(DEST/f'{scene}_far.png',optimize=True)
 mid.save(DEST/f'{scene}_middle.png',optimize=True)
 fg.save(DEST/f'{scene}_front.png',optimize=True)
 composite=far.convert('RGBA')
 if moon is not None: composite.alpha_composite(moon)
 composite.alpha_composite(mid);composite.alpha_composite(fg)
 diff=np.abs(np.asarray(composite.convert('RGB'),dtype=np.int16)-np.asarray(original,dtype=np.int16))
 assert int(diff.max())==0,(scene,diff.max())
 print(scene,original.size,'neutral exact; foreground coverage',round(np.mean(np.asarray(front)>127)*100,1),'middle coverage',round(np.mean(np.asarray(middle)>127)*100,1))
