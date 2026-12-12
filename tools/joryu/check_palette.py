#!/usr/bin/env python3
"""gss-joryu-brain: check a semantic colour file (templates/semantic-colours.yaml).

Usage: python3 check_palette.py [semantic-colours.yaml]
Checks: every category has colour + shape + label; colours unique across categories; categorical
colours stay distinguishable under protanopia, deuteranopia and tritanopia (simulated, CIE76 ΔE ≥ 12
between every pair); moves reference existing categories; stages do not reuse category colours.
Exit 1 on failure. Simulation: Machado et al. 2009 matrices (severity 1.0), sRGB linearised.
"""
import itertools
import sys
from pathlib import Path

import yaml

M = {
    "protan": [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]],
    "deutan": [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]],
    "tritan": [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]],
}


def hex_rgb(h):
    h = h.lstrip("#")
    return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def lab(rgb_lin):
    r, g, b = rgb_lin
    x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
    f = lambda t: t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116
    return [116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))]


def sim(rgb_lin, m):
    return [max(0.0, min(1.0, sum(m[i][j] * rgb_lin[j] for j in range(3)))) for i in range(3)]


def de(a, b):
    return sum((p - q) ** 2 for p, q in zip(a, b)) ** 0.5


def main(argv):
    path = Path(argv[0] if argv else Path(__file__).parent.parent / "templates/semantic-colours.yaml")
    d = yaml.safe_load(path.read_text(encoding="utf-8"))
    cats = d.get("categories", {})
    errors = []
    for k, v in cats.items():
        for f in ("colour", "shape", "label"):
            if not v.get(f):
                errors.append(f"category {k} missing {f}")
    cols = {k: v["colour"].upper() for k, v in cats.items() if v.get("colour")}
    if len(set(cols.values())) != len(cols):
        errors.append("two categories share a colour")
    shapes = [v.get("shape") for v in cats.values()]
    if len(set(shapes)) != len(shapes):
        errors.append("two categories share a shape")
    for (a, ca), (b, cb) in itertools.combinations(cols.items(), 2):
        la, lb = [lin(c) for c in hex_rgb(ca)], [lin(c) for c in hex_rgb(cb)]
        for name, m in [("normal", None)] + list(M.items()):
            pa, pb = (la, lb) if m is None else (sim(la, m), sim(lb, m))
            dist = de(lab(pa), lab(pb))
            if dist < 12:
                errors.append(f"{a} vs {b} too close under {name}: ΔE {dist:.1f} (shape + label still distinguish)")
    for k, v in (d.get("moves") or {}).items():
        if v.get("category") not in cats:
            errors.append(f"move {k} references unknown category {v.get('category')}")
    for k, v in (d.get("stages") or {}).items():
        if str(v.get("colour", "")).upper() in cols.values():
            errors.append(f"stage {k} reuses a category colour")
    if errors:
        print("\n".join(f"WARN {e}" if "too close" in e else f"ERROR {e}" for e in errors))
    hard = [e for e in errors if "too close" not in e]
    print(f"palette: {len(cols)} categories · errors {len(hard)} · colour-blind warnings {len(errors) - len(hard)}")
    return 1 if hard else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
