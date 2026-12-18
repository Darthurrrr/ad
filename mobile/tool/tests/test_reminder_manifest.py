"""Structural checks; actual Android delivery requires an installed device."""
import unittest
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[2]
A = '{http://schemas.android.com/apk/res/android}'

class ReminderManifestTest(unittest.TestCase):
    def test_permission_and_private_receiver(self):
        root = ET.parse(ROOT / 'android/app/src/main/AndroidManifest.xml').getroot()
        permissions = {p.get(A+'name') for p in root.findall('uses-permission')}
        self.assertIn('android.permission.POST_NOTIFICATIONS', permissions)
        self.assertNotIn('android.permission.SCHEDULE_EXACT_ALARM', permissions)
        receiver = next(r for r in root.findall('./application/receiver') if r.get(A+'name') == '.ReminderReceiver')
        self.assertEqual(receiver.get(A+'exported'), 'false')
        actions = {a.get(A+'name') for a in receiver.findall('./intent-filter/action')}
        self.assertTrue({'android.intent.action.BOOT_COMPLETED', 'android.intent.action.MY_PACKAGE_REPLACED', 'android.intent.action.TIMEZONE_CHANGED'} <= actions)

if __name__ == '__main__': unittest.main()
