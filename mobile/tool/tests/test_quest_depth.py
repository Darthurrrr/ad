"""Numerical asset checks; visual quality still needs human inspection."""
import importlib.util
from pathlib import Path
import unittest
from PIL import Image, ImageChops, ImageStat

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('inspect_depth', ROOT / 'tool/inspect_depth.py')
inspector = importlib.util.module_from_spec(spec)
spec.loader.exec_module(inspector)


class QuestDepthTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.original = Image.open(ROOT / 'assets/backgrounds/quest_moon_valley.png').convert('RGB')
        cls.layers = [Image.open(ROOT / f'assets/parallax/quest_moon_valley_{name}.png').convert('RGBA')
                      for name in ('far', 'middle', 'front')]

    def test_layers_and_neutral_fidelity(self):
        for layer in self.layers:
            self.assertEqual(layer.size, self.original.size)
        self.assertEqual(self.layers[0].getchannel('A').getextrema(), (255, 255))
        for layer in self.layers[1:]:
            self.assertEqual(layer.getchannel('A').getextrema(), (0, 255))
        combined = self.layers[0].copy()
        for layer in self.layers[1:]:
            combined.alpha_composite(layer)
        difference = ImageChops.difference(combined.convert('RGB'), self.original)
        # The small repair overlap is deliberately not pixel-exact.
        self.assertLess(max(ImageStat.Stat(difference).mean), 1.5)

    def test_castle_and_crystals_remain_on_expected_planes(self):
        middle, front = self.layers[1:]
        ma, fa = middle.getchannel('A'), front.getchannel('A')
        for point in ((470, 95), (415, 150), (690, 350)):
            self.assertEqual(ma.getpixel(point), 255)
            self.assertEqual(fa.getpixel(point), 0)
        for point in ((185, 340), (1250, 400), (840, 650), (380, 550)):
            self.assertEqual(fa.getpixel(point), 255)
            # At these bright crystal interiors the middle was repaired, not
            # left as another copy of the original crystal.
            original = self.original.getpixel(point)
            repaired = middle.getpixel(point)[:3]
            self.assertGreater(sum(abs(a - b) for a, b in zip(original, repaired)), 150)
        self.assertEqual(ma.getpixel((700, 120)), 0)
        self.assertEqual(fa.getpixel((700, 120)), 0)

    def test_four_tilts_cover_portrait_and_landscape(self):
        layers = list(zip(self.layers, (.012, .018, .060)))
        for size in ((270, 480), (480, 270)):
            for x in (-1, 1):
                for y in (-1, 1):
                    frame = inspector.render(layers, size, (x, y))
                    self.assertEqual(frame.getchannel('A').getextrema(), (255, 255))


if __name__ == '__main__':
    unittest.main()
