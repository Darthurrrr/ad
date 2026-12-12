"""Summarize failed `flutter test --reporter json` events as CI annotations."""
import json
import re
import sys
from pathlib import Path

from flutter_ci_annotations import escape

LOCATION = re.compile(r'(?:^|\s)(test/[\w./-]+\.dart)\s+(\d+):(\d+)')


def annotate(text, failed):
    names = {}
    errors = []
    output_by_test = {}
    for line in text.splitlines():
        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            continue
        if not isinstance(event, dict):
            continue
        if event.get('type') == 'testStart':
            test = event.get('test', {})
            names[test.get('id')] = test.get('name', 'Flutter test')
        elif event.get('type') == 'print':
            output_by_test.setdefault(event.get('testID'), []).append(str(event.get('message', '')))
        elif event.get('type') == 'error':
            message = str(event.get('error', 'Unknown error'))
            trace = str(event.get('stackTrace', ''))
            label = names.get(event.get('testID'), 'Flutter test')
            errors.append((event.get('testID'), label, message, trace))
    for test_id, label, message, trace in errors:
        match = LOCATION.search(trace)
        location = (f' file=mobile/{match.group(1)},line={match.group(2)},col={match.group(3)}'
                    if match else '')
        printed = '\n'.join(output_by_test.get(test_id, []))
        description = f'{label}\n{message}\n{trace}\n{printed}'[:12000]
        print(f'::error{location}::{escape(description)}')
    if failed and not errors:
        print('::error::Flutter test failed without a structured error. Output tail: '
              + escape(text[-6000:]))
    print(f'Flutter test reported {len(errors)} error event(s).')


if __name__ == '__main__':
    annotate(Path(sys.argv[1]).read_text(encoding='utf-8', errors='replace'), sys.argv[2] != '0')
