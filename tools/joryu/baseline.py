#!/usr/bin/env python3
"""gss-joryu-brain: baseline fingerprint of _db at a gate (references/05 baselines.yaml).

Usage:
  python3 baseline.py <_db dir> record --gate J2 [--date YYYY-MM-DD]
  python3 baseline.py <_db dir> verify [--json]
record appends SHA-256 per file and for the whole set to _db/baselines.yaml.
verify compares the current files with the last baseline; a changed file is a major finding unless
cr.yaml has a CR dated on/after the baseline date (status approved or done). Exit 1 on major findings.
"""
import datetime
import hashlib
import json
import sys
from pathlib import Path

import yaml

SKIP = {"baselines.yaml", "session_log.yaml", "improvement_log.yaml", "knowledge_updates.yaml", "qa.yaml"}


def digest(db):
    files = {}
    for f in sorted(db.glob("*.y*ml")):
        if f.name not in SKIP:
            files[f.name] = hashlib.sha256(f.read_bytes()).hexdigest()
    whole = hashlib.sha256("".join(f"{k}:{v}\n" for k, v in files.items()).encode()).hexdigest()
    return files, whole


def main(argv):
    as_json = "--json" in argv
    args = [a for a in argv if a != "--json"]
    if len(args) < 2 or args[1] not in {"record", "verify"}:
        print(__doc__)
        return 2
    db, cmd = Path(args[0]), args[1]
    bl_path = db / "baselines.yaml"
    baselines = yaml.safe_load(bl_path.read_text(encoding="utf-8")) if bl_path.exists() else []
    baselines = baselines or []
    files, whole = digest(db)
    if cmd == "record":
        gate = args[args.index("--gate") + 1] if "--gate" in args else "J2"
        date = args[args.index("--date") + 1] if "--date" in args else datetime.date.today().isoformat()
        baselines.append({"gate": gate, "date": date, "files": files, "sha256": whole})
        bl_path.write_text(yaml.safe_dump(baselines, sort_keys=False), encoding="utf-8")
        print(f"baseline {gate} {date} {whole[:12]} ({len(files)} files)")
        return 0
    if not baselines:
        print(json.dumps({"counts": {"critical": 0, "major": 0, "minor": 0}, "findings": []}) if as_json else "no baseline yet")
        return 0
    last = baselines[-1]
    crs = yaml.safe_load((db / "cr.yaml").read_text(encoding="utf-8")) if (db / "cr.yaml").exists() else []
    covered = any(str(c.get("date", "")) >= str(last["date"]) and c.get("status") in {"approved", "done"}
                  for c in (crs or []) if isinstance(c, dict))
    findings = []
    for name in sorted(set(files) | set(last["files"])):
        if files.get(name) != last["files"].get(name) and name != "cr.yaml":
            sev = "minor" if covered else "major"
            findings.append({"severity": sev, "file": name,
                             "finding": f"changed since baseline {last['gate']} {last['date']}" + ("" if covered else " without an approved CR")})
    counts = {s: sum(1 for f in findings if f["severity"] == s) for s in ("critical", "major", "minor")}
    if as_json:
        print(json.dumps({"counts": counts, "findings": findings}, indent=2))
    else:
        for f in findings:
            print(f"[{f['severity'].upper():6}] {f['file']}: {f['finding']}")
        print(f"baseline {last['gate']} {last['date']} · major {counts['major']} · minor {counts['minor']}")
    return 1 if counts["major"] else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
