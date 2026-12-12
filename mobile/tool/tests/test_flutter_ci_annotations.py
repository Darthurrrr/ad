"""Regression tests for CI diagnostic summaries."""
import contextlib
import importlib.util
import io
from pathlib import Path
import sys
import unittest

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
from flutter_ci_annotations import annotate as analyze  # noqa: E402
from flutter_test_ci_annotations import annotate as tests  # noqa: E402


class FlutterCIAnnotationsTest(unittest.TestCase):
    def output(self, function, *args):
        stream = io.StringIO()
        with contextlib.redirect_stdout(stream):
            function(*args)
        return stream.getvalue()

    def test_analyzer_error_and_warning(self):
        data = ('  error • Wrong value • lib/example.dart:4:12 • invalid_value\n'
                'warning • Unused import • test/example_test.dart:2:1 • unused_import\n'
                '   info • Style • lib/a.dart:1:1 • avoid_foo\n')
        output = self.output(analyze, data)
        self.assertIn('::error file=mobile/lib/example.dart,line=4,col=12::Wrong value', output)
        self.assertIn('::warning file=mobile/test/example_test.dart,line=2,col=1::Unused import', output)
        self.assertNotIn('avoid_foo', output)

    def test_failed_test_reports_name_and_location(self):
        text = ('{"type":"testStart","test":{"id":4,"name":"important test"}}\n'
                '{"type":"error","testID":4,"error":"Expected 1\\nActual 2",'
                '"stackTrace":"test/example_test.dart 12:4  main"}\n')
        output = self.output(tests, text, True)
        self.assertIn('::error file=mobile/test/example_test.dart,line=12,col=4::important test', output)
        self.assertIn('Expected 1%0AActual 2', output)

    def test_unstructured_failure_is_visible(self):
        self.assertIn('compiler failed', self.output(tests, 'compiler failed', True))
        self.assertNotIn('::error', self.output(tests, '', False))
