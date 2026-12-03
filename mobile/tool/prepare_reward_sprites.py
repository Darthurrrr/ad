"""Prepare consistently sized, proportionate reward sprites from the original PNGs.

Requires Pillow. This only affects the hatch reveal; source pet sprites stay intact.
"""
from pathlib import Path
from PIL import Image

assets = Path(__file__).resolve().parents[1] / 'assets' / 'pets'
output = assets / 'reward'
output.mkdir(exist_ok=True)
canvas_size = 512
max_side = 472
for source in sorted(assets.glob('*_form1.png')):
    image = Image.open(source).convert('RGBA')
    alpha = image.getchannel('A')
    # Ignore stray nearly transparent pixels without cropping the visible subject.
    box = alpha.point(lambda a: 255 if a >= 8 else 0).getbbox()
    if not box:
        raise ValueError(f'Empty sprite: {source}')
    image = image.crop(box)
    scale = max_side / max(image.size)
    dimensions = tuple(max(1, round(side * scale)) for side in image.size)
    image = image.resize(dimensions, Image.Resampling.LANCZOS)
    canvas = Image.new('RGBA', (canvas_size, canvas_size), (0, 0, 0, 0))
    canvas.alpha_composite(image, ((canvas_size-image.width)//2, (canvas_size-image.height)//2))
    canvas.save(output / f'{source.stem.removesuffix("_form1")}.png', optimize=True)
    print(source.name, '->', image.size)
