#!/usr/bin/env python3
"""Zieht echte Foto-Oberflaechen (CC0, siehe assets/photos/README.md) ueber die
gerechneten Bilder von tools/surfaces.py: Holz, Bohlen, Rinde, Stein, Fels,
Lehm, Putz, Ziegel, Pflaster und Erde der Bauten.
RG Neigung, B Helligkeit (Mittel 0.5), A Rauheit.

    python3 tools/surfaces.py        # zuerst die Grundlage
    python3 tools/photo_surfaces.py <Ordner mit den 2K-Bildern>
"""
import glob
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

N = 1024
OUT = "assets/surfaces/"
SRC = sys.argv[1].rstrip("/") + "/"


def pick(folder, *words):
    for w in words:
        for f in sorted(glob.glob(SRC + folder + "/*")):
            if w in f.rsplit("/", 1)[1].lower():
                return np.asarray(Image.open(f).convert("RGB").resize((2 * N, 2 * N), Image.LANCZOS), float) / 255


def blur(a, s):
    return gaussian_filter(a, s, mode="wrap")


def photo(folder):
    """Helligkeit ohne grosse Flecken, Neigung, Rauheit in 2K."""
    lum = pick(folder, "_diff", "_color").mean(-1)
    lum = lum / np.maximum(blur(lum, 180), 0.02) * 0.5
    nor = pick(folder, "_nor")
    return np.dstack([nor[..., 0], nor[..., 1], lum, pick(folder, "_rough")[..., 0]])


def half(a):
    return a.reshape(N, 2, N, 2, -1).mean((1, 3))


def old(name):
    return np.asarray(Image.open(OUT + name + ".webp").convert("RGBA"), float) / 255


def save(name, a, spread, rough=None):
    a = a.copy()
    b = a[..., 2]
    a[..., 2] = 0.5 + (b - b.mean()) / b.std() * spread
    if rough is not None:
        a[..., 3] += rough - a[..., 3].mean()
    Image.fromarray((np.clip(a, 0.01, 1) * 255).astype("uint8"), "RGBA").save(OUT + name + ".webp", quality=88, exact=True, alpha_quality=80)
    print(name)


def over(name, p, keep, spread, rough=None):
    """Foto auf das gerechnete Bild: `keep` = wie viel davon bleibt."""
    o = old(name)
    a = o.copy()
    a[..., :2] = 0.5 + (o[..., :2] - 0.5) * keep + (p[..., :2] - 0.5) * 1.1
    a[..., 2] = 0.5 * np.power(np.maximum(o[..., 2], 0.02) / 0.5, keep) * p[..., 2] / 0.5
    a[..., 3] = o[..., 3] * 0.5 + p[..., 3] * 0.5
    save(name, a, spread, rough if rough else o[..., 3].mean())


# Holz: einzelne Bretter aus dem Foto, die Fasern stehen senkrecht.
w = photo("brown_planks_04_2k_jpg")
line = pick("brown_planks_04_2k_jpg", "_diff").mean(-1).mean(1)
dark = [y for y in range(20, 2 * N - 20) if line[y] == line[y - 20:y + 20].min() and line[y] < line.mean() * 0.8]
cuts = [(a + 26, b - 26) for a, b in zip(dark, dark[1:]) if b - a > 200]
strips = []
for i in range(4):
    a, b = cuts[i % len(cuts)]
    s = np.asarray([np.roll(w[a:b], 487 * i, 1)])[0]
    s = np.dstack([s[..., 1], 1 - s[..., 0], s[..., 2], s[..., 3]])            # um 90 Grad gedreht
    s = np.rot90(s)
    x = np.linspace(0, s.shape[1] - 1, N // 4 + 40).astype(int)
    strips.append(s[::2][:, x])
wood = np.zeros((N, N, 4))
weight = np.zeros((1, N, 1))
for i, s in enumerate(strips):
    k = np.minimum(np.minimum(np.arange(s.shape[1]) + 1, s.shape[1] - np.arange(s.shape[1])) / 40.0, 1.0)[None, :, None]
    at = (np.arange(s.shape[1]) + i * N // 4 - 20) % N
    wood[:, at] += s * k
    weight[:, at] += k
save("wood", wood / weight, 0.115, 0.6)
save("planks", half(photo("WoodFloor041_2K-JPG")), 0.17, 0.6)
bark = half(photo("bark_brown_02_2k_jpg"))
save("bark", bark, 0.2, 0.88)
rock = half(photo("rock_05_2k_jpg"))
moss = half(photo("mossy_rock_2k_jpg"))
sand = half(photo("sandstone_cracks_2k_jpg"))
soil = half(photo("forrest_ground_03_2k_jpg"))
save("rock", moss * 0.5 + np.roll(rock, 300, 0) * 0.5, 0.13, 0.85)
save("dirt", soil, 0.12, 0.92)
over("stone", rock, 0.5, 0.105)
over("paving", np.roll(rock, 300, 1), 1.0, 0.19)
over("clay", sand, 0.6, 0.10)
over("plaster", np.roll(sand, 200, 1), 0.7, 0.085)
over("tile", np.roll(rock, 500, 0), 0.9, 0.14)
