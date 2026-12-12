"""Lightweight asset checks (requires Pillow); visual review is still required."""
from pathlib import Path
import unittest
from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[2]


class UnderwaterDepthTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.original = Image.open(ROOT / 'assets/backgrounds/underwater.png').convert('RGB')
        cls.layers = [Image.open(ROOT / f'assets/parallax/underwater_{name}.png').convert('RGBA')
                      for name in ('far', 'middle', 'front')]

    def test_neutral_matches_original(self):
        image = self.layers[0].copy()
        for layer in self.layers[1:]:
            image.alpha_composite(layer)
        self.assertIsNone(ImageChops.difference(image.convert('RGB'), self.original).getbbox())

    def test_layers_are_transparent_and_back_is_opaque(self):
        self.assertEqual(self.layers[0].getchannel('A').getextrema(), (255, 255))
        for layer in self.layers[1:]:
            self.assertEqual(layer.size, self.original.size)
            self.assertEqual(layer.getchannel('A').getextrema(), (0, 255))

    def test_extreme_positions_cover_canvas(self):
        w, h = self.original.size
        for x in (-1, 1):
            for y in (-1, 1):
                canvas = Image.new('RGBA', (w, h))
                for layer, depth in zip(self.layers, (.012, .018, .060)):
                    enlarged = layer.resize((round(w * 1.06), round(h * 1.06)))
                    canvas.alpha_composite(enlarged, (round((w - enlarged.width) / 2 - x * min(w, h) * depth),
                                                       round((h - enlarged.height) / 2 + y * min(w, h) * depth * .55)))
                self.assertEqual(canvas.getchannel('A').getextrema(), (255, 255))


if __name__ == '__main__':
    unittest.main()
