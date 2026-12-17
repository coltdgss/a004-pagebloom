#!/usr/bin/env python3
"""gss-joryu-brain: validate a joryu `_db/` store.

Usage: python3 validate_db.py [_db dir] [--phase P0..P5] [--json]
--phase (default: project.yaml phase, else P5) makes checks phase-aware: AC are required from P2,
SCR/BAT/IF children from P3 (critical for Must only from P4), TC/tasks from P5. Could/Won't elements and
elements with `release: 2` are reported as minor only.
Exit code: 0 = no critical findings, 1 = critical findings, 2 = store unreadable.

Checks (see SKILL.md §5, references/00 §10, §13, §0.0, references/05 §1, references/12):
  ID format and app prefix, duplicate IDs, retired IDs still referenced, two-way parent/child links,
  traceability gaps by mandatory child type, rationale cards on UI-facing elements, evidence labels,
  Must FN measurement event (GIC), AC Given/When/Then completeness, Vietnam lock, standard screen refs.
"""
import json
import re
import sys
from pathlib import Path

try:
    import yaml
except ImportError:  # pragma: no cover
    print("PyYAML is required: pip install pyyaml", file=sys.stderr)
    sys.exit(2)

LABELS = {"CONFIRMED", "PROVISIONAL", "NEEDS-CONFIRMATION", "N/A"}
ORIGINS = {"ai_proposal", "user_overridden", "user_asserted", "source_extracted", "human_confirmed"}
UI_TYPES = {"SCR", "EVT", "ITEM", "AD", "BRD", "STY", "AVT", "TXT", "CPY", "ICON", "MASCOT", "VIZ", "TOTAL", "SET"}
MANDATORY_CHILDREN = {  # type -> list of alternative type groups; each group needs >= 1 child
    "BR": [{"FN"}],
    "FN": [{"SCR", "BAT", "IF"}, {"AC"}],
    "AD": [{"IF"}, {"AC"}],
    "AC": [],
}
TYPE_RE = re.compile(r"^(?:(A\d{3}|GSS|G\d{3})-)?([A-Z]+)-")


def load(path):
    if not path.exists():
        return None
    with path.open(encoding="utf-8") as fh:
        return yaml.safe_load(fh)


def etype(item):
    if item.get("type"):
        return str(item["type"]).upper()
    m = TYPE_RE.match(str(item.get("id", "")))
    return m.group(2) if m else "?"


