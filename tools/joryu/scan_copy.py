#!/usr/bin/env python3
"""gss-joryu-brain: scan user-facing copy for internal data, AI voice and length (references/14).

Usage: python3 scan_copy.py <file-or-dir> [...] [--locale en] [--limits limits.json] [--mode build|mockup] [--json]
--mode mockup (design files, HTML mockups): ignores ⟦…⟧ notes and HTML elements whose class contains
"id", "note", "caption" or "ad" (annotations, ad slot labels), then flags everything else, and counts permanent\nexplanation blocks (class help/hint/explain/desc or <p> >= 20 words outside <details>/popover; > 2 = major).\n--mode owner (business plans and reports for the Owner/partners): flags technical terms and AI voice only.\nDefault build mode flags all.
Scans .arb, .json, .md, .txt, .yaml string values. For .arb files, keys starting with '@' are metadata
and are skipped (translator context may contain internal notes). Exit 1 if any critical finding.
Severity: internal data = critical; AI voice = major; length/over-explaining = minor.
"""
import json
import re
import sys
from html.parser import HTMLParser
from pathlib import Path

ANNOTATION_CLASSES = {"id", "note", "caption", "annotation", "wf-note", "ad"}


EXPLAIN_CLASSES = {"help", "hint", "explain", "desc", "description", "helper"}
DISCLOSED = {"popover", "tooltip", "help-pop", "collapsed"}
EXPLAIN_WORDS = 20      # a visible paragraph this long counts as a permanent explanation block
EXPLAIN_MAX = 2         # per screen file (references/16 §4)


class _Text(HTMLParser):
    def __init__(self, mockup):
        super().__init__()
        self.mockup, self.stack, self.out, self.skip = mockup, [], [], 0
        self.hide, self.explain, self.blocks, self.cur = 0, 0, 0, None
        self.dead_buttons = 0

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        cls = set((a.get("class") or "").split())
        if tag == "button" and "disabled" in a and not (a.get("data-reason") or a.get("title")):
            self.dead_buttons += 1
        hidden = tag in {"script", "style"} or (self.mockup and (tag == "title" or cls & ANNOTATION_CLASSES))
        if tag in {"br", "img", "input", "meta", "link", "hr"}:
            return
        disclosed = tag == "details" or "hidden" in a or bool(cls & DISCLOSED)
        explain = bool(cls & EXPLAIN_CLASSES) or tag == "p"
        self.stack.append((bool(hidden), disclosed, explain))
        self.skip += bool(hidden)
        self.hide += disclosed
        if explain and self.cur is None and not self.hide and not self.skip:
            self.cur = [len(self.stack), bool(cls & EXPLAIN_CLASSES), 0]

    def handle_endtag(self, tag):
        if tag in {"br", "img", "input", "meta", "link", "hr"} or not self.stack:
            return
        if self.cur and self.cur[0] == len(self.stack):
            if self.cur[1] or self.cur[2] >= EXPLAIN_WORDS:
                self.blocks += 1
            self.cur = None
        hidden, disclosed, _ = self.stack.pop()
        self.skip -= hidden
        self.hide -= disclosed

    def handle_data(self, data):
        if not self.skip and data.strip():
            self.out.append(data.strip())
            if self.cur and not self.hide:
                self.cur[2] += len(data.split())

