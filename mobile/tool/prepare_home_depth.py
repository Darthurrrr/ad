"""Rebuild broad home-scene planes from original art and AI-repaired rear plates.

The original full images are never overwritten.  At neutral alignment, layer
composites are pixel-identical to them.  Repairs live only under opaque planes,
so generated pixels are visible solely when a plane moves out of the way.
Requires Pillow, numpy and opencv-python-headless. Inspect on real devices.
"""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter,ImageChops
import numpy as np
import cv2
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
 original=Image.open(ROOT/'assets/backgrounds'/source).convert('RGB');w,h=original.size
 plate_name={'sunlit_valley':'sunlit','sakura_valley':'sakura','underwater':'underwater'}[scene]
 plate=Image.open(ROOT/'assets/parallax_sources'/f'{plate_name}_backplate.png').convert('RGB').resize((w,h),Image.Resampling.LANCZOS)
 front=mask(w,h,front_polys);middle=mask(w,h,[middle_poly]);
 union=ImageChops.lighter(front,middle)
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
 composite=far.convert('RGBA');composite.alpha_composite(mid);composite.alpha_composite(fg)
 diff=np.abs(np.asarray(composite.convert('RGB'),dtype=np.int16)-np.asarray(original,dtype=np.int16))
 assert int(diff.max())==0,(scene,diff.max())
 print(scene,original.size,'neutral exact; foreground coverage',round(np.mean(np.asarray(front)>127)*100,1),'middle coverage',round(np.mean(np.asarray(middle)>127)*100,1))
