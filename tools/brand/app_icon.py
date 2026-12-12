# © 2026 G-SS CO.,LTD
"""Pagebloom app icon (A004-DEC-01, logo 10: an open book fanning into colour
swatches), redrawn as vectors so every Android size is sharp.

Writes launcher, adaptive (foreground, monochrome), notification and splash
resources under android/app/src/main/res, plus preview PNGs.

Usage: python3 tools/brand/app_icon.py [repo_root] [--preview DIR]
The company (G-SS) mark never goes on the app icon or splash (RULE-12, BRM).
"""
import math
import os
import sys

from PIL import Image, ImageDraw
from PIL.PngImagePlugin import PngInfo

COPYRIGHT = "© 2026 G-SS CO.,LTD"  # tools/brand/copyright.yaml lines.short


def save_png(img, path):
    """PNG with the copyright line in a text chunk (CPR-01)."""
    meta = PngInfo()
    meta.add_text("Copyright", COPYRIGHT)
    meta.add_text("Software", "Pagebloom brand tools")
    img.save(path, pnginfo=meta)

NAVY = (10, 28, 42)          # #0A1C2A
WHITE = (255, 255, 255)
# Left to right, as in logo 10 (palette P-006).
PETALS = [
    ((90, 242, 210), 268),   # mint    #5AF2D2
    ((45, 122, 249), 300),   # blue    #2D7AF9
    ((137, 68, 248), 316),   # violet  #8944F8
    ((248, 193, 38), 320),   # yellow  #F8C126
    ((240, 140, 41), 316),   # orange  #F08C29
    ((240, 81, 126), 300),   # pink    #F0517E
    ((207, 33, 122), 268),   # magenta #CF217A
]
ANGLES = [150, 131, 111, 90, 69, 49, 30]
S = 4096  # supersample canvas; the art is laid out on an 800 grid


def _quad(p0, c, p1, n=48):
    return [
        (
            (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * c[0] + t * t * p1[0],
            (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * c[1] + t * t * p1[1],
        )
        for t in (i / n for i in range(n + 1))
    ]


# Outer cap centres on the 800 grid, measured from logo 10, left to right.
CAPS = [(162, 336), (210, 256), (300, 200), (400, 178), (500, 200), (590, 256), (638, 336)]


def _petal(i, tip=(400, 592), width=66):
    """A swatch: rounded outer cap at CAPS[i], sides tapering to the spine."""
    cx, cy = CAPS[i]
    dx, dy = cx - tip[0], cy - tip[1]
    ln = math.hypot(dx, dy)
    ux, uy = dx / ln, dy / ln          # along the swatch, outward
    px, py = -uy, ux                   # across
    side = 3 if cx < 400 else -3 if cx > 400 else 0
    pts = [(tip[0] + side - 2, tip[1]), (tip[0] + side + 2, tip[1])]
    cap = 18
    for j in range(cap + 1):
        t = j / cap - 0.5               # -0.5 .. 0.5 across
        bulge = 16 * math.cos(math.pi * t)
        pts.append((cx + px * width * t + ux * (bulge - 16),
                    cy + py * width * t + uy * (bulge - 16)))
    return pts


def _book_half(mirror):
    def m(p):
        return (800 - p[0], p[1]) if mirror else p

    upper = _quad((132, 424), (322, 428), (397, 588)) + list(
        reversed(_quad((132, 482), (312, 474), (397, 596)))
    )
    lower = _quad((132, 500), (300, 500), (397, 604)) + list(
        reversed(_quad((132, 556), (300, 552), (397, 612)))
    )
    return [[m(p) for p in upper], [m(p) for p in lower]]


def draw_art(size, colour=True, scale=1.0, bg=None):
    """The mark on a square canvas. scale 1.0 = logo 10 proportions."""
    img = Image.new("RGBA", (S, S), bg + (255,) if bg else (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    k = S / 800 * scale
    off = S / 2 - 400 * k

    def tf(pts):
        return [(off + x * k, off + y * k) for x, y in pts]

    for i, (rgb, _) in enumerate(PETALS):
        d.polygon(tf(_petal(i)), fill=(rgb if colour else WHITE) + (255,))
    # navy gap under the book so petals end cleanly at the pages
    gap = NAVY + (255,) if colour else (0, 0, 0, 0)
    for half in (False, True):
        up, low = _book_half(half)
        n = len(up) // 2
        region = [(x, y - 12) for x, y in up[: n + 1]] + low[n + 1 :]
        d.polygon(tf(region), fill=gap)
    for half in (False, True):
        for strip in _book_half(half):
            d.polygon(tf(strip), fill=WHITE + (255,))
    return img.resize((size, size), Image.LANCZOS)


def rounded_square(size, radius=0.22):
    base = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(base).rounded_rectangle(
        (0, 0, S - 1, S - 1), radius=int(S * radius), fill=NAVY + (255,)
    )
    art = draw_art(S, scale=1.0)
    base.alpha_composite(art)
    return base.resize((size, size), Image.LANCZOS)


DENSITY = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}


def main(root, preview=None):
    res = os.path.join(root, "android/app/src/main/res")
    for name, f in DENSITY.items():
        mip = os.path.join(res, f"mipmap-{name}")
        os.makedirs(mip, exist_ok=True)
        save_png(rounded_square(int(48 * f)), os.path.join(mip, "ic_launcher.png"))
        # adaptive 108 dp layers; the art sits inside the 66 dp safe circle
        fg = int(108 * f)
        save_png(draw_art(fg, scale=0.72), os.path.join(mip, "ic_launcher_foreground.png"))
        save_png(draw_art(fg, colour=False, scale=0.72),
                 os.path.join(mip, "ic_launcher_monochrome.png"))
        dr = os.path.join(res, f"drawable-{name}")
        os.makedirs(dr, exist_ok=True)
        save_png(draw_art(int(24 * f), colour=False, scale=1.0),
                 os.path.join(dr, "ic_stat_pagebloom.png"))
        save_png(draw_art(int(144 * f), scale=1.0), os.path.join(dr, "splash_mark.png"))
    if preview:
        os.makedirs(preview, exist_ok=True)
        save_png(rounded_square(512), os.path.join(preview, "launcher_512.png"))
        circ = Image.new("RGBA", (432, 432), NAVY + (255,))
        circ.alpha_composite(draw_art(432, scale=0.72))
        mask = Image.new("L", (432, 432), 0)
        ImageDraw.Draw(mask).ellipse((0, 0, 431, 431), fill=255)
        out = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
        out.paste(circ, (0, 0), mask)
        save_png(out, os.path.join(preview, "adaptive_circle.png"))
        mono = Image.new("RGBA", (432, 432), (60, 70, 80, 255))
        mono.alpha_composite(draw_art(432, colour=False, scale=0.72))
        save_png(mono, os.path.join(preview, "themed_mono.png"))
        bar = Image.new("RGBA", (96, 96), (40, 40, 40, 255))
        bar.alpha_composite(draw_art(96, colour=False))
        save_png(bar, os.path.join(preview, "notification_96.png"))


if __name__ == "__main__":
    args = sys.argv[1:]
    pv = None
    if "--preview" in args:
        i = args.index("--preview")
        pv = args[i + 1]
        del args[i : i + 2]
    main(args[0] if args else ".", pv)
