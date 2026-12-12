#!/usr/bin/env python3
"""gss-joryu-brain: look up before reading (token saver, references/15).

Usage: python3 find.py <_db dir> <term> [--type FN] [--json]
Searches ids, names and text fields of every _db/*.yaml entry (case-insensitive) and prints one line
per hit: id · type · label · file · name. Read the full file only when the hit list is not enough.
"""
import json
import sys
from pathlib import Path

import yaml


def flat(v):
    if isinstance(v, dict):
        return " ".join(f"{k} {flat(x)}" for k, x in v.items())
    if isinstance(v, list):
        return " ".join(flat(x) for x in v)
    return str(v)


def main(argv):
    as_json = "--json" in argv
    typ = None
    args = []
    it = iter(argv)
    for a in it:
        if a == "--type":
            typ = next(it, None)
        elif not a.startswith("--"):
            args.append(a)
    if len(args) < 2:
        print(__doc__)
        return 2
    db, term = Path(args[0]), args[1].lower()
    hits = []
    for f in sorted(db.glob("*.y*ml")):
        data = yaml.safe_load(f.read_text(encoding="utf-8"))
        rows = data if isinstance(data, list) else [data] if isinstance(data, dict) else []
        for r in rows:
            if not isinstance(r, dict):
                continue
            if typ and str(r.get("type")) != typ:
                continue
            if term in flat(r).lower():
                hits.append({"id": r.get("id", r.get("session", "?")), "type": r.get("type", ""),
                             "label": r.get("label", ""), "file": f.name,
                             "name": str(r.get("name") or r.get("question") or r.get("finding") or "")[:70]})
    if as_json:
        print(json.dumps({"hits": hits, "counts": {"hits": len(hits)}}, indent=2, ensure_ascii=False))
    else:
        for h in hits:
            print(f"{h['id']} · {h['type']} · {h['label']} · {h['file']} · {h['name']}")
        print(f"{len(hits)} hits")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
