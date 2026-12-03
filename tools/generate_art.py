"""Deterministic, self-contained art generator for Bachur Run.

Only the Python standard library and Pillow are used.  Every image is drawn
from primitives so the output is reproducible on any machine with the same
Pillow version.  Run with:  python3 tools/generate_art.py
"""

import math
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets", "art")
FONTS = "/usr/share/fonts/truetype/dejavu"

GOLD_LIGHT = (255, 244, 186)
GOLD = (255, 203, 71)
GOLD_DEEP = (193, 136, 28)
GOLD_DARK = (104, 66, 14)
NAVY = (10, 18, 48)
BLUE_DEEP = (8, 20, 70)
BLUE = (30, 58, 150)
BLUE_LIGHT = (74, 112, 224)
PURPLE = (74, 34, 110)
TEAL = (46, 198, 182)
TEAL_DEEP = (8, 104, 108)
CREAM = (255, 246, 222)

GOLD_METAL = [(0.00, (255, 252, 224)), (0.14, (255, 220, 124)),
              (0.31, (186, 124, 32)), (0.47, (255, 246, 184)),
              (0.63, (240, 184, 70)), (0.82, (176, 112, 24)),
              (1.00, (96, 58, 10))]
TEAL_METAL = [(0.00, (206, 255, 246)), (0.22, (104, 234, 216)),
              (0.50, (20, 150, 152)), (0.74, (72, 214, 198)),
              (1.00, (8, 74, 94))]
STEEL_METAL = [(0.00, (238, 246, 255)), (0.24, (146, 172, 206)),
               (0.52, (58, 76, 118)), (0.75, (128, 152, 192)),
               (1.00, (34, 44, 78))]


def rgb(c):
    if isinstance(c, str):
        c = c.lstrip("#")
        return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
    return tuple(int(v) for v in c[:3])


def rgba(c, a=255):
    return rgb(c) + (max(0, min(255, int(a))),)


def mix(a, b, t):
    a, b = rgb(a), rgb(b)
    t = max(0.0, min(1.0, t))
    return tuple(int(a[i] + (b[i] - a[i]) * t + 0.5) for i in range(3))


def lighten(c, t):
    return mix(c, (255, 255, 255), t)


def darken(c, t):
    return mix(c, (0, 0, 0), t)


def stop_color(stops, t):
    t = max(0.0, min(1.0, t))
    for i in range(len(stops) - 1):
        p0, c0 = stops[i]
        p1, c1 = stops[i + 1]
        if t <= p1:
            f = (t - p0) / (p1 - p0) if p1 > p0 else 0.0
            return mix(c0, c1, f)
    return rgb(stops[-1][1])


def vgrad(w, h, stops, horizontal=False):
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    n = w if horizontal else h
    for i in range(n):
        c = stop_color(stops, i / (n - 1.0) if n > 1 else 0.0)
        if horizontal:
            d.line((i, 0, i, h - 1), fill=c + (255,))
        else:
            d.line((0, i, w - 1, i), fill=c + (255,))
    return img


def rgrad(w, h, inner, outer, cx, cy, r, power=1.0):
    img = Image.new("RGBA", (w, h))
    px = img.load()
    ia = inner[3] if len(inner) > 3 else 255
    oa = outer[3] if len(outer) > 3 else 255
    ic, oc = rgb(inner), rgb(outer)
    inv = 1.0 / max(1.0, r)
    for y in range(h):
        dy = y - cy
        for x in range(w):
            t = min(1.0, (math.hypot(x - cx, dy) * inv) ** power)
            px[x, y] = (int(ic[0] + (oc[0] - ic[0]) * t + 0.5),
                        int(ic[1] + (oc[1] - ic[1]) * t + 0.5),
                        int(ic[2] + (oc[2] - ic[2]) * t + 0.5),
                        int(ia + (oa - ia) * t + 0.5))
    return img


def glow(img, box, color, alpha=140, blur=18):
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(lay).ellipse(tuple(int(v) for v in box), fill=rgba(color, alpha))
    img.alpha_composite(lay.filter(ImageFilter.GaussianBlur(blur)))


def shape_mask(size, draw_fn):
    m = Image.new("L", size, 0)
    draw_fn(ImageDraw.Draw(m))
    return m


def paint(im, mask, stops=None, outline=None, ow=2, radial=None):
    if radial is not None:
        g = rgrad(im.width, im.height, radial[0], radial[1],
                  radial[2], radial[3], radial[4],
                  radial[5] if len(radial) > 5 else 1.0)
    else:
        g = vgrad(im.width, im.height, stops or GOLD_METAL)
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0))
    lay.paste(g, (0, 0))
    im.paste(lay, (0, 0), mask)
    if outline is not None and ow > 0:
        rim = ImageChops.subtract(mask.filter(ImageFilter.MaxFilter(ow * 2 + 1)), mask)
        im.paste(rgba(outline, 255), (0, 0), rim)


def edge_outer(mask, n=3):
    return ImageChops.subtract(mask.filter(ImageFilter.MaxFilter(n * 2 + 1)), mask)


def edge_inner(mask, n=3):
    return ImageChops.subtract(mask, mask.filter(ImageFilter.MinFilter(n * 2 + 1)))


def bevel(im, mask, hi, lo, d=2, alpha_hi=180, alpha_lo=170):
    shifted = ImageChops.offset(mask, d, d)
    im.paste(rgba(hi, alpha_hi), (0, 0), ImageChops.subtract(mask, shifted))
    im.paste(rgba(lo, alpha_lo), (0, 0), ImageChops.subtract(shifted, mask))


def round_mask(size, radius):
    w, h = size
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, w - 1, h - 1), radius=radius, fill=255)
    return m


def circle_mask(w, h, cx, cy, r):
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
    return m


def star_points(cx, cy, n, outer, inner, rot=-90):
    pts = []
    for i in range(2 * n):
        r = outer if i % 2 == 0 else inner
        a = math.radians(rot + i * 180.0 / n)
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def david(d, cx, cy, r, color, width=2):
    up = [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a)))
          for a in (-90, 30, 150)]
    dn = [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a)))
          for a in (90, 210, 330)]
    d.line(up + [up[0]], fill=color, width=width, joint="curve")
    d.line(dn + [dn[0]], fill=color, width=width, joint="curve")


def diamond(d, cx, cy, r, fill):
    d.polygon([(cx, cy - r), (cx + r * 0.72, cy), (cx, cy + r),
               (cx - r * 0.72, cy)], fill=fill)


def fit_font(text, path, max_w, max_size, min_size=9):
    for size in range(max_size, min_size - 1, -2):
        f = ImageFont.truetype(os.path.join(FONTS, path), size)
        bb = f.getbbox(text)
        if bb[2] - bb[0] <= max_w:
            return f
    return ImageFont.truetype(os.path.join(FONTS, path), min_size)


def text_layer(text, font, faces, stroke=0, stroke_color=(22, 16, 52),
               extrude=0, extrude_color=(54, 30, 22), specular=0.0):
    probe = ImageDraw.Draw(Image.new("L", (1, 1)))
    bb = probe.textbbox((0, 0), text, font=font, stroke_width=stroke)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    pad = stroke + extrude + 10
    w, h = tw + 2 * pad, th + 2 * pad
    ox, oy = pad - bb[0], pad - bb[1]
    inner = shape_mask((w, h), lambda d: d.text((ox, oy), text, font=font, fill=255))
    outer = shape_mask((w, h), lambda d: d.text(
        (ox, oy), text, font=font, fill=255,
        stroke_width=stroke, stroke_fill=255 if stroke else 0))
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    shadow = ImageChops.offset(inner.filter(ImageFilter.GaussianBlur(7)), 9, 11)
    out.paste(rgba((4, 6, 24), 190), (0, 0), shadow)
    for i in range(extrude, 0, -1):
        out.paste(rgba(extrude_color, 255), (0, 0),
                  ImageChops.offset(inner, i, max(0, int(i * 0.72))))
    if stroke:
        out.paste(rgba(stroke_color, 255), (0, 0),
                  ImageChops.subtract(outer, inner))
    paint(out, inner, faces)
    bevel(out, inner, (255, 252, 222), (96, 54, 10), 2, 165, 150)
    if specular:
        band = Image.linear_gradient("L").resize((w, h))
        band = band.point(lambda v: max(0, 255 - abs(v - 105) * 5))
        band = band.rotate(24, resample=Image.Resampling.BICUBIC)
        band = ImageChops.multiply(band, inner)
        band = band.point(lambda v: int(v * specular))
        out.paste(rgba((255, 255, 240), 255), (0, 0), band)
    return out


def place(base, layer, cx, cy):
    base.alpha_composite(layer, (int(cx - layer.width / 2), int(cy - layer.height / 2)))


def save(im, name, size=None):
    if size is not None and im.size != size:
        im = im.resize(size, Image.Resampling.LANCZOS)
    im.save(os.path.join(ART, name), optimize=True)


# ---------------------------------------------------------------------------
# The running bochur: one detailed drawing, reused as silhouette or in colour.
# ---------------------------------------------------------------------------

