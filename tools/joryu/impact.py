#!/usr/bin/env python3
"""gss-joryu-brain: impact list for a change request (references/04 §5).

Usage: python3 impact.py <_db dir> <ID> [<ID>...] [--json]
Lists every active descendant (children, recursively; plus elements naming it as parent) grouped by
type, and the TASKs/TCs that must be re-checked. Paste the output into cr.yaml `impact`. Read-only.
"""
import json
import sys
from collections import defaultdict
from pathlib import Path

import yaml


def main(argv):
    as_json = "--json" in argv
    args = [a for a in argv if not a.startswith("--")]
    if len(args) < 2:
        print(__doc__)
        return 2
    reg = yaml.safe_load((Path(args[0]) / "registry.yaml").read_text(encoding="utf-8")) or []
    items = {str(i.get("id")): i for i in reg if i.get("status", "active") != "retired"}
    kids = defaultdict(set)
    for eid, it in items.items():
        for c in it.get("children") or []:
            kids[eid].add(c)
        for p in it.get("parents") or []:
            kids[p].add(eid)
        for a in it.get("acceptance") or []:
            kids[a].add(eid)
    out, missing = {}, []
    for root in args[1:]:
        if root not in items:
            missing.append(root)
            continue
        seen, stack = set(), [root]
        while stack:
            for k in kids[stack.pop()]:
                if k not in seen and k in items and k != root:
                    seen.add(k)
                    stack.append(k)
        groups = defaultdict(list)
        for k in sorted(seen):
            groups[str(items[k].get("type", k.split("-")[-2] if "-" in k else "?"))].append(k)
        out[root] = dict(groups)
    if as_json:
        print(json.dumps({"impact": out, "missing": missing,
                          "counts": {r: sum(len(v) for v in g.values()) for r, g in out.items()}}, indent=2))
    else:
        for root, groups in out.items():
            total = sum(len(v) for v in groups.values())
            print(f"{root}: {total} affected")
            for t in sorted(groups):
                print(f"  {t:6} {', '.join(groups[t])}")
        for m in missing:
            print(f"{m}: not found")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
