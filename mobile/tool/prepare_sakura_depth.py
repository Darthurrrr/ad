"""Build approximate sakura valley planes using object-following guides.

Pillow, numpy and opencv-python-headless are required. Green references are
mask guides, never final image content. Original visible pixels are preserved;
AI-generated backplates repair hidden regions approximately, not perfectly.
Inspect layers and shifted compositions before using or changing this script.
"""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / 'assets/parallax_sources'
DEST = ROOT / 'assets/parallax'
original = Image.open(ROOT / 'assets/backgrounds/sakura_valley.jpg').convert('RGB')
width, height = size = original.size
base = np.asarray(original)
cv2.setRNGSeed(0)


def source(name):
    return np.asarray(Image.open(SOURCES / name).convert('RGB').resize(size, Image.Resampling.LANCZOS))


def guide_alpha(name):
    rgb = source(name)
    r, g, b = (rgb[:, :, i].astype(float) for i in range(3))
    green = (g > 130) & (g > r * 1.55 + 20) & (g > b * 1.55 + 20)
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


def align_reference(reference):
    """Align generated gate-free image to the unchanged reference scene."""
    sift = cv2.SIFT_create(nfeatures=6000)
    key_base, desc_base = sift.detectAndCompute(cv2.cvtColor(base, cv2.COLOR_RGB2GRAY), None)
    key_ref, desc_ref = sift.detectAndCompute(cv2.cvtColor(reference, cv2.COLOR_RGB2GRAY), None)
    if desc_base is None or desc_ref is None:
        raise ValueError('Cannot align gate-free reference')
    pairs = cv2.BFMatcher().knnMatch(desc_ref, desc_base, k=2)
    matches = [a for pair in pairs if len(pair) == 2 for a, b in [pair] if a.distance < b.distance * .68]
    if len(matches) < 12:
        raise ValueError('Insufficient matches for gate-free reference')
    src = np.float32([key_ref[m.queryIdx].pt for m in matches])
    dst = np.float32([key_base[m.trainIdx].pt for m in matches])
    matrix, inliers = cv2.estimateAffinePartial2D(src, dst, method=cv2.RANSAC, ransacReprojThreshold=4)
    if matrix is None or np.count_nonzero(inliers) < 12:
        raise ValueError('Unreliable alignment for gate-free reference')
    return cv2.warpAffine(reference, matrix, size, flags=cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE)


def weight(mask, ramp=12):
    distance = cv2.distanceTransform((mask == 255).astype('uint8'), cv2.DIST_L2, 3)
    return np.clip((distance - 1) / ramp, 0, 1)[..., None]


def blend(a, b, amount):
    return np.rint(a.astype(np.float32) * (1 - amount) + b.astype(np.float32) * amount).clip(0, 255).astype('uint8')


front = cv2.dilate(refine(guide_alpha('sakura_front_guide.png')), np.ones((7, 7), np.uint8))
middle = cv2.dilate(refine(guide_alpha('sakura_middle_guide.png')), np.ones((7, 7), np.uint8))
no_gate = align_reference(source('sakura_gate_removed.png'))
# The front guide wrongly splits the torii at the path. Use a gate-free
# reference to identify changed wood in three coarse *search regions*, then
# derive the actual mask from original pixels, not from rectangular cutouts.
difference = cv2.absdiff(cv2.GaussianBlur(base, (5, 5), 0), cv2.GaussianBlur(no_gate, (5, 5), 0)).max(2)
search = np.zeros((height, width), np.uint8)
for x1, y1, x2, y2 in ((.775, .50, .87, .557), (.785, .545, .81, .666), (.832, .545, .858, .666)):
    search[round(y1 * height):round(y2 * height), round(x1 * width):round(x2 * width)] = 1
hue, saturation, value = (cv2.cvtColor(base, cv2.COLOR_RGB2HSV)[:, :, i] for i in range(3))
wood = (((hue < 30) | (hue > 155)) & (saturation > 30) & (value < 165)) | (value < 65)
gate = ((difference > 16) & wood & (search > 0)).astype('uint8')
gate = cv2.morphologyEx(gate, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
gate = cv2.dilate(gate, np.ones((7, 7), np.uint8)) * 255
front = np.maximum(front, gate)
middle = np.maximum(middle, gate)
back = source('sakura_backplate.png')
sky = source('sakura_sky_plate.png')
far = Image.fromarray(blend(base, np.where((middle >= 250)[..., None], sky, back), weight(np.maximum(front, middle))))
# A separate inpainted lake is used under foreground, and the gate-free plate
# replaces the narrow silhouette itself to avoid another copy of the gate.
mid_pixels = blend(base, source('sakura_middle_backplate.png'), weight(front, 1))
mid_pixels = blend(mid_pixels, no_gate, weight(gate, 1))
mid = Image.fromarray(mid_pixels).convert('RGBA')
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
    image.save(DEST / f'sakura_valley_{name}.png', optimize=True)
print('Sakura planes prepared; neutral composite matches original exactly.')
