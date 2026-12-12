"""Approximate the underwater scene's depth planes from contour references.

Requires Pillow, numpy and opencv-python-headless. The green-key references
are guides, *not* transparent images or final art. Pixel colors at rest come
from the original; locally inpainted pixels supply hidden overlap. This is not
manual restoration: inspect the planes and extreme tilts before publishing.
"""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / 'assets/parallax_sources'
DEST = ROOT / 'assets/parallax'
original = Image.open(ROOT / 'assets/backgrounds/underwater.png').convert('RGB')
width, height = size = original.size
base = np.asarray(original)


def guide_alpha(name):
    rgb = np.asarray(Image.open(SOURCES / name).convert('RGB').resize(size, Image.Resampling.LANCZOS))
    r, g, b = (rgb[:, :, i].astype(float) for i in range(3))
    green = (g > 130) & (g > r * 1.55 + 20) & (g > b * 1.55 + 20)
    alpha = (~green).astype('uint8') * 255
    if not np.any(green) or not np.any(~green):
        raise ValueError(f'Invalid green-key reference: {name}')
    return cv2.GaussianBlur(alpha, (3, 3), .5)


def refine(alpha):
    # Classify a narrow band against original pixels, preserving the shapes
    # instead of tracing the old straight-line polygons. Small overlap helps
    # hide sampling seams; it is not a replacement for an artist's cleanup.
    mask = np.full((height, width), cv2.GC_BGD, np.uint8)
    sure = cv2.erode((alpha > 200).astype('uint8'), np.ones((17, 17), np.uint8))
    probable = cv2.dilate((alpha > 100).astype('uint8'), np.ones((21, 21), np.uint8))
    mask[probable > 0] = cv2.GC_PR_FGD
    mask[sure > 0] = cv2.GC_FGD
    outer = cv2.dilate(probable, np.ones((31, 31), np.uint8))
    mask[(outer > 0) & (probable == 0)] = cv2.GC_PR_BGD
    cv2.grabCut(base, mask, None, None, None, 3, cv2.GC_INIT_WITH_MASK)
    result = ((mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD)).astype('uint8') * 255
    return cv2.GaussianBlur(result, (3, 3), .5)


def weight(mask):
    distance = cv2.distanceTransform((mask == 255).astype('uint8'), cv2.DIST_L2, 3)
    return np.clip((distance - 1) / 12, 0, 1)[..., None]


def blend(a, b, amount):
    return np.rint(a.astype(np.float32) * (1 - amount) + b.astype(np.float32) * amount).clip(0, 255).astype('uint8')


front = refine(guide_alpha('underwater_foreground_clean.png'))
middle = refine(guide_alpha('underwater_middle_generated.png'))
front = cv2.dilate(front, np.ones((7, 7), np.uint8))
middle = cv2.dilate(middle, np.ones((7, 7), np.uint8))
# Hidden overlap closes transparent cracks when the planes shift.
middle = np.maximum(middle, front)
back = np.asarray(Image.open(SOURCES / 'underwater_backplate.png').convert('RGB').resize(size, Image.Resampling.LANCZOS))
farplate = np.asarray(Image.open(SOURCES / 'underwater_far_generated.png').convert('RGB').resize(size, Image.Resampling.LANCZOS))
far = Image.fromarray(blend(base, np.where((middle >= 250)[..., None], farplate, back), weight(np.maximum(front, middle))))

# Estimate only a narrow continuation behind the nearest plane using the
# unmodified original. It can blur or repeat detail: visual review is required.
distance = cv2.distanceTransform((front > 250).astype('uint8'), cv2.DIST_L2, 3)
band = ((distance > 1) & (distance < 48)).astype('uint8') * 255
repair = cv2.inpaint(base, band, 7, cv2.INPAINT_TELEA)
mid = Image.fromarray(blend(base, repair, weight(front))).convert('RGBA')
mid.putalpha(Image.fromarray(middle))
near = original.convert('RGBA')
near.putalpha(Image.fromarray(front))
for image, mask in ((mid, middle), (near, front)):
    image.paste((0, 0, 0, 0), mask=Image.fromarray(np.where(mask == 0, 255, 0).astype('uint8')))

composite = far.convert('RGBA')
composite.alpha_composite(mid)
composite.alpha_composite(near)
assert ImageChops.difference(original, composite.convert('RGB')).getbbox() is None
for name, image in (('far', far), ('middle', mid), ('front', near)):
    image.save(DEST / f'underwater_{name}.png', optimize=True)
print('Underwater planes prepared; neutral composite matches original exactly.')
