#!/usr/bin/env python3
# © 2026 G-SS CO.,LTD
"""A004-T-001 copy guard for Dart code (NFR-ENV-03, CLAUDE.md "App text goes through ARB files").

Fails (exit 1) when lib/ Dart code has:
  - a user-facing string literal: Text('...'), or label:/hintText:/tooltip:/semanticsLabel:... with letters
  - Vietnamese letters, the internal-note brackets, TODO/FIXME/lorem ipsum inside a string literal
Generated localizations (lib/l10n/gen) are skipped. A line may opt out with `// copy-ok: <reason>`
(only for strings the user never sees, e.g. a route name, or a language's own
name in the CR-046 language list, which is never translated).
Usage: python3 tools/check_strings.py [paths...]   (default: lib)
"""
import re, sys
from pathlib import Path

UI_CALL = re.compile(r"\b(?:Text|SelectableText|Tooltip|SnackBar|Semantics)\s*\(\s*(?:r?['\"])(?=[^'\"]*[A-Za-z])")
UI_ARG = re.compile(r"\b(?:label|labelText|hintText|helperText|errorText|counterText|tooltip|semanticsLabel|"
                    r"semanticLabel|message|title|subtitle|text)\s*:\s*r?['\"](?=[^'\"]*[A-Za-z])")
LITERAL = re.compile(r"r?'(?:[^'\\\n]|\\.)*'|r?\"(?:[^\"\\\n]|\\.)*\"")
BAD_IN_LITERAL = [
    (re.compile(r"[ăâđêôơưàáạảãằắặẳẵầấậẩẫèéẹẻẽềếệểễìíịỉĩòóọỏõồốộổỗờớợởỡùúụủũừứựửữỳýỵỷỹ]", re.I), "Vietnamese text"),
    (re.compile("[⟦⟧]"), "internal note bracket"),
    (re.compile(r"\b(?:TODO|FIXME|TBD|lorem ipsum)\b", re.I), "placeholder text"),
]
OPT_OUT = re.compile(r"//\s*copy-ok:\s*\S")


def scan_file(path: Path):
    out = []
    for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if OPT_OUT.search(line):
            continue
        stripped = line.lstrip()
        if stripped.startswith("//") or stripped.startswith("///") or stripped.startswith("import ") or stripped.startswith("export ") or stripped.startswith("part "):
            continue
        if UI_CALL.search(line) or UI_ARG.search(line):
            out.append((path, n, "hard-coded user text: use AppLocalizations (ARB)", stripped))
        for lit in LITERAL.findall(line):
            for rx, why in BAD_IN_LITERAL:
                if rx.search(lit):
                    out.append((path, n, why, stripped))
    return out


def main(argv):
    roots = [Path(a) for a in argv] or [Path("lib")]
    files = []
    for r in roots:
        files += [r] if r.is_file() else sorted(r.rglob("*.dart"))
    files = [f for f in files if "l10n/gen" not in f.as_posix()]
    findings = [x for f in files for x in scan_file(f)]
    for p, n, why, src in findings:
        print(f"{p}:{n}: {why}: {src}")
    print(f"check_strings: files {len(files)} · findings {len(findings)}")
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
