"""Structural checks for the stable Flutter debug launch entry.

These do not replace a Gradle manifest merge or a test on an Android device.
"""
from pathlib import Path
import unittest
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
ANDROID = '{http://schemas.android.com/apk/res/android}'


class AndroidDebugManifestTest(unittest.TestCase):
    def test_debug_has_stable_launch_activity_and_internet(self):
        root = ET.parse(ROOT / 'android/app/src/debug/AndroidManifest.xml').getroot()
        permissions = [item.get(ANDROID + 'name') for item in root.findall('uses-permission')]
        self.assertIn('android.permission.INTERNET', permissions)
        activity = root.find("./application/activity[@" + ANDROID + "name='.MainActivity']")
        self.assertIsNotNone(activity)
        self.assertEqual(activity.get(ANDROID + 'exported'), 'true')
        filters = activity.findall('intent-filter')
        self.assertTrue(any(
            any(a.get(ANDROID + 'name') == 'android.intent.action.MAIN' for a in f.findall('action'))
            and any(c.get(ANDROID + 'name') == 'android.intent.category.LAUNCHER' for c in f.findall('category'))
            for f in filters
        ))

    def test_visible_app_labels_are_consistent_for_all_launcher_icons(self):
        root = ET.parse(ROOT / 'android/app/src/main/AndroidManifest.xml').getroot()
        application = root.find('application')
        self.assertEqual(application.get(ANDROID + 'label'), 'Детектор внимания')
        for alias in application.findall('activity-alias'):
            self.assertEqual(alias.get(ANDROID + 'label'), 'Детектор внимания')

    def test_normal_build_retains_alias_based_launcher(self):
        root = ET.parse(ROOT / 'android/app/src/main/AndroidManifest.xml').getroot()
        activity = root.find("./application/activity[@" + ANDROID + "name='.MainActivity']")
        self.assertIsNotNone(activity)
        self.assertFalse(activity.findall('intent-filter'))
        aliases = root.findall('./application/activity-alias')
        self.assertEqual([a.get(ANDROID + 'name') for a in aliases], [f'.Launcher{i}' for i in range(7)])
        self.assertTrue(all(a.get(ANDROID + 'targetActivity') == '.MainActivity' for a in aliases))
        self.assertEqual([a.get(ANDROID + 'enabled') for a in aliases], ['true'] + ['false'] * 6)


if __name__ == '__main__':
    unittest.main()
