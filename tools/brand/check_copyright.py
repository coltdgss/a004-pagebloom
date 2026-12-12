#!/usr/bin/env python3
"""gss-joryu-brain: copyright mark check (references/07 §7). Read-only; PyYAML only, no image libraries.

Usage: python3 check_copyright.py <copyright.yaml> <path> [<path> ...] [--json]
Paths may be files or folders (walked recursively, dot-folders, build/ and node_modules/ skipped).
Checks:
  CPR-01 image (PNG/JPEG/WebP/SVG/PDF) without an embedded copyright line naming the holder (major)
  CPR-02 embedded or written copyright line names a different holder spelling (major)
  CPR-03 source file (.dart .kt .swift .ts .tsx .js .mjs .py) without a copyright header in its first
         15 lines (minor; generated files ending .g.dart/.freezed.dart and files with "GENERATED" skipped)
  CPR-04 HTML mockup/sample (path contains mock, sample, board or draft) without the draft overlay
         marker class/attribute or without the design line (major)
  Files matching a glob under `exempt:` in the holder file (owner-supplied originals) skip CPR-01.
  CPR-05 holder source itself not stated by the Owner (status not OWNER_STATED/CONFIRMED) (minor)
Visible marks on raster images cannot be verified here; review them against the §7 table by eye.
"""
import fnmatch
import json
import re
import sys
from pathlib import Path, PurePosixPath

import yaml

IMG = {".png", ".jpg", ".jpeg", ".webp", ".svg", ".pdf"}
SRC = {".dart", ".kt", ".swift", ".ts", ".tsx", ".js", ".mjs", ".py"}
SKIP_DIRS = {"build", "node_modules", ".dart_tool", "Pods", "dist"}
COPY_RE = re.compile(r"(?:©|\(c\)|copyright)\s*(?:\d{4}(?:\s*[–-]\s*\d{4})?)?\s*([^\n\r|<\"\x00]{0,60})", re.I)


def norm(s):
    return re.sub(r"\s+", "", s).lower()


def texts_png(b):
    out, i = [], 8
    while i + 8 <= len(b):
        n = int.from_bytes(b[i:i + 4], "big")
        t = b[i + 4:i + 8]
        if t in (b"tEXt", b"iTXt", b"zTXt", b"eXIf"):
            out.append(b[i + 8:i + 8 + n])
        if t == b"IEND":
            break
        i += 12 + n
    return out


def texts_jpeg(b):
    out, i = [], 2
    while i + 4 <= len(b) and b[i] == 0xFF:
        m = b[i + 1]
        if m in (0xD9, 0xDA):
            break
        n = int.from_bytes(b[i + 2:i + 4], "big")
        if 0xE0 <= m <= 0xEF or m == 0xFE:
            out.append(b[i + 4:i + 2 + n])
        i += 2 + n
    return out


def texts_webp(b):
    out, i = [], 12
    while i + 8 <= len(b):
        t, n = b[i:i + 4], int.from_bytes(b[i + 4:i + 8], "little")
        if t in (b"EXIF", b"XMP "):
            out.append(b[i + 8:i + 8 + n])
        i += 8 + n + (n & 1)
    return out


def decode(chunks):
    s = []
    for c in chunks:
        s.append(c.decode("utf-8", "ignore"))
        if b"\x00" in c:  # EXIF strings may be UTF-16 (XPCopyright) or NUL-separated
            s.append(c.decode("utf-16-le", "ignore"))
            s.append(c.replace(b"\x00", b" ").decode("latin-1", "ignore"))
    return "\n".join(s)


def image_text(p, b):
    ext = p.suffix.lower()
    if ext == ".png":
        return decode(texts_png(b))
    if ext in (".jpg", ".jpeg"):
        return decode(texts_jpeg(b))
    if ext == ".webp":
        return decode(texts_webp(b))
    return b.decode("utf-8", "ignore") if ext == ".svg" else b.decode("latin-1", "ignore")


