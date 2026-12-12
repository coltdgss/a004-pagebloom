#!/usr/bin/env python3
# © 2026 G-SS CO.,LTD
"""A004-T-001: copy the spec ARB (design master) to the Flutter ARB with Dart-safe keys.

Spec keys use dots (today.greeting); gen-l10n needs Dart identifiers, so each key becomes
lowerCamelCase (todayGreeting, mood.work.1 -> moodWork1). Text and metadata are copied as is.
  python3 tools/arb_sync.py          write lib/l10n/app_en.arb
  python3 tools/arb_sync.py --check  exit 1 if lib/l10n/app_en.arb is out of date (CI)
"""
import json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "docs/spec/joryu/arb/app_en.arb"
DST = ROOT / "lib/l10n/app_en.arb"
IDENT = re.compile(r"[a-z][A-Za-z0-9]*$")


def dart_key(key: str) -> str:
    parts = key.split(".")
    out = parts[0] + "".join(p[:1].upper() + p[1:] for p in parts[1:])
    if not IDENT.match(out):
        raise SystemExit(f"ARB key cannot be made a Dart identifier: {key!r} -> {out!r}")
    return out


def build() -> str:
    src = json.loads(SRC.read_text(encoding="utf-8"))
    out, seen = {}, {}
    for k, v in src.items():
        if k.startswith("@@"):
            out[k] = v
            continue
        meta = k.startswith("@")
        base = k[1:] if meta else k
        dk = dart_key(base)
        if not meta:
            if dk in seen and seen[dk] != base:
                raise SystemExit(f"ARB key collision: {seen[dk]!r} and {base!r} -> {dk!r}")
            seen[dk] = base
        val = dict(v) if meta else v
        if meta:
            val["x-spec-key"] = base
        out[("@" if meta else "") + dk] = val
    return json.dumps(out, ensure_ascii=False, indent=2) + "\n"


def main() -> int:
    text = build()
    if "--check" in sys.argv:
        if not DST.exists() or DST.read_text(encoding="utf-8") != text:
            print(f"{DST.relative_to(ROOT)} is out of date: run python3 tools/arb_sync.py")
            return 1
        print("ARB in sync with the spec")
        return 0
    DST.parent.mkdir(parents=True, exist_ok=True)
    DST.write_text(text, encoding="utf-8")
    print(f"wrote {DST.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
