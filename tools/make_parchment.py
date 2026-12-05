"""Draws the torn parchment: ui/parchment/full.png and piece_0..5.png (3 columns x 2 rows, torn apart).

  python tools/make_parchment.py            (needs: pillow, numpy)

Every piece is a full-size transparent PNG, so the six stack exactly into the whole parchment.
The picture is "the Kings' Seal": a crown (giants) and wings (fairies) joined in a circle of runes.
No text is baked in: the secret is shown by ui/parchment.gd as a normal Label (Settings.TEXTS).
Change SEED to get a different tearing and paper.
"""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SEED = 11
W, H = 1536, 1024                 # designed at this size, saved at OUT_SCALE
OUT_SCALE = 0.75
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'ui', 'parchment')
rng = np.random.default_rng(SEED); rnd = random.Random(SEED)


def noise(scale, seed):
    """smooth value noise in [-1, 1] at the full canvas size."""
    r = np.random.default_rng(seed)
    small = r.random((max(2, H // scale + 2), max(2, W // scale + 2))).astype(np.float32)
    img = Image.fromarray((small * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)
    return np.asarray(img, dtype=np.float32) / 127.5 - 1.0


def fbm(seed, scales=(256, 128, 64, 32, 16, 8)):
    out = np.zeros((H, W), np.float32); amp = 1.0; tot = 0.0
    for i, s in enumerate(scales):
        out += amp * noise(s, seed + i); tot += amp; amp *= 0.55
    return out / tot


def jag(n, amp, seed):
    """a jagged 1D line (offsets in px): coarse waves plus fine teeth."""
    r = np.random.default_rng(seed); out = np.zeros(n, np.float32)
    for scale, a in ((160, 1.0), (60, 0.6), (22, 0.45), (7, 0.30)):
        pts = r.random(n // scale + 3).astype(np.float32) * 2 - 1
        out += a * np.interp(np.arange(n), np.linspace(0, n - 1, len(pts)), pts)
    return out / 2.35 * amp


# ---------------------------------------------------------------- paper
def paper():
    base = np.array([228, 204, 160], np.float32)
    mot = fbm(SEED + 100)
    img = np.ones((H, W, 3), np.float32) * base
    img *= (1 + 0.09 * mot)[..., None]
    img *= (1 - 0.18 * np.clip(fbm(SEED + 200, (400, 200)) + 0.25, 0, 1))[..., None]            # big dark stains
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    d = np.sqrt(((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2)
    img *= (1 - 0.32 * np.clip(d - 0.55, 0, 1) ** 1.4)[..., None]                               # darker towards the edges
    img[..., 0] *= 1.0; img[..., 2] *= (1 - 0.10 * np.clip(d - 0.5, 0, 1))                      # warm the edges
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
    dr = ImageDraw.Draw(im, 'RGBA')
    for _ in range(5):                                                                          # water-stain rings
        cx, cy, r = rnd.randint(150, W - 150), rnd.randint(120, H - 120), rnd.randint(50, 150)
        dr.ellipse([cx - r, cy - r * 0.8, cx + r, cy + r * 0.8], outline=(150, 105, 60, 38), width=rnd.randint(3, 7))
    for _ in range(1400):                                                                       # fibres
        x, y = rnd.randint(0, W), rnd.randint(0, H); a = rnd.random() * 6.28; l = rnd.randint(6, 28)
        c = (110, 80, 45, 26) if rnd.random() < 0.55 else (250, 240, 215, 34)
        dr.line([x, y, x + math.cos(a) * l, y + math.sin(a) * l], fill=c, width=1)
    for _ in range(2600):                                                                       # specks
        x, y = rnd.randint(0, W), rnd.randint(0, H); r = rnd.choice((1, 1, 1, 2))
        dr.ellipse([x, y, x + r, y + r], fill=(70, 45, 25, rnd.randint(40, 120)))
    return im.filter(ImageFilter.GaussianBlur(0.5))


# ---------------------------------------------------------------- ink drawing (on an L mask at 2x)
K = 2


def ink_layer():
    m = Image.new('L', (W * K, H * K), 0); d = ImageDraw.Draw(m)
    def L(pts, w=3): d.line([(x * K, y * K) for x, y in pts], fill=255, width=int(w * K), joint='curve')
    def poly(pts, w=3, close=True):
        pts = list(pts) + ([pts[0]] if close else []); L(pts, w)
    def circ(cx, cy, r, w=3, fill=False):
        bb = [(cx - r) * K, (cy - r) * K, (cx + r) * K, (cy + r) * K]
        d.ellipse(bb, outline=255, width=int(w * K), fill=255 if fill else None)
    def ell_pts(cx, cy, a, b, ang, n=36):
        ca, sa = math.cos(ang), math.sin(ang)
        return [(cx + a * math.cos(t) * ca - b * math.sin(t) * sa, cy + a * math.cos(t) * sa + b * math.sin(t) * ca) for t in np.linspace(0, 2 * math.pi, n, endpoint=False)]
    def star(cx, cy, r, n=8, inner=0.42, w=3):
        pts = []
        for i in range(n * 2):
            rr = r if i % 2 == 0 else r * inner; a = math.pi * i / n - math.pi / 2
            pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
        poly(pts, w)
    # double frame and corner ornaments
    for inset, w in ((52, 6), (72, 2.5)):
        poly([(inset, inset), (W - inset, inset), (W - inset, H - inset), (inset, H - inset)], w)
    for cx, cy, sx, sy in ((72, 72, 1, 1), (W - 72, 72, -1, 1), (72, H - 72, 1, -1), (W - 72, H - 72, -1, -1)):
        for r in (20, 34):
            ang = np.linspace(0, math.pi / 2, 12); L([(cx + sx * r * math.cos(a), cy + sy * r * math.sin(a)) for a in ang], 2.5)
        circ(cx + sx * 8, cy + sy * 8, 4, 2, True)
    # runic rings around the centre
    cx, cy = W / 2, H / 2
    circ(cx, cy, 338, 6); circ(cx, cy, 324, 2); circ(cx, cy, 252, 3); circ(cx, cy, 246, 1.5)
    for i in range(40):
        a = 2 * math.pi * i / 40; r0, r1 = 262, 312; k = rnd.randint(0, 5)
        ux, uy = math.cos(a), math.sin(a); px, py = -uy, ux
        x0, y0, x1, y1 = cx + ux * r0, cy + uy * r0, cx + ux * r1, cy + uy * r1
        L([(x0, y0), (x1, y1)], 3)
        if k in (1, 3, 5): L([(x0 + ux * 14 + px * 12, y0 + uy * 14 + py * 12), (x0 + ux * 30, y0 + uy * 30), (x0 + ux * 14 - px * 12, y0 + uy * 14 - py * 12)], 3)
        if k in (2, 4): L([(x0 + ux * 34 - px * 12, y0 + uy * 34 - py * 12), (x0 + ux * 34 + px * 12, y0 + uy * 34 + py * 12)], 3)
        if k == 0: circ(x1 - ux * 12, y1 - uy * 12, 6, 2.5)
        if k == 5: L([(x0 + ux * 8 - px * 10, y0 + uy * 8 - py * 10), (x0 + ux * 8 + px * 10, y0 + uy * 8 + py * 10)], 3)
    # the union: two circles, a crown in one and wings in the other, a star where they meet
    circ(cx - 78, cy, 168, 5); circ(cx + 78, cy, 168, 5)
    crown = [(-60, 62), (-60, 8), (-36, 38), (-20, -38), (0, 24), (20, -38), (36, 38), (60, 8), (60, 62)]
    ox, oy = cx - 136, cy - 6
    poly([(ox + x, oy + y) for x, y in crown], 5)
    L([(ox - 60, oy + 62), (ox + 60, oy + 62)], 5); L([(ox - 60, oy + 76), (ox + 60, oy + 76)], 3)
    for x, y in ((-20, -38), (20, -38), (-60, 8), (60, 8), (0, 24)): circ(ox + x, oy + y - 8, 7, 3)
    wx, wy = cx + 136, cy + 40
    for i, (ang, ln) in enumerate(((-2.3, 150), (-1.95, 170), (-1.6, 178), (-1.25, 166), (-0.9, 140))):
        ex, ey = wx + math.cos(ang) * ln, wy + math.sin(ang) * ln
        mx, my = (wx + ex) / 2, (wy + ey) / 2
        poly(ell_pts(mx, my, ln / 2, 18, ang), 4)
        L([(wx, wy), (ex, ey)], 2)
    circ(wx, wy, 12, 4, True)
    star(cx, cy, 64, 8, 0.42, 5); circ(cx, cy, 20, 3); circ(cx, cy, 6, 3, True)
    # crescent moon and stars above, banner below
    mx, my = cx, 150
    circ(mx, my, 44, 4, True)
    e = Image.new('L', (W * K, H * K), 0); ed = ImageDraw.Draw(e)
    ed.ellipse([(mx + 16 - 38) * K, (my - 8 - 38) * K, (mx + 16 + 38) * K, (my - 8 + 38) * K], fill=255)
    m = Image.composite(Image.new('L', m.size, 0), m, e); d = ImageDraw.Draw(m)
    for sx_, sy_, r in ((cx - 190, 140, 14), (cx - 120, 105, 9), (cx + 120, 105, 9), (cx + 190, 140, 14), (cx - 260, 175, 8), (cx + 260, 175, 8)):
        star(sx_, sy_, r, 4, 0.3, 2.5)
    banner = [(cx - 300, 884), (cx + 300, 884), (cx + 330, 916), (cx + 300, 948), (cx - 300, 948), (cx - 330, 916)]
    poly(banner, 4); L([(cx - 280, 894), (cx + 280, 894)], 1.5); L([(cx - 280, 938), (cx + 280, 938)], 1.5)
    for row, yy in enumerate((908, 926)):                                                      # lines of "writing" nobody can read
        x = cx - 270
        while x < cx + 262:
            ln = rnd.randint(14, 54)
            pts = [(x + i, yy + math.sin(i * 0.9 + rnd.random()) * 3.2) for i in range(0, ln, 3)]
            L(pts, 2); x += ln + rnd.randint(8, 18)
    # vines left and right
    for sx in (-1, 1):
        bx = cx + sx * 560
        pts = [(bx + math.sin(y / 38.0) * 18 * sx, y) for y in range(150, 880, 6)]
        L(pts, 3)
        for y in range(190, 860, 52):
            px = bx + math.sin(y / 38.0) * 18 * sx; side = 1 if (y // 52) % 2 else -1
            poly(ell_pts(px + side * 26, y, 24, 9, 0.5 * side), 2.5)
            L([(px, y), (px + side * 40, y - 8 * side)], 2)
    # a few star-dust dots and small marks in the margins
    for _ in range(80):
        x, y = rnd.randint(100, W - 100), rnd.randint(100, H - 100)
        if abs(x - cx) < 400 and 60 < y < 960: continue
        r = rnd.choice((2, 2, 3)); d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=255)
    return m.resize((W, H), Image.LANCZOS)


def build():
    base = np.asarray(paper(), np.float32)
    ink = np.asarray(ink_layer(), np.float32) / 255.0
    rough = 0.78 + 0.22 * np.clip(noise(3, SEED + 5) * 0.5 + 0.5, 0, 1)                        # ink that skips and pools a little
    bleed = np.asarray(Image.fromarray((ink * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.6)), np.float32) / 255.0
    a = np.clip(ink * rough * 0.9 + bleed * 0.25, 0, 1)[..., None]
    ink_col = np.array([54, 34, 20], np.float32)
    art = base * (1 - a) + ink_col * a
    art = art * (1 - 0.10 * np.clip(fbm(SEED + 300, (64, 32)) * 0.5 + 0.5, 0, 1))[..., None]    # age spots over everything
    return np.clip(art, 0, 255)


def masks():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    ix, iy = np.arange(W), np.arange(H)
    bx1 = 512 + jag(H, 34, SEED + 1); bx2 = 1024 + jag(H, 34, SEED + 2); by = 512 + jag(W, 30, SEED + 3)
    L_, R_ = 16 + jag(H, 11, SEED + 4), W - 16 + jag(H, 11, SEED + 5); T_, B_ = 16 + jag(W, 11, SEED + 6), H - 16 + jag(W, 11, SEED + 7)
    col = (xx > bx1[iy][:, None]).astype(int) + (xx > bx2[iy][:, None]).astype(int)
    row = (yy > by[ix][None, :]).astype(int)
    idx = row * 3 + col
    d_seam = np.minimum(np.minimum(np.abs(xx - bx1[iy][:, None]), np.abs(xx - bx2[iy][:, None])), np.abs(yy - by[ix][None, :]))
    d_out = np.minimum(np.minimum(xx - L_[iy][:, None], R_[iy][:, None] - xx), np.minimum(yy - T_[ix][None, :], B_[ix][None, :] - yy))
    return idx, d_seam, d_out


def finish(art, alpha, rim_pale, rim_burn):
    """torn edges: pale fibres where paper was ripped apart, scorched brown on the outer border."""
    img = art.copy()
    n = np.clip(noise(4, SEED + 9) * 0.5 + 0.5, 0, 1)
    pale = np.array([246, 238, 216], np.float32); burn = np.array([92, 60, 34], np.float32)
    t = np.clip(rim_pale, 0, 1)[..., None] * (0.55 + 0.45 * n[..., None])
    img = img * (1 - t * 0.9) + pale * t * 0.9
    b = np.clip(rim_burn, 0, 1)[..., None]
    img = img * (1 - b * 0.7) + burn * b * 0.7
    out = np.dstack([np.clip(img, 0, 255), np.clip(alpha, 0, 1) * 255]).astype(np.uint8)
    return Image.fromarray(out, 'RGBA')


def save(im, name):
    if OUT_SCALE != 1:
        im = im.resize((int(W * OUT_SCALE), int(H * OUT_SCALE)), Image.LANCZOS)
    im.save(os.path.join(OUT, name), optimize=True)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    art = build(); idx, d_seam, d_out = masks()
    outer_a = np.clip((d_out - 0.5) / 1.5, 0, 1)
    burn = np.clip(1 - d_out / 26.0, 0, 1) ** 1.5                                       # scorch just inside the outer tear
    full_pale = np.clip(1 - np.abs(d_out - 1) / 7.0, 0, 1) * 0.8
    save(finish(art, outer_a, full_pale, burn), 'full.png')
    for i in range(6):
        gap = 3.0
        a = (idx == i) * outer_a * np.clip((d_seam - gap) / 1.5, 0, 1)
        rim = np.clip(1 - (d_seam - gap) / 9.0, 0, 1) * (d_seam > gap)                 # fibres along every ripped seam
        rim = np.maximum(rim, np.clip(1 - np.abs(d_out - 1) / 7.0, 0, 1) * 0.8)
        save(finish(art, a, rim, burn), 'piece_%d.png' % i)
    print('written', OUT)
