"""Run test files in isolated, bounded processes to expose hangs in CI."""
import os
import signal
import subprocess
import sys
import tempfile
from pathlib import Path

from flutter_ci_annotations import escape
from flutter_test_ci_annotations import annotate


def run(shard, total, timeout=120):
    files = sorted(Path('test').rglob('*_test.dart'))
    if not files or total < 1 or not 0 <= shard < total:
        raise ValueError('Invalid shard or no test files found')
    failed = []
    for path in files[shard::total]:
        print(f'::notice title=Flutter test shard {shard + 1}::{escape(str(path))}', flush=True)
        with tempfile.TemporaryFile(mode='w+', encoding='utf-8') as output:
            process = subprocess.Popen(['flutter', 'test', '--no-pub', '--reporter', 'json', str(path)],
                                       stdout=output, stderr=subprocess.STDOUT, start_new_session=True)
            try:
                code = process.wait(timeout=timeout)
            except subprocess.TimeoutExpired:
                # Kill Flutter and its test-engine children before the next file.
                os.killpg(process.pid, signal.SIGKILL)
                process.wait()
                code = 124
            output.seek(0)
            text = output.read()
        if code:
            failed.append(str(path))
            if code == 124:
                print(f'::error file=mobile/{path}::Flutter test exceeded {timeout} seconds', flush=True)
            annotate(text, True)
    if failed:
        print('Failed test files: ' + ', '.join(failed), flush=True)
        return 1
    print(f'All test files in shard {shard + 1}/{total} passed.', flush=True)
    return 0


if __name__ == '__main__':
    sys.exit(run(int(sys.argv[1]), int(sys.argv[2])))
