"""Düz market çizimlerine yumuşak 3D çizgi film ışıklandırması uygular.

Girdi : build/item_flat/<id>.png  (tool/bake_shop_items_test.dart üretir)
Çıktı : assets/items/<id>.png      (256x256, şeffaf)

Yöntem: renk sınırları ve siluet bulunur; her renk parçası kendi içinde
"şişirilir" (uzaklık dönüşümünden yükseklik), yüzey normali çıkarılır ve
karakterlerdeki ışık modeliyle (yumuşak dağınık ışık, parlama, kenar ışığı,
mavimsi gölge tonu) gölgelendirilir. Özgün renkler korunur.
"""

from __future__ import annotations

import pathlib
import sys

import cv2
import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[1]
SRC = ROOT / "build" / "item_flat"
DST = ROOT / "assets" / "items"
OUT_SIZE = 256

LIGHT = np.array([-0.45, -0.7, 0.75], np.float32)
LIGHT /= np.linalg.norm(LIGHT)
HALF = LIGHT + np.array([0, 0, 1], np.float32)
HALF /= np.linalg.norm(HALF)


def inflate(rgba: np.ndarray) -> np.ndarray:
    rgb = rgba[..., :3].astype(np.float32) / 255
    a = rgba[..., 3].astype(np.float32) / 255
    solid = a > 0.75
    orig = rgb.copy()

    # Çizimdeki beyaz parlama lekeleri şişirilmez; gölgelendirmeden sonra
    # aynen üste konur (yoksa çukur gibi görünürler).
    u8 = (rgb * 255).astype(np.uint8)
    hsv = cv2.cvtColor(u8, cv2.COLOR_RGB2HSV)
    hl = (hsv[..., 2] > 225) & (hsv[..., 1] < 60) & solid
    n_hl, lbl, stats, _ = cv2.connectedComponentsWithStats(hl.astype(np.uint8))
    small_hl = np.zeros_like(hl)
    for i in range(1, n_hl):
        if stats[i, cv2.CC_STAT_AREA] < 2500:
            small_hl |= lbl == i
    small_hl = cv2.dilate(small_hl.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0
    small_hl &= solid
    if small_hl.any():
        u8 = cv2.inpaint(u8, small_hl.astype(np.uint8) * 255, 5, cv2.INPAINT_TELEA)
        rgb = u8.astype(np.float32) / 255

    lab = cv2.cvtColor((rgb * 255).astype(np.uint8), cv2.COLOR_RGB2LAB).astype(np.float32)
    gx = cv2.Sobel(lab, cv2.CV_32F, 1, 0, ksize=3)
    gy = cv2.Sobel(lab, cv2.CV_32F, 0, 1, ksize=3)
    grad = np.sqrt((gx**2 + gy**2).sum(axis=2))
    edges = grad > 90  # gerçek renk sınırları (yumuşak geçişler değil)
    parts = solid & ~edges
    d = cv2.distanceTransform(parts.astype(np.uint8), cv2.DIST_L2, 5)
    # Siluetin genel hacmi + parçaların kendi kabarıklığı
    d_all = cv2.distanceTransform(solid.astype(np.uint8), cv2.DIST_L2, 5)
    T, T2 = 22.0, 60.0
    h_part = np.sqrt(np.clip(2 * T * np.minimum(d, T) - np.minimum(d, T) ** 2, 0, None))
    h_all = np.sqrt(np.clip(2 * T2 * np.minimum(d_all, T2) - np.minimum(d_all, T2) ** 2, 0, None))
    h = h_part * 0.55 + h_all * 0.45
    h = cv2.GaussianBlur(h, (0, 0), 2.2)
    hy, hx = np.gradient(h * 1.4)
    n = np.dstack([-hx, -hy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    ndl = n @ LIGHT
    wrap = np.clip((ndl + 0.4) / 1.4, 0, 1)[..., None]
    spec = (np.clip(n @ HALF, 0, 1) ** 36 * 0.38)[..., None]
    fres = ((1 - np.clip(n[..., 2], 0, 1)) ** 2.4)[..., None]
    tint = np.array([0.72, 0.76, 1.0], np.float32)
    lit = rgb * (0.5 + 0.62 * wrap)
    lit = lit * (tint * (1 - wrap) + wrap)
    lit = lit + spec + fres * np.array([1.0, 0.97, 0.9], np.float32) * 0.12
    # Renk sınırlarına hafif ortam gölgesi (parçalar birbirinden ayrışsın)
    ao = cv2.GaussianBlur(edges.astype(np.float32), (0, 0), 1.6)[..., None]
    lit = lit * (1 - 0.18 * np.clip(ao, 0, 1))
    m = solid.astype(np.float32)
    m = cv2.GaussianBlur(m, (0, 0), 0.8)[..., None]
    out_rgb = np.clip(lit, 0, 1) * m + rgb * (1 - m)
    if small_hl.any():
        k = cv2.GaussianBlur(small_hl.astype(np.float32), (0, 0), 1.0)[..., None]
        hl_px = np.max(orig, axis=2, keepdims=True) > 0.85
        out_rgb = np.where(hl_px, out_rgb * (1 - k) + np.maximum(out_rgb, orig) * k, out_rgb)
    return np.dstack([out_rgb, a])


def main(ids: list[str]) -> None:
    DST.mkdir(parents=True, exist_ok=True)
    files = sorted(SRC.glob("*.png"))
    if ids:
        files = [f for f in files if f.stem in ids]
    for f in files:
        rgba = np.array(Image.open(f).convert("RGBA"))
        out = inflate(rgba)
        pre = np.dstack([out[..., :3] * out[..., 3:4], out[..., 3:4]])
        small = cv2.resize(pre, (OUT_SIZE, OUT_SIZE), interpolation=cv2.INTER_AREA)
        al = small[..., 3:4]
        col = np.where(al > 1e-4, small[..., :3] / np.maximum(al, 1e-4), 0)
        img = (np.dstack([np.clip(col, 0, 1), al]) * 255 + 0.5).astype(np.uint8)
        Image.fromarray(img).save(DST / f.name, optimize=True)
    print(f"{len(files)} eşya yazıldı -> {DST}")


if __name__ == "__main__":
    args = sys.argv[1:]
    if "--props" in args:
        args.remove("--props")
        SRC = ROOT / "build" / "sea_flat"
        DST = ROOT / "assets" / "props"
    main(args)
