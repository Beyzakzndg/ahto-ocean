"""Ahto Ocean uygulama ikonu ve Google Play mağaza görsellerini üretir.

Kaynaklar yalnızca projedeki özgün görsellerdir:
  assets/characters/ahto.png
  assets/backgrounds/coral_reef.jpg
  screenshots/*.png  (emülatörden alınan gerçek oyun görüntüleri, yerel)

Kullanım (proje kökünden):
  python -I tool/generate_store_assets.py
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
AHTO = ROOT / "assets/characters/ahto.png"
REEF = ROOT / "assets/backgrounds/coral_reef.jpg"
RES = ROOT / "android/app/src/main/res"
STORE = ROOT / "store/graphics"
SHOTS_SRC = ROOT / "screenshots"
FONT = Path("C:/Windows/Fonts/seguibl.ttf")

TOP = (44, 199, 220)
BOTTOM = (8, 86, 132)

LEGACY = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}
ADAPTIVE = {"mdpi": 108, "hdpi": 162, "xhdpi": 216, "xxhdpi": 324, "xxxhdpi": 432}

# Mağaza ekran görüntüleri: gerçek oyun ekranları, sistem arayüzü yok.
STORE_SHOTS = [
    ("01_ana_menu", "01_ana_menu"),
    ("03_baloncuk", "02_baloncuk_mercanlari"),
    ("06_balina_macun", "03_balina_korfezi"),
    ("09_kaplumbaga", "04_kaplumbaga_adasi"),
    ("14_hazine_ipuclari", "05_batik_gemi"),
    ("20_baliklar_acik", "06_kayip_baliklar"),
    ("26_yunus", "07_yunus_yarisi"),
    ("29_ev", "08_ahtonun_evi"),
]


def ocean(size: int | tuple[int, int], rays: bool = True) -> Image.Image:
    w, h = (size, size) if isinstance(size, int) else size
    column = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        column.putpixel((0, y), tuple(int(TOP[i] + (BOTTOM[i] - TOP[i]) * t) for i in range(3)))
    img = column.resize((w, h), Image.NEAREST).convert("RGBA")
    if rays:
        layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        for i in range(4):
            x0 = w * (i * 0.3 - 0.1)
            d.polygon(
                [(x0, 0), (x0 + w * 0.12, 0), (x0 + w * 0.42, h), (x0 + w * 0.22, h)],
                fill=(255, 255, 255, 22),
            )
        img.alpha_composite(layer.filter(ImageFilter.GaussianBlur(w / 60)))
    bubbles = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(bubbles)
    for cx, cy, r in [(0.16, 0.78, 0.035), (0.84, 0.24, 0.045), (0.78, 0.7, 0.025), (0.2, 0.25, 0.022)]:
        R = r * w
        d.ellipse(
            (cx * w - R, cy * h - R, cx * w + R, cy * h + R),
            outline=(255, 255, 255, 120),
            width=max(1, int(w / 140)),
        )
    img.alpha_composite(bubbles)
    return img


def ahto_fit(box: int) -> Image.Image:
    a = Image.open(AHTO).convert("RGBA")
    a = a.crop(a.getbbox())
    scale = box / max(a.size)
    return a.resize((max(1, int(a.width * scale)), max(1, int(a.height * scale))), Image.LANCZOS)


def paste_center(base: Image.Image, top: Image.Image, dy: float = 0) -> None:
    x = (base.width - top.width) // 2
    y = int((base.height - top.height) // 2 + dy * base.height)
    base.alpha_composite(top, (x, y))


def rounded_mask(size: int, radius_ratio: float = 0.22) -> Image.Image:
    m = Image.new("L", (size * 4, size * 4), 0)
    ImageDraw.Draw(m).rounded_rectangle(
        (0, 0, size * 4 - 1, size * 4 - 1), radius=int(size * 4 * radius_ratio), fill=255
    )
    return m.resize((size, size), Image.LANCZOS)


def launcher_icons() -> None:
    for density, px in LEGACY.items():
        icon = ocean(px * 4)
        paste_center(icon, ahto_fit(int(px * 4 * 0.86)), dy=0.02)
        icon = icon.resize((px, px), Image.LANCZOS)
        icon.putalpha(rounded_mask(px))
        out = RES / f"mipmap-{density}"
        out.mkdir(parents=True, exist_ok=True)
        icon.save(out / "ic_launcher.png", optimize=True)

    for density, px in ADAPTIVE.items():
        out = RES / f"mipmap-{density}"
        ocean(px).convert("RGB").save(out / "ic_launcher_background.png", optimize=True)
        # Uyarlanabilir ikonun güvenli alanı 108dp içinde 66dp çaplı dairedir.
        fg = Image.new("RGBA", (px * 4, px * 4), (0, 0, 0, 0))
        paste_center(fg, ahto_fit(int(px * 4 * 0.60)), dy=0.01)
        fg.resize((px, px), Image.LANCZOS).save(out / "ic_launcher_foreground.png", optimize=True)
        mono = fg.resize((px, px), Image.LANCZOS)
        alpha = mono.getchannel("A")
        white = Image.new("RGBA", (px, px), (255, 255, 255, 0))
        white.putalpha(alpha)
        white.save(out / "ic_launcher_monochrome.png", optimize=True)

    anydpi = RES / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@mipmap/ic_launcher_background" />\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
        '    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />\n'
        "</adaptive-icon>\n",
        encoding="utf-8",
    )


def play_icon() -> None:
    icon = ocean(2048)
    paste_center(icon, ahto_fit(int(2048 * 0.82)), dy=0.02)
    icon = icon.resize((512, 512), Image.LANCZOS)
    STORE.mkdir(parents=True, exist_ok=True)
    icon.save(STORE / "play_icon_512.png", optimize=True)


def feature_graphic() -> None:
    W, H = 1024, 500
    # Resifin ortasındaki farklı ahtapot Ahto ile karışmasın diye yalnızca
    # mercan, deniz yıldızı ve istiridyenin bulunduğu sağ alt bölüm kullanılır.
    reef = Image.open(REEF).convert("RGB").crop((1000, 520, 1672, 848))
    bg = reef.resize((W, H), Image.LANCZOS).filter(ImageFilter.GaussianBlur(6)).convert("RGBA")
    shade = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(shade)
    for x in range(W):
        a = int(170 * max(0.0, 1 - x / (W * 0.62)))
        d.line([(x, 0), (x, H)], fill=(6, 60, 100, a))
    bg.alpha_composite(shade)
    ahto = ahto_fit(470)
    bg.alpha_composite(ahto, (W - ahto.width - 40, (H - ahto.height) // 2 + 8))
    d = ImageDraw.Draw(bg)
    title = ImageFont.truetype(str(FONT), 132)
    sub = ImageFont.truetype(str(FONT), 40)
    for dx, dy in [(0, 6)]:
        d.text((64 + dx, 92 + dy), "AHTO", font=title, fill=(4, 46, 78, 160))
    d.text((64, 92), "AHTO", font=title, fill=(255, 138, 61))
    d.text((70, 262), "Büyük Okyanus", font=sub, fill=(255, 255, 255))
    d.text((70, 312), "Macerası", font=sub, fill=(255, 255, 255))
    bg.convert("RGB").save(STORE / "feature_graphic_1024x500.png", optimize=True)


def screenshots() -> None:
    out = STORE / "screenshots/tablet"
    out.mkdir(parents=True, exist_ok=True)
    missing = []
    for src, name in STORE_SHOTS:
        p = SHOTS_SRC / f"{src}.png"
        if not p.exists():
            missing.append(src)
            continue
        im = Image.open(p).convert("RGB")
        # Play: kenarlar 320–3840 px, en-boy oranı en fazla 2:1.
        im.save(out / f"{name}.jpg", quality=90, optimize=True)
    if missing:
        print("Eksik ekran görüntüleri:", ", ".join(missing), file=sys.stderr)


if __name__ == "__main__":
    launcher_icons()
    play_icon()
    feature_graphic()
    screenshots()
    print("Tamamlandı:", STORE)
