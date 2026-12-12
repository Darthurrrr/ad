"""Deterministic checks for the offline parallax inspection renderer."""
import importlib.util
import subprocess
import sys
import tempfile
from pathlib import Path
import unittest
from PIL import Image, ImageChops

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

    def test_fitted_render_matches_regular_render(self):
        layers = [(Image.new('RGBA', (140, 80), 'navy'), .012),
                  (Image.new('RGBA', (140, 80), (240, 100, 100, 170)), .060)]
        fitted = inspector.fit_layers(layers, (90, 160))
        for tilt in ((0, 0), (-1, 1), (.4, -.7)):
            self.assertIsNone(ImageChops.difference(inspector.render(layers, (90, 160), tilt),
                                                     inspector.render_fitted(fitted, (90, 160), tilt)).getbbox())

    def test_animation_generates_two_looping_motion_sweeps(self):
        background = Image.new('RGBA', (160, 90), 'navy')
        foreground = Image.new('RGBA', (160, 90))
        for x in range(70, 90):
            for y in range(40, 50):
                foreground.putpixel((x, y), (255, 255, 255, 255))
        with tempfile.TemporaryDirectory() as tmp:
            output = Path(tmp)
            inspector.write_motion_preview([(background, .012), (foreground, .060)], (160, 90), output)
            for name in ('horizontal', 'vertical'):
                with Image.open(output / f'motion_{name}.gif') as gif:
                    self.assertEqual(gif.size, (160, 90))
                    self.assertEqual(gif.info['loop'], 0)
                    self.assertGreater(gif.n_frames, 4)
                    first = gif.convert('RGB').copy()
                    self.assertTrue(any(ImageChops.difference(first, self.frame(gif, n)).getbbox()
                                        for n in range(1, gif.n_frames)))
                    positions = []
                    for index in range(gif.n_frames):
                        rgb = self.frame(gif, index)
                        # The white square is distinguishable from the navy background.
                        box = rgb.convert('L').point(lambda value: 255 if value > 200 else 0).getbbox()
                        self.assertIsNotNone(box)
                        positions.append((box[0], box[1]))
                    xs, ys = zip(*positions)
                    if name == 'horizontal':
                        self.assertGreater(max(xs) - min(xs), 1)
                        self.assertEqual(max(ys), min(ys))
                    else:
                        self.assertGreater(max(ys) - min(ys), 1)
                        self.assertEqual(max(xs), min(xs))

    @staticmethod
    def frame(gif, index):
        gif.seek(index)
        return gif.convert('RGB')

    def test_animation_is_opt_in_from_cli(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for name in ('far', 'middle', 'front'):
                image = Image.new('RGBA', (80, 45), 'navy' if name == 'far' else (0, 0, 0, 0))
                if name == 'front':
                    for x in range(32, 48):
                        for y in range(16, 29):
                            image.putpixel((x, y), (255, 255, 255, 255))
                image.save(root / f'quest_moon_valley_{name}.png')
            output = root / 'preview'
            subprocess.run([sys.executable, str(spec.origin), 'quest_moon_valley', '--layers', str(root),
                            '--width', '80', '--height', '45', '--output', str(output), '--animation'],
                           check=True, capture_output=True, text=True)
            self.assertTrue((output / 'motion_horizontal.gif').is_file())
            self.assertTrue((output / 'motion_vertical.gif').is_file())

    def test_invalid_input(self):
        with self.assertRaises(ValueError):
            inspector.render([], (0, 3))
        with self.assertRaises(ValueError):
            inspector.render([], (10, 10), (1.1, 0))


if __name__ == '__main__':
    unittest.main()
