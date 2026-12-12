"""Rebuild approximate sunlit valley depth planes with contour-guided masks.

Requires Pillow, numpy and opencv-python-headless. Green references are guides,
not visible output. Foreground pixels come from the original image. The far
plane uses inpainting near edges and generated sky in covered interiors; the
repaired overlap means the neutral composite does not match pixel-for-pixel.
Inspect isolated layers and motion: small halos or seams may still remain.
"""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / 'assets/parallax_sources'
DEST = ROOT / 'assets/parallax'
original = Image.open(ROOT / 'assets/backgrounds/sunlit_valley.png').convert('RGB')
width, height = size = original.size
if size != (1672, 941):
    raise ValueError('Sunlit search regions are calibrated for the original image')
base = np.asarray(original)
cv2.setRNGSeed(0)


def source(name):
    with Image.open(SOURCES / name) as image:
        return np.asarray(image.convert('RGB').resize(size, Image.Resampling.LANCZOS))


def old_foreground_search_region():
    """Extract only a search bound from the earlier painted-checker guide."""
    rgb = np.asarray(Image.open(SOURCES / 'sunlit_foreground_generated.png').convert('RGB'))
    spread = rgb.max(2).astype(int) - rgb.min(2).astype(int)
    value = rgb.mean(2)
    candidate = (((spread < 14) & (value > 163)) | ((spread < 24) & (value > 235))).astype('uint8')
    candidate = cv2.morphologyEx(candidate, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
    count, labels, stats, _ = cv2.connectedComponentsWithStats(candidate, 8)
    edge = np.unique(np.concatenate([labels[0, :], labels[-1, :], labels[:, 0], labels[:, -1]]))
    ids = [i for i in edge if i > 0 and stats[i, cv2.CC_STAT_AREA] > 100]
    if not ids:
        raise ValueError('No painted checkerboard detected in old foreground guide')
    alpha = (1 - np.isin(labels, ids).astype('uint8')) * 255
    alpha = cv2.morphologyEx(alpha, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3)))
    alpha = cv2.GaussianBlur(alpha, (3, 3), .5)
    alpha = np.asarray(Image.fromarray(alpha).resize(size, Image.Resampling.LANCZOS))
    return cv2.dilate(alpha, np.ones((25, 25), np.uint8))


def guide(name):
    rgb = source(name)
    r, g, b = (rgb[:, :, i].astype(float) for i in range(3))
    green = (g > 125) & (g > r * 1.55 + 20) & (g > b * 1.55 + 20)
    if not np.any(green) or not np.any(~green):
        raise ValueError(f'Invalid green-key reference: {name}')
    return cv2.GaussianBlur((~green).astype('uint8') * 255, (3, 3), .5)


def refine(alpha, search=None):
    if search is not None:
        alpha = np.minimum(alpha, cv2.dilate(search, np.ones((25, 25), np.uint8)))
    mask = np.full((height, width), cv2.GC_BGD, np.uint8)
    sure = cv2.erode((alpha > 200).astype('uint8'), np.ones((13, 13), np.uint8))
    probable = cv2.dilate((alpha > 100).astype('uint8'), np.ones((23, 23), np.uint8))
    mask[probable > 0] = cv2.GC_PR_FGD
    mask[sure > 0] = cv2.GC_FGD
    outer = cv2.dilate(probable, np.ones((27, 27), np.uint8))
    mask[(outer > 0) & (probable == 0)] = cv2.GC_PR_BGD
    cv2.grabCut(base, mask, None, None, None, 3, cv2.GC_INIT_WITH_MASK)
    selected = ((mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD)).astype('uint8') * 255
    return cv2.GaussianBlur(selected, (3, 3), .5)


def blend(a, b, amount):
    return np.rint(a.astype(np.float32) * (1 - amount) + b.astype(np.float32) * amount).clip(0, 255).astype('uint8')


