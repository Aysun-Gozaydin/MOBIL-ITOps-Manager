#!/usr/bin/env python3
"""Teslim zip'ini hazırlar ve içini denetler: son commit'in temiz kopyası, üç video ve TESLIM.md.

    python3 tool/make_delivery_zip.py          Masaüstüne yazar, sonra denetler
    python3 tool/make_delivery_zip.py --check  yalnızca var olan zip'i denetler

Çalışma klasöründen dosya alınmaz (git archive); yalnızca videolar/ eklenir. Gizli değerlerin kendisi yazdırılmaz.
"""

import io
import re
import subprocess
import sys
import zipfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
NAME = "MOBIL-ITOps-Manager-Aysun-Gozaydin"
TARGET = Path.home() / "Desktop" / f"{NAME}.zip"
PROJECT = f"{NAME}/MOBIL-ITOps-Manager/"
VIDEOS = ("1-yonetici.mp4", "2-bt-personeli.mp4", "3-calisan.mp4")
GITHUB = "https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager"
REQUIRED = [f"{NAME}/TESLIM.md"] + [f"{NAME}/videolar/{v}" for v in VIDEOS] + [
    PROJECT + p for p in ("README.md", "pubspec.yaml", "lib/main.dart", "docs/00-hoca-duyurusu.md",
                          "docs/07-requirements-checklist.md", "docs/prompts/README.md", "backend/pom.xml", "database/01_schema.sql")]

BAD_NAMES = re.compile(r"(^|/)(\.git|\.dart_tool|build|target|node_modules|\.itops-keys)/|(^|/)(\.env(\..*)?|\.itops-env|key\.properties)$|\.(jks|keystore|p12|pem|apk)$")
SECRETS = {
    "token": rb"eyJ[\w-]{10,}\.eyJ[\w-]{10,}\.[\w-]{10,}",
    "özel anahtar": rb"-----BEGIN [A-Z ]*PRIVATE KEY",
    "veritabanı adresi": rb"npg_\w{8,}|postgres(?:ql)?://[^\s:<\"`']+:[^@\s<$\"`']+@",
    "API anahtarı": rb"rnd_\w{16,}|gh[pousr]_\w{30,}|github_pat_\w{20,}|AKIA[0-9A-Z]{16}",
}
PHONE = re.compile(rb"(?<![\w.])(?:\+?90[ -]?|0)5\d{2}[ -]?\d{3}[ -]?\d{2}[ -]?\d{2}(?!\d)")
# Örnek veride ve testlerde kullanılan uydurma numaralar: 0532/0555 000 00 NN ve üç test değeri.
SAMPLE_PHONE = re.compile(rb"05(32|55) 000 00 \d\d|0555 999 88 77|0532 111 22 33|0555 111 11 11")


def note(commit):
    return f"""# Teslim: ITOps Mobile

**Ders:** Mobil Yazılım Geliştirme, dönem projesi · **Hazırlayan:** Aysun Gözaydın · **Teslim:** 3 Ocak 2027

Kurumların bilgisayar, yazıcı gibi cihazlarını, bunların zimmetini, destek taleplerini ve bakımlarını yöneten bir Flutter uygulamasıdır.
Canlı bir sunucuya (Spring Boot, PostgreSQL) bağlanır; üç rol vardır ve yetkiler sunucuda da denetlenir. 32 ekran, 22 tablo.

## Nereden başlanır?

1. **`MOBIL-ITOps-Manager/README.md`**: özet, mimari, kurulum, ekran görüntüleri
2. **`MOBIL-ITOps-Manager/docs/`**: gereksinimler, veritabanı, mimari, modüller. Duyurudaki her isterin karşılığı: `docs/07-requirements-checklist.md`
3. **`MOBIL-ITOps-Manager/docs/prompts/README.md`**: PDD; prompt'ların rehberi, kayıt defteri ve günlüğü

## Uygulamayı deneme

- **Android APK:** {GITHUB}/releases/latest
- **Kaynak kod ve commit geçmişi:** {GITHUB}
- **Videolar (her rol yaklaşık 3 dakika):** bu zip'te `videolar/`, ayrıca Release sayfasında

| Rol | Hesap |
|---|---|
| Yönetici | `ahmet.yilmaz@itops.local` |
| BT personeli | `deniz.kurt@itops.local` |
| Çalışan | `kerem.erdogan@itops.local` |

**Parola ayrıca iletildi;** güvenlik nedeniyle bu zip'te ve repoda yoktur. Kişiler ve kayıtlar örnektir.

Sunucu 15 Ocak 2027'ye kadar açık tutulur. Ücretsiz planda çalıştığı için ilk açılış nadiren 1 - 2 dakika sürebilir; uygulama bekler.

Bu kopya `{commit}` commit'inden hazırlandı.
"""


