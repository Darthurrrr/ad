"""Expose analyzer errors/warnings as GitHub check annotations in CI."""
import re
import sys
from pathlib import Path

DIAGNOSTIC = re.compile(r'^\s*(error|warning)\s+•\s+(.*?)\s+•\s+(.*?):(\d+):(\d+)\s+•\s+(\S+)\s*$')


def escape(text):
    return text.replace('%', '%25').replace('\r', '%0D').replace('\n', '%0A')


def annotate(text):
    for line in text.splitlines():
        match = DIAGNOSTIC.match(line)
        if not match:
            continue
        level, message, file, row, column, code = match.groups()
        file = escape(file).replace(',', '%2C').replace(':', '%3A')
        print(f'::{level} file=mobile/{file},line={row},col={column}::{escape(message)} ({escape(code)})')


if __name__ == '__main__':
    annotate(Path(sys.argv[1]).read_text(encoding='utf-8', errors='replace'))
