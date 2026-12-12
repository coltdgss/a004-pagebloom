# © 2026 G-SS CO.,LTD
"""Pagebloom brand kit (A004-DEC-01 logo 10): one source, many contexts.

Usage: python3 tools/brand/brand_kit.py OUT_DIR [--date 2026-12-12]
Writes flat, 3D, mono, light, sticker, store, splash, wordmark and corner-mark
variants plus SVGs and a contact sheet. App art only: the G-SS company mark is
never part of these files (BRM rules, RULE-12).
"""
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
import app_icon as ai  # noqa: E402

PAPER = (239, 252, 237)  # #EFFCED
FONT = os.path.join(os.path.dirname(__file__), "../../assets/fonts/PlusJakartaSans.ttf")


def _shapes(book_rgb=ai.WHITE, petal_rgb=None):
    """(polygon, rgb) list on the 800 grid, back to front."""
    out = []
    for i, (rgb, _) in enumerate(ai.PETALS):
        out.append((ai._petal(i), petal_rgb or rgb))
    for half in (False, True):
        up, low = ai._book_half(half)
        n = len(up) // 2
        out.append(([(x, y - 12) for x, y in up[: n + 1]] + low[n + 1 :], None))
        out.append((up, book_rgb))
        out.append((low, book_rgb))
    return out


def svg(path, book_rgb=ai.WHITE, petal_rgb=None, bg=None, gap=ai.NAVY):
    def hx(c):
        return "#%02X%02X%02X" % c

    parts = [
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="100 140 600 500">',
        "<!-- Pagebloom logo 10 (A004-DEC-01), vector rebuild; © 2026 G-SS CO.,LTD -->",
    ]
    if bg:
        parts.append(f'<rect x="100" y="140" width="600" height="500" fill="{hx(bg)}"/>')
    for poly, rgb in _shapes(book_rgb, petal_rgb):
        fill = hx(rgb) if rgb else (hx(gap) if gap else None)
        if not fill:
            continue
        d = "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in poly) + " Z"
        parts.append(f'<path d="{d}" fill="{fill}"/>')
    parts.append("</svg>")
    with open(path, "w") as f:
        f.write("\n".join(parts) + "\n")


def flat(size, book_rgb=ai.WHITE, petal_rgb=None, gap=ai.NAVY, scale=1.0):
    S = ai.S
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    k = S / 800 * scale
    off = S / 2 - 400 * k
    for poly, rgb in _shapes(book_rgb, petal_rgb):
        if rgb is None:
            if gap is None:
                continue
            fill = gap + (255,)
        else:
            fill = rgb + (255,)
        d.polygon([(off + x * k, off + y * k) for x, y in poly], fill=fill)
    if gap is None:  # transparent gap: cut it out of the petals
        cut = Image.new("L", (S, S), 0)
        dc = ImageDraw.Draw(cut)
        for poly, rgb in _shapes():
            if rgb is None:
                dc.polygon([(off + x * k, off + y * k) for x, y in poly], fill=255)
        for half in (False, True):
            for strip in ai._book_half(half):
                dc.polygon([(off + x * k, off + y * k) for x, y in strip], fill=0)
        a = img.getchannel("A")
        img.putalpha(ImageChops.subtract(a, cut))
    return img.resize((size, size), Image.LANCZOS)


def _shade(rgb, f):
    return tuple(max(0, min(255, int(c * f))) for c in rgb)