INTERNAL = [
    (r"\b(?:A\d{3}-)?(?:BR|FN|SCR|EVT|AD|CPY|AC|TC|NFR|SEC|LGL|MKT|DEC|STD-SCR)-\d+", "internal ID"),
    (r"\bgss_[a-z_]+\b", "analytics event name"),
    # Hotfix ahead of 4.35 (A004 CR-046): markers are upper case only; es/pt "todo" = "all".
    (r"\b(?:TODO|FIXME|XXX)\b|(?i:lorem ipsum)", "placeholder text"),
    (r"⟦|⟧", "internal note marker"),
    (r"\{[A-Za-z_][A-Za-z0-9_]*\}", "unresolved placeholder (check it is an ARB parameter)"),
    (r"\b\d{3,4}\s?[x×]\s?\d{3,4}\b|\b\d+\s?dp\b", "technical size"),
    (r"(?:Exception|StackTrace|NullPointer|HTTP\s?\d{3}|errno)", "technical error"),
]
# Hotfix ahead of skill 4.35 (A004 CR-046): only letters no other Latin-script locale uses;
# ă â ê ô flagged pt "Mês", fr "Fenêtre", ro "Română".
VIETNAMESE = re.compile(r"[đơưạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ]", re.I)
# --mode owner: documents for the Owner, partners or investors (references/22 §3): business language only
OWNER_TECH = [r"\bsql(?:ite)?\b", r"\bdatabase\b", r"\bschema\b", r"\bapi\b", r"\bendpoints?\b", r"\bdocker\b",
              r"\bmonorepo\b", r"\brepo(?:sitory)?\b", r"\bvitest\b", r"\bflutter\b", r"\bdart\b", r"\byaml\b",
              r"\bjson\b", r"\bsdk\b", r"\bcommit\b", r"\bbranch\b", r"\bpull request\b", r"\bci\b",
              r"\bbackend\b", r"\bfrontend\b", r"\bmiddleware\b", r"\brefactor", r"\bbigquery\b", r"\bbloc\b",
              r"\bwidget\b", r"\bnull\b", r"\bmigration\b", r"\bbuild\b", r"\bscript\b", r"\bms\b"]
AI_VOICE = [
    r"^here(?:'s| is| are)\b", r"\bnote:\s", r"\bplease note\b", r"\bas an ai\b", r"\bi'?m sorry,? but\b",
    r"^certainly\b", r"\bgreat question\b", r"\bin this screen,? you can\b", r"\bthis (?:button|screen|feature) (?:allows|lets) you\b",
    r"^simply\b", r"\bfeel free to\b", r"\blet'?s dive in\b", r"\bseamless(?:ly)?\b", r"\beffortless(?:ly)?\b",
    r"\bunlock the power\b", r"\belevate your\b", r"\bdelve\b", r"\btailored to your needs\b",
    r"\bin today'?s fast-paced world\b", r"\bmay possibly\b", r"\bmight potentially\b",
]
DEFAULT_LIMITS = {"button": 20, "title": 30, "toast": 60, "push_title": 40, "push_body": 100,
                  "empty_title": 40, "onboarding_title": 40, "onboarding_body": 90, "tooltip": 80, "default": 160}
SUFFIX_KIND = [("_button", "button"), ("_btn", "button"), ("_title", "title"), ("_toast", "toast"),
               ("_tooltip", "tooltip"), ("_push_title", "push_title"), ("_push_body", "push_body")]


ICU = re.compile(r"\{\s*([A-Za-z_]\w*)\s*,\s*(plural|select|selectordinal|number|date|time)\b")


def _strip_icu(text, names):
    """Remove declared ARB placeholders and ICU plural/select syntax so only real leaks remain."""
    for n in ICU.findall(text):
        names = set(names) | {n[0]}
    text = ICU.sub("{", text)
    for n in names:
        text = re.sub(r"\{\s*" + re.escape(n) + r"\s*\}", "", text)
    text = re.sub(r"(?:=\d+|zero|one|two|few|many|other)\s*\{", "{", text)
    return text


def strings_from(path, mockup=False):
    suf = path.suffix.lower()
    text = path.read_text(encoding="utf-8")
    if mockup:
        text = re.sub(r"⟦.*?⟧", "", text, flags=re.S)
    if suf in {".html", ".htm"}:
        parser = _Text(mockup)
        parser.feed(text)
        out = [(f"text {i}", t) for i, t in enumerate(parser.out, 1)]
        if mockup and parser.blocks > EXPLAIN_MAX:
            out.append(("@explain-blocks", parser.blocks))
        if mockup and parser.dead_buttons:
            out.append(("@dead-buttons", parser.dead_buttons))
        return out
    if suf in {".arb", ".json"}:
        try:
            data = json.loads(text)
        except json.JSONDecodeError:
            return [("(file)", text)]
        out = []
        declared = {}
        if isinstance(data, dict):
            for k, v in data.items():
                if str(k).startswith("@") and not str(k).startswith("@@") and isinstance(v, dict):
                    declared[str(k)[1:]] = set((v.get("placeholders") or {}).keys())

        def walk(obj, key=""):
            if isinstance(obj, dict):
                for k, v in obj.items():
                    if str(k).startswith("@"):
                        continue
                    if isinstance(v, str) and suf == ".arb":
                        v = _strip_icu(v, declared.get(str(k), set()))
                    walk(v, k)
            elif isinstance(obj, list):
                for v in obj:
                    walk(v, key)
            elif isinstance(obj, str):
                out.append((key, obj))
        walk(data)
        return out
    if suf in {".yaml", ".yml"}:
        import yaml
        out = []

        def walk(obj, key=""):
            if isinstance(obj, dict):
                for k, v in obj.items():
                    if str(k).startswith("@") or str(k) in {"notes", "rationale", "context"}:
                        continue
                    walk(v, k)
            elif isinstance(obj, list):
                for v in obj:
                    walk(v, key)
            elif isinstance(obj, str):
                out.append((key, obj))
        walk(yaml.safe_load(text))
        return out
    return [(f"line {i}", line) for i, line in enumerate(text.splitlines(), 1) if line.strip()]


