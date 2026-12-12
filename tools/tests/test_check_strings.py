# © 2026 G-SS CO.,LTD
"""Unit tests for tools/check_strings.py (A004-T-001, TC-NFR-ENV-03). Run: python3 -m unittest discover tools/tests"""
import sys, tempfile, unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import check_strings as cs  # noqa: E402


def run(src: str):
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.dart"
        f.write_text(src, encoding="utf-8")
        return cs.scan_file(f)


class CheckStringsTest(unittest.TestCase):
    def test_hard_coded_text_widget(self):
        self.assertTrue(run("final w = Text('Save');\n"))

    def test_hard_coded_named_arg(self):
        self.assertTrue(run("InputDecoration(hintText: \"Write here\");\n"))

    def test_l10n_is_fine(self):
        self.assertFalse(run("final w = Text(l10n.todayGreetingNoName);\n"))

    def test_non_text_literal_is_fine(self):
        self.assertFalse(run("const route = '/today';\nfinal k = Key('a1');\n"))

    def test_vietnamese_literal(self):
        self.assertTrue(run("const s = 'Lưu';\n"))

    def test_internal_note(self):
        self.assertTrue(run("const s = '⟦note⟧';\n"))

    def test_todo_in_literal(self):
        self.assertTrue(run("const s = 'TODO later';\n"))

    def test_todo_in_comment_is_fine(self):
        self.assertFalse(run("// TODO(A004-T-007): wire shell\nconst a = 1;\n"))

    def test_opt_out(self):
        self.assertFalse(run("final w = Text('x1'); // copy-ok: debug-only key\n"))


if __name__ == "__main__":
    unittest.main()
