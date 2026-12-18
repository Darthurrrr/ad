"""Structural checks for the stable Flutter debug launch entry.

These do not replace a Gradle manifest merge or a test on an Android device.
"""
from pathlib import Path
import unittest
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
ANDROID = '{http://schemas.android.com/apk/res/android}'
TOOLS = '{http://schemas.android.com/tools}'


class AndroidDebugManifestTest(unittest.TestCase):
    def test_debug_has_stable_launch_activity_and_internet(self):
        root = ET.parse(ROOT / 'android/app/src/debug/AndroidManifest.xml').getroot()
        permissions = [item.get(ANDROID + 'name') for item in root.findall('uses-permission')]
        self.assertIn('android.permission.INTERNET', permissions)
        activity = root.find("./application/activity[@" + ANDROID + "name='.MainActivity']")
        self.assertIsNotNone(activity)
        self.assertEqual(activity.get(ANDROID + 'exported'), 'true')
        self.assertEqual(activity.get(ANDROID + 'label'), 'Детектор внимания')
        filters = activity.findall('intent-filter')
        self.assertTrue(any(
            any(a.get(ANDROID + 'name') == 'android.intent.action.MAIN' for a in f.findall('action'))
            and any(c.get(ANDROID + 'name') == 'android.intent.category.LAUNCHER' for c in f.findall('category'))
            for f in filters
        ))

    def test_debug_removes_every_streak_alias(self):
        root = ET.parse(ROOT / 'android/app/src/debug/AndroidManifest.xml').getroot()
        aliases = root.findall('./application/activity-alias')
        self.assertEqual([a.get(ANDROID + 'name') for a in aliases], [f'.Launcher{i}' for i in range(7)])
        self.assertTrue(all(a.get(TOOLS + 'node') == 'remove' for a in aliases))
        receiver = (ROOT / 'android/app/src/main/java/com/example/lunar_valley/StreakIconReceiver.java').read_text()
        self.assertIn('ApplicationInfo.FLAG_DEBUGGABLE', receiver)
        self.assertLess(receiver.index('ApplicationInfo.FLAG_DEBUGGABLE'), receiver.index('pm.setComponentEnabledSetting'))
        self.assertIn('manager.cancel(alarm)', receiver)

    def test_visible_app_labels_are_consistent_for_all_launcher_icons(self):
        root = ET.parse(ROOT / 'android/app/src/main/AndroidManifest.xml').getroot()
        application = root.find('application')
        self.assertEqual(application.get(ANDROID + 'label'), 'Детектор внимания')
        self.assertEqual(application.find('activity').get(ANDROID + 'label'), 'Детектор внимания')
        for alias in application.findall('activity-alias'):
            self.assertEqual(alias.get(ANDROID + 'label'), 'Детектор внимания')

    def test_packaged_apk_checker_detects_wrong_name_or_extra_alias(self):
        checker = ROOT / 'tool/check_debug_apk.py'
        good = "application-label:'Детектор внимания'\nlaunchable-activity: name='com.example.lunar_valley.MainActivity'  label='Детектор внимания' icon=''\n"
        with tempfile.TemporaryDirectory() as folder:
            badging, manifest = Path(folder) / 'badging', Path(folder) / 'manifest'
            badging.write_text(good)
            manifest.write_text('E: manifest')
            def check():
                return subprocess.run([sys.executable, str(checker), str(badging), str(manifest)], capture_output=True).returncode
            self.assertEqual(check(), 0)
            badging.write_text(good.replace('Детектор внимания', 'Лунная долина'))
            self.assertNotEqual(check(), 0)
            badging.write_text(good)
            manifest.write_text('A: android:name="com.example.lunar_valley.Launcher1"')
            self.assertNotEqual(check(), 0)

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
