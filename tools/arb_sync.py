#!/usr/bin/env python3
# © 2026 G-SS CO.,LTD
"""A004-T-001: copy the spec ARB (design master) to the Flutter ARB with Dart-safe keys.

Spec keys use dots (today.greeting); gen-l10n needs Dart identifiers, so each key becomes
lowerCamelCase (todayGreeting, mood.work.1 -> moodWork1). Text and metadata are copied as is.
  python3 tools/arb_sync.py          write lib/l10n/app_<locale>.arb for every spec ARB
  python3 tools/arb_sync.py --check  exit 1 if any is out of date (CI)
A004-CR-046: translations (app_es.arb, app_pt_BR.arb, ...) sit beside app_en.arb in the spec
folder, keyed by the same spec keys; a key missing there falls back to English at run time.
"""
import json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "docs/spec/joryu/arb"
DST_DIR = ROOT / "lib/l10n"
IDENT = re.compile(r"[a-z][A-Za-z0-9]*$")


def dart_key(key: str) -> str:
    parts = key.split(".")
    out = parts[0] + "".join(p[:1].upper() + p[1:] for p in parts[1:])
    if not IDENT.match(out):
        raise SystemExit(f"ARB key cannot be made a Dart identifier: {key!r} -> {out!r}")
    return out


def build(src_path: Path) -> str:
    src = json.loads(src_path.read_text(encoding="utf-8"))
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
    check = "--check" in sys.argv
    bad = 0
    srcs = sorted(SRC_DIR.glob("app_*.arb"))
    for src in srcs:
        dst = DST_DIR / src.name
        text = build(src)
        if check:
            if not dst.exists() or dst.read_text(encoding="utf-8") != text:
                print(f"{dst.relative_to(ROOT)} is out of date: run python3 tools/arb_sync.py")
                bad += 1
            continue
        dst.parent.mkdir(parents=True, exist_ok=True)
        dst.write_text(text, encoding="utf-8")
        print(f"wrote {dst.relative_to(ROOT)}")
    if check:
        stale = {p.name for p in DST_DIR.glob("app_*.arb")} - {p.name for p in srcs}
        for name in sorted(stale):
            print(f"lib/l10n/{name} has no spec ARB")
            bad += 1
        if not bad:
            print(f"ARB in sync with the spec ({len(srcs)} languages)")
        return 1 if bad else 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
