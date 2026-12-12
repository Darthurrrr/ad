"""Checks important sunlit silhouettes; not a replacement for device review."""
import importlib.util
from pathlib import Path
import unittest
from PIL import Image, ImageChops, ImageStat

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('inspect_depth', ROOT / 'tool/inspect_depth.py')
inspector = importlib.util.module_from_spec(spec)
spec.loader.exec_module(inspector)


class SunlitDepthTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.original = Image.open(ROOT / 'assets/backgrounds/sunlit_valley.png').convert('RGB')
        cls.layers = [Image.open(ROOT / f'assets/parallax/sunlit_valley_{name}.png').convert('RGBA')
                      for name in ('far', 'middle', 'front')]

    def test_plane_transparency_and_neutral_fidelity(self):
        for layer in self.layers:
            self.assertEqual(layer.size, self.original.size)
        self.assertEqual(self.layers[0].getchannel('A').getextrema(), (255, 255))
        for layer in self.layers[1:]:
            self.assertEqual(layer.getchannel('A').getextrema(), (0, 255))
        combined = self.layers[0].copy()
        for layer in self.layers[1:]:
            combined.alpha_composite(layer)
        difference = ImageChops.difference(self.original, combined.convert('RGB'))
        # Edge repair intentionally changes some pixels, so not exact.
        self.assertLess(max(ImageStat.Stat(difference).mean), 1.6)

    def test_lanterns_and_castle_flag_are_not_cut_out(self):
        far, middle, front = self.layers
        fa, ma = front.getchannel('A'), middle.getchannel('A')
        for point in ((215, 180), (120, 215)):
            self.assertEqual(fa.getpixel(point), 255)
            self.assertEqual(front.getpixel(point)[:3], self.original.getpixel(point))
        for point in ((675, 75), (675, 90), (675, 130), (1000, 500)):
            self.assertEqual(fa.getpixel(point), 0)
            self.assertEqual(ma.getpixel(point), 255)
        self.assertEqual(fa.getpixel((1400, 310)), 255)
        self.assertEqual(ma.getpixel((1000, 100)), 0)
        self.assertEqual(fa.getpixel((1000, 100)), 0)

    def test_four_tilts_cover_portrait_and_landscape(self):
        layers = list(zip(self.layers, (.012, .018, .060)))
        for size in ((270, 480), (480, 270)):
            for x in (-1, 1):
                for y in (-1, 1):
                    frame = inspector.render(layers, size, (x, y))
                    self.assertEqual(frame.getchannel('A').getextrema(), (255, 255))


if __name__ == '__main__':
    unittest.main()
