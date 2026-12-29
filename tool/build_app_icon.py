#!/usr/bin/env python3
"""Uygulama ikonunu ve açılış işaretini üretir: ./tool/build_app_icon.py

Çizim bizimdir (lib/widgets/app_mark.dart ile aynı şekil), dışarıdan görsel kullanılmaz.
Şekil burada bir kez tanımlanır; Android vektörleri ve eski sürümlerin PNG'leri ondan çıkar.
Gereken: rsvg-convert (brew install librsvg). Uygulamayı derlemek için gerekmez.
"""
import math
import pathlib
import subprocess

RES = pathlib.Path(__file__).parent.parent / "android/app/src/main/res"
INDIGO_TOP, INDIGO_BOTTOM = "#283593", "#1A237E"  # app_colors.dart: genel gradyan
CENTER = (24, 24)
NODES = [(24, 12), (13, 33), (35, 33)]


def circle(x, y, r):
    return f"M{x - r:g},{y}a{r:g},{r:g} 0 1,0 {2 * r:g},0a{r:g},{r:g} 0 1,0 {-2 * r:g},0Z"


def links():
    """Merkezden düğümlere giden çizgiler; dairelerin kenarında başlar ve biter."""
    parts = []
    for x, y in NODES:
        dx, dy = x - CENTER[0], y - CENTER[1]
        length = math.hypot(dx, dy)
        ux, uy = dx / length, dy / length
        parts.append(
            f"M{CENTER[0] + ux * 5:.2f},{CENTER[1] + uy * 5:.2f}L{x - ux * 3:.2f},{y - uy * 3:.2f}"
        )
    return "".join(parts)


STROKES = links() + "".join(circle(x, y, 3) for x, y in NODES)
DOT = circle(*CENTER, 5)
FRAME = "M12,2H36A10,10 0 0,1 46,12V36A10,10 0 0,1 36,46H12A10,10 0 0,1 2,36V12A10,10 0 0,1 12,2Z"


def vector(size, scale, stroke, with_frame, shift_y=0.0):
    """48 birimlik çizim, [size] birimlik alanın ortasında."""
    offset = size / 2 - 24 * scale
    paths = STROKES + (FRAME if with_frame else "")
    return f"""<?xml version="1.0" encoding="utf-8"?>
<!-- tool/build_app_icon.py üretir, elle değiştirilmez -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="{size}dp"
    android:height="{size}dp"
    android:viewportWidth="{size}"
    android:viewportHeight="{size}">
    <group
        android:scaleX="{scale:g}"
        android:scaleY="{scale:g}"
        android:translateX="{offset:g}"
        android:translateY="{offset + shift_y:g}">
        <path
            android:pathData="{paths}"
            android:strokeWidth="{stroke:g}"
            android:strokeColor="#FFFFFF"
            android:strokeLineCap="round"
            android:strokeLineJoin="round" />
        <path
            android:fillColor="#FFFFFF"
            android:pathData="{DOT}" />
    </group>
</vector>
"""


def legacy_svg():
    """Android 7 ve öncesi: köşesi yuvarlak kare, kenarında ince boşluk."""
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">
<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="{INDIGO_TOP}"/><stop offset="1" stop-color="{INDIGO_BOTTOM}"/></linearGradient></defs>
<rect x="2" y="2" width="44" height="44" rx="10" fill="url(#g)"/>
<g transform="translate(24 25) scale(1.1) translate(-24 -24)">
<path d="{STROKES}" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round"/>
<path d="{DOT}" fill="#fff"/></g></svg>"""


def main():
    (RES / "mipmap-anydpi-v26").mkdir(exist_ok=True)
    (RES / "mipmap-anydpi-v26/ic_launcher.xml").write_text(
        """<?xml version="1.0" encoding="utf-8"?>
<!-- tool/build_app_icon.py üretir. Tek renkli hal, Android 13'ün temalı ikonları içindir -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/launch_indigo" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
"""
    )
    # Her maskede görünen güvenli alan 66 birimlik dairedir; çizim ona sığar.
    (RES / "drawable/ic_launcher_foreground.xml").write_text(vector(108, 1.55, 2.4, False, 2.3))
    # Android 12 açılışında yalnızca ortadaki 192 dp'lik daire görünür; işaret Flutter'dakiyle aynı boydadır (96 dp).
    (RES / "drawable/splash_mark.xml").write_text(vector(288, 2, 2, True))
    for folder, size in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)]:
        subprocess.run(
            ["rsvg-convert", "-w", str(size), "-h", str(size), "-o", str(RES / f"mipmap-{folder}/ic_launcher.png")],
            input=legacy_svg().encode(),
            check=True,
        )


if __name__ == "__main__":
    main()