def limit_for(key, limits):
    k = key.lower()
    for suffix, kind in SUFFIX_KIND:
        if k.endswith(suffix):
            return kind, limits.get(kind, limits["default"])
    return "default", limits["default"]


def main(argv):
    as_json = "--json" in argv
    locale = "en"
    mode = "build"
    limits = dict(DEFAULT_LIMITS)
    paths = []
    it = iter(argv)
    for a in it:
        if a == "--locale":
            locale = next(it)
        elif a == "--mode":
            mode = next(it)
        elif a == "--limits":
            limits.update(json.loads(Path(next(it)).read_text(encoding="utf-8")))
        elif not a.startswith("--"):
            paths.append(Path(a))
    files = []
    for p in paths:
        files += [f for f in p.rglob("*") if f.is_file()] if p.is_dir() else [p]
    files = [f for f in files if f.suffix.lower() in {".arb", ".json", ".md", ".txt", ".yaml", ".yml", ".html", ".htm"}]
    findings = []
    for f in files:
        file_locale = locale
        m = re.search(r"_([a-z]{2})(?:_[A-Z]{2})?\.arb$", f.name)
        if m:
            file_locale = m.group(1)
        for key, s in strings_from(f, mockup=(mode == "mockup")):
            if mode == "owner":
                low = str(s).lower()
                for pat in OWNER_TECH:
                    m = re.search(pat, low)
                    if m:
                        findings.append(("major", f, key, f"technical term in Owner document: {m.group(0)!r} (references/22 §3)", s))
                        break
                for pat in AI_VOICE:
                    if re.search(pat, low.strip()):
                        findings.append(("major", f, key, f"AI voice: /{pat}/", s))
                        break
                continue
            if key == "@dead-buttons":
                findings.append(("minor", f, "(screen)", f"{s} disabled button(s) without data-reason/title (references/24 §4)", ""))
                continue
            if key == "@explain-blocks":
                findings.append(("major", f, "(screen)", f"{s} permanent explanation blocks > {EXPLAIN_MAX}: move behind (?) or <details> (references/16 §4)", ""))
                continue
            low = s.lower().strip()
            for pat, what in INTERNAL:
                if re.search(pat, s):
                    sev = "minor" if what.startswith("unresolved placeholder") and f.suffix == ".arb" else "critical"
                    findings.append((sev, f, key, what, s))
            if file_locale != "vi" and VIETNAMESE.search(s):
                findings.append(("critical", f, key, "Vietnamese text in non-VN locale", s))
            for pat in AI_VOICE:
                if re.search(pat, low):
                    findings.append(("major", f, key, f"AI voice: /{pat}/", s))
                    break
            kind, lim = limit_for(key, limits)
            if f.suffix.lower() in {".arb", ".json"} and len(s) > lim:
                findings.append(("minor", f, key, f"too long for {kind}: {len(s)} > {lim}", s))
    counts = {s: sum(1 for x in findings if x[0] == s) for s in ("critical", "major", "minor")}
    if as_json:
        print(json.dumps({"counts": counts, "findings": [
            {"severity": a, "file": str(b), "key": c, "finding": d, "text": e} for a, b, c, d, e in findings]},
            ensure_ascii=False, indent=2))
    else:
        for sev, f, key, what, s in findings:
            print(f"[{sev.upper():8}] {f}:{key}: {what}: {s[:90]!r}")
        print(f"\nfiles {len(files)} · critical {counts['critical']} · major {counts['major']} · minor {counts['minor']}")
    return 1 if counts["critical"] else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
