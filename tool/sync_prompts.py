#!/usr/bin/env python3
"""Prompt dosyalarındaki ortak bölümleri tek kaynaktan yazar ve denetler.

Kaynak (base/system-context.md, modules/<modül>/module-context.md ...) içeriğini
`<!-- icerik -->` ile `<!-- /icerik -->` arasında taşır. Kullanan dosyada şu iki satırın arası
kaynakla aynıdır ve elle değiştirilmez:

    <!-- ortak: base/system-context.md -->
    <!-- /ortak -->

Modül dokümanının bir bölümü de kaynak olabilir; `#` işaretinden sonra başlığın başı yazılır:

    <!-- ortak: docs/modules/tickets.md#11. Talep listesi -->
    <!-- /ortak -->

Kullanım:
    python3 tool/sync_prompts.py            ortak bölümleri yazar
    python3 tool/sync_prompts.py --check    yazmaz; farklı dosya varsa 1 ile çıkar (CI)
    python3 tool/sync_prompts.py --report   on başlığın her dosyada bulunup bulunmadığını gösterir
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "docs" / "prompts"
SYSTEM = "base/system-context.md"

# Kendi kendine yeterli olması gereken klasörler (PROMPT_STANDARD.md).
FOLDERS = ("base", "security", "roles", "data", "modules", "screens", "testing", "release")

CONTENT = re.compile(r"^<!-- icerik -->\n(.*?)^<!-- /icerik -->$", re.S | re.M)
BLOCK = re.compile(r"^(<!-- ortak: ([^\n]+?) -->\n)(.*?)^(<!-- /ortak -->)$", re.S | re.M)

# Başlık adı → dosyada aranacak başlık. Ortak bölümler çıkarılınca da bulunmalıdır; yalnızca
# "Sistem özeti" ortak bölümden gelir.
TOPICS = {
    "Sistem": r"### Sistem özeti",
    "Rol": r"### Roller ve yetkiler",
    "Güvenlik": r"### Güvenlik",
    "Veri": r"### Veri",
    "API": r"### API",
    "Akış": r"### Akış",
    "Davranış": r"### Ekran ve davranış",
    "Kod": r"### Kod",
    "Test": r"## 7\. Kabul kriterleri ve test planı",
    "Denetim": r"## 8\. Öz denetim listesi",
}


def section_of(root, name):
    """Modül dokümanının bir bölümü; başlığı, prompt'ta üçüncü düzeyde olacak şekilde kaydırılır."""
    file, heading = name.split("#", 1)
    path = root.parent / Path(file).relative_to("docs")
    if not path.is_file():
        raise ValueError(f"kaynak yok: {file}")
    text = path.read_text(encoding="utf-8")
    starts = [
        m for m in re.finditer(r"^(#{2,}) (.+)$", text, re.M) if m[2].startswith(heading)
    ]
    exact = [m for m in starts if m[2] == heading]
    starts = exact or starts
    if len(starts) != 1:
        raise ValueError(f"{name}: başlık {len(starts)} kez bulundu")
    level = len(starts[0][1])
    rest = text[starts[0].end() :]
    end = re.search(rf"^#{{1,{level}}} ", rest, re.M)
    section = starts[0][0] + (rest[: end.start()] if end else rest)
    shifted = re.sub(
        r"^#{2,}(?= )", lambda m: "#" * (len(m[0]) + 3 - level), section, flags=re.M
    )
    return shifted.strip("\n") + "\n"


def content_of(root, name):
    if "#" in name:
        text = section_of(root, name)
    else:
        text = marked_content_of(root, name)
    # Kaynak farklı derinlikteki dosyalara kopyalanır; göreli bağlantı orada kırılır.
    if re.search(r"\]\((?!https?://)", text):
        raise ValueError(f"{name}: ortak bölümde göreli bağlantı olamaz")
    return text


def marked_content_of(root, name):
    path = root / name
    if not path.is_file():
        raise ValueError(f"kaynak yok: {name}")
    match = CONTENT.search(path.read_text(encoding="utf-8"))
    if not match:
        raise ValueError(f"{name}: icerik işaretleri yok")
    return match.group(1)


def is_source(text):
    return CONTENT.search(text) is not None


def prompts(root):
    """Ortak sistem bölümünü taşıması gereken dosyalar."""
    for folder in FOLDERS:
        for path in sorted((root / folder).rglob("*.md")):
            text = path.read_text(encoding="utf-8")
            if not is_source(text):
                yield path, text


def render(root, text):
    opened = len(re.findall(r"^<!-- ortak: ", text, re.M))
    if opened != len(BLOCK.findall(text)) or opened != text.count("<!-- /ortak -->"):
        raise ValueError("ortak işaretleri eşleşmiyor")
    return BLOCK.sub(lambda m: m[1] + content_of(root, m[2]) + m[4], text)


def sync(root=ROOT, check=False):
    """Sorunların listesi. check değilse farklı bölümler yazılır."""
    problems = []
    for path, text in prompts(root):
        name = path.relative_to(root)
        try:
            if SYSTEM not in [m[1] for m in BLOCK.findall(text)]:
                raise ValueError("ortak sistem bölümü yok")
            updated = render(root, text)
        except ValueError as error:
            problems.append(f"{name}: {error}")
            continue
        if updated == text:
            continue
        if check:
            problems.append(f"{name}: ortak bölüm kaynaktan farklı")
        else:
            path.write_text(updated, encoding="utf-8")
            print(f"yazıldı: {name}")
    return problems


def missing_topics(text):
    """Dosyada bulunmayan veya altı boş olan başlıklar."""
    own = BLOCK.sub("", text)
    missing = []
    for topic, heading in TOPICS.items():
        source = text if topic == "Sistem" else own
        found = re.search(rf"^{heading}\n+(?!#)\S", source, re.M)
        if not found:
            missing.append(topic)
    return missing


def report(root=ROOT):
    incomplete = 0
    for path, text in prompts(root):
        missing = missing_topics(text)
        incomplete += bool(missing)
        score = len(TOPICS) - len(missing)
        print(f"{score}/{len(TOPICS)}  {path.relative_to(root)}", *missing)
    return incomplete


def main(arguments):
    if arguments == ["--report"]:
        return 1 if report() else 0
    if arguments not in ([], ["--check"]):
        print(__doc__)
        return 2
    problems = sync(check=bool(arguments))
    for problem in problems:
        print(problem, file=sys.stderr)
    if problems and arguments:
        print("Düzeltmek için: python3 tool/sync_prompts.py", file=sys.stderr)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
