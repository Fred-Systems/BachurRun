import math
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "assets", "art")
FONTS = "/usr/share/fonts/truetype/dejavu"

GOLD_LIGHT = (255, 242, 176)
GOLD = (255, 203, 71)
GOLD_DEEP = (193, 136, 28)
GOLD_DARK = (110, 72, 12)
NAVY = (10, 18, 48)
BLUE_DEEP = (9, 22, 74)
BLUE = (30, 58, 150)
BLUE_LIGHT = (70, 108, 220)
PURPLE = (74, 34, 110)
PURPLE_DEEP = (34, 12, 62)
TEAL = (46, 198, 182)
TEAL_DEEP = (8, 104, 108)
CREAM = (255, 246, 222)


def fnt(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), size)


def rgb(c):
    if isinstance(c, str):
        c = c.lstrip("#")
        return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
    return tuple(c[:3])


def mix(a, b, t):
    a, b = rgb(a), rgb(b)
    t = max(0.0, min(1.0, t))
    return tuple(int(a[i] + (b[i] - a[i]) * t + 0.5) for i in range(3))


def vgrad(w, h, top, bottom):
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        c = mix(top, bottom, y / (h - 1) if h > 1 else 0)
        d.line((0, y, w, y), fill=c + (255,))
    return img


def multivgrad(w, h, stops):
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / (h - 1) if h > 1 else 0
        for i in range(len(stops) - 1):
            p0, c0 = stops[i]
            p1, c1 = stops[i + 1]
            if p0 <= t <= p1:
                c = mix(c0, c1, (t - p0) / (p1 - p0) if p1 > p0 else 0)
                break
        else:
            c = rgb(stops[-1][1])
        d.line((0, y, w, y), fill=c + (255,))
    return img


def rgrad(w, h, inner, outer, cx, cy, r):
    img = Image.new("RGBA", (w, h))
    px = img.load()
    ia = inner[3] if isinstance(inner, tuple) and len(inner) > 3 else 255
    oa = outer[3] if isinstance(outer, tuple) and len(outer) > 3 else 255
    for y in range(h):
        for x in range(w):
            t = min(1.0, math.hypot(x - cx, y - cy) / r)
            a = int(ia + (oa - ia) * t + 0.5)
            px[x, y] = mix(inner, outer, t) + (a,)
    return img


def circle_mask(w, h, cx, cy, r, feather=0):
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
    if feather:
        m = m.filter(ImageFilter.GaussianBlur(feather))
    return m


def round_mask(w, h, radius):
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, w - 1, h - 1), radius=radius, fill=255)
    return m


def paste_grad(base, mask, grad):
    layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
    layer.paste(grad, (0, 0))
    base.paste(layer, (0, 0), mask)


def ellipse_glow(img, box, color, alpha):
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(lay).ellipse(box, fill=rgb(color) + (alpha,))
    img.alpha_composite(lay)


def star_points(cx, cy, n, outer, inner, rot=-90):
    pts = []
    for i in range(2 * n):
        r = outer if i % 2 == 0 else inner
        a = math.radians(rot + i * 180.0 / n)
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def david(d, cx, cy, r, color, width=3):
    up = [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))) for a in (-90, 30, 150)]
    dn = [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))) for a in (90, 210, 330)]
    d.line(up + [up[0]], fill=color, width=width, joint="curve")
    d.line(dn + [dn[0]], fill=color, width=width, joint="curve")


def text_layer(text, font, face_top, face_bot, stroke_w, stroke_color):
    probe = ImageDraw.Draw(Image.new("L", (1, 1)))
    bb = probe.textbbox((0, 0), text, font=font, stroke_width=stroke_w)
    w = bb[2] - bb[0] + stroke_w * 2 + 8
    h = bb[3] - bb[1] + stroke_w * 2 + 8
    ox = stroke_w + 4 - bb[0]
    oy = stroke_w + 4 - bb[1]
    inner = Image.new("L", (w, h), 0)
    ImageDraw.Draw(inner).text((ox, oy), text, font=font, fill=255)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    if stroke_w:
        outer = Image.new("L", (w, h), 0)
        ImageDraw.Draw(outer).text((ox, oy), text, font=font, fill=255,
                                   stroke_width=stroke_w, stroke_fill=255)
        edge = ImageChops.subtract(outer, inner)
        out.paste(Image.new("RGBA", (w, h), rgb(stroke_color) + (255,)), (0, 0), edge)
    out.paste(vgrad(w, h, face_top, face_bot), (0, 0), inner)
    return out


def place_center(base, layer, cx, cy):
    base.alpha_composite(layer, (int(cx - layer.width / 2), int(cy - layer.height / 2)))


def runner_mask(w, h, cx, cy, s):
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)

    def P(x, y):
        return (cx + x * s, cy + y * s)

    def circ(x, y, r):
        px, py = P(x, y)
        rr = r * s
        d.ellipse((px - rr, py - rr, px + rr, py + rr), fill=255)

    def line(pts, width):
        d.line([P(*p) for p in pts], fill=255, width=max(1, int(width * s)), joint="curve")

    circ(-12, -78, 19)
    d.ellipse((P(-34, -105), P(8, -83)), fill=255)
    d.polygon([P(-28, -57), P(6, -63), P(31, 5), P(1, 13)], fill=255)
    line([(3, -50), (38, -30), (62, -54)], 13)
    line([(-18, -46), (-48, -18), (-32, 10)], 13)
    line([(15, 0), (47, 32), (76, 22)], 15)
    line([(-3, 6), (-35, 41), (-60, 30)], 15)
    for x, y in ((38, -30), (-48, -18), (47, 32), (-35, 41)):
        circ(x, y, 7)
    return m


