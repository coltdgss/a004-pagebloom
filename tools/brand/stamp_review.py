# © 2026 G-SS CO.,LTD
"""Stamp review copies of sample images (A004-CR-012, BRM-06).

Usage: python3 tools/brand/stamp_review.py <out_dir> <image.png> [<image.png> ...]

Adds a diagonal tiled overlay "DRAFT · G-SS CO.,LTD | Labs" at the opacity in copyright.yaml (A004: 8%)
(-30 degrees), the design line "© <year> G-SS CO.,LTD | Labs" in the bottom-right
corner, and a PNG Copyright text chunk. Holder text comes from
tools/brand/copyright.yaml. Originals (test goldens) are never touched: only
copies sent for review are stamped. Store screenshots and user exports must not
use this tool (BRM-03/05).
"""
import datetime
import math
import sys
from pathlib import Path

import yaml
from PIL import Image, ImageDraw, ImageFont, PngImagePlugin

ROOT = Path(__file__).resolve().parents[2]
CFG = yaml.safe_load((ROOT / "tools/brand/copyright.yaml").read_text())
FONT = ROOT / "assets/fonts/PlusJakartaSans.ttf"


def lines(year):
    v = dict(year=year, holder=CFG["holder"], separator=CFG["separator"],
             brand_suffix=CFG["brand_suffix"])
    return (CFG["lines"]["draft_overlay"].format(**v),
            CFG["lines"]["design"].format(**v))


def font(size):
    f = ImageFont.truetype(str(FONT), size)
    try:
        f.set_variation_by_axes([700])
    except (OSError, AttributeError):
        pass
    return f


def stamp(src: Path, out: Path, year: int):
    overlay_text, design = lines(year)
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    short = min(w, h)
    # Diagonal tile on a larger canvas, rotated, then cropped to the image.
    d = int(math.hypot(w, h)) + 40
    tile = Image.new("RGBA", (d, d), (0, 0, 0, 0))
    td = ImageDraw.Draw(tile)
    f = font(max(14, short // 22))
    tw = td.textlength(overlay_text, font=f)
    step_x, step_y = int(tw + short * .12), int(f.size * 4.2)
    ov = CFG["draft_overlay"]
    alpha = int(255 * ov.get("use", sum(ov["opacity"]) / 2))
    for row, y in enumerate(range(0, d, step_y)):
        off = (row % 2) * step_x // 2
        for x in range(-step_x, d, step_x):
            td.text((x + off, y), overlay_text, font=f, fill=(10, 28, 42, alpha))
    tile = tile.rotate(-CFG["draft_overlay"]["angle_deg"], resample=Image.BICUBIC)
    left, top = (d - w) // 2, (d - h) // 2
    im.alpha_composite(tile.crop((left, top, left + w, top + h)))
    # Design line, bottom right.
    dd = ImageDraw.Draw(im)
    fs = font(max(11, short // 36))
    lw = dd.textlength(design, font=fs)
    pad = int(short * .025)
    dd.text((w - lw - pad, h - fs.size - pad), design, font=fs, fill=(107, 120, 133, 255))
    info = PngImagePlugin.PngInfo()
    info.add_text("Copyright", design)
    info.add_text("Description", overlay_text)
    out.parent.mkdir(parents=True, exist_ok=True)
    im.convert("RGB").save(out, pnginfo=info, optimize=True)


def main(argv):
    if len(argv) < 3:
        print(__doc__)
        return 2
    out_dir = Path(argv[1])
    year = datetime.date.today().year
    for a in argv[2:]:
        src = Path(a)
        stamp(src, out_dir / src.name, year)
        print("stamped", out_dir / src.name)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