def three_d(size, scale=0.9):
    """Soft 3D: each swatch has a lit face, a darker extruded edge and a
    shared drop shadow; the pages get a paper gradient."""
    S = ai.S
    k = S / 800 * scale
    off = S / 2 - 400 * k

    def tf(poly, dx=0, dy=0):
        return [(off + (x + dx) * k, off + (y + dy) * k) for x, y in poly]

    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    shadow = Image.new("L", (S, S), 0)
    ds = ImageDraw.Draw(shadow)
    for poly, rgb in _shapes():
        if rgb:
            ds.polygon(tf(poly, 10, 18), fill=110)
    shadow = shadow.filter(ImageFilter.GaussianBlur(S / 90))
    img.paste((0, 0, 0, 255), (0, 0), shadow)
    d = ImageDraw.Draw(img)
    depth = 9
    for poly, rgb in _shapes():
        if rgb is None:
            continue
        edge = _shade(rgb, 0.72 if rgb != ai.WHITE else 0.78)
        for t in range(depth, 0, -1):
            d.polygon(tf(poly, t * 0.5, t), fill=edge + (255,))
        # face with a vertical gradient
        face = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        mask = Image.new("L", (S, S), 0)
        ImageDraw.Draw(mask).polygon(tf(poly), fill=255)
        ys = [p[1] for p in tf(poly)]
        top, bot = int(min(ys)), int(max(ys)) + 1
        grad = Image.new("RGBA", (1, max(2, bot - top)))
        for y in range(grad.height):
            t = y / (grad.height - 1)
            c = _shade(rgb, 1.12 - 0.22 * t) if rgb != ai.WHITE else _shade((255, 255, 255), 1 - 0.1 * t)
            grad.putpixel((0, y), c + (255,))
        face.paste(grad.resize((S, grad.height)), (0, top))
        img.paste(face, (0, 0), mask)
        # gloss line on the swatch caps
        if rgb != ai.WHITE:
            gl = Image.new("L", (S, S), 0)
            ImageDraw.Draw(gl).polygon(tf(poly), fill=60)
            gl = ImageChops.multiply(
                gl, Image.linear_gradient("L").rotate(180).resize((S, S))
            )
            img.paste((255, 255, 255, 255), (0, 0), gl)
    return img.resize((size, size), Image.LANCZOS)


def tile(size, art, radius=0.22, bg=ai.NAVY):
    t = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ImageDraw.Draw(t).rounded_rectangle(
        (0, 0, size - 1, size - 1), radius=int(size * radius) if radius else 0,
        fill=bg + (255,),
    )
    t.alpha_composite(art.resize((size, size), Image.LANCZOS))
    return t


