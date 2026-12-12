"""Build approximate shop depth planes from the original and guide images.

Requires Pillow, numpy and opencv-python-headless. Green-key references are
mask guides only. Generated plates replace covered pixels and a narrow overlap
around the contours, so the neutral composition is not pixel-exact. Inspect
individual planes and shifted compositions; this is not manual restoration.
"""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / 'assets/parallax_sources'
DEST = ROOT / 'assets/parallax'
original = Image.open(ROOT / 'assets/backgrounds/shop_art.jpg').convert('RGB')
width, height = size = original.size
if size != (1376, 768):
    raise ValueError('Shop guide regions are calibrated for the original image')
base = np.asarray(original)
cv2.setRNGSeed(0)


def source(name):
    with Image.open(SOURCES / name) as image:
        return np.asarray(image.convert('RGB').resize(size, Image.Resampling.LANCZOS))


def guide(name):
    rgb = source(name)
    r, g, b = (rgb[:, :, i].astype(float) for i in range(3))
    green = (g > 125) & (g > r * 1.55 + 20) & (g > b * 1.55 + 20)
    if not np.any(green) or not np.any(~green):
        raise ValueError(f'Invalid green-key reference: {name}')
    return cv2.GaussianBlur((~green).astype('uint8') * 255, (3, 3), .5)


def refine(alpha):
    mask = np.full((height, width), cv2.GC_BGD, np.uint8)
    sure = cv2.erode((alpha > 200).astype('uint8'), np.ones((13, 13), np.uint8))
    probable = cv2.dilate((alpha > 100).astype('uint8'), np.ones((17, 17), np.uint8))
    mask[probable > 0] = cv2.GC_PR_FGD
    mask[sure > 0] = cv2.GC_FGD
    outer = cv2.dilate(probable, np.ones((23, 23), np.uint8))
    mask[(outer > 0) & (probable == 0)] = cv2.GC_PR_BGD
    cv2.grabCut(base, mask, None, None, None, 4, cv2.GC_INIT_WITH_MASK)
    selected = ((mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD)).astype('uint8') * 255
    return cv2.GaussianBlur(selected, (3, 3), .5)


def blend(a, b, amount):
    return np.rint(a.astype(np.float32) * (1 - amount) + b.astype(np.float32) * amount).clip(0, 255).astype('uint8')


def repair(image, plate, mask):
    # Overlap prevents another copy of the object from appearing just outside
    # the mask, at the cost of small visible changes in the neutral image.
    expanded = cv2.dilate(mask, np.ones((25, 25), np.uint8))
    alpha = cv2.GaussianBlur(expanded, (0, 0), 3).astype('float32') / 255
    return blend(image, plate, alpha[..., None])


front = refine(guide('shop_front_guide.png'))
shop_guide = guide('shop_middle_guide.png')
# The generated stall guide also includes a tree and lantern at left. Those
# are not part of the stall: use the guide only in the right-hand search area.
shop_guide[:, :round(width * .43)] = 0
stall = refine(shop_guide)
middle = np.maximum(stall, front)
back = source('shop_backplate.png')
no_front = source('shop_no_front.png')
# The tree-free reference is significantly brighter than the original dark
# forest. Ease its brightness down at left, avoiding a pale rim at the cut.
scale = np.clip((np.arange(width)[None, :, None] - width * .36) / (width * .12), 0, 1) * .5 + .5
no_front = np.uint8(np.rint(no_front * scale))
far_pixels = repair(repair(base, back, stall), no_front, front)
mid_pixels = repair(base, no_front, front)
mid = Image.fromarray(mid_pixels).convert('RGBA')
mid.putalpha(Image.fromarray(middle))
near = original.convert('RGBA')
near.putalpha(Image.fromarray(front))
for image, mask in ((mid, middle), (near, front)):
    image.paste((0, 0, 0, 0), mask=Image.fromarray(np.where(mask == 0, 255, 0).astype('uint8')))
DEST.mkdir(parents=True, exist_ok=True)
for name, image in (('far', Image.fromarray(far_pixels)), ('middle', mid), ('front', near)):
    image.save(DEST / f'shop_art_{name}.png', optimize=True)
print('Shop planes prepared; neutral composition is approximate, inspect shifted planes.')
