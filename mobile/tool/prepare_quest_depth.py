"""Prepare approximate depth planes for the quest moon valley.

Requires Pillow, numpy and opencv-python-headless. The green references guide
segmentation only; visible foreground pixels come from the original. Hidden
areas use generated plates. Repairs extend slightly beyond the silhouettes to
avoid dark copies during movement, so the neutral composite is *not* exact.
Inspect each plane and all tilt directions: this is not manual restoration.
"""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / 'assets/parallax_sources'
DEST = ROOT / 'assets/parallax'
original = Image.open(ROOT / 'assets/backgrounds/quest_moon_valley.png').convert('RGB')
width, height = size = original.size
if size != (1376, 768):
    raise ValueError('Search regions are calibrated for the original quest image')
base = np.asarray(original)
cv2.setRNGSeed(0)


def source(name):
    with Image.open(SOURCES / name) as image:
        return np.asarray(image.convert('RGB').resize(size, Image.Resampling.LANCZOS))


def guide(name, remove_dark_green=False):
    rgb = source(name)
    r, g, b = (rgb[:, :, i].astype(float) for i in range(3))
    green = (g > 130) & (g > r * 1.55 + 20) & (g > b * 1.55 + 20)
    if remove_dark_green:
        # The generated front guide has spurious dark green cliffs.
        green |= (g > 20) & (g > r * 1.08 + 2) & (g > b * 1.08 + 2)
    if not np.any(green) or not np.any(~green):
        raise ValueError(f'Invalid green-key reference: {name}')
    return cv2.GaussianBlur((~green).astype('uint8') * 255, (3, 3), .5)


def refine(alpha):
    mask = np.full((height, width), cv2.GC_BGD, np.uint8)
    sure = cv2.erode((alpha > 200).astype('uint8'), np.ones((17, 17), np.uint8))
    probable = cv2.dilate((alpha > 100).astype('uint8'), np.ones((21, 21), np.uint8))
    mask[probable > 0] = cv2.GC_PR_FGD
    mask[sure > 0] = cv2.GC_FGD
    outer = cv2.dilate(probable, np.ones((31, 31), np.uint8))
    mask[(outer > 0) & (probable == 0)] = cv2.GC_PR_BGD
    cv2.grabCut(base, mask, None, None, None, 3, cv2.GC_INIT_WITH_MASK)
    selected = ((mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD)).astype('uint8') * 255
    return cv2.GaussianBlur(selected, (3, 3), .5)


def feathered_region(x1, y1, x2, y2, sigma):
    region = np.zeros((height, width), np.uint8)
    region[y1:y2, x1:x2] = 255
    return cv2.GaussianBlur(region, (0, 0), sigma).astype('float32') / 255


def blend(a, b, amount):
    return np.rint(a.astype(np.float32) * (1 - amount) + b.astype(np.float32) * amount).clip(0, 255).astype('uint8')


def interior_weight(mask, ramp=12):
    distance = cv2.distanceTransform((mask == 255).astype('uint8'), cv2.DIST_L2, 3)
    return np.clip((distance - 1) / ramp, 0, 1)[..., None]


def extended_repair(image, plate, mask):
    # A small overlap cleans remnants just beyond the cut silhouette. This
    # necessarily changes some visible pixels in the neutral composite.
    expanded = cv2.dilate(mask, np.ones((35, 35), np.uint8))
    alpha = cv2.GaussianBlur(expanded, (0, 0), 4).astype('float32') / 255
    return blend(image, plate, alpha[..., None])


front = cv2.dilate(refine(guide('quest_front_guide_clean.png', True)), np.ones((7, 7), np.uint8))
middle = cv2.dilate(refine(guide('quest_middle_guide.png')), np.ones((7, 7), np.uint8))
# Suppress the over-wide rim of sky on the distant mountain ridge, while
# retaining the castle's narrow spires. This selection is not itself a cutout.
eroded = cv2.erode(middle, np.ones((13, 13), np.uint8))
region = feathered_region(round(width * .46), round(height * .22),
                          round(width * .70), round(height * .52), 8)
middle = np.uint8(np.rint(middle * (1 - region) + eroded * region))
# Use the original colours to soften the boxy guide around two crystal glows.
r, g, _ = (base[:, :, i].astype('float32') for i in range(3))
score = np.maximum((r - g - 12) / 24, (r - 125) / 55)
matte = np.uint8(np.clip(score, 0, 1) * 255)
matte = cv2.morphologyEx(matte, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
matte = cv2.GaussianBlur(matte, (5, 5), 1)
for bounds in ((145, 295, 230, 395), (1165, 325, 1255, 445)):
    region = feathered_region(*bounds, 5)
    front = np.uint8(np.rint(front * (1 - region) + np.minimum(front, matte) * region))

middle_original = middle.copy()
middle = np.maximum(middle, front)
back = source('quest_repair_plate.png')
sky = source('quest_sky_plate.png')
far = blend(base, np.where((middle_original >= 250)[..., None], sky, back), interior_weight(middle))
mid_pixels = blend(base, back, interior_weight(front, 1))
mid_pixels = extended_repair(mid_pixels, back, front)
far = extended_repair(far, sky, middle)
mid = Image.fromarray(mid_pixels).convert('RGBA')
mid.putalpha(Image.fromarray(middle))
near = original.convert('RGBA')
near.putalpha(Image.fromarray(front))
for image, mask in ((mid, middle), (near, front)):
    image.paste((0, 0, 0, 0), mask=Image.fromarray(np.where(mask == 0, 255, 0).astype('uint8')))
DEST.mkdir(parents=True, exist_ok=True)
for name, image in (('far', Image.fromarray(far)), ('middle', mid), ('front', near)):
    image.save(DEST / f'quest_moon_valley_{name}.png', optimize=True)
print('Quest planes prepared; neutral composite is approximate, inspect shifted planes.')
