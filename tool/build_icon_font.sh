#!/usr/bin/env bash
# İkon fontunu ve lib/core/app_icons.dart dosyasını yeniden üretir.
#
# Yeni ikon eklemek için:
#   1. Adını https://fonts.google.com/icons (Material Symbols, Rounded) sayfasından bul.
#   2. tool/icon_names.txt dosyasına bir satır olarak ekle.
#   3. Çalıştır: ./tool/build_icon_font.sh
#
# Gerekenler: python3, curl, dart. Yalnızca geliştirirken gerekir; uygulamayı derlemek için gerekmez.
# Kaynak: github.com/google/material-design-icons (Apache 2.0), aşağıdaki commit'e sabitlenmiştir.
set -euo pipefail

COMMIT=10ecc14790612ca8fd164e3f4ffe9c16fc50d5b7
FONTTOOLS=4.60.1
# Fontun içine yazılan tarih sabit olsun: aynı girdi her zaman aynı dosyayı verir.
export SOURCE_DATE_EPOCH=1767225600
BASE="https://raw.githubusercontent.com/google/material-design-icons/$COMMIT"
NAME='MaterialSymbolsRounded%5BFILL%2CGRAD%2Copsz%2Cwght%5D'

cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

echo "Font indiriliyor (15 MB)..."
curl -fsSL "$BASE/variablefont/$NAME.ttf" -o "$work/full.ttf"
curl -fsSL "$BASE/variablefont/$NAME.codepoints" -o "$work/codepoints"
curl -fsSL "$BASE/LICENSE" -o "$work/LICENSE"

python3 -m venv "$work/venv"
"$work/venv/bin/pip" -q install --disable-pip-version-check "fonttools==$FONTTOOLS"

# Adları kodlara çevirir ve Dart sabitlerini yazar; bilinmeyen ad varsa durur.
python3 - "$work" <<'PY'
import re, sys

work = sys.argv[1]
codes = dict(line.split() for line in open(f"{work}/codepoints") if line.strip())
names = sorted({line.strip() for line in open("tool/icon_names.txt") if line.strip()})
unknown = [name for name in names if name not in codes]
if unknown:
    sys.exit(f"Bu adlar Material Symbols'ta yok: {', '.join(unknown)}")

open(f"{work}/unicodes", "w").write(",".join(f"U+{codes[name]}" for name in names))
camel = lambda name: re.sub(r"_(\w)", lambda m: m.group(1).upper(), name)
lines = "\n".join(
    f"  static const IconData {camel(name)} = IconData(0x{codes[name]}, fontFamily: fontFamily);"
    for name in names
)
open("lib/core/app_icons.dart", "w").write(f"""// Bu dosyayı tool/build_icon_font.sh üretir, elle değiştirilmez.
import 'package:flutter/widgets.dart';

/// Uygulamanın tek ikon seti: Material Symbols Rounded (Google, Apache 2.0).
/// Seçili öğede aynı ikonun dolu hali için `Icon(..., fill: 1)` kullanılır.
abstract final class AppIcons {{
  static const String fontFamily = 'MaterialSymbolsRounded';

{lines}
}}
""")
print(f"{len(names)} ikon")
PY

# Kalınlık, ton ve boyut sabitlenir; yalnızca dolgu (FILL) ekseni kalır.
"$work/venv/bin/fonttools" varLib.instancer "$work/full.ttf" \
  wght=400 GRAD=0 opsz=24 -o "$work/instance.ttf" -q
"$work/venv/bin/pyftsubset" "$work/instance.ttf" \
  --unicodes-file=<(tr ',' '\n' < "$work/unicodes" | sed 's/^U+//') \
  --layout-features='' \
  --output-file=assets/fonts/MaterialSymbolsRounded-subset.ttf
cp "$work/LICENSE" assets/fonts/MaterialSymbols-LICENSE.txt

dart format lib/core/app_icons.dart > /dev/null
ls -l assets/fonts/MaterialSymbolsRounded-subset.ttf | awk '{print $5, "bayt:", $9}'
