"""Balina, orka ve yunus karakter sprite'larını üretir.

Her karakter 2B şekillerden (işaretli uzaklık alanları) kurulur; şekillerden
yükseklik haritası ve yüzey normali hesaplanır, ardından yumuşak 3D çizgi film
ışıklandırması (dağınık ışık, parlama, kenar ışığı, gölge tonu) uygulanır.
Çıktılar özgündür; hiçbir hazır görsel kullanılmaz.

Çıktı (assets/characters/):
  <ad>.png        gövde (gözler açık)
  <ad>_blink.png  gövde (gözler kapalı, mutlu)
  <ad>_tail.png   kuyruk (aynı tuval; animasyonda döndürülür)

Çalıştırma: python tool/render_characters.py
"""

from __future__ import annotations

import json
import math
import pathlib
from dataclasses import dataclass, field

import cv2
import numpy as np
from PIL import Image

OUT = pathlib.Path(__file__).resolve().parents[1] / "assets" / "characters"
S = 1536  # çizim çözünürlüğü (3x örnekleme)
FINAL = 512
PX = 1.0 / S

yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S


# --------------------------------------------------------------- SDF yardımcıları
def sd_circle(cx: float, cy: float, r: float) -> np.ndarray:
    return np.hypot(xx - cx, yy - cy) - r


def sd_ellipse(cx, cy, rx, ry, angle=0.0) -> np.ndarray:
    c, s = math.cos(angle), math.sin(angle)
    dx, dy = xx - cx, yy - cy
    u = (dx * c + dy * s) / rx
    v = (-dx * s + dy * c) / ry
    k = np.hypot(u, v)
    return (k - 1) * min(rx, ry)


def smin(a: np.ndarray, b: np.ndarray, k: float) -> np.ndarray:
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def spine(points: list[tuple[float, float, float]], k: float = 0.04) -> np.ndarray:
    """Yarıçapı değişen daireler zinciri (yumuşak birleşim)."""
    pts = np.array(points, dtype=np.float32)
    # Catmull-Rom ile sıkılaştır
    dense = []
    for i in range(len(pts) - 1):
        p0 = pts[max(i - 1, 0)]
        p1, p2 = pts[i], pts[i + 1]
        p3 = pts[min(i + 2, len(pts) - 1)]
        for t in np.linspace(0, 1, 10, endpoint=False):
            t2, t3 = t * t, t * t * t
            dense.append(
                0.5
                * (
                    2 * p1
                    + (-p0 + p2) * t
                    + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                    + (-p0 + 3 * p1 - 3 * p2 + p3) * t3
                )
            )
    dense.append(pts[-1])
    d = None
    for x, y, r in dense:
        c = sd_circle(float(x), float(y), float(r))
        d = c if d is None else smin(d, c, k)
    return d


def sd_poly(points: list[tuple[float, float]], smooth: int = 0) -> np.ndarray:
    """Kapalı eğri: Catmull-Rom ile yumuşatılmış çokgen -> SDF (uzaklık dönüşümüyle)."""
    pts = np.array(points, dtype=np.float32)
    if smooth:
        n = len(pts)
        dense = []
        for i in range(n):
            p0, p1, p2, p3 = pts[(i - 1) % n], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
            for t in np.linspace(0, 1, smooth, endpoint=False):
                t2, t3 = t * t, t * t * t
                dense.append(
                    0.5
                    * (
                        2 * p1
                        + (-p0 + p2) * t
                        + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
                        + (-p0 + 3 * p1 - 3 * p2 + p3) * t3
                    )
                )
        pts = np.array(dense)
    mask = np.zeros((S, S), np.uint8)
    cv2.fillPoly(mask, [np.round(pts * S).astype(np.int32)], 255, cv2.LINE_AA)
    inside = cv2.distanceTransform((mask > 127).astype(np.uint8), cv2.DIST_L2, 5)
    outside = cv2.distanceTransform((mask <= 127).astype(np.uint8), cv2.DIST_L2, 5)
    return ((outside - inside) / S).astype(np.float32)


def coverage(sd: np.ndarray) -> np.ndarray:
    return np.clip(0.5 - sd / PX, 0, 1)


def soft(sd: np.ndarray, width: float) -> np.ndarray:
    return np.clip(0.5 - sd / width, 0, 1)