def main(argv):
    as_json = "--json" in argv
    phase_arg = None
    args = []
    it = iter(argv)
    for a in it:
        if a == "--phase":
            phase_arg = next(it, None)
        elif not a.startswith("--"):
            args.append(a)
    db = Path(args[0] if args else "docs/spec/joryu/_db")
    findings = []

    def add(sev, eid, msg):
        findings.append({"severity": sev, "id": eid, "finding": msg})

    # every store file must parse (A004: decisions.yaml / qa.yaml broken for a day unnoticed)
    for yf in sorted(list(db.glob("*.yaml")) + list(db.glob("*.yml"))):
        try:
            yaml.safe_load(yf.read_text(encoding="utf-8"))
        except yaml.YAMLError as exc:
            mark = getattr(exc, "problem_mark", None)
            where = f" line {mark.line + 1}" if mark else ""
            add("critical", yf.name, f"YAML does not parse{where}: {getattr(exc, 'problem', exc)} "
                                     "(quote values that contain ':' in flow mappings)")

    try:
        project = load(db / "project.yaml") or {}
    except yaml.YAMLError:
        project = {}
    try:
        registry = load(db / "registry.yaml")
    except yaml.YAMLError:
        registry = None
        for f in findings:
            print(f"[{f['severity'].upper():8}] {f['id']}: {f['finding']}")
        return 1
    if registry is None:
        print(f"Cannot read {db/'registry.yaml'}", file=sys.stderr)
        return 2
    if not isinstance(registry, list):
        print("registry.yaml must be a YAML list", file=sys.stderr)
        return 2

    order = ["P0", "P1", "PB", "P2", "P3", "P4", "P5"]
    phase = str(phase_arg or project.get("phase") or "P5").upper()
    pidx = order.index(phase) if phase in order else len(order) - 1

    def from_phase(p):
        return pidx >= order.index(p)

    prefix = project.get("app_code")
    profile = project.get("profile", "GSS-APP")
    by_id = {}
    for item in registry:
        eid = str(item.get("id", ""))
        if not eid:
            add("critical", "?", "element without id")
            continue
        if eid in by_id:
            add("critical", eid, "duplicate id")
        by_id[eid] = item
        if profile == "GSS-APP" and prefix and not eid.startswith(prefix + "-"):
            add("major", eid, f"id lacks app prefix {prefix}-")
        label = item.get("label")
        if label not in LABELS:
            add("major", eid, f"missing or invalid evidence label: {label!r}")
        origin = item.get("origin")
        if origin is not None and origin not in ORIGINS:
            add("minor", eid, f"invalid origin {origin!r} (references/05 §1b)")
        if label == "CONFIRMED" and origin == "ai_proposal":
            add("major", eid, "CONFIRMED but origin is ai_proposal: needs human confirmation or source (references/05 §1b)")

    active = {k: v for k, v in by_id.items() if v.get("status", "active") != "retired"}

    # two-way links and dangling references
    for eid, item in active.items():
        for p in item.get("parents", []) or []:
            if p not in by_id:
                add("critical", eid, f"parent {p} does not exist")
            elif by_id[p].get("status") == "retired":
                add("major", eid, f"parent {p} is retired")
            elif eid not in (by_id[p].get("children") or []):
                add("minor", eid, f"link not recorded both ways ({p}.children lacks {eid})")
        for c in item.get("children", []) or []:
            if c not in by_id:
                add("major", eid, f"child {c} does not exist")

    # mandatory children (traceability gaps)
    children_types = {}
    for eid, item in active.items():
        kids = [k for k in (item.get("children") or []) if k in active]
        kids += [k for k, v in active.items() if eid in (v.get("parents") or [])]
        children_types[eid] = {etype(active[k]) for k in set(kids)}
    for eid, item in active.items():
        t = etype(item)
        later = item.get("moscow") in {"Could", "Won't", "Wont"} or str(item.get("release", "1")) not in {"1", "MVP", "mvp"}
        for group in MANDATORY_CHILDREN.get(t, []):
            if "AC" in group and not from_phase("P2"):
                continue
            if group & {"SCR", "BAT", "IF"} and t == "FN" and not from_phase("P3"):
                continue
            if t == "AD" and not from_phase("P4"):
                continue
            if not (children_types[eid] & group):
                if later:
                    sev = "minor"
                elif t == "BR" or (t == "AD") or (item.get("moscow") == "Must" and (from_phase("P4") or "AC" in group)):
                    sev = "critical"
                else:
                    sev = "major"
                add(sev, eid, f"traceability gap: no child of type {'/'.join(sorted(group))}")
        if t == "FN" and item.get("moscow") == "Must" and from_phase("P2"):
            ac_ids = {x for x in active if etype(active[x]) == "AC"
                      and (eid in (active[x].get("parents") or []) or x in (item.get("children") or []))}
            n_ac = len(ac_ids)
            if n_ac < 3:
                add("major", eid, f"Must FN has {n_ac} AC (needs >= 3: main, error, permission)")
            if profile == "GSS-APP" and not item.get("measure_event"):
                add("major", eid, "Must FN lacks measure_event (gss_feature_use call point, references/12)")
        if t not in {"FN", "BR"} and not (item.get("parents") or []) and t not in {"IF", "TBL", "NFR", "STD"}:
            add("major", eid, "orphan element (no parent)")

    # rationale rule §0.0
    for eid, item in active.items():
        t = etype(item)
        if t in UI_TYPES and not item.get("uses"):
            r = item.get("rationale") or {}
            w10 = str(r.get("W10", "")).strip().lower()
            if not r.get("W1") or not w10:
                add("critical", eid, "UI element without rationale card W1/W10 (§0.0)")
            elif w10 in {"nothing", "none", "no impact", "n/a"}:
                add("critical", eid, "rationale W10 says nothing breaks: remove the element (§0.0)")

    # visualisation and finance totals (references/08 §9, references/16 STD-CMP-01)
    for eid, item in active.items():
        t = etype(item)
        if t == "VIZ":
            if not item.get("encodes"):
                add("critical", eid, "visualisation without 'encodes' (one visual channel = one data field)")
            if not item.get("alt_view"):
                add("critical", eid, "visualisation without 'alt_view' (2D chart or list equivalent)")
        if t == "SET":
            for f in ("layer", "owner", "frequency", "impact", "default", "section", "scope",
                      "source_of_truth", "validation"):
                if f not in item:
                    add("major", eid, f"setting missing '{f}' (references/20 §4)")
            layer = str(item.get("layer", "")).upper()
            if layer not in {"A", "B", "C", "D", "E"}:
                add("major", eid, "setting layer must be A–E (references/20 §2)")
            if "scope" in item and item["scope"] not in {"system", "app", "user"}:
                add("major", eid, "setting scope must be system/app/user")
            if layer in {"C", "D"} and not item.get("review_cycle"):
                add("major", eid, f"layer {layer} setting needs 'review_cycle' (overdue tracking)")
            if layer == "D":
                if item.get("needs_approval") is not True:
                    add("major", eid, "layer D setting needs 'needs_approval: true' (Owner-approved, versioned)")
                if item.get("preview_impact") is not True:
                    add("major", eid, "layer D setting needs 'preview_impact: true' (preview before save)")
            if item.get("danger") and item.get("confirm") is not True:
                add("major", eid, "dangerous setting needs 'confirm: true' and the danger zone (references/20 §5)")
            secretish = re.search(r"(secret|token|password|api[_-]?key|private[_-]?key)", f"{eid} {item.get('name', '')}", re.I)
            if (item.get("secret") or secretish) and item.get("exportable", False):
                add("critical", eid, "secret setting must never be exportable (references/20 §5)")
        if t == "SEC" and item.get("surface") and not (item.get("control") or item.get("decision")):
            add("major", eid, "scraping surface without control or accepted-risk decision (references/23 §5)")
        if t == "TOTAL" and not item.get("breakdown"):
            add("major", eid, "total without 'breakdown' (components and formula on the same screen)")

    # CRUD per local data entity (references/04 §5, from P3): no orphan tables, delete for personal data
    if from_phase("P3"):
        for eid, item in active.items():
            if etype(item) != "TBL":
                continue
            crud = item.get("crud") or {}
            for op, name in (("C", "create"), ("R", "read")):
                fns = [f for f in (crud.get(op) or []) if f in active]
                if not fns:
                    add("major", eid, f"data entity has no FN that {name}s it (crud.{op}); orphan table? "
                                     f"Add e.g. crud: {{C: [<FN-ID>], R: [<FN-ID>], U: [...], D: [...]}}, personal: true|false")
            if item.get("personal") and not [f for f in (crud.get("D") or []) if f in active]:
                add("major", eid, "personal data entity has no delete FN (crud.D; user right to deletion); add crud: {D: [<FN-ID>]}")

    # skeleton before code (SKILL.md §4): the chain must be closed down to TASK/TC at P5
    if from_phase("P5"):
        tasks = [v for v in active.values() if etype(v) == "TASK"]
        tcs = {k for k, v in active.items() if etype(v) == "TC"}
        for eid, item in active.items():
            t = etype(item)
            if t == "FN" and item.get("moscow") == "Must" and str(item.get("release", "1")) in {"1", "MVP", "mvp"}:
                if not any(eid in (x.get("parents") or []) for x in tasks):
                    add("critical", eid, "Must FN has no build TASK: chain not closed, no code may start (SKILL.md §4)")
            if t == "AC":
                covered = any(c in tcs for c in (item.get("children") or [])) or \
                    any(eid in (v.get("parents") or []) for v in active.values() if etype(v) == "TC") or \
                    any(eid in (x.get("acceptance") or []) for x in tasks)
                if not covered:
                    add("major", eid, "AC has no TC and is not the acceptance of any TASK (P5)")

    # documents vs registry (A004 pilot): message links in screen specs, stale generated views
    spec_root = db.parent
    idre = re.compile(r"\b(?:A\d{3}-)?(?:EVT|MSG|AC|SCR)-[A-Za-z0-9]+(?:-[A-Za-z0-9]+)*")
    def norm(x):
        return x if (not prefix or x.startswith(prefix + "-")) else f"{prefix}-{x}"
    for f in sorted(list(spec_root.glob("40_*.md")) + list(spec_root.glob("40_*/*.md"))):
        for n, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
            ids = [norm(x) for x in idre.findall(line)]
            evts = [x for x in ids if "-EVT-" in f"-{x}"]
            msgs = [x for x in ids if "-MSG-" in f"-{x}"]
            for m in msgs:
                if m not in active:
                    add("major", m, f"{f.name}:{n} cites a message not in the registry")
                    continue
                for e in evts:
                    if e in active and m not in (active[e].get("children") or []) \
                            and e not in (active[m].get("parents") or []):
                        add("major", e, f"{f.name}:{n} pairs {e} with {m}, registry does not link them")
    views = {"31_": "EVT", "25_": "AC"}
    for pre, vt in views.items():
        for f in sorted(spec_root.glob(pre + "*.md")):
            cited = {norm(x) for x in idre.findall(f.read_text(encoding="utf-8")) if f"-{vt}-" in f"-{norm(x)}"}
            want = {k for k, v in active.items() if etype(v) == vt}
            missing, extra = sorted(want - cited), sorted(cited - set(active))
            if missing or extra:
                add("major", f.name, f"view out of date: {len(missing)} {vt} missing ({', '.join(missing[:3])}), "
                                     f"{len(extra)} unknown/retired ({', '.join(extra[:3])}); regenerate the view")

    # task order vs acceptance (A004): an AC must sit in a task that depends on the task building what it tests
    tasks = {k: v for k, v in active.items() if etype(v) == "TASK"}
    if tasks:
        builder = {}
        for tid, tv in tasks.items():
            for p in tv.get("parents") or []:
                builder.setdefault(p, set()).add(tid)
        def deps(tid, seen=None):
            seen = seen if seen is not None else set()
            for d in tasks.get(tid, {}).get("depends_on") or []:
                if d not in seen:
                    seen.add(d)
                    deps(d, seen)
            return seen
        for tid, tv in tasks.items():
            before = deps(tid) | {tid}
            for ac_id in tv.get("acceptance") or []:
                ac = active.get(ac_id)
                if not ac:
                    continue
                text = " ".join(str(ac.get(k, "")) for k in ("given", "when", "then"))
                refs = set(ac.get("parents") or []) | {x if x in active else f"{prefix}-{x}" for x in
                        re.findall(r"\b(?:A\d{3}-)?(?:AD|SCR|RULE)-[A-Za-z0-9]+(?:-[A-Za-z0-9]+)*", text)}
                for r in refs:
                    if r in active and etype(active[r]) in {"AD", "SCR", "RULE"}:
                        b = builder.get(r, set())
                        if b and not (b & before):
                            add("minor", ac_id, f"in {tid} but {r} is built by {', '.join(sorted(b))}, "
                                                f"which {tid} does not depend on (add depends_on or move the AC)")

    # acceptance criteria shape
    for eid, item in active.items():
        if etype(item) == "AC":
            for k in ("given", "when", "then"):
                if not item.get(k):
                    add("major", eid, f"AC missing '{k}'")

    # standard screen references
    for eid, item in active.items():
        u = item.get("uses")
        if u and not re.match(r"^STD-SCR-\d{2}@\d+(\.\d+)*$", str(u)):
            add("minor", eid, f"'uses' should look like STD-SCR-nn@version, got {u!r}")

    # governance: Vietnam lock
    if project.get("vn_release_locked", True):
        markets = project.get("markets") or {}
        for wave, countries in markets.items():
            if wave == "wont":
                continue
            if isinstance(countries, list) and "VN" in countries:
                add("critical", "project", f"VN listed in {wave} while vn_release_locked=true")

    # open reviews
    reviews = load(db / "reviews.yaml") or []
    for r in reviews:
        if r.get("status") == "open" and r.get("severity") == "critical":
            add("critical", r.get("target", "?"), f"open critical review {r.get('id')}: {r.get('finding')}")

    counts = {s: sum(1 for f in findings if f["severity"] == s) for s in ("critical", "major", "minor")}
    if as_json:
        print(json.dumps({"phase": phase, "counts": counts, "findings": findings}, ensure_ascii=False, indent=2))
    else:
        for f in sorted(findings, key=lambda f: ("critical", "major", "minor").index(f["severity"])):
            print(f"[{f['severity'].upper():8}] {f['id']}: {f['finding']}")
        print(f"\nphase {phase} · elements: {len(active)} active / {len(by_id)} total · "
              f"critical {counts['critical']} · major {counts['major']} · minor {counts['minor']}")
    return 1 if counts["critical"] else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
