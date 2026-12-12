"""Prepare the sunlit valley depth planes using independently generated references.

The generated references have a *painted* checkerboard (not PNG alpha).
Remove the checkerboard, derive object-following masks and reuse the original
pixels wherever visible at rest; generated pixels repair areas behind them.
The original art is unchanged and the aligned composite must match it exactly.
Requires Pillow, numpy and opencv-python-headless. The result remains an
approximation and must be inspected at multiple tilts on a real device.
"""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image,ImageChops
ROOT=Path(__file__).resolve().parents[1]
SOURCES=ROOT/'assets/parallax_sources'
DEST=ROOT/'assets/parallax'
original=Image.open(ROOT/'assets/backgrounds/sunlit_valley.png').convert('RGB')
size=original.size;base=np.asarray(original)

def isolate(name):
    # The generated checkerboard was delivered as RGB rather than actual
    # alpha. Only remove near-neutral bright connected background components
    # touching the canvas edge, never blindly remove white highlights.
    rgb=np.asarray(Image.open(SOURCES/f'sunlit_{name}_generated.png').convert('RGB'))
    spread=rgb.max(2).astype(int)-rgb.min(2).astype(int);value=rgb.mean(2)
    candidate=(((spread<14)&(value>163)) | ((spread<24)&(value>235))).astype('uint8')
    candidate=cv2.morphologyEx(candidate,cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(5,5)))
    count,labels,stats,_=cv2.connectedComponentsWithStats(candidate,8)
    edge=np.unique(np.concatenate([labels[0,:],labels[-1,:],labels[:,0],labels[:,-1]]))
    ids=[i for i in edge if i>0 and stats[i,cv2.CC_STAT_AREA]>100]
    if not ids: raise ValueError(f'No checkerboard detected: {name}')
    bg=np.isin(labels,ids).astype('uint8');alpha=(1-bg)*255
    alpha=cv2.morphologyEx(alpha,cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(3,3)))
    alpha=cv2.GaussianBlur(alpha,(3,3),.5)
    return Image.fromarray(alpha).resize(size,Image.Resampling.LANCZOS), Image.fromarray(rgb).resize(size,Image.Resampling.LANCZOS)

front_mask,_=isolate('foreground');middle_mask,generated_middle=isolate('middle')
front_raw=np.asarray(front_mask);middle_raw=np.asarray(middle_mask)
# A narrow overlap prevents gaps opening when the contours shift. Unlike the
# old polygons this overlap follows the actual silhouette, not straight cuts.
front_mask=Image.fromarray(cv2.dilate(front_raw,np.ones((25,25),np.uint8)))
middle_mask=Image.fromarray(cv2.dilate(middle_raw,np.ones((35,35),np.uint8)))
fm=np.asarray(front_mask);mm=np.asarray(middle_mask)
back=np.asarray(Image.open(SOURCES/'sunlit_backplate.png').convert('RGB').resize(size,Image.Resampling.LANCZOS))
sky=np.asarray(Image.open(SOURCES/'sunlit_sky_generated.png').convert('RGB').resize(size,Image.Resampling.LANCZOS))
mid_pixels=np.asarray(generated_middle)

def weight(mask):
    distance=cv2.distanceTransform((mask==255).astype('uint8'),cv2.DIST_L2,3)
    return np.clip((distance-1)/12,0,1)[...,None]
def blend(a,b,amount):
    return np.rint(a.astype(np.float32)*(1-amount)+b.astype(np.float32)*amount).clip(0,255).astype('uint8')

# Sky under the middle plane, and the repaired landscape under the foreground.
under=np.where((mm>=250)[...,None],sky,back)
far=Image.fromarray(blend(base,under,weight(np.maximum(fm,mm))))
# Never introduce the painted checkerboard into the hidden repair.
mid_repair=np.where((middle_raw>245)[...,None],mid_pixels,back)
mid=Image.fromarray(blend(base,mid_repair,weight(fm))).convert('RGBA');mid.putalpha(middle_mask)
front=original.convert('RGBA');front.putalpha(front_mask)
for image,alpha in [(mid,middle_mask),(front,front_mask)]:
    image.paste((0,0,0,0),mask=alpha.point(lambda a:255 if a==0 else 0))
composition=far.convert('RGBA');composition.alpha_composite(mid);composition.alpha_composite(front)
assert ImageChops.difference(original,composition.convert('RGB')).getbbox() is None
for name,image in [('far',far),('middle',mid),('front',front)]:
    image.save(DEST/f'sunlit_valley_{name}.png',optimize=True)
print('Sunlit planes: neutral image is pixel-exact, including preserved original art.')
