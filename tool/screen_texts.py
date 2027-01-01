#!/usr/bin/env python3
"""Prompt dosyalarındaki "Kodda geçen diğer metinler" satırını koddan üretir ve bozuk metin arar.

Satır, dosyanın özet kutusundaki ("Dosyalar") Dart dosyalarında ekrana yazılan ve prompt'un başka yerinde
geçmeyen metinleri listeler. Koddaki `${...}` ve `$ad` yerine {…} yazılır.

Kullanım:
    python3 tool/screen_texts.py            satırları yeniler
    python3 tool/screen_texts.py --check    yazmaz; eski satır veya bozuk metin varsa 1 ile çıkar (CI)
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROMPTS = ROOT / "docs" / "prompts"
HOLE = "{…}"
LABEL = "**Kodda geçen diğer metinler** ({…}: değişken): "
LINE = re.compile(rf"^{re.escape(LABEL)}(.*)$", re.M)
FILES = re.compile(r"^\| (?:Dosyalar|Kod) \| (.*) \|$", re.M)
LETTERS = re.compile(r"[a-zçğıöşü]{3}")

# Ekranda görünmeyen metinler: geliştirici hatası, adres, anahtar, test adı.
INTERNAL = re.compile(r"(?:FormatException|StateError|ArgumentError|UnsupportedError|UnimplementedError|assert|debugPrint|RegExp|Uri\.parse|ValueKey|Key|test|testWidgets|group|fail)\(\s*$")


def literals(source):
    """Dart metinleri: (metin, önündeki kod). Yan yana yazılan metinler birleşir; iç içe olanlar ayrıca döner."""
    found, nested = [], []
    position, start, joined = 0, 0, None
    while position < len(source):
        two = source[position : position + 2]
        if two == "//":
            position = (source.find("\n", position) + 1) or len(source)
            continue
        if two == "/*":
            position = (source.find("*/", position) + 2) if "*/" in source[position:] else len(source)
            continue
        raw = source[position] == "r" and source[position + 1 : position + 2] in ("'", '"')
        raw = raw and not (position and (source[position - 1].isalnum() or source[position - 1] == "_"))
        if raw or source[position] in "'\"":
            if joined is None:
                start = position
            text, position, inner = read_literal(source, position + raw, raw)
            joined = (joined or "") + text
            nested += inner
            continue
        if joined is not None and not source[position].isspace():
            found.append((joined, source[max(0, start - 60) : start]))
            joined = None
        position += 1
    if joined is not None:
        found.append((joined, source[max(0, start - 60) : start]))
    return found + nested


def read_literal(source, position, raw):
    """Tırnakta başlar; (metin, tırnaktan sonraki yer, değişkenlerin içindeki metinler) döner."""
    quote = source[position]
    if source[position : position + 3] == quote * 3:
        quote *= 3
    position += len(quote)
    text, inner = "", []
    while position < len(source) and not source.startswith(quote, position):
        char = source[position]
        if char == "\\" and not raw:
            text += {"n": "\n", "t": " "}.get(source[position + 1], source[position + 1])
            position += 2
        elif char == "$" and not raw and source[position + 1] == "{":
            end = closing_brace(source, position + 2)
            inner += literals(source[position + 2 : end])
            text, position = text + HOLE, end + 1
        elif char == "$" and not raw and re.match(r"\w", source[position + 1]):
            text += HOLE
            position = re.compile(r"\w+").match(source, position + 1).end()
        else:
            text += char
            position += 1
    return text, position + len(quote), inner


def closing_brace(source, position):
    depth = 1
    while position < len(source):
        char = source[position]
        if char in "'\"":
            position = read_literal(source, position, source[position - 1] == "r")[1]
            continue
        depth += (char == "{") - (char == "}")
        if depth == 0:
            return position
        position += 1
    raise ValueError("kapanmayan ${")


def screen_texts(source):
    """Ekranda görünen, tamamlanmış metinler; satır sonu olan metin satırlarına ayrılır."""
    source = re.sub(r"^(?:import|export|part) .*$", "", source, flags=re.M)
    result = []
    for text, before in literals(source):
        if INTERNAL.search(before):
            continue
        for line in text.split("\n"):
            line = re.sub(r"\s+", " ", line).strip(" ·—")
            if is_visible(line) and line not in result:
                result.append(line)
    return result


def is_visible(line):
    plain = line.replace(HOLE, "").strip()
    if len(plain) < 6 or not LETTERS.search(plain):
        return False
    if not re.search(r"[ğüşıöçİĞÜŞÖÇ ]", plain) or re.match(r"[:,/?&]|package|assets/", plain):
        return False
    return not re.search(r"[?&]\w+=", plain)


def line_for(text, root=ROOT):
    """Bu prompt'un satırı; eksik metin yoksa None."""
    row = FILES.search(text)
    if not row:
        return None
    rest = re.sub(r"\s+", " ", LINE.sub("", text)).replace("\\|", "|")
    missing = []
    for name in re.findall(r"`([^`]+\.dart)`", row[1]):
        path = root / name
        if not path.is_file():
            continue
        for item in screen_texts(path.read_text(encoding="utf-8")):
            pieces = [p.strip(' .·:"') for p in item.split(HOLE)]
            known = item in rest or all(len(p) < 4 or p in rest for p in pieces)
            if not known and item not in missing:
                missing.append(item)
    if not missing:
        return None
    return LABEL + " · ".join(f'"{item}"' for item in missing).replace("|", "\\|")


def broken(text):
    """Metne karışmış kod parçaları. Kod bloğu ve ters tırnak içi kod olduğu için sayılmaz."""
    prose = re.sub(r"```.*?```", "", text, flags=re.S)
    prose = re.sub(r"`[^`\n]*`", "", prose)
    found = []
    for line in prose.split("\n"):
        if re.search(r"\$\{|\$[a-z_]\w*|\S \?\? |\?\?\s*\"| as (?:String|int|Map|List)\b|\bjoin\(|\\n|\\'", line):
            found.append(line)
            continue
        if line.startswith(LABEL):
            # Metnin kendi içinde tırnak olabilir ("Tümü"); parçalar yine çift sayıda tırnak taşır.
            items = line[len(LABEL) + 1 : -1].split('" · "')
            if any(i[:1] in "}])" or i.count("{") != i.count("}") or i.count('"') % 2 for i in items):
                found.append(line)
    return found


def run(check, prompts=PROMPTS, root=ROOT):
    problems = []
    for path in sorted(prompts.rglob("*.md")):
        name, text = path.relative_to(prompts), path.read_text(encoding="utf-8")
        if LINE.search(text):
            line = line_for(text, root)
            # Değiştirme metni işlev olarak verilir: "\" içeren metin kaçış sayılmasın.
            updated = LINE.sub(lambda _: line, text) if line else re.sub(LINE.pattern + r"\n\n?", "", text, flags=re.M)
            if updated != text and check:
                problems.append(f"{name}: metin satırı koddan farklı")
            elif updated != text:
                path.write_text(updated, encoding="utf-8")
                print(f"yazıldı: {name}")
                text = updated
        problems += [f"{name}: bozuk metin: {line.strip()[:160]}" for line in broken(text)]
    return problems


def main(arguments):
    if arguments not in ([], ["--check"]):
        print(__doc__)
        return 2
    problems = run(check=bool(arguments))
    for problem in problems:
        print(problem, file=sys.stderr)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