def hex_rgb(h: str) -> np.ndarray:
    h = h.lstrip("#")
    return np.array([int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


# --------------------------------------------------------------- ışıklandırma
LIGHT = np.array([-0.45, -0.7, 0.75], np.float32)
LIGHT /= np.linalg.norm(LIGHT)
HALF = LIGHT + np.array([0, 0, 1], np.float32)
HALF /= np.linalg.norm(HALF)


def shade(
    sd: np.ndarray,
    albedo: np.ndarray,
    *,
    thickness: float,
    gloss: float = 0.42,
    rim=(0.75, 0.9, 1.0),
    shadow_tint=(0.55, 0.62, 0.95),
    bump: np.ndarray | None = None,
) -> tuple[np.ndarray, np.ndarray]:
    """SDF'den yükseklik/normal çıkarır ve RGB + alfa döndürür."""
    d = np.clip(-sd, 0, None)
    T = thickness
    h = np.sqrt(np.clip(2 * T * np.minimum(d, T) - np.minimum(d, T) ** 2, 0, None))
    if bump is not None:
        h = h + bump
    h = cv2.GaussianBlur(h, (0, 0), 2.5)
    gy, gx = np.gradient(h * S)
    n = np.dstack([-gx, -gy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    ndl = n @ LIGHT
    wrap = np.clip((ndl + 0.35) / 1.35, 0, 1)
    spec = np.clip(n @ HALF, 0, 1) ** 38 * gloss
    fres = (1 - np.clip(n[..., 2], 0, 1)) ** 2.2
    tint = np.array(shadow_tint, np.float32)
    lit = albedo * (0.38 + 0.78 * wrap[..., None])
    shadowed = lit * (tint * (1 - wrap[..., None]) + wrap[..., None])
    rgb = shadowed + spec[..., None] + fres[..., None] * np.array(rim, np.float32) * 0.28
    # Kenarda hafif koyu çizgi (çizgi film konturu yerine yumuşak AO)
    edge = soft(sd + 0.004, 0.006) - soft(sd, 0.004)
    rgb = rgb * (1 - 0.0 * edge[..., None])
    return np.clip(rgb, 0, 1), coverage(sd)


def over(dst_rgb, dst_a, src_rgb, src_a):
    a = src_a[..., None]
    out_a = src_a + dst_a * (1 - src_a)
    out = (src_rgb * a + dst_rgb * dst_a[..., None] * (1 - a)) / np.maximum(out_a, 1e-6)[..., None]
    return out, out_a


def paint(rgb, color, mask):
    m = mask[..., None]
    return rgb * (1 - m) + np.asarray(color, np.float32) * m


# --------------------------------------------------------------- yüz parçaları
def draw_eye(rgb, a, cx, cy, r, iris, closed=False, look=(0.15, 0.05), closed_color="2b1f33"):
    """Büyük, parlak, çizgi film gözü."""
    if closed:
        # Mutlu kapalı göz: yukarı kavisli kalın çizgi
        arc = np.abs(np.hypot(xx - cx, (yy - cy - r * 0.45) * 1.2) - r * 0.75) - r * 0.11
        arc = np.where(yy < cy + r * 0.25, arc, 1)
        rgb = paint(rgb, hex_rgb(closed_color), coverage(arc))
        return rgb
    sclera = sd_ellipse(cx, cy, r * 0.86, r)
    m = coverage(sclera)
    # sklera: üstte göz kapağı gölgesi
    shade_y = np.clip((yy - (cy - r)) / (2 * r), 0, 1)
    sc = np.dstack([0.93 + 0.07 * shade_y] * 3) * np.array([0.97, 0.98, 1.0], np.float32)
    rgb = rgb * (1 - m[..., None]) + sc * m[..., None]
    ix, iy = cx + look[0] * r, cy + look[1] * r + r * 0.08
    iris_sd = np.maximum(sd_circle(ix, iy, r * 0.66), sclera)
    t = np.clip(np.hypot(xx - ix, yy - iy) / (r * 0.66), 0, 1)
    vert = np.clip((yy - (iy - r * 0.66)) / (r * 1.32), 0, 1)
    ic = hex_rgb(iris)
    iris_col = ic * (0.55 + 0.6 * vert[..., None]) * (1 - 0.35 * (t[..., None] ** 3))
    rgb = paint(rgb, 0, 0) if False else rgb
    im = coverage(iris_sd)
    rgb = rgb * (1 - im[..., None]) + np.clip(iris_col, 0, 1) * im[..., None]
    # iris içindeki açık halka
    ring = np.abs(np.hypot(xx - ix, yy - iy) - r * 0.42) - r * 0.06
    rgb = paint(rgb, np.clip(ic * 1.45, 0, 1), soft(np.maximum(ring, iris_sd), PX * 6) * 0.35)
    pupil = np.maximum(sd_circle(ix, iy + r * 0.04, r * 0.34), sclera)
    rgb = paint(rgb, hex_rgb("15101c"), coverage(pupil))
    # parlamalar
    rgb = paint(rgb, 1.0, coverage(np.maximum(sd_ellipse(ix - r * 0.25, iy - r * 0.3, r * 0.2, r * 0.25, -0.4), sclera)))
    rgb = paint(rgb, 1.0, coverage(np.maximum(sd_circle(ix + r * 0.25, iy + r * 0.28, r * 0.09), sclera)) * 0.95)
    # üst kirpik çizgisi
    lid = np.abs(sd_ellipse(cx, cy + r * 0.05, r * 0.92, r * 1.02)) - r * 0.07
    lid = np.where((yy < cy - r * 0.15), lid, 1)
    rgb = paint(rgb, hex_rgb("23182b"), coverage(lid))
    # kirpik ucu
    lash = sd_ellipse(cx + r * 0.78, cy - r * 0.72, r * 0.22, r * 0.07, -0.7)
    rgb = paint(rgb, hex_rgb("23182b"), coverage(lash))
    return rgb


def draw_mouth(rgb, cx, cy, w, h, tilt=-0.15, lip="8e2238"):
    """Açık, gülen ağız: üst düz kavis, alt yuvarlak."""
    c, s = math.cos(tilt), math.sin(tilt)
    dx, dy = xx - cx, yy - cy
    u = (dx * c + dy * s) / w
    v = (-dx * s + dy * c) / h
    # Alt yarım elips + üstte hafif kavis
    upper = v - 0.18 * (u**2) + 0.15
    inside = (np.hypot(u, np.maximum(v, 0) * 1.0) - 1) * min(w, h)
    sd = np.maximum(inside, -upper * h)
    m = coverage(sd)
    rgb = paint(rgb, hex_rgb(lip), m)
    tongue = np.maximum(sd_ellipse(cx + w * 0.1, cy + h * 0.75, w * 0.55, h * 0.45, tilt), sd)
    rgb = paint(rgb, hex_rgb("ff7d93"), coverage(tongue))
    # dudak çizgisi
    line = np.abs(sd) - PX * 5
    rgb = paint(rgb, hex_rgb("3b0d1a"), coverage(line) * 0.8)
    return rgb


def draw_frown(rgb, cx, cy, w):
    """Üzgün, küçük aşağı kavisli ağız."""
    arc = np.abs(np.hypot((xx - cx) / w, (yy - cy - w * 0.9) / w) - 1) * w - PX * 7
    arc = np.where(yy < cy + w * 0.25, arc, 1)
    arc = np.where(np.abs(xx - cx) < w * 0.75, arc, 1)
    return paint(rgb, hex_rgb("3b1d1a"), coverage(arc))


def draw_brow(rgb, cx, cy, r, sad=True):
    tilt = 0.45 if sad else -0.2
    d = sd_ellipse(cx, cy - r * 1.35, r * 0.62, r * 0.12, tilt)
    return paint(rgb, hex_rgb("2b3b20"), coverage(d))


def blush(rgb, cx, cy, r, color="ff7f9a", alpha=0.7):
    m = np.clip(1 - np.hypot(xx - cx, (yy - cy) * 1.4) / r, 0, 1) ** 1.6 * alpha
    return paint(rgb, hex_rgb(color), m)


# --------------------------------------------------------------- karakterler
@dataclass
class Character:
    name: str
    body: np.ndarray
    body_albedo: np.ndarray
    thickness: float
    eye: tuple[float, float, float]
    iris: str
    mouth: tuple[float, float, float, float]
    cheek: tuple[float, float, float]
    behind: list = field(default_factory=list)  # (sd, color) gövde arkası
    front: list = field(default_factory=list)  # (sd, color) gövde önü
    tail: list = field(default_factory=list)  # (sd, color)
    tail_pivot: tuple[float, float] = (0.2, 0.5)
    extra: callable | None = None
    bump: np.ndarray | None = None
    closed_eye: str = "2b1f33"
    sad: bool = False


def vertical_mix(top: str, bottom: str, y0: float, y1: float) -> np.ndarray:
    t = np.clip((yy - y0) / (y1 - y0), 0, 1)[..., None]
    return hex_rgb(top) * (1 - t) + hex_rgb(bottom) * t


def orca() -> Character:
    body = spine(
        [(0.66, 0.50, 0.255), (0.52, 0.52, 0.22), (0.40, 0.52, 0.15), (0.29, 0.49, 0.09), (0.21, 0.45, 0.055)],
        k=0.05,
    )
    black = vertical_mix("2a2f45", "151a2a", 0.28, 0.7)
    belly = sd_ellipse(0.60, 0.665, 0.29, 0.125, -0.12)
    patch = sd_ellipse(0.555, 0.36, 0.075, 0.04, -0.3)
    alb = black.copy()
    white = vertical_mix("ffffff", "dfe8f5", 0.5, 0.8)
    alb = alb * (1 - soft(belly, 0.006)[..., None]) + white * soft(belly, 0.006)[..., None]
    alb = alb * (1 - soft(patch, 0.005)[..., None]) + white * soft(patch, 0.005)[..., None]
    # gri sırt eyeri
    saddle = sd_ellipse(0.40, 0.36, 0.09, 0.03, 0.15)
    alb = paint(alb, hex_rgb("5b6177"), soft(saddle, 0.02) * 0.7)
    dorsal = sd_poly([(0.36, 0.33), (0.43, 0.10), (0.47, 0.12), (0.50, 0.33)], smooth=8)
    flip_back = sd_ellipse(0.45, 0.70, 0.085, 0.04, 0.9)
    flip_front = sd_ellipse(0.55, 0.725, 0.095, 0.045, 0.75)
    tail = sd_poly(
        [(0.22, 0.46), (0.14, 0.34), (0.06, 0.29), (0.10, 0.41), (0.05, 0.56), (0.14, 0.54)],
        smooth=8,
    )
    return Character(
        name="orca",
        body=body,
        body_albedo=alb,
        thickness=0.2,
        eye=(0.69, 0.43, 0.082),
        iris="3d7be0",
        mouth=(0.815, 0.575, 0.085, 0.06),
        cheek=(0.77, 0.53, 0.055),
        behind=[(dorsal, vertical_mix("2c3149", "1b2033", 0.1, 0.33)), (flip_back, hex_rgb("12172a"))],
        front=[(flip_front, vertical_mix("2a2f45", "171c2e", 0.68, 0.78))],
        tail=[(tail, vertical_mix("2a2f45", "151a2a", 0.3, 0.55))],
        tail_pivot=(0.215, 0.455),
        closed_eye="eef1ff",
    )


def whale() -> Character:
    body = spine(
        [(0.64, 0.50, 0.28), (0.50, 0.53, 0.235), (0.38, 0.53, 0.16), (0.28, 0.50, 0.095), (0.205, 0.46, 0.058)],
        k=0.06,
    )
    top = vertical_mix("6fb7ff", "3d82e0", 0.25, 0.65)
    belly = sd_ellipse(0.585, 0.69, 0.30, 0.135, -0.1)
    cream = vertical_mix("fff8ea", "f4e2c8", 0.58, 0.82)
    bm = soft(belly, 0.012)[..., None]
    alb = top * (1 - bm) + cream * bm
    # karın çizgileri (gırtlak kıvrımları)
    for k in range(5):
        y = 0.64 + k * 0.03
        line = np.abs(yy - (y + 0.06 * ((xx - 0.6) / 0.3) ** 2)) - 0.0035
        alb = paint(alb, hex_rgb("e9cfae"), coverage(np.maximum(line, belly + 0.012)) * 0.9)
    # sırtta küçük benekler
    rng = np.random.default_rng(4)
    for _ in range(9):
        cx, cy = 0.38 + rng.random() * 0.3, 0.30 + rng.random() * 0.1
        alb = paint(alb, hex_rgb("9fd0ff"), coverage(sd_circle(cx, cy, 0.008 + rng.random() * 0.007)) * 0.8)
    hump = sd_poly([(0.38, 0.31), (0.42, 0.22), (0.46, 0.23), (0.49, 0.30)], smooth=8)
    flip_back = sd_ellipse(0.46, 0.72, 0.09, 0.04, 0.85)
    flip_front = sd_ellipse(0.56, 0.745, 0.11, 0.048, 0.7)
    tail = sd_poly(
        [(0.215, 0.47), (0.13, 0.35), (0.04, 0.31), (0.09, 0.43), (0.04, 0.58), (0.14, 0.55)],
        smooth=8,
    )

    def spout(rgb, a):
        # Küçük su fıskiyesi damlaları başın üstünde
        for cx, cy, r in [(0.62, 0.16, 0.022), (0.58, 0.12, 0.016), (0.665, 0.12, 0.016), (0.62, 0.08, 0.012)]:
            d = sd_circle(cx, cy, r)
            c, al = shade(d, np.dstack([np.full_like(xx, v) for v in hex_rgb("bfe8ff")]), thickness=r, gloss=0.9)
            rgb, a = over(rgb, a, c, al * 0.9)
        return rgb, a

    return Character(
        name="whale",
        body=body,
        body_albedo=alb,
        thickness=0.22,
        eye=(0.68, 0.44, 0.085),
        iris="6b4426",
        mouth=(0.81, 0.585, 0.09, 0.062),
        cheek=(0.76, 0.545, 0.06),
        behind=[(hump, hex_rgb("4f93ea")), (flip_back, hex_rgb("2f6fc4"))],
        front=[(flip_front, vertical_mix("5aa6f7", "3f86e0", 0.7, 0.8))],
        tail=[(tail, vertical_mix("5aa6f7", "3a7ed8", 0.3, 0.58))],
        tail_pivot=(0.21, 0.465),
        extra=spout,
    )


def dolphin() -> Character:
    body = spine(
        [(0.915, 0.585, 0.038), (0.86, 0.565, 0.05), (0.79, 0.53, 0.09), (0.66, 0.47, 0.195), (0.52, 0.48, 0.18), (0.40, 0.50, 0.13), (0.30, 0.50, 0.08), (0.215, 0.47, 0.048)],
        k=0.035,
    )
    top = vertical_mix("8fa6ff", "5b74e6", 0.28, 0.62)
    belly = sd_poly(
        [(0.95, 0.60), (0.80, 0.62), (0.62, 0.665), (0.45, 0.63), (0.33, 0.56), (0.45, 0.58), (0.62, 0.565), (0.80, 0.57)],
        smooth=8,
    )
    bm = soft(belly, 0.01)[..., None]
    alb = top * (1 - bm) + vertical_mix("f4f6ff", "dde3fb", 0.52, 0.68) * bm
    dorsal = sd_poly([(0.44, 0.33), (0.47, 0.17), (0.53, 0.13), (0.52, 0.21), (0.57, 0.31)], smooth=8)
    flip_back = sd_ellipse(0.50, 0.64, 0.075, 0.033, 0.8)
    flip_front = sd_ellipse(0.59, 0.66, 0.09, 0.038, 0.62)
    tail = sd_poly(
        [(0.225, 0.47), (0.15, 0.37), (0.07, 0.33), (0.11, 0.44), (0.07, 0.57), (0.155, 0.53)],
        smooth=8,
    )
    return Character(
        name="dolphin",
        body=body,
        body_albedo=alb,
        thickness=0.19,
        eye=(0.685, 0.42, 0.078),
        iris="2c4fb0",
        mouth=(0.845, 0.585, 0.075, 0.042),
        cheek=(0.77, 0.52, 0.05),
        behind=[(dorsal, vertical_mix("7a92fa", "5a72e2", 0.13, 0.33)), (flip_back, hex_rgb("4a60c8"))],
        front=[(flip_front, vertical_mix("7f96fb", "5d74e3", 0.62, 0.72))],
        tail=[(tail, vertical_mix("8098fb", "5870dd", 0.32, 0.58))],
        tail_pivot=(0.22, 0.47),
    )


def turtle(sad: bool = False) -> Character:
    """Kabuğu üstte, başı sağda, sevimli deniz kaplumbağası."""
    body = smin(
        sd_ellipse(0.46, 0.52, 0.33, 0.21),
        sd_circle(0.80, 0.47, 0.125),
        0.07,
    )
    skin = vertical_mix("9be07a", "5bb04a", 0.3, 0.72)
    # yanakta ve başta benekler
    alb = skin.copy()
    for cx, cy, r in [(0.84, 0.40, 0.012), (0.77, 0.37, 0.009), (0.87, 0.47, 0.008)]:
        alb = paint(alb, hex_rgb("7cc85f"), coverage(sd_circle(cx, cy, r)))
    shell = sd_ellipse(0.45, 0.46, 0.30, 0.205)
    # Kabuk: kenar bandı ve altıgen pullar
    sh_alb = vertical_mix("c98a4b", "8a5528", 0.26, 0.66)
    rim = soft(shell + 0.03, 0.006)  # iç bölge
    sh_alb = sh_alb * rim[..., None] + hex_rgb("e0b070") * (1 - rim[..., None])
    lines = np.zeros_like(xx)
    centers = [(0.45, 0.45), (0.33, 0.40), (0.57, 0.40), (0.33, 0.52), (0.57, 0.52), (0.45, 0.33), (0.45, 0.57)]
    vor = np.stack([np.hypot(xx - cx, (yy - cy) * 1.25) for cx, cy in centers])
    srt = np.sort(vor, axis=0)
    edge = srt[1] - srt[0]
    lines = coverage(edge - 0.006) * rim
    sh_alb = paint(sh_alb, hex_rgb("6b3d18"), lines * 0.85)
    bump = -lines * 6.0
    flip_back = sd_ellipse(0.24, 0.70, 0.11, 0.05, -0.5)
    flip_front = sd_ellipse(0.66, 0.73, 0.13, 0.055, 0.55)
    flip_top = sd_ellipse(0.62, 0.27, 0.12, 0.045, -0.5)
    tailp = sd_ellipse(0.13, 0.55, 0.05, 0.025, 0.3)
    green = vertical_mix("8fd86c", "4f9e40", 0.2, 0.8)

    def shell_layer(rgb, a):
        c, al = shade(shell, sh_alb, thickness=0.16, gloss=0.5, bump=bump * 0.002)
        return over(rgb, a, c, al)

    ch = Character(
        name="turtle_sad" if sad else "turtle",
        body=body,
        body_albedo=alb,
        thickness=0.12,
        eye=(0.835, 0.43, 0.052),
        iris="4a3020",
        mouth=(0.885, 0.52, 0.05, 0.03),
        cheek=(0.86, 0.49, 0.035),
        behind=[(flip_top, green * 0.92), (tailp, green), (flip_back, green)],
        front=[(flip_front, green)],
        extra=shell_layer,
        sad=sad,
    )
    return ch


def orca_front(blink: bool):
    """Diş fırçalama oyunu için önden orka kafası (ağız Flutter'da çizilir).

    Sprite koordinatları WhaleMouthLayout ile aynıdır: ağız merkezi (.5, .68),
    genişlik .40, yükseklik .22.
    """
    head = smin(
        sd_ellipse(0.5, 0.49, 0.335, 0.29),
        sd_ellipse(0.5, 0.67, 0.30, 0.17),
        0.08,
    )
    black = vertical_mix("323a55", "161b2c", 0.2, 0.75)
    white = vertical_mix("ffffff", "dde6f4", 0.55, 0.85)
    alb = black.copy()
    chin = smin(sd_ellipse(0.5, 0.71, 0.255, 0.15), sd_ellipse(0.5, 0.60, 0.15, 0.06), 0.06)
    m = soft(chin, 0.006)[..., None]
    alb = alb * (1 - m) + white * m
    for side in (-1, 1):
        patch = sd_ellipse(0.5 + side * 0.268, 0.41, 0.075, 0.038, -side * 1.0)
        m = soft(patch, 0.005)[..., None]
        alb = alb * (1 - m) + white * m
        alb = blush(alb, 0.5 + side * 0.215, 0.565, 0.05, alpha=0.75)
    # alında yumuşak parlak bölge
    alb = paint(alb, hex_rgb("4a5577"), soft(sd_ellipse(0.5, 0.32, 0.12, 0.05), 0.04) * 0.5)
    dorsal = sd_poly([(0.45, 0.24), (0.51, 0.03), (0.565, 0.05), (0.56, 0.24)], smooth=8)
    fins = [sd_ellipse(0.5 + side * 0.36, 0.72, 0.14, 0.055, side * 0.55) for side in (-1, 1)]
    rgb = np.zeros((S, S, 3), np.float32)
    a = np.zeros((S, S), np.float32)
    for sd in [dorsal, *fins]:
        c, al = shade(sd, np.broadcast_to(hex_rgb("1d2336"), (S, S, 3)), thickness=0.05, gloss=0.35)
        rgb, a = over(rgb, a, c, al)
    c, al = shade(head, alb, thickness=0.22, gloss=0.5)
    for side in (-1, 1):
        c = draw_eye(
            c, al, 0.5 + side * 0.14, 0.47, 0.068, "3d7be0",
            closed=blink, look=(0.0, 0.08), closed_color="eef1ff",
        )
    # nefes deliği
    c = paint(c, hex_rgb("0d101a"), coverage(sd_ellipse(0.5, 0.215, 0.03, 0.01)))
    rgb, a = over(rgb, a, c, al)
    return rgb, a


def crab(blink: bool):
    """Önden sevimli yengeç (baloncuk savaşı). Renk oyunda ton döndürmeyle değişir."""
    red = vertical_mix("ff7a52", "d8452e", 0.35, 0.8)
    rgb = np.zeros((S, S, 3), np.float32)
    a = np.zeros((S, S), np.float32)
    parts = []
    for side in (-1, 1):
        # bacaklar
        for k in range(3):
            y = 0.62 + k * 0.07
            parts.append(sd_ellipse(0.5 + side * (0.33 + k * 0.01), y, 0.10, 0.026, side * (0.35 + k * 0.25)))
        # kol + kıskaç
        parts.append(sd_ellipse(0.5 + side * 0.30, 0.47, 0.09, 0.035, -side * 0.7))
    for sd in parts:
        c, al = shade(sd, red * 0.9, thickness=0.03, gloss=0.3)
        rgb, a = over(rgb, a, c, al)
    for side in (-1, 1):
        claw = sd_ellipse(0.5 + side * 0.37, 0.33, 0.095, 0.08, side * 0.3)
        notch = sd_ellipse(0.5 + side * 0.40, 0.27, 0.05, 0.03, side * 0.6)
        claw = np.maximum(claw, -notch)
        c, al = shade(claw, red, thickness=0.07, gloss=0.5)
        rgb, a = over(rgb, a, c, al)
        stalk = sd_ellipse(0.5 + side * 0.09, 0.32, 0.022, 0.07)
        c, al = shade(stalk, red, thickness=0.02, gloss=0.3)
        rgb, a = over(rgb, a, c, al)
    body = sd_ellipse(0.5, 0.55, 0.25, 0.17)
    alb = red.copy()
    for side in (-1, 1):
        alb = blush(alb, 0.5 + side * 0.15, 0.6, 0.045, alpha=0.6)
    for x, y, r in [(0.42, 0.47, 0.012), (0.58, 0.46, 0.01), (0.5, 0.44, 0.009)]:
        alb = paint(alb, hex_rgb("ffb08a"), coverage(sd_circle(x, y, r)))
    alb = draw_mouth(alb, 0.5, 0.6, 0.06, 0.04, tilt=0.0)
    c, al = shade(body, alb, thickness=0.14, gloss=0.55)
    rgb, a = over(rgb, a, c, al)
    # göz sapı üstünde gözler
    for side in (-1, 1):
        ball = sd_circle(0.5 + side * 0.09, 0.25, 0.055)
        c, al = shade(ball, np.broadcast_to(hex_rgb("ffffff"), (S, S, 3)), thickness=0.05, gloss=0.6)
        c = draw_eye(c, al, 0.5 + side * 0.09, 0.255, 0.045, "3a2a1e", closed=blink, look=(0.0, 0.1))
        rgb, a = over(rgb, a, c, al)
    return rgb, a


def shipwreck():
    """Kuma gömülü, sevimli batık gemi (hazine avı). Hafif eğik yan görünüş."""
    rgb = np.zeros((S, S, 3), np.float32)
    a = np.zeros((S, S), np.float32)
    # Direk ve yırtık yelken (arkada)
    mast = sd_poly([(0.505, 0.62), (0.47, 0.10), (0.495, 0.095), (0.535, 0.62)])
    wood_dark = vertical_mix("8a5a36", "5e3a22", 0.1, 0.6)
    c, al = shade(mast, wood_dark, thickness=0.02, gloss=0.25)
    rgb, a = over(rgb, a, c, al)
    yard = sd_poly([(0.36, 0.20), (0.64, 0.17), (0.645, 0.185), (0.365, 0.215)])
    c, al = shade(yard, wood_dark, thickness=0.012, gloss=0.25)
    rgb, a = over(rgb, a, c, al)
    sail = sd_poly(
        [(0.38, 0.215), (0.62, 0.19), (0.60, 0.33), (0.56, 0.30), (0.53, 0.37), (0.49, 0.32), (0.45, 0.38), (0.41, 0.33), (0.385, 0.36)],
        smooth=4,
    )
    cloth = vertical_mix("fff6df", "e3cfa6", 0.2, 0.38)
    stripes = (np.sin(xx * 95) > 0.55).astype(np.float32)[..., None]
    cloth = cloth * (1 - stripes * 0.25) + hex_rgb("e86a5a") * stripes * 0.25
    c, al = shade(sail, cloth, thickness=0.03, gloss=0.2, bump=np.sin(xx * 40) * 0.003)
    rgb, a = over(rgb, a, c, al)
    flag = sd_poly([(0.475, 0.10), (0.40, 0.085), (0.42, 0.11), (0.395, 0.13), (0.475, 0.125)], smooth=3)
    c, al = shade(flag, np.broadcast_to(hex_rgb("2c3e66"), (S, S, 3)), thickness=0.01)
    rgb, a = over(rgb, a, c, al)
    # Gövde
    hull = sd_poly(
        [(0.10, 0.50), (0.88, 0.44), (0.86, 0.52), (0.78, 0.70), (0.60, 0.78), (0.30, 0.80), (0.17, 0.70)],
        smooth=6,
    )
    wood = vertical_mix("c8894f", "7a4a2a", 0.45, 0.8)
    plank_lines = np.zeros_like(xx)
    for k in range(7):
        yline = 0.47 + k * 0.045 - (xx - 0.5) * 0.075
        plank_lines = np.maximum(plank_lines, coverage(np.abs(yy - yline) - 0.0035))
    # tahta damarları
    grain = (np.sin(xx * 160 + np.sin(yy * 50) * 2) * 0.5 + 0.5) * 0.08
    alb = wood * (1 - grain[..., None])
    alb = paint(alb, hex_rgb("4d2c16"), plank_lines * 0.8)
    # kenar şeridi (yeşil-turkuaz boya)
    rim = coverage(np.abs(yy - (0.48 - (xx - 0.5) * 0.075)) - 0.018)
    alb = paint(alb, hex_rgb("2fa59a"), rim)
    bump = -plank_lines * 0.004
    holes = []
    for x in (0.32, 0.47, 0.62):
        y = 0.585 - (x - 0.5) * 0.075
        holes.append((x, y))
        ring = np.abs(sd_circle(x, y, 0.034)) - 0.009
        alb = paint(alb, hex_rgb("e8b74a"), coverage(ring))
        alb = paint(alb, hex_rgb("1d2a3a"), coverage(sd_circle(x, y, 0.025)))
        bump = bump + soft(ring, 0.004) * 0.006
    # kırık delik
    crack = sd_poly([(0.70, 0.60), (0.76, 0.58), (0.79, 0.64), (0.74, 0.69), (0.70, 0.66)], smooth=3)
    alb = paint(alb, hex_rgb("1a1410"), coverage(crack))
    c, al = shade(hull, alb, thickness=0.09, gloss=0.3, bump=bump)
    # lomboz camı parıltıları
    for x, y in holes:
        c = paint(c, 1.0, coverage(sd_ellipse(x - 0.009, y - 0.01, 0.008, 0.005, -0.5)) * 0.8)
    rgb, a = over(rgb, a, c, al)
    # Yosunlar ve deniz yıldızı
    for x0, h0, tilt in [(0.20, 0.22, -0.2), (0.80, 0.18, 0.25), (0.67, 0.14, 0.1)]:
        weed = spine([(x0, 0.80, 0.018), (x0 + tilt * 0.1, 0.80 - h0 * 0.5, 0.016), (x0 - tilt * 0.05, 0.80 - h0, 0.008)], k=0.01)
        c, al = shade(weed, vertical_mix("7fd36a", "2f8a3e", 0.55, 0.8), thickness=0.02, gloss=0.3)
        rgb, a = over(rgb, a, c, al)
    star_pts = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        r = 0.045 if i % 2 == 0 else 0.02
        star_pts.append((0.38 + math.cos(ang) * r, 0.70 + math.sin(ang) * r))
    star = sd_poly(star_pts, smooth=3)
    c, al = shade(star, np.broadcast_to(hex_rgb("ff8f6b"), (S, S, 3)), thickness=0.02, gloss=0.5)
    rgb, a = over(rgb, a, c, al)
    return rgb, a


def render(ch: Character, blink: bool) -> tuple[np.ndarray, np.ndarray]:
    rgb = np.zeros((S, S, 3), np.float32)
    a = np.zeros((S, S), np.float32)
    for sd, col in ch.behind:
        alb = col if col.ndim == 3 else np.broadcast_to(col, (S, S, 3))
        c, al = shade(sd, alb * 0.92, thickness=0.05, gloss=0.35)
        rgb, a = over(rgb, a, c, al)
    alb = ch.body_albedo.copy()
    cx, cy, r = ch.cheek
    alb = blush(alb, cx, cy, r)
    mx, my, mw, mh = ch.mouth
    if ch.sad:
        alb = draw_frown(alb, mx, my - mh * 0.2, mw * 0.55)
    else:
        alb = draw_mouth(alb, mx, my, mw, mh)
    c, al = shade(ch.body, alb, thickness=ch.thickness, bump=ch.bump)
    # Gözler gövde gölgelendirmesinden sonra (kendi parlamaları var)
    ex, ey, er = ch.eye
    c = draw_eye(c, al, ex, ey, er, ch.iris, closed=blink, closed_color=ch.closed_eye)
    if ch.sad:
        c = draw_brow(c, ex, ey, er)
    rgb, a = over(rgb, a, c, al)
    for sd, col in ch.front:
        alb = col if col.ndim == 3 else np.broadcast_to(col, (S, S, 3))
        c, al = shade(sd, alb, thickness=0.05, gloss=0.4)
        rgb, a = over(rgb, a, c, al)
    if ch.extra:
        rgb, a = ch.extra(rgb, a)
    return rgb, a


def render_tail(ch: Character):
    rgb = np.zeros((S, S, 3), np.float32)
    a = np.zeros((S, S), np.float32)
    for sd, col in ch.tail:
        c, al = shade(sd, col, thickness=0.05, gloss=0.4)
        rgb, a = over(rgb, a, c, al)
    return rgb, a


def save(rgb, a, path):
    img = np.dstack([rgb * a[..., None], a])  # önceden çarpılmış alfa ile küçült
    small = cv2.resize(img, (FINAL, FINAL), interpolation=cv2.INTER_AREA)
    alpha = small[..., 3:4]
    col = np.where(alpha > 1e-4, small[..., :3] / np.maximum(alpha, 1e-4), 0)
    out = np.dstack([np.clip(col, 0, 1), alpha])
    Image.fromarray((out * 255 + 0.5).astype(np.uint8)).save(path, optimize=True)
    print(path.name, path.stat().st_size // 1024, "KB")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    meta = {}
    argv = __import__("sys").argv
    if "--ship" in argv:
        save(*shipwreck(), OUT / "shipwreck.png")
        return
    if "--crab" in argv:
        save(*crab(False), OUT / "crab.png")
        save(*crab(True), OUT / "crab_blink.png")
        return
    if "--orca-front" in argv:
        save(*orca_front(False), OUT / "orca_front.png")
        save(*orca_front(True), OUT / "orca_front_blink.png")
        return
    only_turtle = "--turtle" in argv
    for make in () if only_turtle else (orca, whale, dolphin):
        ch = make()
        save(*render(ch, False), OUT / f"{ch.name}.png")
        save(*render(ch, True), OUT / f"{ch.name}_blink.png")
        save(*render_tail(ch), OUT / f"{ch.name}_tail.png")
        meta[ch.name] = {"tailPivot": ch.tail_pivot}
    for sad in (False, True):
        ch = turtle(sad)
        save(*render(ch, False), OUT / f"{ch.name}.png")
        if not sad:
            save(*render(ch, True), OUT / f"{ch.name}_blink.png")
    print(json.dumps(meta))


if __name__ == "__main__":
    main()