def make_logo():
    W, H = 1024, 512
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    wm = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    david(ImageDraw.Draw(wm), 512, 258, 232, GOLD + (34,), 7)
    img.alpha_composite(wm)
    img.alpha_composite(rgrad(W, H, (52, 86, 196, 70), (52, 86, 196, 0), 205, 275, 250))
    mask = runner_mask(W, H, 205, 288, 1.55)
    edge = ImageChops.subtract(mask.filter(ImageFilter.MaxFilter(9)), mask)
    img.paste(Image.new("RGBA", (W, H), NAVY + (255,)), (0, 0), edge)
    paste_grad(img, mask, vgrad(W, H, GOLD_LIGHT, GOLD_DEEP))
    place_center(img, text_layer("BACHUR", fnt("DejaVuSans-Bold.ttf", 112),
                                 GOLD_LIGHT, GOLD, 7, (26, 18, 62)), 690, 158)
    place_center(img, text_layer("RUN", fnt("DejaVuSans-Bold.ttf", 152),
                                 (138, 238, 228), GOLD, 7, (24, 16, 56)), 690, 328)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((520, 246, 860, 250), radius=2, fill=GOLD + (180,))
    img.save(os.path.join(ART, "logo.png"))


def skyline(d, rng, W, h, base_y, color, win, minh, maxh, step, windows=True):
    x = -10
    while x < W + 10:
        bw = rng.randint(step[0], step[1])
        bh = rng.randint(minh, maxh)
        top = base_y - bh
        d.rectangle((x, top, x + bw, base_y + 4), fill=color)
        r = rng.random()
        if r < 0.25:
            d.rectangle((x + bw // 4, top - rng.randint(6, 16), x + 3 * bw // 4, top), fill=color)
        elif r < 0.48:
            d.polygon([(x - 2, top), (x + bw // 2, top - bh // 3), (x + bw + 2, top)], fill=color)
        elif r < 0.58:
            d.line((x + bw // 2, top, x + bw // 2, top - 20), fill=color, width=3)
        if windows:
            for wy in range(top + 12, base_y - 8, 15):
                for wx in range(x + 6, x + bw - 6, 12):
                    if rng.random() < 0.22:
                        d.rectangle((wx, wy, wx + 4, wy + 6), fill=win)
        x += bw + rng.randint(1, 4)


def make_splash():
    W, H = 480, 854
    img = multivgrad(W, H, [(0, "#080B26"), (0.42, "#222A63"), (0.68, "#63366B"),
                            (0.86, "#BC6338"), (1, "#F2AD62")])
    d = ImageDraw.Draw(img)
    rng = random.Random(5770)
    for _ in range(150):
        sx, sy = rng.randint(6, W - 6), rng.randint(6, int(H * 0.62))
        a = rng.randint(90, 230)
        r = rng.choice([1, 1, 1, 2])
        d.ellipse((sx - r, sy - r, sx + r, sy + r), fill=(255, 248, 220, a))
    for _ in range(9):
        sx, sy = rng.randint(20, W - 20), rng.randint(20, int(H * 0.45))
        d.line((sx - 5, sy, sx + 5, sy), fill=(255, 250, 225, 170), width=1)
        d.line((sx, sy - 5, sx, sy + 5), fill=(255, 250, 225, 170), width=1)
    img.alpha_composite(rgrad(W, H, (255, 244, 214, 120), (255, 244, 214, 0), 372, 118, 90))
    d = ImageDraw.Draw(img)
    d.ellipse((356, 102, 396, 142), fill=(255, 250, 228, 235))
    d.ellipse((368, 110, 392, 134), fill=(235, 232, 210, 255))
    img.alpha_composite(rgrad(W, H, (246, 166, 92, 150), (246, 166, 92, 0), 240, 812, 340))
    d = ImageDraw.Draw(img)
    skyline(d, rng, W, H, 690, (30, 30, 70, 210), (255, 206, 130, 150), 45, 120, (36, 62))
    d.rectangle((292, 600, 392, 700), fill=(16, 18, 52, 255))
    d.polygon([(286, 604), (342, 566), (398, 604)], fill=(16, 18, 52, 255))
    d.ellipse((324, 578, 360, 606), fill=(16, 18, 52, 255))
    david(d, 342, 590, 12, GOLD + (235,), 2)
    d.line((342, 566, 342, 552), fill=(16, 18, 52, 255), width=3)
    david(d, 342, 548, 8, GOLD + (220,), 2)
    img.alpha_composite(rgrad(W, H, (20, 24, 64, 40), (20, 24, 64, 0), 60, 740, 170))
    d = ImageDraw.Draw(img)
    d.rectangle((70, 636, 92, 700), fill=(18, 20, 56, 255))
    d.ellipse((62, 612, 100, 648), fill=(18, 20, 56, 255))
    d.line((62, 648, 100, 648), fill=(12, 14, 44, 255), width=3)
    img.alpha_composite(rgrad(W, H, (18, 20, 56, 0), (10, 12, 42, 120), 240, 820, 460))
    d = ImageDraw.Draw(img)
    skyline(d, rng, W, H, H + 10, (8, 10, 36, 255), (255, 190, 96, 200), 70, 175, (42, 78))
    img.putalpha(255)
    img.save(os.path.join(ART, "splash_bg.png"))


def make_icon(size):
    S = 512
    k = size / S
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    img.paste(vgrad(size, size, BLUE_DEEP, BLUE), (0, 0))
    wm = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    david(ImageDraw.Draw(wm), size / 2, size / 2, 200 * k, GOLD + (26,), max(1, int(5 * k)))
    img.alpha_composite(wm)
    img.alpha_composite(rgrad(size, size, (72, 112, 224, 90), (72, 112, 224, 0), size / 2, size * 0.4, 250 * k))
    m = runner_mask(size, size, size / 2, size * 0.35, 0.62 * k)
    paste_grad(img, m, vgrad(size, size, GOLD_LIGHT, GOLD_DEEP))
    d = ImageDraw.Draw(img)
    inset = 20 * k
    d.rounded_rectangle((inset, inset, size - inset, size - inset), radius=54 * k,
                        outline=GOLD_DEEP + (255,), width=max(1, int(12 * k)))
    d.rounded_rectangle((inset + 9 * k, inset + 9 * k, size - inset - 9 * k, size - inset - 9 * k),
                        radius=46 * k, outline=GOLD_LIGHT + (255,), width=max(1, int(4 * k)))
    place_center(img, text_layer("BR", fnt("DejaVuSans-Bold.ttf", max(8, int(228 * k))),
                                 GOLD_LIGHT, GOLD, max(1, int(9 * k)), (18, 16, 52)),
                 size / 2, size * 0.69)
    img.save(os.path.join(ART, "icon_%d.png" % size))


def make_panel(name, light=False):
    W, H = 96, 96
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    top = (46, 62, 104) if light else (26, 38, 74)
    bot = (24, 34, 66) if light else (10, 17, 42)
    g = vgrad(W, H, top, bot)
    a = Image.new("L", (W, H), 220 if light else 208)
    g.putalpha(a)
    m = round_mask(W, H, 20)
    paste_grad(img, m, g)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((2, 2, W - 3, H - 3), radius=18, outline=GOLD_DEEP + (255,), width=3)
    d.rounded_rectangle((5, 5, W - 6, H - 6), radius=15, outline=GOLD_LIGHT + (170,), width=1)
    d.line((14, 9, W - 14, 9), fill=(255, 255, 255, 60), width=2)
    img.save(os.path.join(ART, name))


def make_button(name, kind):
    W, H = 96, 48
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    if kind == "gold":
        top, bot, edge, border = GOLD_LIGHT, GOLD_DEEP, GOLD_DARK, (26, 20, 58)
    elif kind == "pressed":
        top, bot, edge, border = (16, 30, 86), (8, 16, 52), (6, 12, 38), GOLD_DEEP
    else:
        top, bot, edge, border = BLUE_LIGHT, (16, 36, 104), (8, 16, 52), GOLD_DEEP
    m = round_mask(W, H, 13)
    paste_grad(img, m, vgrad(W, H, top, bot))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((1, 1, W - 2, H - 2), radius=12, outline=edge + (255,), width=3)
    d.rounded_rectangle((4, 4, W - 5, H - 5), radius=9, outline=border + (230,), width=1)
    if kind != "pressed":
        d.rounded_rectangle((7, 5, W - 8, 17), radius=6, fill=(255, 255, 255, 55))
    else:
        d.rounded_rectangle((7, H - 16, W - 8, H - 6), radius=6, fill=(0, 0, 0, 55))
    img.save(os.path.join(ART, name))


def base64icon():
    return Image.new("RGBA", (64, 64), (0, 0, 0, 0))


def make_coin():
    img = base64icon()
    d = ImageDraw.Draw(img)
    d.ellipse((3, 5, 61, 61), fill=(6, 10, 30, 90))
    d.ellipse((3, 3, 61, 61), fill=GOLD_DARK + (255,))
    d.ellipse((5, 5, 59, 59), fill=GOLD + (255,))
    paste_grad(img, circle_mask(64, 64, 32, 32, 26), rgrad(64, 64, GOLD_LIGHT, GOLD_DEEP, 25, 23, 30))
    d = ImageDraw.Draw(img)
    d.ellipse((10, 10, 54, 54), outline=GOLD_DARK + (255,), width=2)
    d.ellipse((14, 14, 50, 50), outline=(255, 245, 180, 220), width=1)
    david(d, 32, 33, 13, GOLD_DARK + (235,), 3)
    ellipse_glow(img, (12, 9, 46, 27), (255, 255, 235), 90)
    img.save(os.path.join(ART, "coin.png"))


def make_gem():
    img = base64icon()
    d = ImageDraw.Draw(img)
    pts = [(32, 6), (56, 23), (32, 59), (8, 23)]
    d.polygon(pts, fill=TEAL_DEEP + (255,))
    d.polygon([(32, 6), (56, 23), (32, 23)], fill=(120, 240, 226, 255))
    d.polygon([(32, 6), (8, 23), (32, 23)], fill=(70, 205, 200, 255))
    d.polygon([(8, 23), (32, 23), (32, 59)], fill=(16, 140, 150, 255))
    d.polygon([(56, 23), (32, 23), (32, 59)], fill=(28, 178, 176, 255))
    d.polygon([(32, 6), (56, 23), (32, 59), (8, 23)], outline=(225, 255, 250, 255), width=2)
    d.line((32, 6, 32, 59), fill=(200, 255, 248, 110), width=1)
    d.line((8, 23, 56, 23), fill=(200, 255, 248, 110), width=1)
    d.polygon([(19, 17), (32, 11), (26, 20)], fill=(255, 255, 255, 130))
    img.save(os.path.join(ART, "gem.png"))


def make_record():
    img = base64icon()
    d = ImageDraw.Draw(img)
    d.ellipse((3, 5, 62, 62), fill=(4, 6, 20, 80))
    d.ellipse((3, 3, 61, 61), fill=(12, 12, 22, 255))
    paste_grad(img, circle_mask(64, 64, 32, 32, 29), rgrad(64, 64, (60, 62, 78), (10, 10, 18), 24, 22, 34))
    d = ImageDraw.Draw(img)
    for r in (25, 21, 17):
        d.ellipse((32 - r, 32 - r, 32 + r, 32 + r), outline=(90, 92, 110, 110), width=1)
    d.ellipse((19, 19, 45, 45), fill=GOLD_DEEP + (255,))
    d.ellipse((21, 21, 43, 43), fill=GOLD + (255,))
    david(d, 32, 32, 8, GOLD_DARK + (245,), 2)
    d.ellipse((29, 29, 35, 35), fill=(14, 14, 22, 255))
    d.arc((10, 10, 50, 50), 190, 280, fill=(255, 255, 255, 80), width=2)
    img.save(os.path.join(ART, "record.png"))


def make_star():
    img = base64icon()
    d = ImageDraw.Draw(img)
    pts = star_points(32, 34, 5, 29, 12)
    d.polygon(pts, fill=GOLD_DARK + (255,))
    inner = star_points(32, 32, 5, 26, 11)
    paste_grad(img, _poly_mask(inner), vgrad(64, 64, GOLD_LIGHT, GOLD_DEEP))
    d = ImageDraw.Draw(img)
    d.line(inner + [inner[0]], fill=(255, 248, 200, 230), width=2, joint="curve")
    d.polygon(star_points(32, 31, 5, 14, 6), fill=(255, 250, 215, 120))
    d.line((32, 3, 32, 11), fill=GOLD_LIGHT + (200,), width=2)
    d.line((5, 24, 12, 28), fill=GOLD_LIGHT + (160,), width=2)
    d.line((59, 24, 52, 28), fill=GOLD_LIGHT + (160,), width=2)
    img.save(os.path.join(ART, "star.png"))


def _poly_mask(pts):
    m = Image.new("L", (64, 64), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    return m


def make_trophy():
    img = base64icon()
    d = ImageDraw.Draw(img)
    d.ellipse((2, 4, 62, 62), fill=(4, 8, 26, 60))
    d.arc((16, 10, 44, 38), 90, 270, fill=GOLD_DEEP + (255,), width=6)
    d.arc((20, 10, 40, 36), 90, 270, fill=GOLD + (255,), width=3)
    d.arc((20, 10, 48, 38), 270, 90, fill=GOLD_DEEP + (255,), width=6)
    d.arc((24, 10, 44, 36), 270, 90, fill=GOLD + (255,), width=3)
    bowl = [(14, 10), (50, 10), (46, 34), (38, 44), (26, 44), (18, 34)]
    d.polygon(bowl, fill=GOLD_DARK + (255,))
    paste_grad(img, _poly_mask([(16, 12), (48, 12), (44, 33), (36, 42), (28, 42), (20, 33)]),
               vgrad(64, 64, GOLD_LIGHT, GOLD_DEEP))
    d = ImageDraw.Draw(img)
    d.ellipse((14, 8, 50, 16), fill=GOLD_LIGHT + (255,))
    d.ellipse((18, 10, 46, 14), fill=GOLD_DEEP + (200,))
    d.rectangle((29, 42, 35, 52), fill=GOLD_DEEP + (255,))
    d.rounded_rectangle((18, 51, 46, 58), radius=3, fill=GOLD_DARK + (255,))
    d.rounded_rectangle((20, 52, 44, 56), radius=2, fill=GOLD + (255,))
    david(d, 32, 27, 9, GOLD_DARK + (220,), 2)
    d.line((20, 20, 24, 34), fill=(255, 255, 230, 140), width=3)
    img.save(os.path.join(ART, "trophy.png"))


def make_lock():
    img = base64icon()
    d = ImageDraw.Draw(img)
    d.ellipse((2, 4, 62, 62), fill=(4, 8, 26, 60))
    d.arc((17, 6, 47, 40), 180, 360, fill=GOLD_DARK + (255,), width=9)
    d.arc((19, 8, 45, 38), 180, 360, fill=GOLD_LIGHT + (255,), width=4)
    body = [(12, 26), (52, 26), (52, 56), (12, 56)]
    d.rounded_rectangle((10, 24, 54, 58), radius=8, fill=GOLD_DARK + (255,))
    m = round_mask(44, 36, 8)
    g = vgrad(44, 36, GOLD_LIGHT, GOLD_DEEP)
    lay = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    lay.paste(g, (10, 24))
    img.paste(lay, (0, 0), _shift_mask(m, 10, 24))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((14, 28, 50, 54), radius=6, outline=(255, 248, 195, 200), width=1)
    d.ellipse((27, 34, 37, 44), fill=GOLD_DARK + (255,))
    d.polygon([(30, 41), (34, 41), (36, 50), (28, 50)], fill=GOLD_DARK + (255,))
    d.rounded_rectangle((17, 30, 26, 36), radius=3, fill=(255, 255, 235, 110))
    img.save(os.path.join(ART, "lock.png"))


def _shift_mask(m, dx, dy):
    out = Image.new("L", (64, 64), 0)
    out.paste(m, (dx, dy))
    return out


def make_heart():
    img = base64icon()
    d = ImageDraw.Draw(img)
    d.ellipse((3, 4, 62, 62), fill=(20, 4, 16, 60))
    shape = [(32, 56), (10, 34), (8, 24), (12, 14), (22, 12), (32, 20),
             (42, 12), (52, 14), (56, 24), (54, 34)]
    dm = Image.new("L", (64, 64), 0)
    ImageDraw.Draw(dm).polygon(shape, fill=255)
    for cx, cy in ((20, 24), (44, 24)):
        ImageDraw.Draw(dm).ellipse((cx - 13, cy - 13, cx + 13, cy + 13), fill=255)
    d = ImageDraw.Draw(img)
    d.polygon(shape, fill=(120, 16, 40, 255))
    paste_grad(img, dm, rgrad(64, 64, (255, 122, 132), (150, 18, 46), 22, 20, 44))
    edge = ImageChops.subtract(dm.filter(ImageFilter.MaxFilter(3)), dm)
    img.paste(Image.new("RGBA", (64, 64), (92, 12, 38, 255)), (0, 0), edge)
    d = ImageDraw.Draw(img)
    d.ellipse((16, 16, 28, 25), fill=(255, 255, 255, 120))
    img.save(os.path.join(ART, "heart.png"))


def make_shield():
    img = base64icon()
    d = ImageDraw.Draw(img)
    d.ellipse((3, 4, 62, 62), fill=(4, 8, 26, 60))
    outer = [(32, 5), (55, 14), (53, 38), (32, 59), (11, 38), (9, 14)]
    inner = [(32, 9), (51, 17), (49, 37), (32, 54), (15, 37), (13, 17)]
    d.polygon(outer, fill=GOLD_DEEP + (255,))
    paste_grad(img, _poly_mask(inner), vgrad(64, 64, BLUE_LIGHT, (14, 26, 88)))
    d = ImageDraw.Draw(img)
    d.line(inner + [inner[0]], fill=GOLD_LIGHT + (230,), width=2, joint="curve")
    david(d, 32, 31, 14, GOLD + (245,), 3)
    d.polygon([(16, 16), (28, 12), (22, 18)], fill=(255, 255, 255, 90))
    img.save(os.path.join(ART, "shield.png"))


def make_magnet():
    img = base64icon()
    m = Image.new("L", (64, 64), 0)
    md = ImageDraw.Draw(m)
    md.ellipse((10, 6, 54, 56), fill=255)
    md.ellipse((22, 18, 42, 48), fill=0)
    md.rectangle((10, 6, 54, 34), fill=255)
    md.rectangle((22, 18, 42, 36), fill=0)
    paste_grad(img, m, vgrad(64, 64, (238, 78, 74), (150, 28, 40)))
    tips = Image.new("L", (64, 64), 0)
    td = ImageDraw.Draw(tips)
    td.rectangle((10, 40, 24, 56), fill=255)
    td.rectangle((40, 40, 54, 56), fill=255)
    td.ellipse((10, 44, 24, 58), fill=255)
    td.ellipse((40, 44, 54, 58), fill=255)
    tipgrad = vgrad(64, 64, (240, 244, 250), (130, 142, 162))
    lay = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    lay.paste(tipgrad, (0, 0))
    img.paste(lay, (0, 0), tips)
    d = ImageDraw.Draw(img)
    mask_edge = ImageChops.subtract(m.filter(ImageFilter.MaxFilter(3)), m)
    img.paste(Image.new("RGBA", (64, 64), (90, 16, 30, 255)), (0, 0), mask_edge)
    d = ImageDraw.Draw(img)
    d.line((18, 14, 18, 38), fill=(255, 220, 220, 130), width=3)
    img.save(os.path.join(ART, "magnet.png"))


def make_boost():
    img = base64icon()
    d = ImageDraw.Draw(img)
    d.ellipse((3, 4, 62, 62), fill=(30, 12, 4, 50))
    for off in (0, 8, 16):
        d.line((6 + off, 44, 18 + off, 44), fill=GOLD + (90,), width=3)
    bolt = [(36, 4), (16, 36), (30, 36), (24, 60), (50, 26), (35, 26), (44, 4)]
    d.polygon(bolt, fill=GOLD_DARK + (255,))
    paste_grad(img, _poly_mask([(35, 7), (19, 34), (31, 34), (27, 55), (46, 27), (33, 27), (41, 7)]),
               vgrad(64, 64, (255, 248, 180), (230, 130, 24)))
    d = ImageDraw.Draw(img)
    d.polygon([(35, 9), (24, 31), (30, 31), (28, 43)], fill=(255, 255, 235, 120))
    img.save(os.path.join(ART, "boost.png"))


PORTRAITS = [
    dict(skin=(238, 190, 150), coat=(26, 26, 38), coat2=(10, 10, 18), hat="black", hatc=(20, 20, 30),
         beard=(38, 30, 26), btype="full", rim=(255, 203, 71), expr="smile", payot=False, glasses=False),
    dict(skin=(226, 173, 132), coat=(70, 34, 104), coat2=(38, 14, 64), hat="shtreimel", hatc=(56, 38, 30),
         beard=(58, 38, 28), btype="long", rim=(46, 198, 182), expr="happy", payot=True, glasses=False),
    dict(skin=(198, 138, 96), coat=(24, 86, 128), coat2=(10, 40, 74), hat="kippah", hatc=(34, 78, 150),
         beard=(40, 30, 26), btype="trim", rim=(255, 203, 71), expr="smile", payot=False, glasses=False),
    dict(skin=(232, 182, 142), coat=(238, 236, 228), coat2=(170, 168, 162), hat="white", hatc=(248, 246, 236),
         beard=(52, 40, 34), btype="full", rim=(70, 108, 220), expr="neutral", payot=False, glasses=True),
    dict(skin=(242, 200, 164), coat=(18, 74, 96), coat2=(8, 38, 56), hat="black", hatc=(24, 24, 34),
         beard=(90, 58, 38), btype="trim", rim=(255, 203, 71), expr="wink", payot=False, glasses=False),
    dict(skin=(214, 158, 118), coat=(122, 32, 60), coat2=(66, 14, 36), hat="shtreimel", hatc=(40, 28, 24),
         beard=(30, 24, 22), btype="long", rim=(46, 198, 182), expr="smile", payot=True, glasses=False),
    dict(skin=(246, 212, 180), coat=(36, 52, 132), coat2=(16, 26, 78), hat="kippah", hatc=(180, 60, 70),
         beard=(70, 48, 34), btype="full", rim=(255, 203, 71), expr="happy", payot=False, glasses=False),
    dict(skin=(188, 128, 88), coat=(34, 112, 92), coat2=(14, 58, 48), hat="yarmulke", hatc=(34, 118, 100),
         beard=(36, 26, 24), btype="trim", rim=(70, 108, 220), expr="neutral", payot=False, glasses=True),
    dict(skin=(236, 188, 148), coat=(60, 26, 92), coat2=(30, 10, 56), hat="black", hatc=(20, 20, 30),
         beard=(46, 34, 30), btype="full", rim=(46, 198, 182), expr="surprised", payot=False, glasses=False),
    dict(skin=(222, 170, 128), coat=(196, 132, 30), coat2=(120, 74, 12), hat="white", hatc=(252, 250, 240),
         beard=(96, 64, 40), btype="trim", rim=(255, 203, 71), expr="smile", payot=False, glasses=False),
    dict(skin=(202, 146, 104), coat=(20, 96, 124), coat2=(8, 48, 68), hat="kippah", hatc=(214, 168, 54),
         beard=(32, 26, 24), btype="long", rim=(70, 108, 220), expr="happy", payot=False, glasses=False),
    dict(skin=(244, 206, 172), coat=(44, 44, 62), coat2=(20, 20, 34), hat="shtreimel", hatc=(62, 44, 36),
         beard=(72, 50, 36), btype="full", rim=(46, 198, 182), expr="neutral", payot=True, glasses=True),
    dict(skin=(216, 162, 122), coat=(146, 36, 40), coat2=(84, 14, 18), hat="yarmulke", hatc=(150, 42, 46),
         beard=(40, 30, 28), btype="trim", rim=(255, 203, 71), expr="wink", payot=False, glasses=False),
    dict(skin=(230, 180, 140), coat=(30, 70, 110), coat2=(12, 34, 66), hat="black", hatc=(22, 22, 32),
         beard=(58, 42, 34), btype="full", rim=(70, 108, 220), expr="smile", payot=True, glasses=False),
]


def oval(img, box, color):
    ImageDraw.Draw(img).ellipse(box, fill=rgb(color) + (255,))


def lighten(c, t):
    return mix(c, (255, 255, 255), t)


def darken(c, t):
    return mix(c, (0, 0, 0), t)


def make_portrait(i, cfg):
    S = 128
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    bg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    m = circle_mask(S, S, 64, 64, 60)
    bg.paste(vgrad(S, S, (30, 34, 62), (8, 10, 26)), (0, 0), m)
    bd = ImageDraw.Draw(bg)
    bd.ellipse((4, 4, 124, 124), outline=cfg["rim"] + (255,), width=5)
    bd.ellipse((9, 9, 119, 119), outline=(255, 255, 255, 35), width=1)
    ch = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(ch)
    coatbox = (26, 88, 102, 150)
    d.ellipse(coatbox, fill=darken(cfg["coat2"], 0) + (255,))
    cm = Image.new("L", (S, S), 0)
    ImageDraw.Draw(cm).ellipse(coatbox, fill=255)
    paste_grad(ch, cm, vgrad(S, S, cfg["coat"], cfg["coat2"]))
    d = ImageDraw.Draw(ch)
    d.polygon([(50, 92), (64, 116), (78, 92), (70, 88), (64, 100), (58, 88)],
              fill=(248, 246, 236, 255))
    d.rectangle((57, 80, 71, 96), fill=darken(cfg["skin"], 0.12) + (255,))
    hx, hy, hr = 64, 62, 30
    hm = Image.new("L", (S, S), 0)
    ImageDraw.Draw(hm).ellipse((hx - hr, hy - hr, hx + hr, hy + hr), fill=255)
    paste_grad(ch, hm, rgrad(S, S, lighten(cfg["skin"], 0.28), darken(cfg["skin"], 0.22), hx - 11, hy - 13, 58))
    d = ImageDraw.Draw(ch)
    d.ellipse((hx - hr - 5, hy - 4, hx - hr + 3, hy + 12), fill=cfg["skin"] + (255,))
    d.ellipse((hx + hr - 3, hy - 4, hx + hr + 5, hy + 12), fill=darken(cfg["skin"], 0.08) + (255,))
    if cfg["btype"] == "full":
        bm = Image.new("L", (S, S), 0)
        ImageDraw.Draw(bm).pieslice((hx - 27, hy - 2, hx + 27, hy + 48), 0, 180, fill=255)
        ImageDraw.Draw(bm).ellipse((hx - 27, hy + 8, hx + 27, hy + 46), fill=255)
        ImageDraw.Draw(bm).ellipse((hx - 13, hy + 30, hx + 13, hy + 46), fill=0)
        paste_grad(ch, bm, vgrad(S, S, lighten(cfg["beard"], 0.12), darken(cfg["beard"], 0.15)))
    elif cfg["btype"] == "long":
        bm = Image.new("L", (S, S), 0)
        ImageDraw.Draw(bm).pieslice((hx - 29, hy - 2, hx + 29, hy + 56), 0, 180, fill=255)
        ImageDraw.Draw(bm).ellipse((hx - 20, hy + 12, hx + 20, hy + 58), fill=255)
        ImageDraw.Draw(bm).ellipse((hx - 12, hy + 28, hx + 12, hy + 42), fill=0)
        paste_grad(ch, bm, vgrad(S, S, lighten(cfg["beard"], 0.1), darken(cfg["beard"], 0.2)))
    else:
        bm = Image.new("L", (S, S), 0)
        ImageDraw.Draw(bm).pieslice((hx - 25, hy + 6, hx + 25, hy + 40), 0, 180, fill=255)
        ImageDraw.Draw(bm).ellipse((hx - 10, hy + 26, hx + 10, hy + 38), fill=0)
        paste_grad(ch, bm, vgrad(S, S, lighten(cfg["beard"], 0.14), darken(cfg["beard"], 0.1)))
    d = ImageDraw.Draw(ch)
    eye_y = hy + 2
    for ex in (hx - 12, hx + 12):
        if cfg["expr"] == "wink" and ex > hx:
            d.line((ex - 5, eye_y, ex + 5, eye_y), fill=(32, 24, 24, 255), width=3)
        else:
            d.ellipse((ex - 5, eye_y - 5, ex + 5, eye_y + 5), fill=(252, 250, 244, 255))
            d.ellipse((ex - 2, eye_y - 3, ex + 3, eye_y + 4), fill=(36, 30, 34, 255))
            d.ellipse((ex - 1, eye_y - 2, ex + 1, eye_y), fill=(255, 255, 255, 255))
        d.line((ex - 6, eye_y - 10, ex + 6, eye_y - 9), fill=darken(cfg["beard"], 0) + (255,), width=3)
    d.line((hx, eye_y + 2, hx - 2, eye_y + 12, hx + 3, eye_y + 13), fill=darken(cfg["skin"], 0.2) + (255,), width=2)
    if cfg["expr"] == "surprised":
        d.ellipse((hx - 5, hy + 22, hx + 5, hy + 32), fill=(96, 34, 38, 255))
    else:
        d.arc((hx - 12, hy + 16, hx + 12, hy + 32), 15, 165,
              fill=(110, 44, 44, 255), width=3)
    if cfg["glasses"]:
        d.ellipse((hx - 22, eye_y - 9, hx - 2, eye_y + 9), outline=(40, 34, 40, 255), width=2)
        d.ellipse((hx + 2, eye_y - 9, hx + 22, eye_y + 9), outline=(40, 34, 40, 255), width=2)
        d.line((hx - 2, eye_y, hx + 2, eye_y), fill=(40, 34, 40, 255), width=2)
    if cfg["payot"]:
        for side in (-1, 1):
            px = hx + side * 26
            d.line((px, hy - 4, px + side * 4, hy + 22), fill=cfg["beard"] + (255,), width=6)
            d.ellipse((px - 3, hy + 18, px + 5, hy + 26), fill=cfg["beard"] + (255,))
    ht = cfg["hat"]
    hc = cfg["hatc"]
    if ht == "black":
        d.ellipse((hx - 37, hy - 42, hx + 37, hy - 26), fill=darken(hc, 0.05) + (255,))
        d.polygon([(hx - 25, hy - 28), (hx - 22, hy - 60), (hx + 22, hy - 60), (hx + 25, hy - 28)],
                  fill=hc + (255,))
        d.ellipse((hx - 22, hy - 62, hx + 22, hy - 54), fill=lighten(hc, 0.12) + (255,))
        d.rectangle((hx - 24, hy - 34, hx + 24, hy - 30), fill=(216, 176, 60, 255))
    elif ht == "shtreimel":
        d.ellipse((hx - 42, hy - 36, hx + 42, hy - 18), fill=hc + (255,))
        for j in range(7):
            ox = -34 + j * 11
            d.line((hx + ox, hy - 34, hx + ox + 3, hy - 20), fill=lighten(hc, 0.18) + (255,), width=3)
        d.ellipse((hx - 27, hy - 56, hx + 27, hy - 28), fill=darken(hc, 0.12) + (255,))
        d.arc((hx - 27, hy - 56, hx + 27, hy - 18), 190, 350, fill=lighten(hc, 0.25) + (255,), width=4)
    elif ht == "white":
        d.ellipse((hx - 36, hy - 40, hx + 36, hy - 24), fill=darken(hc, 0.12) + (255,))
        d.polygon([(hx - 23, hy - 28), (hx - 21, hy - 52), (hx + 21, hy - 52), (hx + 23, hy - 28)],
                  fill=hc + (255,))
        d.rectangle((hx - 22, hy - 36, hx + 22, hy - 32), fill=(180, 176, 160, 255))
    else:
        d.pieslice((hx - 31, hy - 55, hx + 31, hy - 5), 180, 360, fill=hc + (255,))
        d.arc((hx - 31, hy - 55, hx + 31, hy - 5), 185, 355, fill=lighten(hc, 0.3) + (255,), width=3)
        if ht == "yarmulke":
            for a in range(200, 350, 30):
                ra = math.radians(a)
                d.ellipse((hx + 20 * math.cos(ra) - 2, hy - 30 + 20 * math.sin(ra) - 2,
                           hx + 20 * math.cos(ra) + 2, hy - 30 + 20 * math.sin(ra) + 2),
                          fill=GOLD + (200,))
    cam = circle_mask(S, S, 64, 64, 59)
    ch.putalpha(ImageChops.multiply(ch.getchannel("A"), cam))
    bg.alpha_composite(ch)
    img.alpha_composite(bg)
    img.save(os.path.join(ART, "portrait_%02d.png" % i))


BANNERS = [
    dict(name="banner_crownheights", stops=[(0, "#2A1B46"), (0.5, "#7A3A6E"), (1, "#E08A4C")],
         far=(46, 36, 84, 220), near=(18, 16, 46, 255), win=(255, 202, 120, 190), accent=GOLD,
         motif="tower"),
    dict(name="banner_boropark", stops=[(0, "#123A6E"), (0.55, "#3E86B0"), (1, "#A8D8C0")],
         far=(30, 78, 110, 200), near=(12, 42, 72, 255), win=(255, 226, 150, 160), accent=(120, 220, 170),
         motif="trees"),
    dict(name="banner_lakewood", stops=[(0, "#123C44"), (0.55, "#3E8E78"), (1, "#C8D98A")],
         far=(34, 86, 74, 200), near=(14, 46, 42, 255), win=(255, 222, 140, 170), accent=(180, 226, 120),
         motif="trees"),
    dict(name="banner_jerusalem", stops=[(0, "#3A2050"), (0.5, "#B06A3E"), (1, "#F2CE84")],
         far=(120, 92, 78, 210), near=(72, 50, 48, 255), win=(255, 224, 160, 190), accent=GOLD,
         motif="dome"),
]


def make_banner(cfg):
    W, H = 512, 160
    img = multivgrad(W, H, cfg["stops"])
    d = ImageDraw.Draw(img)
    rng = random.Random(sum(ord(c) for c in cfg["name"]))
    img.alpha_composite(rgrad(W, H, tuple(cfg["accent"]) + (110,), tuple(cfg["accent"]) + (0,), 400, 40, 120))
    d = ImageDraw.Draw(img)
    d.ellipse((388, 26, 424, 62), fill=(255, 246, 214, 200))
    skyline(d, rng, W, H, 122, cfg["far"], cfg["win"], 30, 78, (30, 58))
    if cfg["motif"] == "dome":
        d.rectangle((190, 92, 250, 150), fill=cfg["near"])
        d.ellipse((183, 74, 257, 110), fill=cfg["near"])
        d.line((220, 74, 220, 60), fill=cfg["near"], width=3)
        david(d, 220, 56, 8, cfg["accent"] + (240,), 2)
    elif cfg["motif"] == "tower":
        d.rectangle((64, 78, 84, 150), fill=cfg["near"])
        d.rectangle((56, 52, 92, 80), fill=cfg["near"])
        d.ellipse((56, 44, 92, 70), fill=cfg["near"])
        d.line((56, 70, 92, 70), fill=(10, 10, 30, 255), width=3)
    else:
        for tx in (70, 150, 380, 460):
            d.rectangle((tx, 116, tx + 6, 150), fill=cfg["near"])
            for cy in (104, 92):
                r = 22 if cy == 104 else 17
                d.ellipse((tx + 3 - r, cy - r, tx + 3 + r, cy + r), fill=tuple(cfg["accent"]) + (210,))
    skyline(d, rng, W, H, H + 6, cfg["near"], cfg["win"], 44, 104, (36, 70))
    d.line((0, 128, W, 128), fill=tuple(cfg["accent"]) + (120,), width=2)
    img.putalpha(255)
    img.save(os.path.join(ART, cfg["name"] + ".png"))


def main():
    os.makedirs(ART, exist_ok=True)
    make_logo()
    make_splash()
    for size in (48, 72, 96, 144, 192, 512):
        make_icon(size)
    make_panel("panel.png")
    make_panel("panel_light.png", light=True)
    make_button("button.png", "normal")
    make_button("button_pressed.png", "pressed")
    make_button("button_gold.png", "gold")
    for fn in (make_coin, make_gem, make_record, make_star, make_trophy,
               make_lock, make_heart, make_shield, make_magnet, make_boost):
        fn()
    for i, cfg in enumerate(PORTRAITS, 1):
        make_portrait(i, cfg)
    for cfg in BANNERS:
        make_banner(cfg)


if __name__ == "__main__":
    main()
