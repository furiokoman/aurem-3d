#!/usr/bin/env python3
"""Macht aus Foto-Oberflaechen (CC0, siehe assets/photos/README.md) die Bilder,
die das Gelaende benutzt: <name>.webp (RGB Farbe, A Rauheit) und
<name>_n.webp (RG Neigung, B Verschattung, A Hoehe).

    python3 tools/photos.py <Ordner mit den 2K-Bildern>
"""
import glob
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

SRC = {
    "forest": "forrest_ground_03_2k_jpg", "moss": "mossy_rock_2k_jpg", "rock": "rock_05_2k_jpg",
    "sandstone": "sandstone_cracks_2k_jpg", "meadow": "aerial_grass_rock_2k_jpg", "snow": "Snow003_2K-JPG",
    "bark": "bark_brown_02_2k_jpg", "floor": "WoodFloor041_2K-JPG", "boards": "brown_planks_04_2k_jpg",
}
N = 1024
OUT = __file__.rsplit("/", 2)[0] + "/assets/photos/" if "/" in __file__ else "assets/photos/"


def pick(folder, *words):
    for w in words:
        for f in glob.glob(folder + "/*"):
            if w in f.rsplit("/", 1)[1].lower():
                return Image.open(f)
    return None


def grey(im):
    return np.asarray(im.convert("L").resize((N, N), Image.LANCZOS), float) / 255


def blur(a, s):
    return gaussian_filter(a, s, mode="wrap")


for name, folder in SRC.items():
    d = sys.argv[1].rstrip("/") + "/" + folder
    col = np.asarray(pick(d, "_diff", "_color").convert("RGB").resize((N, N), Image.LANCZOS), float) / 255
    # Grosse Helligkeitsflecken heraus: sonst sieht man die Kachel.
    low = np.stack([blur(col[..., i], 90) for i in range(3)], -1)
    col = np.clip(col * (0.45 + 0.55 * low.mean((0, 1)) / np.maximum(low, 0.02)), 0, 1)
    rough = grey(pick(d, "_rough"))
    ao = pick(d, "_ao", "_ambient")
    lum = col.mean(-1)
    high = pick(d, "_disp")
    h = grey(high) if high is not None else blur(lum, 1.5) * 0.5 + blur(lum, 8) * 0.5
    h = np.clip((h - np.percentile(h, 1)) / max(np.percentile(h, 99) - np.percentile(h, 1), 1e-3), 0, 1)
    nor = np.asarray(pick(d, "_nor").convert("RGB").resize((N, N), Image.LANCZOS), float) / 255
    a = grey(ao) if ao is not None else np.clip(0.75 + (h - blur(h, 14)) * 1.2, 0, 1)
    Image.fromarray((np.dstack([col, rough]) * 255).astype("uint8"), "RGBA").save(OUT + name + ".webp", quality=86, exact=True, alpha_quality=80)
    Image.fromarray((np.dstack([nor[..., 0], nor[..., 1], a, np.maximum(h, 0.02)]) * 255).astype("uint8"), "RGBA").save(OUT + name + "_n.webp", quality=88, exact=True, alpha_quality=80)
    print(name, col.mean((0, 1)).round(2))