def git(*args):
    return subprocess.run(["git", *args], cwd=REPO, check=True, capture_output=True).stdout


def build():
    if git("status", "--porcelain").strip():
        sys.exit("Commit edilmemiş değişiklik var; zip yalnızca son commit'ten hazırlanır.")
    missing = [v for v in VIDEOS if not (REPO / "videolar" / v).is_file()]
    if missing:
        sys.exit(f"Eksik video: {', '.join(missing)}")
    commit = git("rev-parse", "--short", "HEAD").decode().strip()
    source = zipfile.ZipFile(io.BytesIO(git("archive", "--format=zip", f"--prefix={PROJECT}", "HEAD")))
    part = TARGET.with_suffix(".part")
    with zipfile.ZipFile(part, "w", zipfile.ZIP_DEFLATED) as out:
        out.writestr(f"{NAME}/TESLIM.md", note(commit))
        for video in VIDEOS:
            out.write(REPO / "videolar" / video, f"{NAME}/videolar/{video}", zipfile.ZIP_STORED)
        for item in source.infolist():
            if not item.is_dir():
                out.writestr(item, source.read(item), zipfile.ZIP_DEFLATED)
    part.replace(TARGET)
    print(f"Yazıldı: {TARGET} ({commit})")


def own_secrets():
    """Bu bilgisayardaki gizli değerler; zip'te aranır, yazdırılmaz."""
    found = {}
    for file in (".itops-env", ".itops-keys/key.properties"):
        path = Path.home() / file
        for line in path.read_text(encoding="utf-8").splitlines() if path.is_file() else []:
            match = re.match(r"\s*(?:export\s+)?(\w+)\s*=\s*(.+)", line)
            value = match[2].strip().strip("\"'") if match else ""
            if len(value) >= 6 and match[1] not in ("keyAlias", "storeFile"):
                found[match[1]] = value.encode()
    return found


def inspect(archive, secrets):
    """Zip'teki sorunların listesi."""
    names = archive.namelist()
    problems = [f"eksik: {n}" for n in REQUIRED if n not in names]
    problems += [f"girmemeli: {n}" for n in names if BAD_NAMES.search(n.removeprefix(PROJECT))]
    problems += [f"beklenmeyen yol: {n}" for n in names if n.startswith("/") or ".." in n.split("/")]
    for name in names:
        data = archive.read(name)
        problems += [f"gizli değer {key}: {name}" for key, value in secrets.items() if value in data]
        if name.endswith((".mp4", ".png", ".ttf", ".otf", ".jpg")):
            continue
        problems += [f"{kind}: {name}" for kind, pattern in SECRETS.items() if re.search(pattern, data)]
        if any(not SAMPLE_PHONE.fullmatch(m) for m in PHONE.findall(data)):
            problems.append(f"telefon numarası: {name}")
    return problems


def check():
    secrets = own_secrets()
    if not secrets:
        sys.exit("Aranacak gizli değer bulunamadı (~/.itops-env); denetim eksik kalır.")
    with zipfile.ZipFile(TARGET) as archive:
        broken = archive.testzip()
        problems = ([f"bozuk dosya: {broken}"] if broken else []) + inspect(archive, secrets)
        count = len(archive.namelist())
    print(f"{count} dosya, {TARGET.stat().st_size / 1_000_000:.1f} MB; {len(secrets)} gizli değer arandı")
    for problem in problems:
        print("SORUN", problem)
    print("SONUÇ: gönderilebilir." if not problems else "SONUÇ: GÖNDERMEYİN.")
    return 1 if problems else 0


if __name__ == "__main__":
    if sys.argv[1:] not in ([], ["--check"]):
        sys.exit(__doc__)
    if not sys.argv[1:]:
        build()
    sys.exit(check())