def holder_hits(text, holder):
    """Return (found_correct, wrong_spellings)."""
    ok, wrong = norm(holder) in norm(text), []
    for m in COPY_RE.finditer(text):
        name = m.group(1).strip(" .,;:-")
        if not name or ok and norm(holder) in norm(m.group(0)):
            continue
        key = re.sub(r"[^a-z]", "", name.lower())
        hk = re.sub(r"[^a-z]", "", holder.lower())
        if key[:4] and hk[:4] and key[:4] == hk[:4] and norm(holder) not in norm(m.group(0)):
            wrong.append(name)
    return ok, wrong


def walk(paths):
    for p in paths:
        if p.is_file():
            yield p, Path(p.name)
        elif p.is_dir():
            for q in sorted(p.rglob("*")):
                rel = q.relative_to(p)
                if q.is_file() and not any(part.startswith(".") or part in SKIP_DIRS for part in rel.parts[:-1]):
                    yield q, rel


def exempt(rel, globs):
    r = PurePosixPath(rel.as_posix())
    return any(r.match(g) or r.match(g.replace("**/", "")) or fnmatch.fnmatch(r.as_posix(), g) for g in globs)


def main(argv):
    as_json = "--json" in argv
    args = [Path(a) for a in argv if not a.startswith("--")]
    if len(args) < 2:
        sys.exit(__doc__)
    cfg = yaml.safe_load(args[0].read_text(encoding="utf-8")) or {}
    holder = str(cfg.get("holder") or "").strip()
    sep, suffix = cfg.get("separator", " | "), cfg.get("brand_suffix", "")
    marker = (cfg.get("draft_overlay") or {}).get("marker", "gss-watermark")
    out = []
    add = lambda c, sev, f, msg: out.append({"check": c, "severity": sev, "file": str(f), "finding": msg})
    if str(cfg.get("status", "")).upper() not in ("OWNER_STATED", "CONFIRMED"):
        add("CPR-05", "minor", args[0], f"holder status {cfg.get('status')!r}: Owner has not stated the holder text")
    globs = [str(g) for g in cfg.get("exempt") or []]
    for f, rel in walk(args[1:]):
        if f.resolve() == args[0].resolve():
            continue
        ext = f.suffix.lower()
        try:
            b = f.read_bytes()
        except OSError:
            continue
        if ext in IMG:
            ok, wrong = holder_hits(image_text(f, b), holder)
            if wrong:
                add("CPR-02", "major", f, f"copyright names {wrong[0]!r}, source says {holder!r}")
            elif not ok and not exempt(rel, globs):
                add("CPR-01", "major", f, f"no embedded copyright line naming {holder!r} (EXIF/XMP/PNG text/SVG metadata)")
        elif ext in SRC:
            name = f.name
            if name.endswith((".g.dart", ".freezed.dart", ".min.js")):
                continue
            head = "\n".join(b.decode("utf-8", "ignore").splitlines()[:15])
            if "GENERATED" in head.upper():
                continue
            ok, wrong = holder_hits(head, holder)
            if wrong:
                add("CPR-02", "major", f, f"header names {wrong[0]!r}, source says {holder!r}")
            elif not ok:
                add("CPR-03", "minor", f, f"no copyright header naming {holder!r} in the first 15 lines")
        elif ext in (".html", ".htm") and re.search(r"mock|sample|board|draft", str(f).lower()):
            t = b.decode("utf-8", "ignore")
            design = f"{holder}{sep}{suffix}" if suffix else holder
            if marker not in t:
                add("CPR-04", "major", f, f"review output without the draft overlay ({marker})")
            if norm(design) not in norm(t):
                ok, wrong = holder_hits(t, holder)
                add("CPR-02" if wrong else "CPR-04", "major", f,
                    f"design line {('names ' + repr(wrong[0])) if wrong else 'missing'}; expected '© <year> {design}'")
    major = sum(o["severity"] == "major" for o in out)
    minor = sum(o["severity"] == "minor" for o in out)
    if as_json:
        print(json.dumps({"counts": {"major": major, "minor": minor}, "findings": out}, ensure_ascii=False, indent=2))
    else:
        for o in out:
            print(f"[{o['severity']}] {o['check']} {o['file']}: {o['finding']}")
        print(f"check_copyright: major {major}, minor {minor}")
    return 1 if major else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
