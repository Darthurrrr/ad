"""Sakura asset checks; these do not replace visual inspection in motion."""
from pathlib import Path
import unittest
from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parents[2]


class SakuraDepthTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.original = Image.open(ROOT / 'assets/backgrounds/sakura_valley.jpg').convert('RGB')
        cls.layers = [Image.open(ROOT / f'assets/parallax/sakura_valley_{name}.png').convert('RGBA')
                      for name in ('far', 'middle', 'front')]

    def test_neutral_matches_original(self):
        image = self.layers[0].copy()
        for layer in self.layers[1:]:
            image.alpha_composite(layer)
        self.assertIsNone(ImageChops.difference(image.convert('RGB'), self.original).getbbox())

    def test_transparent_layers_and_opaque_background(self):
        self.assertEqual(self.layers[0].getchannel('A').getextrema(), (255, 255))
        for layer in self.layers[1:]:
            self.assertEqual(layer.size, self.original.size)
            self.assertEqual(layer.getchannel('A').getextrema(), (0, 255))

    def test_gate_stays_on_one_plane_with_open_space_between_posts(self):
        front = self.layers[2].getchannel('A')
        w, h = self.original.size
        for x, y in ((.82, .515), (.797, .60), (.846, .60)):
            self.assertEqual(front.getpixel((round(w*x), round(h*y))), 255)
        self.assertEqual(front.getpixel((round(w*.821), round(h*.595))), 0)

    def test_four_diagonal_extremes_cover_image(self):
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
