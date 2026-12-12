"""Render depth planes at simulated, fully settled phone tilts.

This approximates ParallaxBackground's centered BoxFit.cover layout. It does
not emulate sensor filtering, Flutter's renderer, UI, or device performance.
Requires Pillow. Results go only to the explicitly supplied output directory.
"""
import argparse
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SPECIAL = {'sunlit_valley', 'underwater', 'sakura_valley', 'quest_moon_valley'}


def plane_depths(scene):
    # Keep synchronized with _planes in lib/parallax_background.dart.
    if scene == 'journey_moonlit':
        return [('far', .009), ('moon', .018), ('middle', .037), ('front', .064)]
    return [('far', .012), ('middle', .018 if scene in SPECIAL else .033), ('front', .060)]


def render(layers, size, tilt=(0, 0)):
    """Composite (image, depth) pairs, positioned as in the Flutter widget."""
    width, height = size
    if width <= 0 or height <= 0:
        raise ValueError('Viewport dimensions must be positive')
    if not all(-1 <= axis <= 1 for axis in tilt):
        raise ValueError('Tilt axes must be between -1 and 1')
    result = Image.new('RGBA', size)
    for image, depth in layers:
        # Image is fitted before the centered Transform.scale and translate.
        factor = max(width / image.width, height / image.height) * 1.06
        fitted = image.convert('RGBA').resize(
            (max(1, round(image.width * factor)), max(1, round(image.height * factor))),
            Image.Resampling.LANCZOS,
        )
        extent = min(width, height)
        x = round((width - fitted.width) / 2 - tilt[0] * depth * extent)
        y = round((height - fitted.height) / 2 + tilt[1] * depth * extent * .55)
        result.alpha_composite(fitted, (x, y))
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('scene', help='Layer filename prefix, e.g. sakura_valley')
    parser.add_argument('--layers', type=Path, default=ROOT / 'assets/parallax', help='Directory with scene_far.png etc.')
    parser.add_argument('--output', type=Path, required=True, help='Directory for rendered PNGs')
    parser.add_argument('--width', type=int, default=1080)
    parser.add_argument('--height', type=int, default=1920)
    args = parser.parse_args()
    if not args.scene or not all(c.isascii() and (c.isalnum() or c == '_') for c in args.scene):
        parser.error('scene must contain only ASCII letters, digits or underscores')
    if not (1 <= args.width <= 4096 and 1 <= args.height <= 4096):
        parser.error('width and height must be between 1 and 4096')
    layers = []
    for name, depth in plane_depths(args.scene):
        with Image.open(args.layers / f'{args.scene}_{name}.png') as image:
            layers.append((image.convert('RGBA'), depth))
    if len({image.size for image, _ in layers}) != 1:
        parser.error('all layer images must have the same dimensions')
    args.output.mkdir(parents=True, exist_ok=True)
    size = (args.width, args.height)
    for (name, _), layer in zip(plane_depths(args.scene), layers):
        render([layer], size).save(args.output / f'plane_{name}.png')
    for name, tilt in [('neutral', (0, 0)), ('left_up', (-1, -1)),
                       ('left_down', (-1, 1)), ('right_up', (1, -1)), ('right_down', (1, 1))]:
        image = render(layers, size, tilt)
        image.save(args.output / f'{name}.png')
        if image.getchannel('A').getextrema() != (255, 255):
            print(f'Warning: {name} has transparent pixels')
    print(f'Wrote isolated planes and five positions to {args.output}')


if __name__ == '__main__':
    main()
