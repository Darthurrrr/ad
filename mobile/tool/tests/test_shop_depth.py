"""Shop asset checks; visual quality and animation need device inspection."""
import importlib.util
from pathlib import Path
import unittest
from PIL import Image, ImageChops, ImageStat

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('inspect_depth', ROOT / 'tool/inspect_depth.py')
inspector = importlib.util.module_from_spec(spec)
spec.loader.exec_module(inspector)


class ShopDepthTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.original = Image.open(ROOT / 'assets/backgrounds/shop_art.jpg').convert('RGB')
        cls.layers = [Image.open(ROOT / f'assets/parallax/shop_art_{name}.png').convert('RGBA')
                      for name in ('far', 'middle', 'front')]

    def test_layers_and_approximate_neutral_composite(self):
        for layer in self.layers:
            self.assertEqual(layer.size, self.original.size)
        self.assertEqual(self.layers[0].getchannel('A').getextrema(), (255, 255))
        for layer in self.layers[1:]:
            self.assertEqual(layer.getchannel('A').getextrema(), (0, 255))
        combined = self.layers[0].copy()
        for layer in self.layers[1:]:
            combined.alpha_composite(layer)
        difference = ImageChops.difference(combined.convert('RGB'), self.original)
        # Repairs extend past cutouts, so exact pixel identity is not expected.
        self.assertLess(max(ImageStat.Stat(difference).mean), 2.2)

    def test_stall_items_and_tree_have_correct_planes(self):
        far, middle, front = self.layers
        ma, fa = middle.getchannel('A'), front.getchannel('A')
        for point in ((698, 300), (770, 320), (850, 450), (970, 450)):
            self.assertEqual(ma.getpixel(point), 255)
            self.assertEqual(fa.getpixel(point), 0)
            # Bright lamp or merchandise is not duplicated at its old
            # position on the repaired underlying plane.
            self.assertGreater(sum(abs(a - b) for a, b in zip(
                self.original.getpixel(point), far.getpixel(point)[:3])), 70)
        self.assertEqual(fa.getpixel((200, 120)), 255)
        # Window and sky remain open instead of moving with the entire stall.
        for point in ((700, 100), (680, 470), (1000, 400)):
            self.assertEqual(ma.getpixel(point), 0)
            self.assertEqual(fa.getpixel(point), 0)

    def test_four_tilts_cover_portrait_and_landscape(self):
        layers = list(zip(self.layers, (.012, .033, .060)))
        for size in ((270, 480), (480, 270)):
            for x in (-1, 1):
                for y in (-1, 1):
                    image = inspector.render(layers, size, (x, y))
                    self.assertEqual(image.getchannel('A').getextrema(), (255, 255))


if __name__ == '__main__':
    unittest.main()
