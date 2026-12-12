"""Prepare approximate inventory depth planes from aligned guides and plates.

Requires Pillow, numpy and opencv-python-headless. Generated images are guides,
not perfect reconstructions. Inspect shifted views before using revised inputs.
"""
import argparse
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT / 'assets/parallax_sources'
SIZE = (1376, 768)


def load_rgb(path):
    with Image.open(path) as image:
        if image.size != SIZE:
            raise ValueError(f'Expected aligned image {SIZE}: {path}')
        return np.asarray(image.convert('RGB'))


def guide_mask(name):
    rgb = load_rgb(SOURCES / name).astype('float32')
    r, g, b = (rgb[:, :, i] for i in range(3))
    green = (g > 100) & (g > r * 1.3 + 10) & (g > b * 1.2 + 5)
    return (~green).astype('uint8') * 255


def refine(base, alpha):
    h, w = alpha.shape
    labels = np.full((h, w), cv2.GC_BGD, np.uint8)
    sure = cv2.erode((alpha > 200).astype('uint8'), np.ones((9, 9), np.uint8))
    probable = cv2.dilate((alpha > 100).astype('uint8'), np.ones((17, 17), np.uint8))
    labels[probable > 0] = cv2.GC_PR_FGD
    labels[sure > 0] = cv2.GC_FGD
    outer = cv2.dilate(probable, np.ones((21, 21), np.uint8))
    labels[(outer > 0) & (probable == 0)] = cv2.GC_PR_BGD
    cv2.grabCut(base, labels, None, None, None, 3, cv2.GC_INIT_WITH_MASK)
    result = ((labels == cv2.GC_FGD) | (labels == cv2.GC_PR_FGD)).astype('uint8') * 255
    return cv2.GaussianBlur(result, (3, 3), .5)


def repair(base, plate, mask, overlap):
    expanded = cv2.dilate(mask, np.ones((overlap, overlap), np.uint8))
    alpha = cv2.GaussianBlur(expanded, (0, 0), 3).astype('float32')[..., None] / 255
    return np.rint(base * (1 - alpha) + plate * alpha).clip(0, 255).astype('uint8')


def prepare(output):
    base = load_rgb(ROOT / 'assets/backgrounds/inventory_art.jpg')
    cv2.setRNGSeed(0)
    front_guide = guide_mask('inventory_front_guide.png')
    front = refine(base, front_guide)
    # GrabCut confuses dark table legs and the dark wall between them.
    front[645:, :] = cv2.GaussianBlur(front_guide, (3, 3), .5)[645:, :]
    middle_guide = guide_mask('inventory_middle_guide.png')
    middle_guide[:, :550] = 0  # reject a spurious extra pillar in the guide
    middle = np.maximum(refine(base, middle_guide), front)

    # Fill the band around the building from nearby original colours; the
    # deeper hidden area uses a generated landscape. Neither is exact.
    expanded = cv2.dilate(middle, np.ones((29, 29), np.uint8))
    paint = cv2.inpaint(base, expanded, 7, cv2.INPAINT_TELEA)
    far = repair(base, load_rgb(SOURCES / 'inventory_no_wall.png'), middle, 9)
    inner = cv2.erode((middle > 220).astype('uint8') * 255, np.ones((31, 31), np.uint8))
    weight = cv2.GaussianBlur(inner, (0, 0), 5).astype('float32')[..., None] / 255
    far = np.rint(paint * (1 - weight) + far * weight).clip(0, 255).astype('uint8')
    weight = cv2.GaussianBlur(expanded, (0, 0), 3).astype('float32')[..., None] / 255
    far = np.rint(base * (1 - weight) + far * weight).clip(0, 255).astype('uint8')

    # Repair the whole area between table legs as well as the table itself;
    # masking just the legs leaves dark fragments of the old room in the gaps.
    hull = cv2.convexHull(cv2.findNonZero((front > 128).astype('uint8')))
    repair_mask = np.zeros(front.shape, np.uint8)
    cv2.fillConvexPoly(repair_mask, hull, 255)
    mid_rgb = repair(base, load_rgb(SOURCES / 'inventory_no_front.png'), repair_mask, 29)
    output.mkdir(parents=True, exist_ok=True)
    for name, rgb, alpha in (('far', far, None), ('middle', mid_rgb, middle), ('front', base, front)):
        image = Image.fromarray(rgb).convert('RGBA')
        if alpha is not None:
            image.putalpha(Image.fromarray(alpha))
            image.paste((0, 0, 0, 0), mask=Image.fromarray(np.where(alpha == 0, 255, 0).astype('uint8')))
        image.save(output / f'inventory_art_{name}.png', optimize=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, default=ROOT / 'assets/parallax')
    prepare(parser.parse_args().output)
    print('Inventory planes prepared; inspect all shifted views.')


if __name__ == '__main__':
    main()
