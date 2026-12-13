"""Inventory layer structure checks; visual/device review is still required."""
import importlib.util
from pathlib import Path
import unittest

from PIL import Image, ImageChops, ImageStat

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('inspect_depth', ROOT / 'tool/inspect_depth.py')
inspector = importlib.util.module_from_spec(spec)
spec.loader.exec_module(inspector)


class InventoryDepthTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.original = Image.open(ROOT / 'assets/backgrounds/inventory_art.jpg').convert('RGB')
        cls.layers = [Image.open(ROOT / f'assets/parallax/inventory_art_{name}.png').convert('RGBA')
                      for name in ('far', 'middle', 'front')]

    def test_dimensions_opacity_and_neutral_composite(self):
        self.assertTrue(all(layer.size == self.original.size for layer in self.layers))
        self.assertEqual(self.layers[0].getchannel('A').getextrema(), (255, 255))
        self.assertTrue(all(layer.getchannel('A').getextrema() == (0, 255) for layer in self.layers[1:]))
        result = self.layers[0].copy()
        for layer in self.layers[1:]:
            result.alpha_composite(layer)
        diff = ImageChops.difference(self.original, result.convert('RGB'))
        self.assertLess(max(ImageStat.Stat(diff).mean), 4)

    def test_chest_room_and_window_are_separate(self):
        _, middle, front = self.layers
        mid_alpha, front_alpha = middle.getchannel('A'), front.getchannel('A')
        for point in ((950, 480), (970, 700), (1040, 700)):
            self.assertGreater(front_alpha.getpixel(point), 200)  # chest and legs
        for point in ((900, 250), (900, 700), (1100, 700)):
            self.assertGreater(mid_alpha.getpixel(point), 200)
            self.assertEqual(front_alpha.getpixel(point), 0)  # wall and open gaps
        for point in ((50, 100), (1200, 200)):
            self.assertEqual(mid_alpha.getpixel(point), 0)  # exterior and window
            self.assertEqual(front_alpha.getpixel(point), 0)

    def test_between_legs_uses_repaired_room(self):
        plate = Image.open(ROOT / 'assets/parallax_sources/inventory_no_front.png').convert('RGB')
        middle = self.layers[1].convert('RGB')
        for point in ((900, 700), (1100, 700)):
            self.assertEqual(middle.getpixel(point), plate.getpixel(point))

    def test_extreme_tilts_cover_both_viewports(self):
        layers = list(zip(self.layers, (.012, .033, .060)))
        for size in ((270, 480), (480, 270)):
            for x in (-1, 1):
                for y in (-1, 1):
                    self.assertEqual(inspector.render(layers, size, (x, y)).getchannel('A').getextrema(), (255, 255))


if __name__ == '__main__':
    unittest.main()