def sticker(size):
    art = flat(size, scale=0.82)
    a = art.getchannel("A")
    outline = a.filter(ImageFilter.MaxFilter(size // 40 * 2 + 1))
    outline = outline.filter(ImageFilter.MaxFilter(size // 40 * 2 + 1))
    shadow = outline.filter(ImageFilter.GaussianBlur(size / 60))
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste((0, 0, 0, 90), (size // 80, size // 50), shadow)
    out.paste((255, 255, 255, 255), (0, 0), outline)
    # navy plate under the art inside the outline, so white pages read
    plate = a.filter(ImageFilter.MaxFilter(size // 60 * 2 + 1))
    out.paste(ai.NAVY + (255,), (0, 0), plate)
    out.alpha_composite(art)
    return out


def wordmark(w, h, dark=True, logo=None):
    bg = ai.NAVY if dark else PAPER
    fg = ai.WHITE if dark else ai.NAVY
    img = Image.new("RGBA", (w, h), bg + (255,))
    mark = logo or (flat(h, scale=1.15) if dark else flat(h, book_rgb=ai.NAVY, gap=PAPER, scale=1.15))
    img.alpha_composite(mark, (int(h * 0.05), 0))
    f = ImageFont.truetype(FONT, int(h * 0.36))
    try:
        f.set_variation_by_axes([780])
    except Exception:
        pass
    ImageDraw.Draw(img).text((int(h * 1.08), h // 2), "Pagebloom", font=f, fill=fg, anchor="lm")
    return img


def corner_mark(h):
    """RULE-12 optional mark on user exports: one-colour mark + app name,
    white at 70% opacity, sized to 3% of the short edge by the exporter."""
    f = ImageFont.truetype(FONT, int(h * 0.62))
    try:
        f.set_variation_by_axes([700])
    except Exception:
        pass
    tw = int(f.getlength("Pagebloom"))
    img = Image.new("RGBA", (h + int(h * 0.25) + tw, h), (0, 0, 0, 0))
    img.alpha_composite(flat(h, petal_rgb=ai.WHITE, gap=None, scale=1.2))
    ImageDraw.Draw(img).text((h + int(h * 0.2), h // 2), "Pagebloom", font=f, fill=(255, 255, 255, 255), anchor="lm")
    a = img.getchannel("A").point(lambda v: int(v * 0.7))
    img.putalpha(a)
    return img


def main(out, date):
    os.makedirs(out, exist_ok=True)
    p = lambda n, ext="png": os.path.join(out, f"{date}_A004_DES_{n}_v1.{ext}")  # noqa: E731
    files = {}

    def save(img, name, role):
        path = p(name)
        ai.save_png(img, path)
        files[os.path.basename(path)] = role

    save(flat(1024), "logo-flat-dark", "flat mark, transparent, for navy/dark backgrounds (primary)")
    save(flat(1024, book_rgb=ai.NAVY, gap=None), "logo-flat-light", "flat mark, navy pages, for light backgrounds")
    save(three_d(1024), "logo-3d", "soft 3D mark, transparent (store art, onboarding, marketing)")
    save(flat(1024, petal_rgb=ai.WHITE, gap=None), "logo-mono-white", "one-colour white (photos, dark UI, themed icon)")
    save(flat(1024, book_rgb=ai.NAVY, petal_rgb=ai.NAVY, gap=None), "logo-mono-navy", "one-colour navy (print, light UI)")
    save(tile(1024, flat(1024)), "icon-flat", "launcher look, flat, rounded tile")
    save(tile(1024, three_d(1024, scale=0.95)), "icon-3d", "launcher look, 3D, rounded tile")
    save(tile(512, flat(512), radius=0), "store-icon-512", "Google Play store icon 512x512, full square (Play masks it)")
    save(sticker(1024), "sticker-die-cut", "die-cut sticker version for in-app sticker packs and merch")
    save(wordmark(1600, 400, dark=True), "lockup-dark", "logo + Pagebloom wordmark on navy")
    save(wordmark(1600, 400, dark=False), "lockup-light", "logo + Pagebloom wordmark on paper")
    save(corner_mark(120), "export-corner-mark", "RULE-12 optional small app mark on user exports (white 70%)")
    note = flat(96, petal_rgb=ai.WHITE, gap=None)
    save(note, "notification-96", "status bar notification silhouette (Android renders it white)")
    splash = Image.new("RGBA", (1080, 1920), ai.NAVY + (255,))
    splash.alpha_composite(flat(560), (260, 620))
    save(splash, "splash-1080x1920", "launch screen composition: navy + flat mark centred, no company logo")
    fg = Image.new("RGBA", (1024, 500), ai.NAVY + (255,))
    fg.alpha_composite(three_d(460, scale=1.0), (40, 20))
    f = ImageFont.truetype(FONT, 92)
    try:
        f.set_variation_by_axes([800])
    except Exception:
        pass
    ImageDraw.Draw(fg).text((490, 250), "Pagebloom", font=f, fill=ai.WHITE, anchor="lm")
    save(fg, "store-feature-graphic-1024x500", "Google Play feature graphic draft (needs Owner copy review)")
    svg(p("logo-flat-dark", "svg"), gap=ai.NAVY)
    files[os.path.basename(p("logo-flat-dark", "svg"))] = "vector rebuild, flat, dark (Owner compares with logo-10.png before large print)"
    svg(p("logo-flat-light", "svg"), book_rgb=ai.NAVY, gap=PAPER, bg=PAPER)
    files[os.path.basename(p("logo-flat-light", "svg"))] = "vector rebuild, flat, light background"
    # contact sheet
    names = [n for n in files if n.endswith(".png")]
    cell = 300
    cols = 5
    rows = (len(names) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell, rows * (cell + 40)), (245, 245, 240, 255))
    ds = ImageDraw.Draw(sheet)
    lf = ImageFont.truetype(FONT, 16)
    for i, n in enumerate(names):
        im = Image.open(os.path.join(out, n)).convert("RGBA")
        im.thumbnail((cell - 30, cell - 30))
        x, y = (i % cols) * cell, (i // cols) * (cell + 40)
        checker = Image.new("RGBA", im.size, (200, 200, 200, 255)) if "mono-white" in n or "corner" in n or "notification" in n else None
        if checker:
            checker = Image.new("RGBA", im.size, (40, 50, 60, 255))
            checker.alpha_composite(im)
            im = checker
        sheet.alpha_composite(im, (x + (cell - im.width) // 2, y + (cell - im.height) // 2))
        label = n.split("_DES_")[1].rsplit("_v1", 1)[0]
        ds.text((x + cell // 2, y + cell + 14), label, font=lf, fill=(20, 30, 40), anchor="mm")
    ai.save_png(sheet, p("brand-kit-sheet"))
    files[os.path.basename(p("brand-kit-sheet"))] = "contact sheet of every variant"
    return files


if __name__ == "__main__":
    a = sys.argv[1:]
    date = "2026-12-12"
    if "--date" in a:
        i = a.index("--date")
        date = a[i + 1]
        del a[i : i + 2]
    for k, v in main(a[0], date).items():
        print(k, "|", v)
