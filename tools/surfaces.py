#!/usr/bin/env python3
"""Rechnet die Oberflaechen der Welt aus: assets/surfaces/<name>.webp.

Jedes Bild kachelt nahtlos. Rot und Gruen sind die Neigung (Normale), Blau ist
die Helligkeit der Farbe (128 = unveraendert), Alpha die Rauheit. Farbe geben
die Formen selbst dazu (assets/shaders/surface.gdshaderinc).
Dazu Karten mit Durchsicht: Laub, Nadelzweig, Farn, Rauch.

    python3 tools/surfaces.py [name ...]
"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

N = 1024
OUT = __file__.rsplit("/", 2)[0] + "/assets/surfaces/" if "/" in __file__ else "assets/surfaces/"
Y, X = np.mgrid[0:N, 0:N] / N


def rnd(seed):
    return np.random.default_rng(seed)


def noise(seed, beta=2.0, lo=1, hi=9999, sx=1.0, sy=1.0):
    """Rauschen mit Potenzspektrum, -1..1, kachelt. sx, sy strecken es."""
    r = rnd(seed)
    fy = np.fft.fftfreq(N, 1 / N)[:, None] * sy
    fx = np.fft.fftfreq(N, 1 / N)[None, :] * sx
    f = np.hypot(fx, fy)
    amp = np.where((f >= lo) & (f <= hi), np.maximum(f, 1e-6) ** (-beta / 2 - 0.5), 0)
    n = np.fft.ifft2(np.fft.fft2(r.normal(size=(N, N))) * amp).real
    n -= n.mean()
    return np.clip(n / (n.std() * 2.6), -1, 1)


def warp(img, ax, ay, k):
    return map_coordinates(img, [(Y * N + ay * k) % N, (X * N + ax * k) % N], order=1, mode="wrap")


def cells(seed, n, jitter=0.85, sx=1, sy=1, wx=None, wy=None):
    """Zellen (n mal n): Abstand 1, Abstand 2, Nummer der Zelle."""
    r = rnd(seed)
    gx, gy = np.meshgrid(np.arange(n * sx), np.arange(n * sy))
    p = np.stack([(gx + 0.5 + (r.random(gx.shape) - 0.5) * jitter) / (n * sx),
                  (gy + 0.5 + (r.random(gx.shape) - 0.5) * jitter) / (n * sy)], -1).reshape(-1, 2) % 1.0
    q = np.stack([(X + (0 if wx is None else wx)) % 1.0, (Y + (0 if wy is None else wy)) % 1.0], -1).reshape(-1, 2)
    m = np.array([sx, sy]) / max(sx, sy)
    t = cKDTree(p * m, boxsize=m)
    d, i = t.query(np.minimum(q * m, m * (1 - 1e-9)), k=2, workers=-1)
    s = n * max(sx, sy)
    return d[:, 0].reshape(N, N) * s, d[:, 1].reshape(N, N) * s, i[:, 0].reshape(N, N)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blur(h, s):
    return gaussian_filter(h, s, mode="wrap")


def save(name, h, lum, rough, bump):
    """h in 0..1, bump: wie steil."""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * bump * N / 256
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * bump * N / 256
    l = np.sqrt(dx * dx + dy * dy + 1)
    # Vertiefungen sind dunkler (Schmutz, Schatten).
    ao = np.clip((h - blur(h, 10)) * 1.6, -0.35, 0.2)
    lum = np.clip(lum + ao * 0.8, 0.05, 1.95)
    lum /= lum.mean()
    im = np.stack([-dx / l * 0.5 + 0.5, dy / l * 0.5 + 0.5, lum * 0.5, np.clip(rough, 0.04, 1)], -1)
    q = np.array([127, 127, 100, 60])
    a = np.round(np.clip(im, 0, 1) * q) / q
    Image.fromarray((a * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT + name + ".webp", lossless=True, quality=70, method=4, exact=True)
    print(name)


def wood():
    w = noise(1, 2.6, 1, 6)
    rings = X * 9 + w * 0.8 + noise(2, 2.2, 1, 40, sx=1, sy=9) * 0.7
    g = 0.5 + 0.5 * np.sin(rings * 2 * np.pi)
    fib = noise(3, 0.7, 30, 500, sx=1, sy=26)
    crack = step(0.55, 0.8, noise(4, 1.2, 8, 120, sx=1, sy=22))
    h = 0.55 + 0.22 * g ** 2 + 0.2 * fib - 0.5 * crack
    lum = 1 + 0.22 * (g - 0.5) + 0.2 * fib - 0.45 * crack + 0.18 * noise(5, 2, 1, 12)
    save("wood", h, lum, 0.62 + 0.14 * fib + 0.2 * crack - 0.08 * g, 1.5)


def planks():
    n = 8
    row = np.floor(X * n).astype(int)
    r = rnd(11)
    off = r.random(n)[row]
    w = noise(12, 2.6, 1, 6)
    rings = X * n * 2.2 + off * 9 + w * 0.6 + noise(13, 2.0, 1, 60, sx=1, sy=9) * 0.6
    g = 0.5 + 0.5 * np.sin(rings * 2 * np.pi)
    fib = noise(14, 0.7, 30, 500, sx=1, sy=26)
    f = np.abs((X * n) % 1 - 0.5) * 2
    gap = step(0.90, 0.985, f)
    end = (Y + off) % 1.0
    joint = step(0.0045, 0.0015, np.abs(end - 0.5))
    nail = np.zeros_like(X)
    for u in (0.25, 0.75):
        nail = np.maximum(nail, step(0.05, 0.03, np.hypot((X * n) % 1 - u, (end - 0.52) * n)))
    edge = 1 - step(0.70, 0.95, f) * 0.25
    h = (0.5 + 0.14 * g + 0.16 * fib) * edge + (off - 0.5) * 0.12 - np.maximum(gap, joint) * 0.9 - nail * 0.12
    lum = (1 + 0.16 * (g - 0.5) + 0.16 * fib + (off - 0.5) * 0.45) * (1 - 0.82 * np.maximum(gap, joint)) * (1 - 0.5 * nail)
    lum *= 1 + 0.22 * noise(15, 2, 1, 10)
    save("planks", h, lum, 0.6 + 0.12 * fib + 0.3 * gap, 1.5)


def plaster():
    big = noise(21, 2.2, 1, 10)
    fine = noise(22, 0.8, 40, 400)
    mid = noise(23, 1.4, 8, 60)
    d1, d2, i = cells(24, 5, 1.0, wx=noise(25, 2, 2, 40) * 0.03, wy=noise(26, 2, 2, 40) * 0.03)
    line = step(0.035, 0.0, d2 - d1) * step(0.1, 0.5, big)
    chip = step(0.62, 0.70, noise(27, 1.8, 3, 60))
    h = 0.6 + 0.07 * fine + 0.12 * mid - 0.35 * line - 0.35 * chip
    drip = noise(28, 1.6, 2, 60, sx=1, sy=7)
    lum = 1 + 0.10 * mid + 0.05 * fine + 0.13 * drip - 0.35 * line - 0.28 * chip + 0.09 * big
    save("plaster", h, lum, 0.86 + 0.06 * fine + 0.05 * chip, 1.6)


def stone():
    a = noise(31, 1.7, 2, 300)
    pits = step(0.35, 0.75, noise(32, 0.9, 20, 200))
    spec = noise(33, 0.2, 80, 500)
    vein = step(0.05, 0.0, np.abs(noise(34, 2.2, 2, 60)))
    h = 0.6 + 0.35 * a - 0.28 * pits + 0.05 * spec
    lum = 1 + 0.16 * a + 0.09 * spec - 0.18 * pits + 0.12 * vein + 0.12 * noise(35, 2.2, 1, 6)
    save("stone", h, lum, 0.78 + 0.1 * spec + 0.1 * pits, 1.9)


def tile():
    nx, ny = 10, 8
    row = np.floor(Y * ny)
    u = (X * nx + 0.0 * (row % 2)) % 1
    v = (Y * ny) % 1
    r = rnd(41)
    pick = r.random((ny, nx))[row.astype(int) % ny, np.floor(X * nx).astype(int) % nx]
    dome = np.sqrt(np.clip(1 - ((u - 0.5) * 2.05) ** 2, 0, 1))
    lip = step(0.90, 0.99, v)
    h = 0.12 + 0.62 * dome * (0.72 + 0.28 * v) - 0.45 * lip + 0.04 * noise(42, 1.2, 10, 200)
    moss = step(0.2, 0.8, noise(43, 1.9, 2, 80)) * (1 - dome * 0.6)
    lum = 1 + (pick - 0.5) * 0.42 + 0.10 * noise(44, 1.4, 6, 200) - 0.65 * lip - 0.5 * step(0.35, 0.0, dome) - 0.2 * moss
    save("tile", h, lum, 0.42 + 0.3 * moss + 0.12 * noise(45, 1, 8, 200) + 0.3 * lip, 2.6)


def metal():
    s = noise(51, 0.6, 20, 500, sx=1, sy=14)
    rust = step(0.35, 0.75, noise(52, 1.7, 3, 200))
    dent = blur(step(0.5, 0.8, noise(53, 1.2, 8, 40)), 3)
    h = 0.6 + 0.05 * s - 0.15 * dent + 0.12 * rust * noise(54, 0.6, 60, 400)
    lum = 1 + 0.10 * s - 0.35 * rust - 0.12 * dent + 0.1 * noise(55, 2, 1, 12)
    save("metal", h, lum, 0.34 + 0.1 * s + 0.42 * rust, 1.3)


def moss():
    r = rnd(61)
    h = np.zeros((N, N))
    big = Image.new("F", (N, N))
    d = ImageDraw.Draw(big)
    pts = r.random((15000, 2)) * N
    order = np.sort(r.random(15000))
    for (x, y), k in zip(pts, order):
        a = r.random() * 6.283
        l = 9 + 17 * r.random()
        bx, by = np.cos(a) * l, np.sin(a) * l
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if -40 < x + ox < N + 40 and -40 < y + oy < N + 40:
                    d.line([(x + ox, y + oy), (x + ox + bx, y + oy + by)], fill=float(0.25 + 0.75 * k), width=2 if k < 0.6 else 3)
    h = np.asarray(big, float)
    clump = noise(62, 1.8, 3, 40)
    lum = 0.55 + 0.75 * h + 0.3 * clump + 0.12 * noise(63, 0.3, 60, 500)
    save("grass", blur(h, 0.7) * 0.6 + 0.3 * clump, lum, 0.86 - 0.12 * h, 1.5)


def cloth():
    n = 64
    u, v = X * n, Y * n
    over = (np.floor(u) + np.floor(v)) % 2
    a = np.abs(np.sin(u * np.pi))
    b = np.abs(np.sin(v * np.pi))
    h = np.where(over > 0, a ** 0.6 * (0.6 + 0.4 * b), b ** 0.6 * (0.6 + 0.4 * a))
    fold = noise(71, 2.6, 1, 10)
    lum = 0.72 + 0.4 * h + 0.13 * fold + 0.12 * noise(72, 1.0, 10, 300)
    save("cloth", h * 0.3 + fold * 0.6, lum, 0.92 - 0.1 * h, 1.0)


def paving():
    wx = noise(81, 2.2, 1, 40) * 0.012
    wy = noise(82, 2.2, 1, 40) * 0.012
    d1, d2, i = cells(83, 6, 0.75, wx=wx, wy=wy)
    r = rnd(84)
    t = r.random(i.max() + 1)[i]
    tx = (r.random(i.max() + 1)[i] - 0.5)
    ty = (r.random(i.max() + 1)[i] - 0.5)
    e = d2 - d1 + noise(85, 1.4, 10, 200) * 0.035
    top = step(0.02, 0.12, e)
    rough = noise(86, 1.6, 3, 300)
    pits = step(0.4, 0.8, noise(87, 0.9, 20, 200))
    grit = noise(88, 0.4, 60, 500)
    tilt = ((X * 6) % 1 - 0.5) * tx * 0.10 + ((Y * 6) % 1 - 0.5) * ty * 0.10
    crack = step(0.03, 0.0, np.abs(noise(89, 2.4, 2, 90))) * (t > 0.6)
    h = top * (0.75 + 0.10 * (t - 0.5) + 0.10 * rough - 0.08 * pits - 0.18 * crack) + (1 - top) * (0.12 + 0.12 * grit) + tilt * top * 0.5
    lum = top * (1.05 + (t - 0.5) * 0.5 + 0.18 * rough + 0.12 * grit - 0.22 * pits - 0.35 * crack) + (1 - top) * (0.42 + 0.16 * grit)
    save("paving", h, lum, 0.95 - top * (0.30 + 0.10 * t) + 0.12 * rough, 2.6)


def dirt():
    base = noise(91, 1.7, 2, 300)
    grit = noise(92, 0.3, 80, 512)
    h = 0.35 + 0.16 * base + 0.06 * grit
    lum = 0.95 + 0.22 * base + 0.18 * grit
    rough = np.full((N, N), 0.95)
    for seed, n, keep, size in ((93, 34, 0.30, 0.40), (94, 16, 0.25, 0.40), (95, 70, 0.4, 0.42)):
        d1, d2, i = cells(seed, n, 0.9, wx=noise(seed + 100, 1.6, 6, 200) * 0.25 / n, wy=noise(seed + 200, 1.6, 6, 200) * 0.25 / n)
        r = rnd(seed)
        c = i.max() + 1
        s = (np.where(r.random(c) < keep, 0.45 + 0.55 * r.random(c), 0))[i] * size
        t = r.random(c)[i]
        k = np.where(s > 0, np.clip(1 - (d1 / np.maximum(s, 1e-3)) ** 2, 0, 1), 0)
        ball = np.sqrt(k)
        on = step(0.02, 0.2, k)
        h = np.maximum(h, h * (1 - on) + on * (0.36 + ball * 0.5 * (16 / n) ** 0.6))
        lum = lum * (1 - on) + on * (0.85 + 0.75 * (t - 0.4) + 0.12 * grit)
        rough = rough * (1 - on) + on * 0.72
    save("dirt", h, lum, rough, 2.4)


def clay():
    ny, nx = 12, 6
    row = np.floor(Y * ny)
    wx = noise(101, 1.8, 2, 80) * 0.006
    u = ((X + wx) * nx + 0.5 * (row % 2)) % 1
    v = ((Y + noise(102, 1.8, 2, 80) * 0.004) * ny) % 1
    e = np.minimum(np.minimum(u, 1 - u) * 2.0, np.minimum(v, 1 - v))
    brick = step(0.03, 0.12, e)
    cover = step(-0.15, 0.05, noise(103, 1.9, 1, 40))    # Putz ueber den Ziegeln
    fine = noise(104, 0.9, 20, 400)
    r = rnd(105)
    pick = r.random((ny, nx + 1))[row.astype(int) % ny, np.floor((X + wx) * nx + 0.5 * (row % 2)).astype(int) % nx]
    hb = 0.30 + 0.25 * brick + 0.06 * fine
    hp = 0.72 + 0.07 * fine + 0.12 * noise(106, 1.6, 4, 60)
    h = hb * (1 - cover) + hp * cover
    lb = (0.62 + 0.3 * brick + (pick - 0.5) * 0.25) + 0.10 * fine
    lp = 1.05 + 0.09 * fine + 0.12 * noise(107, 1.6, 2, 60)
    save("clay", h, lb * (1 - cover) + lp * cover, 0.9 + 0.05 * fine, 2.0)


def rock():
    a = noise(111, 2.0, 1, 200)
    ridge = 1 - np.abs(noise(112, 2.1, 2, 200)) * 2
    d1, d2, i = cells(113, 5, 1.0, wx=noise(114, 2, 2, 100) * 0.05, wy=noise(115, 2, 2, 100) * 0.05)
    crack = step(0.09, 0.0, d2 - d1)
    r = rnd(116)
    c = i.max() + 1
    plane = ((X * 5) % 1 - 0.5) * (r.random(c)[i] - 0.5) + ((Y * 5) % 1 - 0.5) * (r.random(c)[i] - 0.5)
    layer = np.sin((Y * 22 + a * 1.4) * 2 * np.pi) * 0.5 + 0.5
    h = 0.5 + 0.25 * a + 0.16 * ridge + 0.10 * layer - 0.45 * crack + 0.10 * (r.random(c)[i] - 0.5) + plane * 0.05
    lum = 1 + 0.22 * a + 0.12 * layer - 0.5 * crack + 0.15 * noise(117, 0.4, 60, 500) + 0.2 * (r.random(c)[i] - 0.5)
    save("rock", h, lum, 0.85 + 0.08 * a, 2.6)


def bark():
    wx = noise(121, 2.0, 1, 30) * 0.03
    d1, d2, i = cells(122, 7, 0.95, sx=2, sy=1, wx=wx)
    e = d2 - d1
    top = step(0.03, 0.40, e)
    fib = noise(123, 0.9, 12, 400, sx=1, sy=10)
    h = 0.15 + 0.7 * top + 0.14 * fib
    lum = 0.45 + 0.65 * top + 0.2 * fib + 0.12 * noise(124, 2, 1, 20)
    save("bark", h, lum, 0.93 - 0.08 * top, 2.6)


def sand():
    w = noise(131, 2.4, 1, 14)
    rip = 0.5 + 0.5 * np.sin((Y * 26 + w * 2.4 + X * 0) * 2 * np.pi)
    rip = rip ** 1.5
    grain = noise(132, 0.1, 100, 512)
    h = 0.4 + 0.09 * rip + 0.02 * grain + 0.2 * noise(133, 2.2, 1, 8)
    save("sand", h, 1 + 0.05 * (rip - 0.4) + 0.12 * grain + 0.08 * w, 0.93 + 0.05 * grain, 1.8)


def leather():
    d1, d2, i = cells(141, 40, 0.95, wx=noise(142, 2, 2, 60) * 0.006, wy=noise(143, 2, 2, 60) * 0.006)
    c = step(0.0, 0.28, d2 - d1)
    fold = noise(144, 2.2, 1, 30)
    h = 0.35 * c + 0.45 * fold
    save("leather", h, 0.8 + 0.22 * c + 0.16 * fold + 0.1 * noise(145, 1, 10, 200), 0.52 + 0.14 * (1 - c) + 0.10 * fold, 1.0)


def crystal():
    d1, d2, i = cells(151, 4, 1.0, sx=1, sy=1)
    r = rnd(152)
    c = i.max() + 1
    g = (X * 4 % 1 - 0.5) * (r.random(c)[i] - 0.5) + (Y * 4 % 1 - 0.5) * (r.random(c)[i] - 0.5)
    e = step(0.06, 0.0, d2 - d1)
    vein = step(0.06, 0.0, np.abs(noise(153, 2.2, 2, 60)))
    h = 0.5 + 0.6 * blur(g, 2) - 0.1 * e
    lum = 0.9 + 0.5 * e + 0.35 * vein + 0.3 * (r.random(c)[i] - 0.5) + 0.15 * noise(154, 1.6, 2, 60)
    save("crystal", h, lum, 0.16 + 0.12 * vein + 0.06 * noise(155, 1, 10, 200), 1.0)


# -- Karten mit Durchsicht ---------------------------------------------------

def card(name, im, size):
    a = np.asarray(im.resize((size, size), Image.LANCZOS)).astype(float)
    # Farbe unter die durchsichtigen Raender ziehen, sonst werden sie weiss.
    al = a[..., 3:] / 255
    col, w = a[..., :3] * al, al.copy()
    for s in (1, 2, 4, 8, 24):
        col += np.stack([gaussian_filter(col[..., k], s) for k in range(3)], -1) * 0.2
        w += gaussian_filter(w, (s, s, 0)) * 0.2
    rgb = np.where(al > 0.98, a[..., :3], col / np.maximum(w, 1e-4))
    out = np.concatenate([np.clip(rgb, 0, 255), a[..., 3:]], -1).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(OUT + name + ".webp", quality=90, method=4, alpha_quality=95)
    print(name)


def leaf(d, x, y, a, l, w, c, dark):
    ca, sa = np.cos(a), np.sin(a)
    p, q = [], []
    for i in range(9):
        t = i / 8
        b = w * np.sin(np.pi * t ** 0.8) ** 0.9
        p.append((x + ca * l * t - sa * b, y + sa * l * t + ca * b))
        q.append((x + ca * l * t + sa * b, y + sa * l * t - ca * b))
    d.polygon(p + q[::-1], fill=c)
    d.polygon(p + [(x + ca * l, y + sa * l), (x, y)], fill=dark)
    d.line([(x, y), (x + ca * l * 0.95, y + sa * l * 0.95)], fill=tuple(int(v * 1.25) if k < 3 else v for k, v in enumerate(dark)), width=3)


def g(r, base, spread):
    k = r.uniform(1 - spread, 1 + spread)
    return tuple(int(np.clip(v * k * r.uniform(0.93, 1.07), 0, 255)) for v in base) + (255,)


def leaves():
    r = rnd(201)
    M = 2048
    im = Image.new("RGBA", (M, M), (90, 110, 60, 0))
    d = ImageDraw.Draw(im)
    for layer in range(3):
        for b in range(9):
            a = r.uniform(0, 6.283)
            x, y = M / 2 + r.normal() * 60, M / 2 + r.normal() * 60
            pts = [(x, y)]
            for s in range(9):
                a += r.normal() * 0.16
                x += np.cos(a) * 92
                y += np.sin(a) * 92
                pts.append((x, y))
            d.line(pts, fill=(74, 58, 40, 255), width=9 - layer * 2)
            for i, (x, y) in enumerate(pts[1:]):
                for s in (-1, 1):
                    for q in range(2):
                        k = 0.55 + 0.2 * layer
                        c = g(r, (150 * k + 40, 165 * k + 40, 90 * k + 20), 0.18)
                        dark = tuple(int(v * 0.82) for v in c[:3]) + (255,)
                        leaf(d, x, y, a + s * r.uniform(0.5, 1.5), r.uniform(95, 150), r.uniform(20, 32), c, dark)
    m = np.hypot(*(np.mgrid[0:M, 0:M] / M - 0.5)) < 0.492
    al = np.asarray(im).copy()
    al[..., 3] = al[..., 3] * m
    card("leaves", Image.fromarray(al, "RGBA"), 1024)


def needles():
    """Ein Tannenwedel: Stiel unten in der Mitte, Spitze oben."""
    r = rnd(211)
    M = 2048
    im = Image.new("RGBA", (M, M), (60, 80, 50, 0))
    d = ImageDraw.Draw(im)

    def twig(x, y, a, l, w, dark):
        n = int(l / 9)
        for i in range(n):
            t = i / n
            px, py = x + np.cos(a) * l * t, y + np.sin(a) * l * t
            for s in (-1, 1):
                b = a + s * r.uniform(0.6, 1.0)
                ln = w * (1 - 0.55 * t) * r.uniform(0.8, 1.15)
                c = g(r, (118 * dark, 140 * dark, 92 * dark), 0.2)
                d.line([(px, py), (px + np.cos(b) * ln, py + np.sin(b) * ln)], fill=c, width=5)
        d.line([(x, y), (x + np.cos(a) * l, y + np.sin(a) * l)], fill=(88, 66, 46, 255), width=7)

    for i in range(22):
        t = i / 22
        y = M * (0.97 - 0.92 * t)
        l = M * 0.44 * (1 - t) ** 0.8 * (0.75 + 0.25 * min(1, t * 6)) + 50
        for s in (-1, 1):
            twig(M / 2, y, -np.pi / 2 + s * r.uniform(0.85, 1.1), l * r.uniform(0.85, 1.05), 62, r.uniform(0.75, 1.15))
    twig(M / 2, M * 0.98, -np.pi / 2, M * 0.94, 60, 1.1)
    card("needles", im, 1024)


def fern():
    r = rnd(221)
    M = 1024
    im = Image.new("RGBA", (M, M), (70, 100, 50, 0))
    d = ImageDraw.Draw(im)
    d.line([(M / 2, M), (M / 2, M * 0.03)], fill=(96, 100, 52, 255), width=10)
    for i in range(34):
        t = i / 34
        y = M * (0.96 - 0.92 * t)
        l = M * 0.46 * np.sin(np.pi * (0.12 + 0.88 * t) ** 0.75) ** 0.8 + 12
        for s in (-1, 1):
            a = -np.pi / 2 + s * 1.12
            for q in range(int(l / 17)):
                k = q * 17 / l
                px, py = M / 2 + np.cos(a) * l * k, y + np.sin(a) * l * k
                for w in (-1, 1):
                    c = g(r, (120, 160, 78), 0.14)
                    leaf(d, px, py, a + w * 0.95, 26 * (1.1 - k), 7, c, tuple(int(v * 0.8) for v in c[:3]) + (255,))
    card("fern", im, 512)


def blades():
    """Grasbueschel, unten der Boden."""
    r = rnd(231)
    M = 1024
    im = Image.new("RGBA", (M, M), (110, 130, 70, 0))
    d = ImageDraw.Draw(im)
    for i in range(170):
        x = M * r.uniform(0.12, 0.88)
        l = M * r.uniform(0.35, 0.95) * (1 - 1.1 * abs(x / M - 0.5))
        lean = r.normal() * 0.22 + (x / M - 0.5) * 0.7
        w = r.uniform(5, 10)
        k = 0.6 + 0.55 * i / 170
        c = g(r, (150 * k, 165 * k, 95 * k), 0.12)
        L, R = [], []
        for s in range(9):
            t = s / 8
            cx = x + lean * l * t * t
            cy = M - l * t
            L.append((cx - w * (1 - t), cy))
            R.append((cx + w * (1 - t), cy))
        d.polygon(L + R[::-1], fill=c)
    card("blades", im, 512)


def smoke():
    """Vier Rauchballen (2 x 2): Dichte im Alpha, Beleuchtung von oben in RGB."""
    out = np.zeros((1024, 1024, 4))
    for q in range(4):
        r = rnd(240 + q)
        M = 512
        y, x = np.mgrid[0:M, 0:M] / M - 0.5
        d = np.zeros((M, M))
        z = np.zeros((M, M))
        for i in range(60):
            a, l = r.uniform(0, 6.283), 0.29 * np.sqrt(r.random())
            s = r.uniform(0.07, 0.17)
            k = 1 - ((x - np.cos(a) * l) ** 2 + (y - np.sin(a) * l) ** 2) / (s * s)
            b = np.sqrt(np.clip(k, 0, 1)) * s
            z = np.maximum(z, b + r.random() * 0.05)
            d += np.clip(k, 0, 1) * 0.35
        n = noise(250 + q, 1.8, 2, 200)[:M, :M]
        d = np.clip(d * (1 + 0.5 * n), 0, 1)
        d = gaussian_filter(d, 5) * np.clip((0.47 - np.hypot(x, y)) * 6, 0, 1)
        h = gaussian_filter(z, 3) * 2.2 + n * 0.05
        ly = np.gradient(h, axis=0) * M
        lit = np.clip(0.62 + 0.24 * ly + 0.12 * n, 0.12, 1)
        oy, ox = (q // 2) * M, (q % 2) * M
        out[oy:oy + M, ox:ox + M] = np.stack([lit, lit, lit, np.clip(d, 0, 1) ** 1.2], -1)
    Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), "RGBA").save(OUT + "smoke.webp", quality=88, method=4, exact=True)
    print("smoke")


def grain():
    """Rauschen fuer Energie, Wolken und Risse: R weich, G grob, B Grate, A Zellraender."""
    d1, d2, i = cells(263, 9, 1.0, wx=noise(264, 2, 2, 60) * 0.03, wy=noise(265, 2, 2, 60) * 0.03)
    a = np.stack([noise(260, 2.4, 2, 300) * 0.5 + 0.5, noise(261, 1.6, 5, 400) * 0.5 + 0.5,
                  1 - np.clip(np.abs(noise(262, 2.0, 3, 200)) * 2.2, 0, 1), np.clip((d2 - d1) * 1.6, 0, 1)], -1)
    im = Image.fromarray((a * 255).astype(np.uint8), "RGBA").resize((512, 512), Image.BOX)
    im.save(OUT + "grain.png")
    print("grain")


ALL = [wood, planks, plaster, stone, tile, metal, moss, cloth, paving, dirt, clay, rock, bark, sand, leather, crystal,
       leaves, needles, fern, blades, smoke, grain]
if __name__ == "__main__":
    for f in ALL:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
