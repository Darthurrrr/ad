"""Verify launcher identity from aapt output for the built debug APK."""
from pathlib import Path
import re
import sys

badging = Path(sys.argv[1]).read_text(encoding='utf-8')
manifest = Path(sys.argv[2]).read_text(encoding='utf-8')
labels = re.findall(r"^application-label:'([^']*)'$", badging, re.MULTILINE)
launchers = re.findall(r"^launchable-activity: name='([^']*)'\s+label='([^']*)'", badging, re.MULTILINE)
assert labels == ['Детектор внимания'], f'Unexpected application label: {labels}'
assert launchers == [('com.example.lunar_valley.MainActivity', 'Детектор внимания')], f'Unexpected launchers: {launchers}'
for i in range(7):
    assert not re.search(rf'\.Launcher{i}(?:["\s]|$)', manifest), f'Streak alias Launcher{i} in debug manifest'
print('Debug APK: one launchable activity, correct name, no streak aliases')
