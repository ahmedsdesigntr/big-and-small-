"""Draws the phone buttons' icons (white, 128 px) and the start-up picture.  python -I tools/make_touch_art.py"""
import math
from PIL import Image, ImageDraw

S = 512  # drawn big, saved small (smooth edges)
W = 40


def canvas():
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def line(d, pts, w=W):
    d.line(pts, fill="white", width=w, joint="curve")
    for x, y in (pts[0], pts[-1]):
        d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill="white")


def head(d, tip, angle, size=110):
    a = math.radians(angle)
    pts = [tip]
    for s in (2.55, -2.55):
        pts.append((tip[0] + size * math.cos(a + s), tip[1] + size * math.sin(a + s)))
    d.polygon(pts, fill="white")


def star(d, cx, cy, r, inner, n):
    pts = []
    for i in range(n * 2):
        a = -math.pi / 2 + i * math.pi / n
        k = r if i % 2 == 0 else r * inner
        pts.append((cx + k * math.cos(a), cy + k * math.sin(a)))
    d.polygon(pts, fill="white")


def jump(d):
    line(d, [(130, 270), (256, 150), (382, 270)], 52)
    line(d, [(130, 390), (256, 270), (382, 390)], 52)


def use(d):
    d.ellipse([201, 201, 311, 311], fill="white")
    d.ellipse([96, 96, 416, 416], outline="white", width=34)


def put_down(d):
    line(d, [(256, 90), (256, 300)])
    head(d, (256, 345), 90)
    line(d, [(110, 420), (402, 420)])


def throw(d):
    d.arc([80, 130, 420, 560], 200, 330, fill="white", width=W)
    head(d, (415, 250), 55)
    d.ellipse([60, 370, 170, 480], fill="white")


def hold(d):
    for x in (150, 256, 362):
        line(d, [(x, 110), (x, 330)], 36)
    line(d, [(90, 180), (422, 180)], 36)
    head(d, (256, 390), 90, 90)
    line(d, [(90, 440), (422, 440)], 36)


def let_go(d):
    line(d, [(130, 130), (382, 382)], 52)
    line(d, [(382, 130), (130, 382)], 52)


def pound(d):
    line(d, [(256, 70), (256, 260)], 64)
    head(d, (256, 345), 90, 150)
    line(d, [(70, 420), (442, 420)])
    line(d, [(90, 300), (150, 345)], 28)
    line(d, [(422, 300), (362, 345)], 28)


def punch(d):
    star(d, 256, 256, 210, 0.45, 8)


def light(d):
    star(d, 230, 280, 200, 0.22, 4)
    star(d, 390, 130, 95, 0.22, 4)


def lock(d):
    d.ellipse([116, 116, 396, 396], outline="white", width=34)
    for a, b in [((256, 50), (256, 170)), ((256, 342), (256, 462)), ((50, 256), (170, 256)), ((342, 256), (462, 256))]:
        line(d, [a, b], 34)


def unlock(d):
    d.ellipse([116, 116, 396, 396], outline="white", width=34)
    line(d, [(196, 196), (316, 316)], 34)
    line(d, [(316, 196), (196, 316)], 34)


def together(d):
    d.ellipse([60, 156, 300, 396], outline="white", width=46)
    d.ellipse([212, 116, 452, 356], outline="white", width=46)


def flap(d):
    for s_ in (-1, 1):
        for dx, dy, w, h in [(120, -90, 120, 70), (140, 0, 105, 55), (100, 80, 75, 42)]:
            x, y = 256 + s_ * dx, 256 + dy
            d.ellipse([x - w, y - h, x + w, y + h], fill="white")
    d.ellipse([232, 150, 280, 390], fill="white")

def spirit(d):
    d.pieslice([126, 80, 386, 340], 180, 360, fill="white")
    d.polygon([(126, 210), (386, 210), (386, 440), (343, 395), (300, 440), (256, 395), (212, 440), (170, 395), (126, 440)], fill="white")
    for x in (190, 282):
        d.ellipse([x, 190, x + 40, 250], fill=(0, 0, 0, 0))


def rise(d):
    line(d, [(256, 170), (256, 420)], 56)
    head(d, (256, 80), -90, 150)


def sink(d):
    line(d, [(256, 92), (256, 342)], 56)
    head(d, (256, 432), 90, 150)


def leap(d):
    d.arc([80, 140, 400, 520], 180, 330, fill="white", width=W)
    head(d, (405, 300), 70)
    d.ellipse([46, 316, 126, 396], fill="white")


def recall(d):
    d.arc([140, 120, 420, 400], 180, 90, fill="white", width=W)
    line(d, [(160, 400), (280, 400)])
    head(d, (140, 345), 105)


def get_off(d):
    line(d, [(110, 130), (290, 130), (290, 290)])
    head(d, (290, 370), 90)
    line(d, [(110, 420), (420, 420)])


def shoulder(d):
    d.ellipse([200, 50, 312, 162], fill="white")
    d.ellipse([168, 185, 344, 320], fill="white")
    d.pieslice([70, 320, 442, 620], 180, 360, fill="white")

def swap(d):
    d.arc([90, 90, 422, 422], 200, 340, fill="white", width=W)
    head(d, (426, 215), 80)
    d.arc([90, 90, 422, 422], 20, 160, fill="white", width=W)
    head(d, (86, 297), -100)


def skip(d):
    for x in (90, 230):
        d.polygon([(x, 130), (x + 170, 256), (x, 382)], fill="white")
    line(d, [(430, 135), (430, 377)])


def pause(d):
    for x in (150, 290):
        d.rounded_rectangle([x, 110, x + 74, 402], radius=20, fill="white")


def hint(d):
    d.ellipse([136, 60, 376, 300], outline="white", width=W)
    for y in (350, 410):
        line(d, [(206, y), (306, y)], 34)
    line(d, [(256, 180), (256, 300)], 30)


ICONS = [jump, use, put_down, throw, hold, let_go, pound, punch, light, lock, unlock, together, flap, spirit,
         rise, sink, leap, recall, get_off, shoulder, swap, skip, pause, hint]
for f in ICONS:
    im, d = canvas()
    f(d)
    im.resize((128, 128), Image.LANCZOS).save("ui/icons/touch/%s.png" % f.__name__)

# the start-up picture: the logo, at its own size, on the menu's night
logo = Image.open("ui/logo.png").convert("RGBA")
size = (1600, 900)
night = Image.new("RGBA", size, (21, 17, 28, 255))
yy, xx = __import__("numpy").mgrid[0:900, 0:1600]
import numpy as np
d = np.sqrt(((xx - 800) / 720.0) ** 2 + ((yy - 440) / 460.0) ** 2)
glow = np.clip(1.0 - d, 0, 1) ** 1.4
base = np.array(night)[..., :3].astype(float)
light = np.array([58, 44, 92], float)
mix = base + (light - base) * glow[..., None]
mix += np.random.default_rng(1).uniform(-0.6, 0.6, mix.shape)   # no bands in the gradient
night = Image.fromarray(np.dstack([np.clip(mix, 0, 255), np.full((900, 1600), 255)]).astype("uint8"), "RGBA")
night.alpha_composite(logo, ((1600 - logo.width) // 2, (900 - logo.height) // 2))
night.convert("RGB").save("ui/boot_splash.png")
print(len(ICONS), "icons and the start-up picture")
