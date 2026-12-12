"""Structural checks, not a substitute for visual review on device."""
import importlib.util
from pathlib import Path
import unittest
from PIL import Image, ImageChops, ImageStat

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('inspect_depth', ROOT / 'tool/inspect_depth.py')
inspector = importlib.util.module_from_spec(spec)
spec.loader.exec_module(inspector)


class JourneyDepthTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.original = Image.open(ROOT / 'assets/backgrounds/journey_moonlit.png').convert('RGB')
        cls.layers = [Image.open(ROOT / f'assets/parallax/journey_moonlit_{name}.png').convert('RGBA')
                      for name in ('far', 'middle', 'front')]

    def test_neutral_and_transparency(self):
        self.assertTrue(all(layer.size == self.original.size for layer in self.layers))
        self.assertEqual(self.layers[0].getchannel('A').getextrema(), (255, 255))
        self.assertTrue(all(layer.getchannel('A').getextrema() == (0, 255) for layer in self.layers[1:]))
        result = self.layers[0].copy()
        for layer in self.layers[1:]:
            result.alpha_composite(layer)
        self.assertLess(max(ImageStat.Stat(ImageChops.difference(self.original, result.convert('RGB'))).mean), 5)

    def test_islands_and_frame_are_separate_from_sky(self):
        _, middle, front = self.layers
        self.assertGreater(middle.getchannel('A').getpixel((985, 280)), 200)
        self.assertEqual(front.getchannel('A').getpixel((985, 280)), 0)
        self.assertGreater(front.getchannel('A').getpixel((50, 300)), 200)
        self.assertEqual(middle.getchannel('A').getpixel((780, 100)), 0)
        self.assertEqual(front.getchannel('A').getpixel((780, 100)), 0)

    def test_tilt_positions_cover_viewports(self):
        layers = list(zip(self.layers, (.009, .037, .064)))
        for size in ((270, 480), (480, 270)):
            for x in (-1, 1):
                for y in (-1, 1):
                    self.assertEqual(inspector.render(layers, size, (x, y)).getchannel('A').getextrema(), (255, 255))
