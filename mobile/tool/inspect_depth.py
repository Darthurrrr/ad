"""Render depth planes at simulated, fully settled phone tilts.

This approximates ParallaxBackground's centered BoxFit.cover layout. It does
not emulate sensor filtering, Flutter's renderer, UI, or device performance.
Requires Pillow. Results go only to the explicitly supplied output directory.
"""
import argparse
import math
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SPECIAL = {'sunlit_valley', 'underwater', 'sakura_valley', 'quest_moon_valley'}


def plane_depths(scene):
    # Keep synchronized with _planes in lib/parallax_background.dart.
    if scene == 'journey_moonlit':
        return [('far', .009), ('middle', .037), ('front', .064)]
    return [('far', .012), ('middle', .018 if scene in SPECIAL else .033), ('front', .060)]


def fit_layers(layers, size):
    """Pre-fit images once for repeated renders of the same viewport."""
    width, height = size
    if width <= 0 or height <= 0:
        raise ValueError('Viewport dimensions must be positive')
    fitted_layers = []
    for image, depth in layers:
        factor = max(width / image.width, height / image.height) * 1.06
        fitted = image.convert('RGBA').resize(
            (max(1, round(image.width * factor)), max(1, round(image.height * factor))),
            Image.Resampling.LANCZOS,
        )
        fitted_layers.append((fitted, depth))
    return fitted_layers


def render_fitted(layers, size, tilt=(0, 0)):
    width, height = size
    if width <= 0 or height <= 0:
        raise ValueError('Viewport dimensions must be positive')
    if len(tilt) != 2 or not all(-1 <= axis <= 1 for axis in tilt):
        raise ValueError('Tilt axes must be between -1 and 1')
    result = Image.new('RGBA', size)
    for fitted, depth in layers:
        extent = min(width, height)
        x = round((width - fitted.width) / 2 - tilt[0] * depth * extent)
        y = round((height - fitted.height) / 2 + tilt[1] * depth * extent * .55)
        result.alpha_composite(fitted, (x, y))
    return result


def render(layers, size, tilt=(0, 0)):
    """Composite layers, positioned as in the Flutter widget."""
    return render_fitted(fit_layers(layers, size), size, tilt)


def write_motion_preview(layers, size, output):
    """Render two synthetic, settled tilt sweeps; not sensor or device playback."""
    # Keep GIFs practical even for full-resolution phone viewports.
    scale = min(1, 960 / max(size))
    preview_size = tuple(max(1, round(n * scale)) for n in size)
    fitted = fit_layers(layers, preview_size)
    for name, axis in (('horizontal', 0), ('vertical', 1)):
        frames = []
        for i in range(24):
            amount = math.sin(2 * math.pi * i / 24)
            tilt = (amount, 0) if axis == 0 else (0, amount)
            frame = render_fitted(fitted, preview_size, tilt)
            # GIF has binary transparency; flatten deliberately onto black.
            background = Image.new('RGB', preview_size, 'black')
            background.paste(frame, mask=frame.getchannel('A'))
            frames.append(background)
        # Reuse one palette across the sweep to avoid frame-by-frame palette flicker.
        palette = frames[0].quantize(colors=256, method=Image.Quantize.MEDIANCUT,
                                     dither=Image.Dither.NONE)
        indexed = [frame.quantize(palette=palette, dither=Image.Dither.NONE) for frame in frames]
        indexed[0].save(output / f'motion_{name}.gif', save_all=True,
                        append_images=indexed[1:], duration=125, loop=0,
                        disposal=2, optimize=False)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('scene', help='Layer filename prefix, e.g. sakura_valley')
    parser.add_argument('--layers', type=Path, default=ROOT / 'assets/parallax', help='Directory with scene_far.png etc.')
    parser.add_argument('--output', type=Path, required=True, help='Directory for rendered PNGs')
    parser.add_argument('--width', type=int, default=1080)
    parser.add_argument('--height', type=int, default=1920)
    parser.add_argument('--animation', action='store_true', help='Also write looping horizontal and vertical GIF previews')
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
    if args.animation:
        write_motion_preview(layers, size, args.output)
    print(f'Wrote isolated planes and five positions to {args.output}' + (' with motion previews' if args.animation else ''))


if __name__ == '__main__':
    main()
