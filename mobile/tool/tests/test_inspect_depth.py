"""Deterministic checks for the offline parallax inspection renderer."""
import importlib.util
import subprocess
import sys
import tempfile
from pathlib import Path
import unittest
from PIL import Image

spec = importlib.util.spec_from_file_location('inspect_depth', Path(__file__).resolve().parents[1] / 'inspect_depth.py')
inspector = importlib.util.module_from_spec(spec)
spec.loader.exec_module(inspector)


class InspectDepthTest(unittest.TestCase):
    def test_scene_depths_match_widget(self):
        self.assertEqual(inspector.plane_depths('sakura_valley'), [('far', .012), ('middle', .018), ('front', .060)])
        self.assertEqual(inspector.plane_depths('quest_moon_valley'), [('far', .012), ('middle', .018), ('front', .060)])
        self.assertEqual(inspector.plane_depths('journey_moonlit'), [('far', .009), ('middle', .037), ('front', .064)])

    def test_tilt_moves_foreground_in_expected_directions(self):
        image = Image.new('RGBA', (100, 100))
        for x in range(48, 53):
            for y in range(48, 53):
                image.putpixel((x, y), (255, 255, 255, 255))
        def center(tilt):
            box = inspector.render([(image, .06)], (100, 100), tilt).getchannel('A').getbbox()
            return ((box[0] + box[2]) / 2, (box[1] + box[3]) / 2)
        neutral = center((0, 0))
        self.assertLess(center((1, 0))[0], neutral[0])
        self.assertGreater(center((-1, 0))[0], neutral[0])
        self.assertGreater(center((0, 1))[1], neutral[1])
        self.assertLess(center((0, -1))[1], neutral[1])

    def test_four_extremes_cover_portrait_and_landscape(self):
        background = Image.new('RGBA', (140, 80), 'navy')
        front = Image.new('RGBA', (140, 80))
        for size in ((90, 160), (160, 90)):
            for x in (-1, 1):
                for y in (-1, 1):
                    result = inspector.render([(background, .012), (front, .060)], size, (x, y))
                    self.assertEqual(result.size, size)
                    self.assertEqual(result.getchannel('A').getextrema(), (255, 255))

    def test_cli_renders_candidate_planes_and_positions(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for name in ('far', 'middle', 'front'):
                Image.new('RGBA', (40, 30), 'navy' if name == 'far' else (0, 0, 0, 0)).save(root / f'quest_moon_valley_{name}.png')
            output = root / 'out'
            subprocess.run([sys.executable, str(spec.origin), 'quest_moon_valley', '--layers', str(root),
                            '--width', '24', '--height', '36', '--output', str(output)], check=True,
                           capture_output=True, text=True)
            self.assertEqual({p.name for p in output.iterdir()}, {
                'plane_far.png', 'plane_middle.png', 'plane_front.png', 'neutral.png',
                'left_up.png', 'left_down.png', 'right_up.png', 'right_down.png'})
            with Image.open(output / 'right_up.png') as image:
                self.assertEqual(image.size, (24, 36))
                self.assertEqual(image.getchannel('A').getextrema(), (255, 255))

    def test_invalid_input(self):
        with self.assertRaises(ValueError):
            inspector.render([], (0, 3))
        with self.assertRaises(ValueError):
            inspector.render([], (10, 10), (1.1, 0))


if __name__ == '__main__':
    unittest.main()
