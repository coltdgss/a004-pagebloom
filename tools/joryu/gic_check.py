#!/usr/bin/env python3
"""gss-joryu-brain: GIC v1 check (references/12; G-001 gic files are the master).

Usage: python3 gic_check.py <gss-app.yaml> <events.yaml> [<_db dir>] [--code <src dir>] [--json]
Checks: required manifest fields, ad unit naming <A00x>_<format>_<placement>, scr_id exists in the
registry, Must FN measure events listed in events.yaml with >= 1 KPI, event names used in code exist in
the catalogue (optional --code scan), vn_release_locked, hypothesis present. Exit 1 on critical.
"""
import json
import re
import sys
from pathlib import Path

import yaml

REQUIRED = ["gic_version", "app_code", "slug", "name", "archetype", "package", "firebase", "admob",
            "core_action", "markets", "age_target", "hypothesis", "cost_tag"]
FORMATS = {"banner", "interstitial", "rewarded", "rewarded_interstitial", "app_open", "native"}


def main(argv):
    as_json = "--json" in argv
    code_dir = None
    args = []
    it = iter(argv)
    for a in it:
        if a == "--code":
            code_dir = Path(next(it))
        elif not a.startswith("--"):
            args.append(a)
    if len(args) < 2:
        print(__doc__)
        return 2
    manifest = yaml.safe_load(Path(args[0]).read_text(encoding="utf-8")) or {}
    catalogue = yaml.safe_load(Path(args[1]).read_text(encoding="utf-8")) or {}
    registry = []
    if len(args) > 2 and (Path(args[2]) / "registry.yaml").exists():
        registry = yaml.safe_load((Path(args[2]) / "registry.yaml").read_text(encoding="utf-8")) or []
    ids = {str(x.get("id")) for x in registry}
    findings = []

    def add(sev, where, msg):
        findings.append({"severity": sev, "where": where, "finding": msg})

    for f in REQUIRED:
        v = manifest.get(f)
        if v in (None, "", [], {}) or (isinstance(v, str) and v.startswith("<")):
            add("critical" if f in {"app_code", "slug", "package", "markets"} else "major", "gss-app.yaml", f"field '{f}' missing or placeholder")
    code = str(manifest.get("app_code", ""))
    for u in (manifest.get("admob") or {}).get("ad_units", []) or []:
        name = str(u.get("name", ""))
        m = re.match(rf"^{re.escape(code)}_([a-z_]+?)_([a-z0-9_]+)$", name)
        if not m or m.group(1) not in FORMATS:
            add("critical", name or "?", "ad unit name must be <A00x>_<format>_<placement>")
        if u.get("format") and u.get("format") not in FORMATS:
            add("major", name, f"unknown format {u.get('format')}")
        scr = u.get("scr_id")
        if not scr:
            add("major", name, "ad unit without scr_id")
        elif str(scr).upper() in {"NEEDS-CONFIRMATION", "PROVISIONAL", "TBD", "PENDING"}:
            add("minor", name, f"scr_id pending ({scr}): resolve before P4 exit")
        elif ids and scr not in ids:
            add("critical", name, f"scr_id {scr} not in registry")
    markets = manifest.get("markets") or {}
    if markets.get("vn_release_locked", True):
        for w in markets.get("waves", []) or []:
            if "VN" in (w.get("countries") or []):
                add("critical", "markets", "VN in a release wave while vn_release_locked")
    # markets block (G-001 v2.5): one entry per country × store
    states = {"open", "closed_test", "not_open", "blocked"}
    entries = markets.get("entries") or []
    wave_countries = {c for w in (markets.get("waves") or []) for c in (w.get("countries") or [])}
    seen = set()
    for m in entries:
        c, st = m.get("country"), m.get("state")
        seen.add(c)
        if st not in states:
            add("major", f"markets.{c}", f"state must be one of {sorted(states)}")
        for f in ("store", "languages", "age_rating"):
            if not m.get(f):
                add("minor", f"markets.{c}", f"missing '{f}'")
        if st == "open" and not m.get("opened"):
            add("minor", f"markets.{c}", "open market without 'opened' date")
        if c == "VN" and markets.get("vn_release_locked", True) and st != "blocked":
            add("critical", "markets.VN", "Vietnam must be 'blocked' while vn_release_locked")
    if entries:
        for c in sorted(wave_countries - seen):
            add("minor", f"markets.{c}", "country in a wave without a markets entry")
    hyp = manifest.get("hypothesis") or {}
    for k in ("retention_d1", "retention_d7", "retention_d30"):
        if k not in hyp:
            add("major", "hypothesis", f"missing {k}")

    events = {}
    for section in ("auto", "gss_core", "app", "app_events"):
        for e in catalogue.get(section, []) or []:
            events[e["name"]] = e
    for name, e in events.items():
        if not e.get("kpi"):
            add("major", name, "event feeds no KPI")
        if not re.match(r"^[a-z][a-z0-9_]{0,39}$", name):
            add("major", name, "event name must be snake_case <= 40 chars")
        if e in (catalogue.get("app") or []) and not name.startswith("gss_") and e.get("scope") != "games":
            add("minor", name, "custom app event should be prefixed gss_")
    for x in registry:
        if str(x.get("type", "")).upper() == "FN" and x.get("moscow") == "Must" and x.get("status", "active") == "active":
            ev = x.get("measure_event")
            if not ev:
                add("major", x["id"], "Must FN without measure_event")
            elif ev.split("{")[0] not in events:
                add("critical", x["id"], f"measure_event {ev} not in events.yaml")
    if code_dir and code_dir.exists():
        pat = re.compile(r"""logEvent\(\s*(?:name:\s*)?['"]([a-z0-9_]+)['"]""")
        for f in code_dir.rglob("*.dart"):
            for m in pat.finditer(f.read_text(encoding="utf-8", errors="ignore")):
                if m.group(1) not in events:
                    add("critical", f"{f}", f"event '{m.group(1)}' not in events.yaml")
    counts = {s: sum(1 for f in findings if f["severity"] == s) for s in ("critical", "major", "minor")}
    if as_json:
        print(json.dumps({"counts": counts, "findings": findings}, ensure_ascii=False, indent=2))
    else:
        for f in findings:
            print(f"[{f['severity'].upper():8}] {f['where']}: {f['finding']}")
        print(f"\nGIC: critical {counts['critical']} · major {counts['major']} · minor {counts['minor']}")
    return 1 if counts["critical"] else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