def repair(image, plate, mask):
    expanded = cv2.dilate(mask, np.ones((25, 25), np.uint8))
    alpha = cv2.GaussianBlur(expanded, (0, 0), 3).astype('float32') / 255
    return blend(image, plate, alpha[..., None])


front = refine(guide('sunlit_front_contour_guide.png'), old_foreground_search_region())
# The generated guide omitted the glass of the second lantern. Recover it from
# the unchanged original with local GrabCut seeds, including its dark rim.
lamp = np.full((height, width), cv2.GC_BGD, np.uint8)
lamp[140:252, 175:270] = cv2.GC_PR_BGD
lamp[148:244, 183:264] = cv2.GC_PR_FGD
lamp[165:212, 205:242] = cv2.GC_FGD
cv2.grabCut(base, lamp, None, None, None, 4, cv2.GC_INIT_WITH_MASK)
light = ((lamp == cv2.GC_FGD) | (lamp == cv2.GC_PR_FGD)).astype('uint8') * 255
front = np.maximum(front, cv2.GaussianBlur(light, (3, 3), .5))
# Remove blue sky accidentally included between the blossom tips.
r, g, b = (base[:, :, i].astype('int16') for i in range(3))
sky_pixels = (b > r + 35) & (b > g + 20) & (b > 160)
zone = np.zeros((height, width), bool)
zone[:170, 150:700] = True
front[sky_pixels & zone] = 0

middle_landscape = refine(guide('sunlit_middle_key.png'))
# The tiny warm flags need extra attention; also retain their thin poles.
near_castle = cv2.dilate((middle_landscape > 128).astype('uint8'), np.ones((55, 55), np.uint8))
region = np.zeros((height, width), np.uint8)
region[30:260, 470:900] = 1
flags = ((r > g + 18) & (r > b + 15) & (r > 110) & (near_castle > 0) & (region > 0)).astype('uint8')
middle_landscape = np.maximum(middle_landscape, cv2.dilate(flags, np.ones((3, 3), np.uint8)) * 255)
for x, y1, y2 in ((675, 79, 99), (617, 115, 145), (570, 148, 176)):
    cv2.line(middle_landscape, (x, y1), (x, y2), 255, 2)
middle = np.maximum(middle_landscape, front)
back = source('sunlit_landscape_clean.png')
sky = source('sunlit_sky_clean.png')
# Inpaint using the original surrounding colours near the silhouette. A sky
# plate fills deeper hidden areas, where inpainting alone becomes very blurry.
expanded = cv2.dilate((middle_landscape > 20).astype('uint8') * 255, np.ones((31, 31), np.uint8))
small_base = cv2.resize(base, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)
small_mask = cv2.resize(expanded, (small_base.shape[1], small_base.shape[0]), interpolation=cv2.INTER_NEAREST)
restored = cv2.resize(cv2.inpaint(small_base, small_mask, 5, cv2.INPAINT_TELEA), size, interpolation=cv2.INTER_LINEAR)
distance = cv2.distanceTransform((expanded > 0).astype('uint8'), cv2.DIST_L2, 3)
restored = blend(restored, sky, np.clip((distance - 22) / 30, 0, 1)[..., None])
alpha = cv2.GaussianBlur(expanded, (0, 0), 3).astype('float32') / 255
far = repair(blend(base, restored, alpha[..., None]), back, front)
mid = Image.fromarray(repair(base, back, front)).convert('RGBA')
mid.putalpha(Image.fromarray(middle))
near = original.convert('RGBA')
near.putalpha(Image.fromarray(front))
for image, mask in ((mid, middle), (near, front)):
    image.paste((0, 0, 0, 0), mask=Image.fromarray(np.where(mask == 0, 255, 0).astype('uint8')))
DEST.mkdir(parents=True, exist_ok=True)
for name, image in (('far', Image.fromarray(far)), ('middle', mid), ('front', near)):
    image.save(DEST / f'sunlit_valley_{name}.png', optimize=True)
print('Sunlit planes prepared; composite is approximate, inspect all shifted planes.')
