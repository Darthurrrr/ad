"""Approximate journey depth planes; inspect the separate planes and tilted views.

Requires Pillow, numpy and opencv-python-headless. The generated guides are
only masks; visible object colours are taken from the original. The two repair
plates are approximate, and waterfalls and cloud edges remain imperfect.
"""
from pathlib import Path
import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / 'assets/parallax_sources'
DEST = ROOT / 'assets/parallax'
original = Image.open(ROOT / 'assets/backgrounds/journey_moonlit.png').convert('RGB')
w, h = size = original.size
if size != (1584, 672):
    raise ValueError('Search regions require the original journey image')
base = np.asarray(original)
cv2.setRNGSeed(0)


def source(name):
    with Image.open(SOURCES / name) as image:
        if image.size != size:
            raise ValueError(f'Guide is not aligned: {name}')
        return np.asarray(image.convert('RGB'))


def front_mask():
    rgb = source('journey_front_guide_v2.png').astype('float32')
    r, g, b = (rgb[:, :, i] for i in range(3))
    green = (g > 120) & (g > r * 1.35 + 10) & (g > b * 1.15 + 5)
    alpha = (~green).astype('uint8')
    mask = np.full((h, w), cv2.GC_BGD, np.uint8)
    sure = cv2.erode(alpha, np.ones((9, 9), np.uint8))
    probable = cv2.dilate(alpha, np.ones((17, 17), np.uint8))
    mask[probable > 0] = cv2.GC_PR_FGD
    mask[sure > 0] = cv2.GC_FGD
    outer = cv2.dilate(probable, np.ones((25, 25), np.uint8))
    mask[(outer > 0) & (probable == 0)] = cv2.GC_PR_BGD
    cv2.grabCut(base, mask, None, None, None, 3, cv2.GC_INIT_WITH_MASK)
    result = ((mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD)).astype('uint8') * 255
    return cv2.GaussianBlur(result, (3, 3), .5)


def island_mask():
    rgb = source('journey_islands_guide_v2.png').astype('float32')
    r, g, b = (rgb[:, :, i] for i in range(3))
    # Generated guide fades waterfalls into green. Keep their partial opacity.
    alpha = np.clip((np.maximum(r, b) - g * .18) / 70, 0, 1)
    alpha = cv2.GaussianBlur(alpha, (3, 3), .7)
    selected = np.zeros((h, w), np.uint8)
    # These regions reject foreground pieces in the guide; object edges still
    # come from the guide, not rectangular or polygonal cutouts.
    for x1, y1, x2, y2 in ((240,135,510,405), (825,200,1150,510),
                          (1170,90,1425,420), (1315,230,1530,470),
                          (1100,385,1460,570), (530,505,805,640),
                          (790,555,1015,665)):
        selected[y1:y2, x1:x2] = 1
    return cv2.GaussianBlur(np.uint8(alpha * selected * 255), (3, 3), .6)


def repair(image, plate, mask):
    expanded = cv2.dilate(mask, np.ones((35, 35), np.uint8))
    amount = cv2.GaussianBlur(expanded, (0, 0), 5).astype('float32')[..., None] / 255
    return np.rint(image.astype('float32') * (1 - amount) + plate.astype('float32') * amount).clip(0, 255).astype('uint8')


front = front_mask()
middle = island_mask()
far = repair(repair(base, source('journey_islands_removed.png'), middle),
             source('journey_frame_removed.png'), front)
for name, rgb, alpha in (('far', far, None), ('middle', base, middle), ('front', base, front)):
    image = Image.fromarray(rgb).convert('RGBA')
    if alpha is not None:
        image.putalpha(Image.fromarray(alpha))
        image.paste((0, 0, 0, 0), mask=Image.fromarray(np.where(alpha == 0, 255, 0).astype('uint8')))
    image.save(DEST / f'journey_moonlit_{name}.png', optimize=True)
print('Journey planes prepared; inspect shifted views and waterfalls.')
