import math
import os
import random

from PIL import Image, ImageChops, ImageFilter

SIZE = 256
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
os.makedirs(OUT, exist_ok=True)

rng = random.Random(4271)


def clamp(v):
    return max(0, min(255, int(v)))


def height_map():
    img = Image.new("L", (SIZE, SIZE))
    px = img.load()
    for y in range(SIZE):
        for x in range(SIZE):
            base = 128 + 12 * math.sin(x * 0.19) * math.cos(y * 0.17)
            grain = rng.randint(-9, 9)
            weave = 5 * math.sin((x + y) * 0.9) + 4 * math.sin((x - y) * 0.7)
            px[x, y] = clamp(base + grain + weave)
    return img.filter(ImageFilter.GaussianBlur(0.6))


def albedo_from_height(h):
    img = Image.new("RGB", (SIZE, SIZE))
    hp = h.load()
    op = img.load()
    for y in range(SIZE):
        for x in range(SIZE):
            v = hp[x, y]
            tone = 232 + (v - 128) * 0.18 + rng.randint(-3, 3)
            op[x, y] = (clamp(tone + 3), clamp(tone + 1), clamp(tone))
    return img


def normal_from_height(h):
    left = ImageChops.offset(h, 1, 0)
    right = ImageChops.offset(h, -1, 0)
    up = ImageChops.offset(h, 0, 1)
    down = ImageChops.offset(h, 0, -1)
    lp, rp, up_p, dp = left.load(), right.load(), up.load(), down.load()
    hp = h.load()
    img = Image.new("RGB", (SIZE, SIZE))
    op = img.load()
    for y in range(SIZE):
        for x in range(SIZE):
            dx = (rp[x, y] - lp[x, y]) / 255.0
            dy = (dp[x, y] - up_p[x, y]) / 255.0
            nx = -dx * 2.2
            ny = -dy * 2.2
            nz = 1.0
            length = math.sqrt(nx * nx + ny * ny + nz * nz)
            op[x, y] = (
                clamp((nx / length * 0.5 + 0.5) * 255),
                clamp((ny / length * 0.5 + 0.5) * 255),
                clamp((nz / length * 0.5 + 0.5) * 255),
            )
    return img


def specular_from_height(h):
    img = Image.new("L", (SIZE, SIZE))
    hp = h.load()
    op = img.load()
    for y in range(SIZE):
        for x in range(SIZE):
            op[x, y] = clamp(150 + (hp[x, y] - 128) * 0.8)
    return img.convert("RGB")


h = height_map()
albedo_from_height(h).save(os.path.join(OUT, "detail_albedo.png"), optimize=True)
normal_from_height(h).save(os.path.join(OUT, "detail_normal.png"), optimize=True)
specular_from_height(h).save(os.path.join(OUT, "detail_roughness.png"), optimize=True)
print("generated:", sorted(os.listdir(OUT)))