def runner_art(S, detailed=True, gold=False):
    SS = max(2, S // 96)
    N = S * SS
    canvas = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    pad = 0.05 * S
    x0, y0 = pad * SS, pad * SS
    x1, y1 = N - pad * SS, N - pad * SS
    sx = (x1 - x0) / 200.0
    sy = (y1 - y0) / 200.0

    def P(x, y):
        return (x0 + x * sx, y0 + y * sy)

    def coat():
        return GOLD_METAL if gold else [(0, (58, 66, 128)), (0.42, (26, 32, 76)),
                                        (0.7, (38, 44, 96)), (1, (12, 16, 44))]

    def skin():
        return GOLD_METAL if gold else [(0, (255, 216, 176)), (0.5, (224, 170, 128)),
                                        (1, (172, 116, 82))]

    def fur():
        return GOLD_METAL if gold else [(0, (104, 76, 56)), (0.5, (62, 42, 32)),
                                        (1, (30, 20, 18))]

    def fill_shape(fn, stops, radial=None, outline=None, ow=2):
        m = shape_mask((N, N), fn)
        paint(canvas, m, stops, outline, max(1, int(ow * SS / 2.0)), radial)

    def limb(points, width, stops):
        def fn(d):
            pts = [P(*p) for p in points]
            d.line(pts, fill=255, width=int(width * sx), joint="curve")
            for px, py in pts:
                r = width * sx / 2
                d.ellipse((px - r, py - r, px + r, py + r), fill=255)
        fill_shape(fn, stops, outline=(38, 24, 22) if not gold else GOLD_DARK, ow=2)

    d = ImageDraw.Draw(canvas, "RGBA")
    dash = rgba((255, 214, 120), 130) if gold else rgba((120, 210, 224), 120)
    for k, yy in enumerate((70, 84, 98)):
        d.line([P(-4, yy), P(16 + k * 4, yy)], fill=dash, width=max(1, int(2 * SS)))
    d = ImageDraw.Draw(canvas)

    limb([(84, 110), (64, 136), (40, 130)], 15, coat())
    fill_shape(lambda q: q.polygon([P(38, 123), P(56, 130), P(48, 146), P(26, 140)],
                                   fill=255),
               GOLD_METAL if gold else STEEL_METAL, outline=(14, 16, 36), ow=2)
    limb([(99, 110), (124, 138), (149, 128)], 16, coat())
    fill_shape(lambda q: q.polygon([P(143, 121), P(164, 126), P(160, 140), P(137, 137)],
                                   fill=255),
               GOLD_METAL if gold else STEEL_METAL, outline=(14, 16, 36), ow=2)

    limb([(78, 73), (53, 87), (63, 106)], 13, coat())
    fill_shape(lambda q: q.ellipse((P(63, 106)[0] - 8 * sx, P(63, 106)[1] - 8 * sy,
                                    P(63, 106)[0] + 8 * sx, P(63, 106)[1] + 8 * sy),
                                   fill=255),
               skin(), outline=(96, 58, 44) if not gold else GOLD_DARK, ow=2)

    fill_shape(lambda q: q.polygon([P(80, 62), P(108, 61), P(117, 95),
                                    P(107, 116), P(76, 114), P(69, 92)], fill=255),
               coat(), outline=(14, 16, 40) if not gold else GOLD_DARK, ow=3)
    limb([(108, 72), (134, 85), (150, 64)], 13, coat())
    fill_shape(lambda q: q.ellipse((P(151, 61)[0] - 8 * sx, P(151, 61)[1] - 8 * sy,
                                    P(151, 61)[0] + 8 * sx, P(151, 61)[1] + 8 * sy),
                                   fill=255),
               skin(), outline=(96, 58, 44) if not gold else GOLD_DARK, ow=2)

    fill_shape(lambda q: q.polygon([P(83, 61), P(96, 73), P(89, 91), P(74, 69)],
                                   fill=255),
               [(0, CREAM), (1, (198, 190, 166))])
    fill_shape(lambda q: q.polygon([P(106, 61), P(94, 73), P(103, 91), P(113, 68)],
                                   fill=255),
               [(0, (248, 244, 228)), (1, (176, 168, 146))])
    d = ImageDraw.Draw(canvas, "RGBA")
    for ax, ay, bx, by in ((86, 88, 86, 119), (102, 88, 104, 119)):
        d.line([P(ax, ay), P(bx, by)], fill=rgba(CREAM, 245), width=max(2, int(3 * sx)))
        for ky in (99, 107, 116):
            d.ellipse((P(ax - 2, ky)[0], P(ax - 2, ky)[1],
                       P(ax + 2, ky + 3)[0], P(ax + 2, ky + 3)[1]),
                      fill=rgba((255, 252, 230), 255))

    fill_shape(lambda q: q.rectangle((P(91, 55)[0], P(91, 55)[1],
                                      P(103, 70)[0], P(103, 70)[1]), fill=255), skin())
    fill_shape(lambda q: q.ellipse((P(78, 25)[0], P(78, 25)[1],
                                    P(114, 63)[0], P(114, 63)[1]), fill=255),
               skin(), outline=(104, 62, 44) if not gold else GOLD_DARK, ow=2,
               radial=(lighten((236, 186, 146), 0.24) if not gold else GOLD_LIGHT,
                       (170, 112, 80) if not gold else GOLD_DEEP,
                       P(88, 38)[0], P(38, 38)[1], 34 * sx))
    d = ImageDraw.Draw(canvas)
    d.ellipse((P(76, 40)[0], P(40, 40)[1], P(83, 51)[0], P(51, 51)[1]),
              fill=rgba(mix((224, 170, 128), (150, 96, 70), 0.3) if not gold else GOLD, 255))
    d.ellipse((P(110, 40)[0], P(40, 40)[1], P(117, 51)[0], P(51, 51)[1]),
              fill=rgba((214, 158, 118) if not gold else GOLD_DEEP, 255))
    fill_shape(lambda q: q.pieslice((P(81, 44)[0], P(44, 44)[1],
                                     P(111, 72)[0], P(72, 72)[1]), 0, 180, fill=255), fur())
    limb([(79, 35), (75, 53), (80, 62)], 6, fur())
    limb([(113, 35), (117, 53), (112, 62)], 6, fur())
    fill_shape(lambda q: q.pieslice((P(78, 17)[0], P(17, 17)[1],
                                     P(114, 45)[0], P(45, 45)[1]), 180, 360, fill=255),
               TEAL_METAL if not gold else GOLD_METAL,
               outline=(6, 52, 60) if not gold else GOLD_DARK, ow=2)
    d = ImageDraw.Draw(canvas, "RGBA")
    d.line([P(78, 43), P(114, 43)], fill=rgba(GOLD, 240), width=max(2, int(3 * sx)))
    if detailed and not gold:
        d.ellipse((P(86, 39)[0], P(39, 39)[1], P(90, 43)[0], P(43, 43)[1]),
                  fill=rgba(GOLD_LIGHT, 220))
        d.ellipse((P(102, 39)[0], P(39, 39)[1], P(106, 43)[0], P(43, 43)[1]),
                  fill=rgba(GOLD_LIGHT, 220))
        for ex in (90, 103):
            d.ellipse((P(ex - 2, 41)[0], P(41, 41)[1], P(ex + 2, 45)[0], P(45, 45)[1]),
                      fill=(36, 28, 30, 255))
            d.ellipse((P(ex - 1, 41)[0], P(41, 41)[1], P(ex, 42)[0], P(42, 42)[1]),
                      fill=(255, 255, 255, 240))
            d.arc((P(ex - 4, 36)[0], P(36, 36)[1], P(ex + 4, 41)[0], P(41, 41)[1]),
                  195, 345, fill=(60, 36, 30, 255), width=max(1, int(sx)))
        d.arc((P(94, 48)[0], P(48, 48)[1], P(104, 55)[0], P(55, 55)[1]),
              10, 160, fill=(120, 52, 48, 255), width=max(1, int(sx)))
        d.line([P(97, 47), P(95, 53), P(100, 54)],
               fill=rgba((168, 108, 80), 255), width=max(1, int(sx)))

    alpha = canvas.getchannel("A")
    rim = edge_outer(alpha.filter(ImageFilter.MaxFilter(3)), 1)
    canvas.paste(rgba((18, 16, 44), 210), (0, 0), rim)
    hi = ImageChops.subtract(alpha, ImageChops.offset(alpha, int(2 * SS), int(2 * SS)))
    canvas.paste(rgba((255, 246, 198), 110), (0, 0), hi)
    return canvas.resize((S, S), Image.Resampling.LANCZOS)


def runner_silhouette(S):
    src = runner_art(max(256, S), detailed=True, gold=False)
    a = src.getchannel("A")
    lum = src.convert("L").point(lambda v: int(105 + v * 0.42))
    lum_rgb = Image.merge("RGB", (lum, lum, lum))
    tinted = ImageChops.multiply(vgrad(src.width, src.height, GOLD_METAL).convert("RGB"),
                                 lum_rgb)
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    out.paste(tinted.convert("RGBA"), (0, 0), a)
    out.paste(rgba(GOLD_DARK, 255), (0, 0), edge_outer(a.filter(ImageFilter.MaxFilter(3)), 1))
    band = Image.linear_gradient("L").resize(src.size).rotate(28)
    band = ImageChops.multiply(band.point(lambda v: max(0, 255 - abs(v - 105) * 7)), a)
    out.paste(rgba((255, 255, 232), 255), (0, 0), band.point(lambda v: int(v * 0.42)))
    return out.resize((S, S), Image.Resampling.LANCZOS)


# ---------------------------------------------------------------------------
# Logo and its animation glow
# ---------------------------------------------------------------------------

def logo_art():
    W, H = 1024, 512
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    glow(img, (110, 70, 420, 400), (44, 90, 190), 90, 60)
    glow(img, (520, 60, 1000, 440), (196, 128, 32), 70, 70)
    d = ImageDraw.Draw(img, "RGBA")
    david(d, 208, 258, 214, rgba(GOLD, 30), 9)
    david(d, 208, 258, 170, rgba(GOLD_LIGHT, 24), 3)
    for x, y, r in ((36, 120, 5), (44, 404, 4), (470, 92, 5), (486, 418, 4),
                    (1000, 250, 5), (958, 66, 4), (956, 452, 4)):
        diamond(d, x, y, r, rgba(GOLD, 170))
    d.arc((482, 36, 1004, 470), 280, 80, fill=rgba(GOLD, 46), width=3)
    d.arc((506, 56, 980, 450), 282, 78, fill=rgba(GOLD_LIGHT, 25), width=2)

    runner = runner_silhouette(224)
    glow(img, (92, 160, 342, 414), (255, 198, 70), 150, 26)
    img.alpha_composite(runner, (86, 142))

    f1 = fit_font("BACHUR", "DejaVuSerif-Bold.ttf", 690, 122)
    f2 = fit_font("RUN", "DejaVuSans-Bold.ttf", 560, 168)
    t1 = text_layer("BACHUR", f1, GOLD_METAL, stroke=6,
                    stroke_color=(28, 20, 62), extrude=10,
                    extrude_color=(86, 48, 20), specular=0.5)
    t2 = text_layer("RUN", f2, [(0, (255, 252, 216)), (0.28, (255, 212, 96)),
                                (0.53, (200, 138, 34)), (0.72, (255, 244, 176)),
                                (1, (150, 92, 18))],
                    stroke=7, stroke_color=(22, 34, 74), extrude=12,
                    extrude_color=(12, 38, 76), specular=0.58)
    place(img, t1, 700, 172)
    place(img, t2, 700, 338)

    d = ImageDraw.Draw(img, "RGBA")
    d.line([(420, 258), (968, 258)], fill=rgba(GOLD, 180), width=3)
    d.line([(436, 264), (952, 264)], fill=rgba((40, 30, 70), 150), width=2)
    diamond(d, 420, 258, 8, rgba(GOLD_LIGHT, 240))
    diamond(d, 968, 258, 8, rgba(GOLD_LIGHT, 240))
    david(d, 694, 258, 13, rgba(GOLD, 235), 3)
    for cx in (462, 926):
        d.arc((cx - 16, 244, cx + 16, 272), 200, 340,
              fill=rgba(GOLD_LIGHT, 160), width=2)
    return img


def make_logo():
    img = logo_art()
    save(img, "logo.png")
    a = img.getchannel("A").filter(ImageFilter.GaussianBlur(30))
    a = a.point(lambda v: int(v * 0.82))
    glowimg = Image.new("RGBA", img.size, (255, 206, 104, 0))
    glowimg.putalpha(a)
    save(glowimg, "splash_logo_glow.png")


# ---------------------------------------------------------------------------
# Splash background
# ---------------------------------------------------------------------------

def skyline_row(img, rng, base_y, color, win, hmin, hmax, step,
                window_chance=0.24, detail=True, max_x=None):
    W = img.width
    max_x = max_x or W + 20
    d = ImageDraw.Draw(img, "RGBA")
    x = -14
    while x < max_x:
        bw = rng.randint(step[0], step[1])
        bh = rng.randint(hmin, hmax)
        top = base_y - bh
        c = rgba(color, 255) if len(color) == 3 else tuple(color)
        d.rectangle((x, top, x + bw, base_y + 8), fill=c)
        if detail:
            r = rng.random()
            if r < 0.18:
                d.rectangle((x + bw // 5, top - rng.randint(8, 18),
                             x + 4 * bw // 5, top), fill=c)
            elif r < 0.36:
                d.polygon([(x - 3, top), (x + bw // 2, top - bw // 2),
                           (x + bw + 3, top)], fill=c)
            elif r < 0.47:
                d.line((x + bw // 2, top, x + bw // 2, top - 22),
                       fill=c, width=3)
                diamond(d, x + bw // 2, top - 25, 4, c)
            elif r < 0.55:
                d.rectangle((x + 4, top - 7, x + bw - 4, top), fill=c)
                for k in range(x + 6, x + bw - 5, 11):
                    d.rectangle((k, top - 11, k + 5, top - 7), fill=c)
            if rng.random() < 0.2:
                d.rectangle((x + bw - 10, top + 3, x + bw - 4, top + 12),
                            fill=darken(rgb(color), 0.35) + (255,))
            wy = top + 12
            while wy < base_y - 8:
                wx = x + 7
                while wx < x + bw - 8:
                    if rng.random() < window_chance:
                        lit = rgba(win, rng.randint(120, 235)) if len(win) == 3 else tuple(win)
                        d.rectangle((wx, wy, wx + 5, wy + 8), fill=lit)
                        d.rectangle((wx + 1, wy + 1, wx + 2, wy + 3),
                                    fill=rgba(lighten(rgb(win), 0.5), 150))
                    wx += 13
                wy += 17
        x += bw + rng.randint(1, 5)


def make_splash():
    W, H = 480, 854
    img = vgrad(W, H, [(0.00, "#050826"), (0.22, "#101546"), (0.44, "#2A2568"),
                       (0.62, "#6C3A72"), (0.79, "#C46A50"), (0.92, "#F0AC60"),
                       (1.00, "#F7D08A")])
    d = ImageDraw.Draw(img, "RGBA")
    rng = random.Random(57701)

    for _ in range(210):
        sx, sy = rng.randint(4, W - 4), rng.randint(4, int(H * 0.6))
        r = rng.choice((1, 1, 1, 1, 2))
        a = rng.randint(60, 210)
        d.ellipse((sx - r, sy - r, sx + r, sy + r), fill=(255, 250, 225, a))
    for _ in range(14):
        sx, sy = rng.randint(18, W - 18), rng.randint(18, int(H * 0.48))
        r = rng.choice((5, 7, 9))
        d.line((sx - r, sy, sx + r, sy), fill=(255, 250, 228, 130), width=1)
        d.line((sx, sy - r, sx, sy + r), fill=(255, 250, 228, 130), width=1)
        d.ellipse((sx - 2, sy - 2, sx + 2, sy + 2), fill=(255, 255, 240, 220))

    glow(img, (316, 42, 456, 182), (255, 238, 196), 150, 46)
    d = ImageDraw.Draw(img, "RGBA")
    d.ellipse((368, 92, 416, 140), fill=(255, 249, 222, 240))
    d.ellipse((377, 86, 423, 134), fill=(25, 26, 70, 255))
    glow(img, (120, 470, 360, 700), (244, 158, 96), 130, 80)
    glow(img, (-90, 620, 220, 900), (42, 70, 128), 110, 70)

    d = ImageDraw.Draw(img, "RGBA")
    for gx in range(-40, W + 40, 94):
        for gy in range(30, 540, 92):
            xx = gx + (40 if (gy // 92) % 2 else 0)
            david(d, xx, gy, 16, (255, 232, 190, 2), 1)
    for gy in range(30, 540, 92):
        d.line((0, gy, W, gy), fill=(255, 232, 190, 2), width=1)

    for _ in range(26):
        bx, by = rng.randint(0, W), rng.randint(360, 830)
        br = rng.randint(6, 24)
        col = rng.choice(((255, 206, 138, 22), (156, 190, 255, 16),
                          (255, 164, 138, 18)))
        glow(img, (bx - br, by - br, bx + br, by + br), col, 90, br * 0.8)

    skyline_row(img, rng, 686, (38, 34, 82, 215), (255, 206, 130),
                46, 112, (34, 62), 0.18)
    d = ImageDraw.Draw(img, "RGBA")
    bx, by = 312, 688
    d.rectangle((bx - 44, by - 86, bx + 44, by + 12), fill=(20, 20, 62, 255))
    d.rectangle((bx - 50, by - 92, bx + 50, by - 86), fill=(32, 30, 76, 255))
    d.polygon([(bx - 52, by - 92), (bx, by - 130), (bx + 52, by - 92)],
              fill=(22, 20, 66, 255))
    d.ellipse((bx - 21, by - 124, bx + 21, by - 88), fill=(42, 38, 92, 255))
    d.ellipse((bx - 17, by - 122, bx + 17, by - 92), fill=(24, 20, 66, 255))
    d.line((bx, by - 130, bx, by - 144), fill=(18, 16, 54, 255), width=4)
    david(d, bx, by - 151, 9, (255, 204, 96, 245), 2)
    for wx in range(bx - 30, bx + 31, 16):
        d.arc((wx - 6, by - 74, wx + 6, by - 52), 180, 360,
              fill=(255, 204, 122, 165), width=2)
    d.rectangle((bx - 9, by - 26, bx + 9, by + 12), fill=(12, 12, 44, 255))

    skyline_row(img, rng, 760, (18, 20, 58, 255), (255, 186, 96),
                60, 140, (40, 76), 0.2)
    d = ImageDraw.Draw(img, "RGBA")
    for tx in (74, 140, 418):
        d.rectangle((tx - 3, 742, tx + 3, 816), fill=(10, 12, 38, 255))
        d.ellipse((tx - 15, 724 - (tx % 7), tx + 15, 756 - (tx % 7)),
                  fill=(12, 20, 46, 255))
        d.ellipse((tx - 9, 730 - (tx % 5), tx + 11, 752 - (tx % 5)),
                  fill=(18, 30, 56, 255))
    d.polygon([(0, 764), (70, 742), (150, 766), (240, 744), (340, 770),
               (420, 746), (480, 768), (480, 854), (0, 854)],
              fill=(7, 9, 32, 255))
    for _ in range(60):
        gx, gy = rng.randint(0, W), rng.randint(788, H)
        gr = rng.randint(2, 7)
        d.ellipse((gx - gr, gy - gr // 2, gx + gr, gy + gr // 2),
                  fill=(14, 24, 44, 230))

    vign = Image.new("L", (W, H), 0)
    vd = ImageDraw.Draw(vign)
    vd.ellipse((-120, -90, W + 120, H + 60), fill=255)
    vign = vign.filter(ImageFilter.GaussianBlur(70))
    dark = Image.new("RGBA", (W, H), (2, 4, 22, 255))
    dark.putalpha(ImageChops.invert(vign).point(lambda v: int(v * 0.55)))
    img.alpha_composite(dark)
    img.putalpha(255)
    save(img, "splash_bg.png")


# ---------------------------------------------------------------------------
# App icons, including adaptive Android icons
# ---------------------------------------------------------------------------

def icon_base(S):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    img.paste(rgrad(S, S, (52, 100, 214, 255), (6, 14, 56, 255),
                    S * 0.42, S * 0.32, S * 0.95, 0.82))
    d = ImageDraw.Draw(img, "RGBA")
    for cx, cy, r in ((S * 0.5, S * 0.5, S * 0.37), (S * 0.18, S * 0.8, S * 0.2),
                      (S * 0.84, S * 0.18, S * 0.16)):
        david(d, cx, cy, r, (255, 208, 104, 18), max(1, int(S * 0.006)))
    for a in range(0, 360, 45):
        ra = math.radians(a)
        cx = S / 2 + S * 0.42 * math.cos(ra)
        cy = S / 2 + S * 0.42 * math.sin(ra)
        diamond(d, cx, cy, S * 0.008, (255, 220, 130, 120))
    glow(img, (S * 0.12, S * 0.08, S * 0.88, S * 0.84), (72, 128, 240), 90, S * 0.08)
    return img


def icon_art(S, scale=1.0):
    img = icon_base(S)
    cx, cy = S / 2, S / 2
    R = S * 0.41 * scale
    badge = shape_mask((S, S), lambda d: d.ellipse(
        (cx - R, cy - R, cx + R, cy + R), fill=255))
    glow(img, (cx - R, cy - R, cx + R, cy + R), (0, 0, 20), 190, S * 0.012)
    paint(img, badge, [(0, (44, 88, 182)), (0.45, (18, 42, 112)),
                       (1, (8, 16, 56))], outline=GOLD_DARK, ow=max(2, int(S * 0.014)))
    bevel(img, badge, (255, 246, 196), (4, 8, 30), max(1, int(S * 0.008)), 190, 190)
    d = ImageDraw.Draw(img, "RGBA")
    d.ellipse((cx - R + S * 0.018, cy - R + S * 0.018,
               cx + R - S * 0.018, cy + R - S * 0.018),
              outline=(255, 216, 128, 210), width=max(1, int(S * 0.008)))

    runner = runner_silhouette(int(S * 0.46 * scale))
    img.alpha_composite(runner, (int(cx - runner.width / 2),
                                 int(cy - S * 0.35 * scale)))
    font = fit_font("BR", "DejaVuSans-Bold.ttf", int(S * 0.48 * scale), int(S * 0.38))
    t = text_layer("BR", font, GOLD_METAL, stroke=max(1, int(S * 0.012)),
                   stroke_color=(14, 16, 54), extrude=max(1, int(S * 0.018)),
                   extrude_color=(14, 24, 70), specular=0.55)
    place(img, t, cx, cy + S * 0.235 * scale)
    return img


def make_icons():
    master = icon_art(512)
    for size in (48, 72, 96, 144, 192, 512):
        save(master, "icon_%d.png" % size, (size, size))
    save(icon_art(512, scale=0.82), "legacy_icon_512.png")

    fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    art = icon_art(432, scale=0.60)
    fg.alpha_composite(art)
    safe = circle_mask(432, 432, 216, 216, 140)
    a = ImageChops.multiply(fg.getchannel("A"), safe)
    fg.putalpha(a)
    save(fg, "adaptive_foreground_432.png")

    bg = rgrad(432, 432, (38, 84, 186, 255), (5, 12, 50, 255), 216, 172, 330, 0.85)
    d = ImageDraw.Draw(bg, "RGBA")
    for cx, cy, r in ((216, 216, 152), (70, 350, 80), (360, 70, 74)):
        david(d, cx, cy, r, (255, 206, 104, 8), 2)
    for a in range(0, 360, 30):
        ra = math.radians(a)
        diamond(d, 216 + 176 * math.cos(ra), 216 + 176 * math.sin(ra),
                3, (255, 218, 132, 45))
    glow(bg, (156, 120, 276, 240), (96, 146, 244), 120, 90)
    d = ImageDraw.Draw(bg, "RGBA")
    d.ellipse((6, 6, 426, 426), outline=(255, 206, 112, 170), width=3)
    d.ellipse((14, 14, 418, 418), outline=(255, 236, 180, 55), width=2)
    bg.putalpha(255)
    save(bg, "adaptive_background_432.png")


# ---------------------------------------------------------------------------
# UI chrome: glossy beveled panels and three button states
# ---------------------------------------------------------------------------

def make_panel(name, light=False):
    SS = 3
    N = 96 * SS
    img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    mask = round_mask((N, N), 23 * SS)
    shadow = ImageChops.offset(mask.filter(ImageFilter.GaussianBlur(5 * SS)), 2 * SS, 4 * SS)
    img.paste(rgba((2, 4, 18), 175), (0, 0), shadow)
    top = (58, 74, 122) if light else (34, 48, 92)
    bot = (26, 36, 74) if light else (10, 16, 42)
    paint(img, mask, [(0, lighten(top, 0.14)), (0.42, top),
                      (0.62, mix(top, bot, 0.6)), (1, bot)])
    shine = Image.new("L", (N, N), 0)
    ImageDraw.Draw(shine).ellipse((-N // 3, -N // 2, N + N // 3, N // 2), fill=90)
    img.paste(rgba((255, 252, 224), 255), (0, 0),
              ImageChops.multiply(shine, mask))
    bevel(img, mask, (255, 242, 188), (4, 8, 28), 3 * SS, 120, 170)
    d = ImageDraw.Draw(img, "RGBA")
    d.rounded_rectangle((3 * SS, 3 * SS, N - 3 * SS - 1, N - 3 * SS - 1),
                        radius=21 * SS, outline=(120, 78, 20, 255), width=4 * SS)
    d.rounded_rectangle((7 * SS, 7 * SS, N - 7 * SS - 1, N - 7 * SS - 1),
                        radius=17 * SS, outline=(255, 220, 130, 200), width=SS)
    d.rounded_rectangle((11 * SS, 9 * SS, N - 11 * SS, 24 * SS),
                        radius=7 * SS, fill=(255, 255, 255, 42))
    d.rounded_rectangle((11 * SS, N - 19 * SS, N - 11 * SS, N - 10 * SS),
                        radius=6 * SS, fill=(0, 0, 12, 45))
    for gx in range(24 * SS, N - 16 * SS, 22 * SS):
        diamond(d, gx, 50 * SS, 4 * SS, (255, 220, 140, 26))
        diamond(d, gx, 70 * SS, 3 * SS, (255, 232, 176, 18))
    for rx, ry in ((13 * SS, 13 * SS), (N - 13 * SS, 13 * SS),
                   (13 * SS, N - 13 * SS), (N - 13 * SS, N - 13 * SS)):
        d.ellipse((rx - 2 * SS, ry - 2 * SS, rx + 2 * SS, ry + 2 * SS),
                  fill=(255, 214, 118, 230))
        d.ellipse((rx - SS, ry - 2 * SS, rx, ry - SS), fill=(255, 250, 216, 220))
    img.putalpha(ImageChops.multiply(img.getchannel("A"),
                                     mask.point(lambda v: int(v * (0.90 if light else 0.82)))))
    save(img, name, (96, 96))


def make_button(name, kind):
    SS = 3
    W, H = 96 * SS, 48 * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    mask = round_mask((W, H), 14 * SS)
    shadow = ImageChops.offset(mask.filter(ImageFilter.GaussianBlur(4 * SS)), 2 * SS, 4 * SS)
    img.paste(rgba((2, 4, 16), 170), (0, 0), shadow)
    if kind == "gold":
        stops = [(0, (255, 250, 206)), (0.20, GOLD), (0.46, (198, 140, 42)),
                 (0.52, (255, 238, 158)), (0.74, GOLD), (1, (152, 96, 18))]
        rim, inner, hi = GOLD_DARK, (255, 252, 216), (255, 255, 234)
    elif kind == "pressed":
        stops = [(0, (10, 20, 60)), (0.3, (18, 34, 88)),
                 (0.7, (24, 46, 104)), (1, (8, 16, 50))]
        rim, inner, hi = (5, 10, 32), (112, 84, 32), (172, 186, 224)
    else:
        stops = [(0, (110, 156, 244)), (0.18, BLUE_LIGHT), (0.46, (34, 70, 166)),
                 (0.52, (58, 102, 206)), (0.78, (26, 52, 134)), (1, (12, 26, 76))]
        rim, inner, hi = (10, 18, 58), (255, 220, 128), (255, 252, 226)
    paint(img, mask, stops)
    bevel(img, mask, hi, (4, 8, 28), 2 * SS, 180, 175)
    d = ImageDraw.Draw(img, "RGBA")
    d.rounded_rectangle((2 * SS, 2 * SS, W - 2 * SS - 1, H - 2 * SS - 1),
                        radius=13 * SS, outline=rgba(rim, 255), width=4 * SS)
    d.rounded_rectangle((6 * SS, 6 * SS, W - 6 * SS - 1, H - 6 * SS - 1),
                        radius=10 * SS, outline=rgba(inner, 215), width=SS)
    if kind == "pressed":
        d.rounded_rectangle((8 * SS, 6 * SS, W - 8 * SS, 17 * SS),
                            radius=5 * SS, fill=(0, 0, 12, 95))
        d.rounded_rectangle((9 * SS, H - 13 * SS, W - 9 * SS, H - 8 * SS),
                            radius=3 * SS, fill=rgba(hi, 70))
        d.line((12 * SS, 8 * SS, W - 12 * SS, 8 * SS),
               fill=(0, 0, 16, 130), width=SS)
    else:
        d.rounded_rectangle((8 * SS, 6 * SS, W - 8 * SS, 20 * SS),
                            radius=7 * SS, fill=rgba(hi, 78 if kind == "gold" else 100))
        d.rounded_rectangle((10 * SS, 7 * SS, W - 14 * SS, 11 * SS),
                            radius=2 * SS, fill=(255, 255, 255, 130))
        d.arc((8 * SS, 7 * SS, W - 8 * SS, H - 7 * SS), 20, 160,
              fill=rgba(hi, 80), width=SS)
    save(img, name, (96, 48))


# ---------------------------------------------------------------------------
# Pickup / power-up icons at 64 px, designed to stay legible at 32 px
# ---------------------------------------------------------------------------

class SmallIcon:
    SS = 3

    def __init__(self):
        self.N = 64 * self.SS
        self.img = Image.new("RGBA", (self.N, self.N), (0, 0, 0, 0))
        self.S = self.N / 64.0

    def P(self, pts):
        return [(x * self.S, y * self.S) for x, y in pts]

    def mask(self, fn):
        return shape_mask((self.N, self.N),
                          lambda d: fn(d, self.P))

    def fill(self, mask, stops, outline=None, ow=2, radial=None):
        paint(self.img, mask, stops, outline, max(1, int(ow * self.S / 2)), radial)

    def draw(self):
        return ImageDraw.Draw(self.img, "RGBA")

    def shadow(self, mask, blur=4, dy=3):
        sh = ImageChops.offset(mask.filter(ImageFilter.GaussianBlur(blur * self.S)),
                               0, int(dy * self.S))
        self.img.paste(rgba((2, 4, 18), 165), (0, 0), sh)

    def glint(self, pts, alpha=120):
        self.draw().polygon(self.P(pts), fill=(255, 255, 240, alpha))

    def save(self, name):
        save(self.img, name, (64, 64))


def make_coin():
    s = SmallIcon()
    m = s.mask(lambda d, P: d.ellipse(P([(5, 7), (59, 61)]), fill=255))
    s.shadow(m)
    s.fill(m, GOLD_METAL, GOLD_DARK, 3)
    d = s.draw()
    d.ellipse(s.P([(7, 7), (57, 57)]), outline=(255, 246, 186, 220),
              width=max(1, int(1.5 * s.S)))
    d.ellipse(s.P([(11, 11), (53, 53)]), outline=(128, 78, 16, 235),
              width=int(2 * s.S))
    inner = s.mask(lambda q, P: q.ellipse(P([(14, 14), (50, 50)]), fill=255))
    paint(s.img, inner, [(0, (255, 240, 160)), (0.5, (236, 180, 62)),
                         (1, (166, 106, 20))])
    d = s.draw()
    david(d, 32 * s.S, 33 * s.S, 13 * s.S, (116, 72, 12, 245), int(2.6 * s.S))
    s.glint([(17, 19), (36, 11), (29, 20), (18, 28)], 150)
    d.arc(s.P([(16, 14), (48, 48)]), 195, 285, fill=(255, 255, 225, 170),
          width=int(2 * s.S))
    s.save("coin.png")


def make_gem():
    s = SmallIcon()
    pts = [(32, 6), (55, 22), (32, 59), (9, 22)]
    m = s.mask(lambda d, P: d.polygon(P(pts), fill=255))
    s.shadow(m, 5, 4)
    s.fill(m, [(0, (128, 248, 232)), (0.5, (18, 148, 164)), (1, (6, 62, 92))],
           (6, 48, 74), 3)
    d = s.draw()
    d.polygon(s.P([(32, 6), (55, 22), (32, 23)]), fill=(164, 252, 240, 255))
    d.polygon(s.P([(32, 6), (9, 22), (32, 23)]), fill=(86, 216, 214, 255))
    d.polygon(s.P([(9, 22), (32, 23), (32, 59)]), fill=(16, 128, 148, 255))
    d.polygon(s.P([(55, 22), (32, 23), (32, 59)]), fill=(38, 190, 186, 255))
    d.polygon(s.P([(32, 9), (43, 21), (32, 25), (21, 21)]), fill=(208, 255, 248, 130))
    d.line(s.P([(32, 6), (32, 59)]), fill=(220, 255, 250, 150), width=int(s.S))
    d.line(s.P([(9, 22), (55, 22)]), fill=(220, 255, 250, 150), width=int(s.S))
    d.line(s.P(pts + [pts[0]]), fill=(226, 255, 252, 245), width=int(2 * s.S), joint="curve")
    s.glint([(18, 13), (29, 8), (23, 18)], 220)
    d.ellipse(s.P([(47, 9), (51, 13)]), fill=(255, 255, 255, 220))
    s.save("gem.png")


def make_record():
    s = SmallIcon()
    m = s.mask(lambda d, P: d.ellipse(P([(4, 6), (60, 62)]), fill=255))
    s.shadow(m)
    s.fill(m, [(0, (68, 70, 92)), (0.5, (18, 20, 34)), (1, (4, 6, 14))],
           (6, 6, 16), 2)
    d = s.draw()
    for r in (26, 22, 18):
        d.ellipse(s.P([(32 - r, 32 - r), (32 + r, 32 + r)]),
                  outline=(112, 116, 142, 110), width=1)
    label = s.mask(lambda q, P: q.ellipse(P([(18, 18), (46, 46)]), fill=255))
    s.fill(label, [(0, (255, 240, 160)), (0.5, GOLD), (1, GOLD_DEEP)], GOLD_DARK, 2)
    d = s.draw()
    david(d, 32 * s.S, 32 * s.S, 8 * s.S, (104, 64, 12, 255), int(2 * s.S))
    d.ellipse(s.P([(29, 29), (35, 35)]), fill=(16, 16, 28, 255))
    d.arc(s.P([(10, 10), (54, 54)]), 188, 282, fill=(255, 255, 255, 105),
          width=int(2.5 * s.S))
    s.save("record.png")


def make_star():
    s = SmallIcon()
    pts = star_points(32, 34, 5, 29, 12)
    m = s.mask(lambda d, P: d.polygon(P(pts), fill=255))
    s.shadow(m)
    s.fill(m, [(0, (255, 252, 214)), (0.28, GOLD), (0.6, GOLD_DEEP), (1, (110, 68, 12))],
           GOLD_DARK, 3)
    d = s.draw()
    inner = star_points(32, 31, 5, 22, 9)
    d.line(s.P(inner + [inner[0]]), fill=(255, 250, 210, 220),
           width=int(1.6 * s.S), joint="curve")
    d.polygon(s.P(star_points(32, 30, 5, 12, 5)), fill=(255, 255, 232, 150))
    s.glint([(22, 16), (33, 10), (26, 20)], 190)
    for x1, y1, x2, y2 in ((32, 2, 32, 9), (4, 22, 11, 26), (60, 22, 53, 26)):
        d.line(s.P([(x1, y1), (x2, y2)]), fill=(255, 240, 168, 190), width=int(1.4 * s.S))
    s.save("star.png")


def make_trophy():
    s = SmallIcon()
    m = s.mask(lambda d, P: d.ellipse(P([(3, 5), (61, 62)]), fill=255))
    s.shadow(m, 5, 4)
    d = s.draw()
    d.arc(s.P([(13, 8), (45, 40)]), 90, 270, fill=GOLD_DEEP + (255,), width=int(6 * s.S))
    d.arc(s.P([(21, 8), (43, 38)]), 90, 270, fill=GOLD + (255,), width=int(2.5 * s.S))
    d.arc(s.P([(19, 8), (51, 40)]), 270, 90, fill=GOLD_DEEP + (255,), width=int(6 * s.S))
    d.arc(s.P([(25, 8), (47, 38)]), 270, 90, fill=GOLD + (255,), width=int(2.5 * s.S))
    bowl = [(13, 10), (51, 10), (46, 33), (37, 44), (27, 44), (18, 33)]
    bm = s.mask(lambda q, P: q.polygon(P(bowl), fill=255))
    s.fill(bm, GOLD_METAL, GOLD_DARK, 3)
    d = s.draw()
    d.ellipse(s.P([(13, 8), (51, 17)]), fill=(255, 244, 186, 255))
    d.ellipse(s.P([(18, 10), (46, 15)]), fill=(186, 126, 30, 230))
    david(d, 32 * s.S, 27 * s.S, 9 * s.S, (112, 70, 12, 245), int(2.2 * s.S))
    d.rounded_rectangle(s.P([(29, 42), (35, 52)]), fill=GOLD_DEEP + (255,))
    d.rounded_rectangle(s.P([(18, 50), (46, 58)]), radius=3 * s.S, fill=GOLD_DARK + (255,))
    d.rounded_rectangle(s.P([(20, 51), (44, 56)]), radius=2 * s.S, fill=GOLD + (255,))
    d.line(s.P([(21, 18), (25, 32)]), fill=(255, 255, 230, 170), width=int(2.5 * s.S))
    s.save("trophy.png")


def make_lock():
    s = SmallIcon()
    m = s.mask(lambda d, P: d.ellipse(P([(3, 4), (61, 62)]), fill=255))
    s.shadow(m, 5, 4)
    d = s.draw()
    d.arc(s.P([(16, 5), (48, 42)]), 180, 360, fill=GOLD_DARK + (255,), width=int(10 * s.S))
    d.arc(s.P([(19, 9), (45, 39)]), 180, 360, fill=GOLD_LIGHT + (255,), width=int(4 * s.S))
    body = s.mask(lambda q, P: q.rounded_rectangle(P([(10, 25), (54, 58)]),
                                                   radius=8 * s.S, fill=255))
    s.fill(body, GOLD_METAL, GOLD_DARK, 3)
    d = s.draw()
    d.rounded_rectangle(s.P([(14, 29), (50, 54)]), radius=6 * s.S,
                        outline=(255, 248, 204, 200), width=int(1.4 * s.S))
    d.ellipse(s.P([(27, 35), (37, 45)]), fill=GOLD_DARK + (255,))
    d.polygon(s.P([(30, 41), (34, 41), (36, 51), (28, 51)]), fill=GOLD_DARK + (255,))
    d.ellipse(s.P([(30, 37), (33, 40)]), fill=(255, 244, 194, 180))
    s.glint([(17, 30), (29, 30), (21, 34)], 150)
    s.save("lock.png")


def make_heart():
    s = SmallIcon()
    shape = [(32, 58), (9, 35), (7, 25), (11, 15), (20, 12), (32, 19),
             (44, 12), (53, 15), (57, 25), (55, 35)]
    m = s.mask(lambda d, P: d.polygon(P(shape), fill=255))
    for cx, cy in ((20, 25), (44, 25)):
        m = ImageChops.lighter(m, s.mask(
            lambda d, P, c=cx, y=cy: d.ellipse(P([(c - 13, y - 13), (c + 13, y + 13)]),
                                                fill=255)))
    s.shadow(m)
    s.fill(m, [(0, (255, 146, 150)), (0.35, (222, 42, 66)),
               (0.7, (166, 18, 48)), (1, (86, 8, 34))], (80, 8, 36), 3)
    s.img.paste(rgba((84, 10, 34), 255), (0, 0), edge_outer(m, 2))
    d = s.draw()
    d.ellipse(s.P([(16, 18), (27, 27)]), fill=(255, 255, 255, 130))
    d.arc(s.P([(12, 18), (36, 44)]), 200, 290, fill=(255, 200, 200, 110), width=int(s.S))
    s.glint([(20, 18), (25, 16), (22, 21)], 180)
    s.save("heart.png")


def make_shield():
    s = SmallIcon()
    outer = [(32, 4), (56, 13), (54, 39), (32, 60), (10, 39), (8, 13)]
    inner = [(32, 9), (51, 17), (49, 37), (32, 54), (15, 37), (13, 17)]
    m = s.mask(lambda d, P: d.polygon(P(outer), fill=255))
    s.shadow(m)
    s.fill(m, GOLD_METAL, GOLD_DARK, 3)
    im = s.mask(lambda d, P: d.polygon(P(inner), fill=255))
    s.fill(im, [(0, (92, 142, 236)), (0.45, (28, 60, 156)), (1, (12, 22, 78))])
    d = s.draw()
    d.line(s.P(inner + [inner[0]]), fill=(255, 246, 196, 235),
           width=int(1.6 * s.S), joint="curve")
    david(d, 32 * s.S, 31 * s.S, 14 * s.S, (255, 212, 96, 250), int(2.6 * s.S))
    s.glint([(17, 16), (30, 11), (22, 19)], 130)
    s.save("shield.png")


def make_magnet():
    s = SmallIcon()
    m = s.mask(lambda d, P: d.ellipse(P([(10, 6), (54, 57)]), fill=255))
    m2 = s.mask(lambda d, P: d.ellipse(P([(23, 18), (41, 49)]), fill=255))
    m = ImageChops.subtract(m, m2)
    top = s.mask(lambda d, P: d.rectangle(P([(10, 6), (54, 34)]), fill=255))
    cut = s.mask(lambda d, P: d.rectangle(P([(23, 18), (41, 36)]), fill=255))
    m = ImageChops.lighter(m, ImageChops.subtract(top, cut))
    s.shadow(m)
    s.fill(m, [(0, (248, 96, 88)), (0.4, (206, 42, 48)), (1, (120, 16, 34))],
           (92, 18, 30), 3)
    tips = s.mask(lambda d, P: d.ellipse(P([(10, 40), (24, 57)]), fill=255))
    tips = ImageChops.lighter(tips, s.mask(
        lambda d, P: d.ellipse(P([(40, 40), (54, 57)]), fill=255)))
    s.fill(tips, STEEL_METAL, (70, 78, 100), 2)
    d = s.draw()
    d.line(s.P([(17, 13), (17, 36)]), fill=(255, 214, 210, 160), width=int(3 * s.S))
    d.arc(s.P([(17, 10), (47, 34)]), 200, 310, fill=(255, 230, 224, 90),
          width=int(1.5 * s.S))
    s.save("magnet.png")


def make_boost():
    s = SmallIcon()
    glow(s.img, (8 * s.S, 6 * s.S, 56 * s.S, 60 * s.S), (255, 180, 42), 95, 9 * s.S)
    d = s.draw()
    for off in (0, 7, 14):
        d.line(s.P([(5 + off, 46), (18 + off, 46)]), fill=(255, 200, 90, 130),
               width=int(2.6 * s.S))
    bolt = [(36, 3), (15, 36), (29, 36), (23, 61), (51, 25), (36, 25), (45, 3)]
    m = s.mask(lambda q, P: q.polygon(P(bolt), fill=255))
    s.fill(m, [(0, (255, 252, 196)), (0.35, (255, 204, 66)),
               (0.7, (232, 142, 22)), (1, (144, 76, 8))], GOLD_DARK, 3)
    d = s.draw()
    d.polygon(s.P([(34, 7), (20, 32), (29, 32), (26, 44)]),
              fill=(255, 255, 232, 160))
    d.line(s.P([(45, 6), (35, 26)]), fill=(255, 246, 196, 170), width=int(s.S))
    s.save("boost.png")


def make_pickups():
    for fn in (make_coin, make_gem, make_record, make_star, make_trophy,
               make_lock, make_heart, make_shield, make_magnet, make_boost):
        fn()


# ---------------------------------------------------------------------------
# Portraits: fourteen individual cartoon characters
# ---------------------------------------------------------------------------

PORTRAITS = [
    dict(skin=(238, 190, 150), coat=(34, 38, 68), coat2=(12, 14, 34),
         hat="black", hatc=(22, 22, 32), beard=(44, 32, 28), btype="full",
         rim=GOLD, expr="smile", payot=False, glasses=False,
         eyes=(74, 52, 40), bg=(40, 38, 92), motif="stars", fw=28, brow=0,
         tzitzit=True),
    dict(skin=(226, 173, 132), coat=(84, 40, 118), coat2=(40, 16, 70),
         hat="shtreimel", hatc=(64, 42, 32), beard=(60, 40, 30), btype="long",
         rim=TEAL, expr="grin", payot=True, glasses=False,
         eyes=(76, 108, 68), bg=(24, 68, 92), motif="hex", fw=27, brow=-1,
         tzitzit=True),
    dict(skin=(198, 138, 96), coat=(28, 96, 138), coat2=(10, 44, 82),
         hat="kippah", hatc=(38, 92, 172), beard=(42, 30, 26), btype="trim",
         rim=GOLD, expr="smile", payot=False, glasses=False,
         eyes=(62, 96, 72), bg=(52, 42, 110), motif="rays", fw=29, brow=1,
         tzitzit=False),
    dict(skin=(232, 182, 142), coat=(240, 236, 224), coat2=(168, 166, 158),
         hat="white", hatc=(250, 248, 238), beard=(56, 42, 36), btype="full",
         rim=BLUE_LIGHT, expr="neutral", payot=False, glasses=True,
         eyes=(66, 92, 128), bg=(34, 54, 104), motif="dots", fw=28, brow=0,
         tzitzit=True),
    dict(skin=(244, 204, 168), coat=(22, 86, 106), coat2=(8, 40, 58),
         hat="black", hatc=(26, 26, 38), beard=(94, 60, 38), btype="trim",
         rim=GOLD, expr="wink", payot=True, glasses=False,
         eyes=(92, 60, 34), bg=(22, 72, 82), motif="stars", fw=27, brow=-1,
         tzitzit=False),
    dict(skin=(212, 158, 118), coat=(132, 36, 70), coat2=(70, 14, 38),
         hat="shtreimel", hatc=(44, 30, 26), beard=(32, 24, 22), btype="long",
         rim=TEAL, expr="happy", payot=True, glasses=False,
         eyes=(80, 58, 42), bg=(70, 40, 88), motif="hex", fw=30, brow=1,
         tzitzit=True),
    dict(skin=(248, 216, 186), coat=(44, 58, 142), coat2=(18, 28, 84),
         hat="kippah", hatc=(188, 66, 76), beard=(74, 50, 36), btype="full",
         rim=GOLD, expr="happy", payot=False, glasses=False,
         eyes=(58, 104, 82), bg=(36, 48, 116), motif="rays", fw=29, brow=0,
         tzitzit=True),
    dict(skin=(188, 128, 88), coat=(38, 120, 98), coat2=(16, 60, 50),
         hat="yarmulke", hatc=(40, 128, 108), beard=(38, 28, 26), btype="goatee",
         rim=BLUE_LIGHT, expr="neutral", payot=False, glasses=True,
         eyes=(70, 50, 38), bg=(22, 84, 74), motif="dots", fw=27, brow=0,
         tzitzit=False),
    dict(skin=(238, 188, 148), coat=(66, 30, 100), coat2=(32, 10, 58),
         hat="black", hatc=(20, 20, 30), beard=(48, 34, 30), btype="full",
         rim=TEAL, expr="surprised", payot=False, glasses=False,
         eyes=(86, 104, 72), bg=(58, 32, 96), motif="stars", fw=28, brow=1,
         tzitzit=True),
    dict(skin=(222, 170, 128), coat=(206, 142, 38), coat2=(126, 76, 14),
         hat="cap", hatc=(58, 106, 184), beard=(100, 66, 42), btype="trim",
         rim=GOLD, expr="grin", payot=False, glasses=False,
         eyes=(92, 70, 40), bg=(42, 74, 122), motif="rays", fw=29, brow=-1,
         tzitzit=False),
    dict(skin=(202, 146, 104), coat=(24, 104, 132), coat2=(8, 50, 72),
         hat="kippah", hatc=(222, 176, 62), beard=(34, 26, 24), btype="long",
         rim=BLUE_LIGHT, expr="smile", payot=True, glasses=False,
         eyes=(72, 92, 58), bg=(20, 66, 96), motif="hex", fw=27, brow=0,
         tzitzit=True),
    dict(skin=(244, 208, 174), coat=(50, 50, 70), coat2=(22, 22, 38),
         hat="shtreimel", hatc=(68, 48, 38), beard=(76, 52, 38), btype="full",
         rim=TEAL, expr="neutral", payot=True, glasses=True,
         eyes=(64, 86, 110), bg=(46, 44, 88), motif="dots", fw=30, brow=0,
         tzitzit=True),
    dict(skin=(216, 162, 122), coat=(154, 40, 46), coat2=(86, 16, 22),
         hat="yarmulke", hatc=(158, 48, 52), beard=(42, 30, 28), btype="trim",
         rim=GOLD, expr="wink", payot=False, glasses=False,
         eyes=(88, 58, 34), bg=(84, 44, 66), motif="stars", fw=28, brow=-1,
         tzitzit=False),
    dict(skin=(230, 180, 140), coat=(36, 78, 120), coat2=(14, 36, 70),
         hat="black", hatc=(24, 24, 34), beard=(60, 44, 36), btype="full",
         rim=BLUE_LIGHT, expr="smile", payot=True, glasses=False,
         eyes=(80, 98, 64), bg=(30, 62, 106), motif="rays", fw=29, brow=1,
         tzitzit=True),
]


def make_portrait(i, cfg):
    SS = 2
    N = 128 * SS
    k = SS
    img = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    cx, cy = 64 * k, 62 * k
    fw = cfg["fw"] * k
    rng = random.Random(9000 + i * 37)
    bgm = circle_mask(N, N, 64 * k, 64 * k, 60 * k)
    bg = rgrad(N, N, lighten(cfg["bg"], 0.34) + (255,),
               darken(cfg["bg"], 0.52) + (255,), 44 * k, 36 * k, 96 * k)
    img.paste(bg, (0, 0), bgm)
    bd = ImageDraw.Draw(img, "RGBA")
    if cfg["motif"] == "stars":
        for sx, sy, sr in ((24, 26, 12), (104, 32, 14), (90, 110, 10),
                           (30, 102, 9), (64, 18, 9)):
            david(bd, sx * k, sy * k, sr * k, (255, 238, 196, 22), k)
    elif cfg["motif"] == "hex":
        for gy in range(12, 128, 22):
            for gx in range(8, 128, 26):
                david(bd, (gx + 13 * ((gy // 22) % 2)) * k, gy * k,
                      9 * k, (255, 236, 190, 14), 1)
    elif cfg["motif"] == "rays":
        for a in range(0, 360, 24):
            ra = math.radians(a)
            bd.line((cx + 18 * k * math.cos(ra), cy + 18 * k * math.sin(ra),
                     cx + 62 * k * math.cos(ra), cy + 62 * k * math.sin(ra)),
                    fill=(255, 240, 200, 11), width=2 * k)
    else:
        for gy in range(16, 124, 17):
            for gx in range(12, 124, 19):
                bd.ellipse(((gx - 1) * k, (gy - 1) * k, (gx + 2) * k, (gy + 2) * k),
                           fill=(255, 240, 208, 22))
    glow(img, (44 * k, 14 * k, 84 * k, 54 * k), lighten(cfg["rim"], 0.2), 70, 14 * k)

    ch = Image.new("RGBA", (N, N), (0, 0, 0, 0))

    def pm(mask, stops, outline=None, ow=1, radial=None):
        paint(ch, mask, stops, outline, max(1, int(ow * k)), radial)

    def emask(box):
        return shape_mask((N, N), lambda d: d.ellipse(tuple(v * k for v in box), fill=255))

    def pmask(points):
        return shape_mask((N, N), lambda d: d.polygon([(x * k, y * k) for x, y in points],
                                                       fill=255))

    shadow = ImageChops.offset(
        emask((16, 92, 112, 166)).filter(ImageFilter.GaussianBlur(3 * k)), 0, 3 * k)
    img.paste(rgba((2, 4, 16), 120), (0, 0), shadow)

    coatm = emask((16, 92, 112, 168))
    pm(coatm, [(0, lighten(cfg["coat"], 0.16)), (0.42, cfg["coat"]),
               (1, cfg["coat2"])], darken(cfg["coat2"], 0.4), 2)
    d = ImageDraw.Draw(ch, "RGBA")
    d.arc((18 * k, 94 * k, 110 * k, 156 * k), 200, 340,
          fill=rgba(lighten(cfg["coat"], 0.5), 110), width=2 * k)
    d.polygon([(46 * k, 94 * k), (64 * k, 114 * k), (54 * k, 128 * k),
               (38 * k, 100 * k)], fill=rgba((250, 246, 230), 235))
    d.polygon([(82 * k, 94 * k), (64 * k, 114 * k), (74 * k, 128 * k),
               (90 * k, 100 * k)], fill=rgba((238, 234, 220), 235))
    d.line([(64 * k, 114 * k), (64 * k, 126 * k)], fill=(24, 22, 44, 220), width=k)
    for by in (124, 136):
        d.ellipse(((62 * k), by * k, (66 * k), (by + 4) * k),
                  fill=rgba(lighten(cfg["coat"], 0.55), 230))
    d.rounded_rectangle((76 * k, 132 * k, 98 * k, 144 * k), radius=2 * k,
                        outline=rgba(lighten(cfg["coat"], 0.35), 170), width=k)
    if cfg["tzitzit"]:
        for tx in (50, 78):
            d.line((tx * k, 124 * k, (tx + 2) * k, 158 * k),
                   fill=(250, 246, 226, 245), width=2 * k)
            for ky in (132, 140, 148, 156):
                d.ellipse(((tx + 1) * k, ky * k, (tx + 4) * k, (ky + 3) * k),
                          fill=(255, 252, 234, 240))

    neckm = shape_mask((N, N), lambda q: q.rounded_rectangle(
        (55 * k, 79 * k, 73 * k, 102 * k), radius=5 * k, fill=255))
    pm(neckm, [(0, darken(cfg["skin"], 0.04)), (1, darken(cfg["skin"], 0.3))])

    hxm, hym, hrx, hry = 64 * k, cy, fw, 32 * k
    headm = shape_mask((N, N), lambda q: q.ellipse(
        (hxm - hrx, hym - hry, hxm + hrx, hym + hry), fill=255))
    pm(headm, [(0, lighten(cfg["skin"], 0.12)), (0.5, cfg["skin"]),
               (1, darken(cfg["skin"], 0.2))],
       radial=(lighten(cfg["skin"], 0.34), darken(cfg["skin"], 0.3),
               hxm - 12 * k, hym - 15 * k, 58 * k),
       outline=darken(cfg["skin"], 0.4), ow=1)
    d = ImageDraw.Draw(ch, "RGBA")
    for ex in (64 - fw // k, 64 + fw // k):
        d.ellipse(((ex - 6) * k, 56 * k, (ex + 5) * k, 70 * k),
                  fill=rgba(cfg["skin"], 255))
        d.ellipse(((ex - 3) * k, 59 * k, (ex + 2) * k, 66 * k),
                  fill=rgba(darken(cfg["skin"], 0.28), 180))
    d.ellipse((46 * k, 68 * k, 54 * k, 74 * k), fill=rgba((228, 112, 112), 55))
    d.ellipse((74 * k, 68 * k, 82 * k, 74 * k), fill=rgba((228, 112, 112), 55))

    bm = Image.new("L", (N, N), 0)
    bd2 = ImageDraw.Draw(bm)
    bt = cfg["btype"]
    if bt == "long":
        bd2.pieslice(((hxm - fw - 2 * k), (hym - 2 * k),
                      (hxm + fw + 2 * k), (hym + 58 * k)), 0, 180, fill=255)
        bd2.ellipse(((hxm - fw + 4 * k), (hym + 14 * k),
                     (hxm + fw - 4 * k), (hym + 60 * k)), fill=255)
        bd2.ellipse(((hxm - 12 * k), (hym + 30 * k),
                     (hxm + 12 * k), (hym + 44 * k)), fill=0)
    elif bt == "full":
        bd2.pieslice(((hxm - fw), (hym + 2 * k),
                      (hxm + fw), (hym + 48 * k)), 0, 180, fill=255)
        bd2.ellipse(((hxm - fw + 4 * k), (hym + 12 * k),
                     (hxm + fw - 4 * k), (hym + 46 * k)), fill=255)
        bd2.ellipse(((hxm - 11 * k), (hym + 27 * k),
                     (hxm + 11 * k), (hym + 39 * k)), fill=0)
    elif bt == "goatee":
        bd2.ellipse(((hxm - 13 * k), (hym + 24 * k),
                     (hxm + 13 * k), (hym + 44 * k)), fill=255)
    else:
        bd2.pieslice(((hxm - fw + 2 * k), (hym + 9 * k),
                      (hxm + fw - 2 * k), (hym + 42 * k)), 0, 180, fill=255)
        bd2.ellipse(((hxm - 10 * k), (hym + 28 * k),
                     (hxm + 10 * k), (hym + 38 * k)), fill=0)
    pm(bm, [(0, lighten(cfg["beard"], 0.18)), (0.5, cfg["beard"]),
            (1, darken(cfg["beard"], 0.25))])
    d = ImageDraw.Draw(ch, "RGBA")
    if bt != "goatee":
        for sx in (-1, 1):
            for j in range(3):
                xx = hxm + sx * (8 + j * 5) * k
                d.line((xx, (hym + 20 + j) * k, xx + sx * k, (hym + 38 - j * 2) * k),
                       fill=rgba(lighten(cfg["beard"], 0.25), 45), width=k)
    d.polygon([(58 * k, 70 * k), (64 * k, 66 * k), (70 * k, 70 * k),
               (64 * k, 73 * k)], fill=rgba(darken(cfg["beard"], 0.1), 255))
    d.line((64 * k, 68 * k, 61 * k, 76 * k, 67 * k, 77 * k),
           fill=rgba(darken(cfg["skin"], 0.26), 255), width=k)
    d.ellipse((61 * k, 75 * k, 64 * k, 77 * k),
              fill=rgba(lighten(cfg["skin"], 0.35), 160))

    eye_y = 58 * k
    for side, ex in ((-1, hxm - 11 * k), (1, hxm + 11 * k)):
        by = eye_y + cfg["brow"] * k
        d.arc((ex - 7 * k, by - 10 * k, ex + 7 * k, by + 1 * k),
              190 + cfg["brow"] * 8, 350 + cfg["brow"] * 8,
              fill=rgba(darken(cfg["beard"], 0.05), 245), width=2 * k)
        if cfg["expr"] == "wink" and side == 1:
            d.arc((ex - 6 * k, eye_y - 2 * k, ex + 6 * k, eye_y + 6 * k),
                  200, 340, fill=(46, 30, 32, 250), width=2 * k)
        else:
            d.ellipse((ex - 6 * k, eye_y - 5 * k, ex + 6 * k, eye_y + 5 * k),
                      fill=(255, 253, 246, 255))
            d.ellipse((ex - 3 * k, eye_y - 4 * k, ex + 3 * k, eye_y + 4 * k),
                      fill=rgba(cfg["eyes"], 255))
            d.ellipse((ex - 2 * k, eye_y - 3 * k, ex + 1 * k, eye_y),
                      fill=(28, 22, 26, 255))
            d.ellipse((ex - 2 * k, eye_y - 3 * k, ex - 1 * k, eye_y - 2 * k),
                      fill=(255, 255, 255, 250))
            d.arc((ex - 6 * k, eye_y - 6 * k, ex + 6 * k, eye_y + 5 * k),
                  195, 345, fill=(56, 34, 32, 220), width=int(1.4 * k))

    expr = cfg["expr"]
    if expr == "surprised":
        d.ellipse((59 * k, 75 * k, 69 * k, 85 * k), fill=(92, 32, 40, 255))
        d.ellipse((61 * k, 80 * k, 67 * k, 84 * k), fill=(196, 92, 96, 255))
    elif expr in ("grin", "happy"):
        d.ellipse((53 * k, 73 * k, 75 * k, 85 * k), fill=(86, 28, 38, 255))
        d.ellipse((55 * k, 73 * k, 73 * k, 79 * k), fill=(255, 250, 236, 255))
        d.ellipse((59 * k, 80 * k, 69 * k, 85 * k), fill=(206, 86, 104, 255))
    else:
        d.arc((52 * k, 71 * k, 76 * k, 84 * k), 12, 168,
              fill=(112, 44, 48, 255), width=2 * k)
        d.arc((53 * k, 73 * k, 75 * k, 84 * k), 20, 160,
              fill=(226, 122, 118, 130), width=k)
    if cfg["glasses"]:
        for gx in (hxm - 12 * k, hxm + 2 * k):
            d.rounded_rectangle((gx - 1 * k, (eye_y - 9 * k),
                                 gx + 11 * k, (eye_y + 8 * k)),
                                radius=4 * k, outline=(38, 34, 42, 250), width=2 * k)
            d.rounded_rectangle((gx, eye_y - 8 * k, gx + 4 * k, eye_y - 2 * k),
                                radius=k, fill=(255, 255, 255, 75))
        d.line((hxm - k, eye_y, hxm + 2 * k, eye_y),
               fill=(38, 34, 42, 250), width=2 * k)
        d.line((hxm - 24 * k, eye_y, hxm - 28 * k, eye_y - 2 * k),
               fill=(38, 34, 42, 230), width=2 * k)
        d.line((hxm + 24 * k, eye_y, hxm + 28 * k, eye_y - 2 * k),
               fill=(38, 34, 42, 230), width=2 * k)
    if cfg["payot"]:
        for side in (-1, 1):
            px = hxm + side * (fw - k)
            d.line([(px, (hym - 10 * k)), (px + side * 6 * k, (hym + 4 * k)),
                    (px + side * 2 * k, (hym + 20 * k))],
                   fill=rgba(cfg["beard"], 255), width=5 * k, joint="curve")
            d.arc((px - 3 * k, (hym + 15 * k), px + 8 * k, (hym + 27 * k)),
                  200, 20, fill=rgba(darken(cfg["beard"], 0.1), 255), width=2 * k)

    ht = cfg["hat"]
    hc = cfg["hatc"]
    if ht == "black":
        brim = emask((25, 30, 103, 49))
        pm(brim, [(0, lighten(hc, 0.22)), (0.55, hc), (1, (6, 6, 12))],
           (8, 8, 14), 1)
        crown = shape_mask((N, N), lambda q: (
            q.polygon([(42 * k, 38 * k), (40 * k, 15 * k), (88 * k, 15 * k),
                       (86 * k, 38 * k)], fill=255),
            q.ellipse((40 * k, 11 * k, 88 * k, 22 * k), fill=255)))
        pm(crown, [(0, lighten(hc, 0.3)), (0.6, hc), (1, (8, 8, 16))])
        d = ImageDraw.Draw(ch, "RGBA")
        d.rounded_rectangle((41 * k, 31 * k, 87 * k, 36 * k), radius=2 * k,
                            fill=(204, 168, 68, 255))
        d.arc((43 * k, 13 * k, 84 * k, 30 * k), 200, 330,
              fill=(255, 255, 255, 75), width=2 * k)
    elif ht == "shtreimel":
        brim = emask((22, 32, 106, 51))
        pm(brim, [(0, (96, 72, 56)), (0.5, (52, 36, 28)), (1, (18, 12, 12))],
           (16, 10, 10), 1)
        fur = emask((30, 13, 98, 40))
        pm(fur, [(0, lighten(hc, 0.28)), (0.6, hc), (1, darken(hc, 0.4))])
        d = ImageDraw.Draw(ch, "RGBA")
        for _ in range(150):
            ax = rng.randint(34, 95)
            ay = rng.randint(17, 37)
            if (ax - 64) ** 2 / 30 ** 2 + (ay - 27) ** 2 / 13 ** 2 > 1:
                continue
            rr = rng.randint(2, 5)
            tone = rng.choice((lighten(hc, 0.3), darken(hc, 0.2), lighten(hc, 0.15)))
            d.ellipse(((ax - rr) * k, (ay - rr) * k, (ax + rr) * k, (ay + rr) * k),
                      fill=rgba(tone, 190))
        d.arc((32 * k, 14 * k, 96 * k, 40 * k), 195, 340,
              fill=(255, 226, 186, 95), width=3 * k)
    elif ht in ("kippah", "yarmulke"):
        cap = shape_mask((N, N), lambda q: q.pieslice(
            (37 * k, 16 * k, 91 * k, 49 * k), 180, 360, fill=255))
        pm(cap, [(0, lighten(hc, 0.42)), (0.42, hc), (1, darken(hc, 0.42))],
           darken(hc, 0.55), 1)
        d = ImageDraw.Draw(ch, "RGBA")
        d.arc((38 * k, 17 * k, 90 * k, 48 * k), 185, 355,
              fill=rgba(lighten(hc, 0.55), 190), width=2 * k)
        for a in range(205, 345, 28):
            ra = math.radians(a)
            d.line((64 * k + 25 * k * math.cos(ra), 47 * k + 25 * k * math.sin(ra),
                    64 * k + 4 * k * math.cos(ra), 47 * k + 4 * k * math.sin(ra)),
                   fill=rgba(darken(hc, 0.35), 95), width=k)
        for a in range(215, 340, 24):
            ra = math.radians(a)
            d.ellipse((64 * k + 20 * k * math.cos(ra) - k,
                       47 * k + 20 * k * math.sin(ra) - k,
                       64 * k + 20 * k * math.cos(ra) + k,
                       47 * k + 20 * k * math.sin(ra) + k),
                      fill=rgba(GOLD_LIGHT, 215))
        d.line((37 * k, 47 * k, 91 * k, 47 * k),
               fill=rgba(GOLD if ht == "yarmulke" else lighten(hc, 0.5), 240),
               width=2 * k)
    elif ht == "white":
        brim = emask((26, 31, 102, 49))
        pm(brim, [(0, (255, 255, 248)), (0.6, (238, 236, 226)), (1, (158, 156, 148))],
           (120, 118, 112), 1)
        crown = shape_mask((N, N), lambda q: (
            q.polygon([(43 * k, 38 * k), (46 * k, 14 * k), (82 * k, 14 * k),
                       (85 * k, 38 * k)], fill=255),
            q.ellipse((46 * k, 10 * k, 82 * k, 20 * k), fill=255)))
        pm(crown, [(0, (255, 255, 252)), (0.6, (244, 242, 232)), (1, (172, 170, 162))])
        d = ImageDraw.Draw(ch, "RGBA")
        d.rounded_rectangle((44 * k, 32 * k, 84 * k, 37 * k), radius=k,
                            fill=(186, 182, 170, 255))
        d.line((49 * k, 16 * k, 47 * k, 32 * k),
               fill=(255, 255, 255, 170), width=2 * k)
    else:
        cap = shape_mask((N, N), lambda q: q.pieslice(
            (37 * k, 18 * k, 91 * k, 49 * k), 180, 360, fill=255))
        pm(cap, [(0, lighten(hc, 0.38)), (0.5, hc), (1, darken(hc, 0.42))],
           darken(hc, 0.5), 1)
        d = ImageDraw.Draw(ch, "RGBA")
        d.ellipse((34 * k, 41 * k, 100 * k, 54 * k), fill=darken(hc, 0.4) + (255,))
        d.ellipse((34 * k, 39 * k, 98 * k, 51 * k), fill=lighten(hc, 0.1) + (255,))
        d.arc((38 * k, 20 * k, 90 * k, 47 * k), 195, 345,
              fill=(255, 255, 255, 80), width=2 * k)
        d.line((64 * k, 20 * k, 64 * k, 45 * k),
               fill=rgba(darken(hc, 0.35), 140), width=k)
        d.ellipse((62 * k, 18 * k, 66 * k, 22 * k), fill=(255, 244, 190, 255))

    hl = ImageChops.subtract(headm, ImageChops.offset(headm, 2 * k, 2 * k))
    ch.paste(rgba(lighten(cfg["skin"], 0.85), 130), (0, 0), hl)
    clip = circle_mask(N, N, 64 * k, 64 * k, 59 * k)
    ch.putalpha(ImageChops.multiply(ch.getchannel("A"), clip))
    img.alpha_composite(ch)

    d = ImageDraw.Draw(img, "RGBA")
    d.ellipse((3 * k, 3 * k, 125 * k, 125 * k),
              outline=darken(cfg["rim"], 0.45) + (255,), width=7 * k)
    for j in range(7):
        col = mix(darken(cfg["rim"], 0.25), lighten(cfg["rim"], 0.5), j / 6.0)
        rr0 = (5 + j * 0.55) * k
        d.ellipse((64 * k - rr0, 64 * k - rr0, 64 * k + rr0, 64 * k + rr0),
                  outline=rgba(col, 255), width=max(1, k))
    d.ellipse((10 * k, 10 * k, 118 * k, 118 * k),
              outline=(255, 255, 255, 70), width=k)
    d.arc((6 * k, 6 * k, 122 * k, 122 * k), 195, 300,
          fill=rgba(lighten(cfg["rim"], 0.65), 220), width=2 * k)
    for ax, ay in ((64, 5), (64, 123), (5, 64), (123, 64)):
        diamond(d, ax * k, ay * k, 2.6 * k, rgba(GOLD_LIGHT, 235))
    save(img, "portrait_%02d.png" % i, (128, 128))


# ---------------------------------------------------------------------------
# Neighborhood banners
# ---------------------------------------------------------------------------

BANNERS = [
    dict(name="banner_crownheights",
         stops=[(0, "#331E3C"), (0.42, "#82415A"), (0.75, "#C47A4C"), (1, "#F2C279")],
         far=(78, 50, 76, 190), near=(38, 24, 40, 255), win=(255, 208, 132),
         accent=GOLD, motif="brownstone", sun=(410, 44)),
    dict(name="banner_boropark",
         stops=[(0, "#1B1A4C"), (0.4, "#4A377E"), (0.74, "#985888"), (1, "#E0A0A0")],
         far=(62, 48, 108, 190), near=(28, 22, 60, 255), win=(255, 210, 148),
         accent=(228, 150, 210), motif="brick", sun=(392, 50)),
    dict(name="banner_lakewood",
         stops=[(0, "#0B3442"), (0.42, "#21716F"), (0.75, "#67A981"), (1, "#CFE0A4")],
         far=(36, 88, 84, 185), near=(12, 52, 50, 255), win=(255, 226, 150),
         accent=(174, 230, 148), motif="lake", sun=(420, 46)),
    dict(name="banner_jerusalem",
         stops=[(0, "#3A274A"), (0.42, "#9B6548"), (0.75, "#D9A05C"), (1, "#F6DA9A")],
         far=(142, 112, 92, 195), near=(84, 60, 52, 255), win=(255, 226, 152),
         accent=GOLD, motif="gold", sun=(398, 42)),
]


def draw_tree(d, x, ground, h, color, rng):
    d.rectangle((x - 2, ground - h // 2, x + 2, ground), fill=color)
    for j in range(5):
        ox = rng.randint(-h // 3, h // 3)
        oy = rng.randint(-h // 2, -h // 6)
        r = rng.randint(h // 4, h // 3)
        d.ellipse((x + ox - r, ground + oy - r, x + ox + r, ground + oy + r),
                  fill=color)


def make_banner(cfg):
    W, H = 512, 160
    rng = random.Random(sum(ord(c) for c in cfg["name"]) * 17)
    img = vgrad(W, H, cfg["stops"])
    sx, sy = cfg["sun"]
    glow(img, (sx - 52, sy - 52, sx + 52, sy + 52), (255, 244, 198), 120, 36)
    d = ImageDraw.Draw(img, "RGBA")
    d.ellipse((sx - 14, sy - 14, sx + 14, sy + 14), fill=(255, 226, 158, 225))
    if cfg["motif"] in ("brownstone", "brick"):
        for _ in range(36):
            ax, ay = rng.randint(4, W - 4), rng.randint(4, 78)
            d.ellipse((ax - 1, ay - 1, ax + 1, ay + 1), fill=(255, 240, 208, 70))
    for gx in range(16, W, 86):
        david(d, gx, 30, 10, rgba(cfg["accent"], 4), 1)
    skyline_row(img, rng, 128, cfg["far"], cfg["win"], 28, 74, (26, 50),
                0.16)
    d = ImageDraw.Draw(img, "RGBA")
    near = rgba(cfg["near"], 255) if len(cfg["near"]) == 3 else tuple(cfg["near"])
    accent = rgba(cfg["accent"], 255) if len(cfg["accent"]) == 3 else tuple(cfg["accent"])

    if cfg["motif"] == "brownstone":
        for bx in (24, 96, 168, 398, 460):
            top = 78 + (bx % 17)
            d.rectangle((bx, top, bx + 58, 155), fill=near)
            d.polygon([(bx - 3, top), (bx + 29, top - 13), (bx + 61, top)], fill=near)
            for wy in range(top + 10, 140, 16):
                for wx in range(bx + 8, bx + 52, 15):
                    d.rectangle((wx, wy, wx + 7, wy + 10),
                                fill=rgba(cfg["win"], rng.randint(90, 210)))
            d.line((bx + 4, top + 30, bx + 54, top + 30),
                   fill=(16, 12, 28, 190), width=2)
            for k in range(3):
                d.line((bx + 6, top + 32 + k * 8, bx + 52, top + 32 + k * 8),
                       fill=(20, 14, 30, 150), width=1)
            d.rectangle((bx + 18, 133, bx + 40, 155), fill=darken(rgb(cfg["near"]), 0.25) + (255,))
            for st in (0, 5, 10):
                d.rectangle((bx + 14 - st, 140 + st, bx + 44 + st, 143 + st),
                            fill=darken(rgb(cfg["near"]), 0.2) + (255,))
        for tx in (206, 318):
            d.rectangle((tx, 88, tx + 38, 155), fill=near)
            d.rectangle((tx + 8, 72, tx + 30, 90), fill=near)
            d.ellipse((tx + 3, 64, tx + 35, 84), fill=near)
            d.line((tx + 19, 64, tx + 19, 54), fill=near, width=3)
            diamond(d, tx + 19, 52, 5, accent)
        d.rectangle((274, 102, 370, 155), fill=near)
        d.ellipse((264, 74, 380, 122), fill=near)
        d.pieslice((274, 82, 370, 132), 180, 360, fill=darken(rgb(cfg["near"]), 0.1) + (255,))
        for ribx in (288, 306, 322, 338, 356):
            d.arc((ribx - 13, 84, ribx + 13, 120), 190, 350,
                  fill=rgba(GOLD_LIGHT, 75), width=1)
        for wx in (286, 306, 336, 356):
            d.arc((wx - 5, 118, wx + 5, 136), 180, 360,
                  fill=rgba(cfg["win"], 190), width=2)
        d.line((322, 74, 322, 62), fill=near, width=3)
        david(d, 322, 58, 9, accent, 2)

    elif cfg["motif"] == "brick":
        for bx in (12, 74, 136, 202, 270, 404, 468):
            top = 84 + (bx % 13)
            d.rectangle((bx, top, bx + 54, 155), fill=near)
            d.polygon([(bx - 2, top), (bx + 27, top - 14), (bx + 56, top)], fill=near)
            for wy in range(top + 8, 138, 15):
                for wx in range(bx + 6, bx + 50, 13):
                    if rng.random() < 0.55:
                        d.rectangle((wx, wy, wx + 6, wy + 8),
                                    fill=rgba(cfg["win"], rng.randint(100, 220)))
            d.rectangle((bx + 4, 138, bx + 50, 150), fill=(28, 22, 52, 255))
            for k in range(5):
                d.rectangle((bx + 5 + k * 9, 138, bx + 11 + k * 9, 144),
                            fill=(rng.randint(120, 200), 90, 140, 200))
            d.line((bx - 2, 133, bx + 56, 133), fill=rgba(accent, 110), width=2)
        for xx in (52, 184, 370, 452):
            d.rectangle((xx, 70, xx + 4, 156), fill=(22, 18, 50, 255))
            d.arc((xx - 7, 62, xx + 11, 80), 180, 360, fill=(22, 18, 50, 255), width=4)
            d.ellipse((xx - 4, 66, xx + 8, 76), fill=rgba(cfg["win"], 210))
        d.rectangle((326, 62, 394, 155), fill=near)
        d.polygon([(322, 62), (360, 42), (398, 62)], fill=near)
        for wx in (338, 356, 374):
            d.arc((wx - 5, 76, wx + 5, 92), 180, 360,
                  fill=rgba(cfg["win"], 200), width=2)
        david(d, 360, 56, 7, accent, 2)

    elif cfg["motif"] == "lake":
        for bx in (16, 84, 168, 380, 460):
            top = 76 + (bx % 11)
            d.rectangle((bx, top, bx + 60, 134), fill=near)
            d.polygon([(bx - 4, top), (bx + 30, top - 16), (bx + 64, top)], fill=near)
            for wx in range(bx + 8, bx + 56, 14):
                d.rectangle((wx, top + 12, wx + 6, top + 24),
                            fill=rgba(cfg["win"], rng.randint(120, 220)))
            for cx in range(bx + 8, bx + 55, 16):
                d.rectangle((cx, top + 32, cx + 5, 133), fill=(20, 48, 48, 255))
        d.rectangle((250, 72, 366, 134), fill=near)
        d.polygon([(242, 72), (308, 44), (374, 72)], fill=near)
        for cx in (262, 282, 302, 322, 342):
            d.rectangle((cx, 78, cx + 6, 130), fill=(30, 70, 64, 255))
        d.line((246, 74, 370, 74), fill=accent, width=2)
        david(d, 308, 62, 8, accent, 2)
        for tx in (52, 126, 412, 484):
            draw_tree(d, tx, 136, rng.randint(46, 68), (16, 68, 58, 255), rng)
        d.rectangle((0, 134, W, H), fill=(12, 56, 58, 255))
        for j in range(3):
            d.line((0, 138 + j * 7, W, 138 + j * 7),
                   fill=rgba(accent, 70 - j * 18), width=2)
        for j in range(28):
            lx = rng.randint(0, W)
            d.line((lx, 142, lx + rng.randint(4, 18), 142),
                   fill=rgba(cfg["win"], rng.randint(30, 90)), width=1)

    else:
        for bx in (8, 62, 118, 388, 452):
            top = 80 + (bx % 15)
            d.rectangle((bx, top, bx + 48, 155), fill=near)
            for j in range(3):
                d.rectangle((bx, top + j * 20, bx + 48, top + j * 20 + 2),
                            fill=(186, 148, 104, 90))
            for wy in range(top + 8, 142, 16):
                for wx in range(bx + 6, bx + 42, 12):
                    if rng.random() < 0.55:
                        d.rectangle((wx, wy, wx + 5, wy + 7),
                                    fill=rgba(cfg["win"], rng.randint(110, 220)))
            for k in range(3):
                d.rectangle((bx + k * 16, top - 6, bx + k * 16 + 8, top), fill=near)
        d.rectangle((210, 90, 350, 155), fill=(106, 82, 66, 255))
        for k in range(7):
            d.rectangle((210 + k * 20, 84, 218 + k * 20, 90), fill=(106, 82, 66, 255))
        d.rectangle((240, 88, 320, 106), fill=(188, 146, 94, 255))
        d.ellipse((236, 50, 324, 104), fill=(206, 158, 76, 255))
        d.ellipse((242, 54, 318, 100), fill=(242, 200, 108, 255))
        for ribx in (252, 268, 280, 292, 308):
            d.arc((ribx - 11, 55, ribx + 11, 99), 190, 350,
                  fill=(255, 238, 174, 110), width=1)
        d.arc((246, 58, 314, 96), 190, 350, fill=(255, 246, 198, 170), width=2)
        d.rectangle((275, 40, 285, 54), fill=(226, 180, 90, 255))
        d.arc((275, 32, 285, 42), 180, 360, fill=(255, 232, 156, 255), width=2)
        d.line((280, 32, 280, 22), fill=(226, 180, 90, 255), width=2)
        d.ellipse((277, 17, 283, 23), fill=(255, 240, 180, 255))
        for cx in (370, 398):
            d.polygon([(cx - 7, 136), (cx, 78), (cx + 7, 136)], fill=(40, 68, 54, 255))
        david(d, 168, 112, 8, accent, 2)

    skyline_row(img, rng, H + 8, cfg["near"], cfg["win"], 16, 44, (28, 52),
                0.06, detail=False)
    d = ImageDraw.Draw(img, "RGBA")
    d.line((0, 152, W, 152), fill=rgba(accent, 120), width=2)
    d.line((0, 156, W, 156), fill=(10, 8, 26, 150), width=2)
    img.putalpha(255)
    save(img, cfg["name"] + ".png")


# ---------------------------------------------------------------------------
# Verification
# ---------------------------------------------------------------------------

EXPECTED = {
    "logo.png": (1024, 512), "splash_bg.png": (480, 854),
    "splash_logo_glow.png": (1024, 512),
    "icon_48.png": (48, 48), "icon_72.png": (72, 72),
    "icon_96.png": (96, 96), "icon_144.png": (144, 144),
    "icon_192.png": (192, 192), "icon_512.png": (512, 512),
    "adaptive_foreground_432.png": (432, 432),
    "adaptive_background_432.png": (432, 432),
    "legacy_icon_512.png": (512, 512),
    "panel.png": (96, 96), "panel_light.png": (96, 96),
    "button.png": (96, 48), "button_pressed.png": (96, 48),
    "button_gold.png": (96, 48),
    "coin.png": (64, 64), "gem.png": (64, 64), "record.png": (64, 64),
    "star.png": (64, 64), "trophy.png": (64, 64), "lock.png": (64, 64),
    "heart.png": (64, 64), "shield.png": (64, 64),
    "magnet.png": (64, 64), "boost.png": (64, 64),
}
for _i in range(1, 15):
    EXPECTED["portrait_%02d.png" % _i] = (128, 128)
for _n in ("crownheights", "boropark", "lakewood", "jerusalem"):
    EXPECTED["banner_%s.png" % _n] = (512, 160)


def verify():
    problems = []
    total = 0
    for name, dims in sorted(EXPECTED.items()):
        path = os.path.join(ART, name)
        if not os.path.exists(path):
            problems.append("%s: missing" % name)
            continue
        total += os.path.getsize(path)
        try:
            with Image.open(path) as im:
                if im.format != "PNG":
                    problems.append("%s: not PNG" % name)
                if im.size != dims:
                    problems.append("%s: %s != %s" % (name, im.size, dims))
                im.load()
        except Exception as exc:
            problems.append("%s: invalid (%s)" % (name, exc))
    fg = os.path.join(ART, "adaptive_foreground_432.png")
    if os.path.exists(fg):
        a = Image.open(fg).getchannel("A")
        box = a.getbbox()
        if box is None:
            problems.append("adaptive_foreground: empty")
        elif box[0] < 68 or box[1] < 68 or box[2] > 364 or box[3] > 364:
            problems.append("adaptive_foreground: artwork outside safe circle (%s)" % (box,))
        for corner in ((0, 0), (431, 0), (0, 431), (431, 431), (216, 0), (216, 431)):
            if a.getpixel(corner) != 0:
                problems.append("adaptive_foreground: opaque margin at %s" % (corner,))
    bg = os.path.join(ART, "adaptive_background_432.png")
    if os.path.exists(bg):
        if Image.open(bg).getchannel("A").getextrema() != (255, 255):
            problems.append("adaptive_background: not fully opaque")
    logo = os.path.join(ART, "logo.png")
    if os.path.exists(logo) and Image.open(logo).getchannel("A").getpixel((0, 0)) != 0:
        problems.append("logo: corner not transparent")
    print("Generated %d assets: logo + glow, splash, 9 app icons, UI (5), "
          "pickups (10), portraits (14), banners (4)" % len(EXPECTED))
    print("Total PNG size: %.2f MB" % (total / 1048576.0))
    print("Verification: " + ("PASS (all files exist, valid PNG, exact sizes, "
                              "safe zones transparent)" if not problems
                              else "FAIL: " + "; ".join(problems)))
    if problems:
        raise SystemExit(1)


def make_ui():
    make_panel("panel.png")
    make_panel("panel_light.png", light=True)
    make_button("button.png", "normal")
    make_button("button_pressed.png", "pressed")
    make_button("button_gold.png", "gold")


def main():
    os.makedirs(ART, exist_ok=True)
    make_logo()
    make_splash()
    make_icons()
    make_ui()
    make_pickups()
    for i, cfg in enumerate(PORTRAITS, 1):
        make_portrait(i, cfg)
    for cfg in BANNERS:
        make_banner(cfg)
    verify()


if __name__ == "__main__":
    main()
