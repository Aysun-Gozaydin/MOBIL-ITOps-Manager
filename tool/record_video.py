#!/usr/bin/env python3
"""Gösterim videosunu çeker ve kurgular (docs/videos/video-plani.md).

Aşamalar, cümleler ve dokunuşlar ayrı dosyadadır (tool/videos/video3.json); yerleşim ve süreler tool/videos/ayarlar.json
içindedir. Üç video aynı betiği ve aynı ayarları kullanır.

  prepare   sunucuyu, uygulamayı ve giriş ekranını denetler
  shoot     aşamaları parça parça kaydeder; ardından aşama numarası yazılırsa yalnızca onları
  build     beklemeleri kısaltıp tek video yapar; aşama numarası yazılırsa yalnızca onlardan örnek üretir
  check     her 5 saniyeden kare çıkarır, süreyi ve kodeği ffprobe ile okur; numara yazılırsa örneği denetler

Çıktı repo dışındadır: ~/itops-videos/. Parola DEMO_PASSWORD değişkeninden okunur, hiçbir yere yazılmaz ve
yazılırken kayıt durur. Buluta kayıt yazan düğmelere dokunmak reddedilir (FORBIDDEN).
Kurgu için Pillow ve numpy gerekir: ~/itops-videos/.venv/bin/python
"""

import json
import os
import re
import shlex
import subprocess
import sys
import threading
import time
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
OUT = Path.home() / "itops-videos"
ADB = str(Path(os.environ.get("ANDROID_HOME", Path.home() / "Library/Android/sdk")) / "platform-tools/adb")
PACKAGE = "com.itops.itops_mobile"
SERVER = "https://mobil-itops-manager.onrender.com"

# Kalıcı kayıt yazan, geri alınamayan veya parolayı gösteren düğmeler. Karşılaştırma ekrandaki yazının ilk satırıyladır.
FORBIDDEN = (
    "Teslim aldım", "Yorumu gönder", "Yorumu sil", "Sil", "Kaydet", "Tümünü okundu yap", "Okundu yap",
    "Okunmamış |", "Talebiniz güncellendi", "Talebi gönder", "Parolayı göster", "Kayıt ol", "Zimmetle",
    "İade al", "Devret", "Onayla",
)
STYLE = json.loads((REPO / "tool/videos/ayarlar.json").read_text(encoding="utf-8"))
MAX_PART = 120  # screenrecord 180 sn'de durur; adım ortasında bölünmesin
REST = 1.7  # çekimde adımdan sonra bekleme; videodaki süreyi bu değil ayarlar belirler


class Stop(Exception):
    """Ekran beklenenden farklı: devam edilmez."""


# ---------------------------------------------------------------- plan


def load(path):
    plan = json.loads(Path(path).read_text(encoding="utf-8"))
    errors = validate(plan)
    if errors:
        raise Stop("\n".join(errors))
    return plan


def validate(plan):
    errors = []
    for stage in plan["stages"]:
        for index, step in enumerate(stage["steps"], 1):
            where = f"aşama {stage['no']}, adım {index}"
            if not 1 <= len(step.get("text", "").split()) <= STYLE["max_words"]:
                errors.append(f"{where}: cümle boş veya {STYLE['max_words']} kelimeden uzun")
            for action in step.get("do", []):
                if action[0] not in ACTIONS:
                    errors.append(f"{where}: bilinmeyen işlem {action[0]}")
                elif action[0] in ("tap", "field") and is_forbidden(action[1]):
                    errors.append(f"{where}: yasak düğme {action[1]}")
                elif action[0] == "type" and not action[1].isascii():
                    errors.append(f"{where}: adb yalnızca ASCII yazar: {action[1]}")
    return errors


def is_forbidden(text):
    """Kısa adlar tam eşleşir ("Sil"), sonunda ayraç veya boşluk olanlar başlangıçtan."""
    first = text.split(" | ")[0].strip()
    return any(first == f or (len(f) > 8 and text.startswith(f)) for f in FORBIDDEN)


# ---------------------------------------------------------------- emülatör


def adb(*args, **kwargs):
    return subprocess.run([ADB, *args], capture_output=True, text=True, **kwargs).stdout


def shell(command):
    return adb("shell", command)


def nodes():
    """Ekrandaki yazılar: metin, sınır, sınıf, odak, parola mı."""
    for _ in range(4):
        shell("uiautomator dump /sdcard/rv.xml")
        try:
            root = ET.fromstring(adb("exec-out", "cat", "/sdcard/rv.xml"))
            break
        except ET.ParseError:
            time.sleep(0.5)
    else:
        raise Stop("ekran okunamadı")
    found = []
    for node in root.iter("node"):
        text = (node.get("text") or node.get("content-desc") or node.get("hint") or "").strip()
        kind = node.get("class", "").split(".")[-1]
        if text or kind == "EditText":
            box = [int(n) for n in re.findall(r"\d+", node.get("bounds"))]
            found.append({
                "text": text.replace("\n", " | "), "box": box, "kind": kind,
                "focused": node.get("focused") == "true", "password": node.get("password") == "true",
            })
    return found


def find(text, screen=None, buttons=False):
    """Önce birebir, sonra başlangıç, sonra içinde geçen; dokunulacaksa düğme önceliklidir."""
    screen = screen or nodes()
    tests = (lambda t: t == text, lambda t: t.startswith(text), lambda t: text in t)
    for test in tests:
        hits = [n for n in screen if test(n["text"])]
        if buttons:
            hits = [n for n in hits if n["kind"] in ("Button", "EditText")] or hits
        if hits:
            return hits[0]
    return None


def wait_for(text, seconds=25):
    end = time.time() + seconds
    while time.time() < end:
        if find(text):
            return
        time.sleep(0.4)
    raise Stop(f'"{text}" görünmedi. Ekranda: {[n["text"][:40] for n in nodes()][:12]}')


def keyboard_open():
    return "mInputShown=true" in shell("dumpsys input_method | grep mInputShown")


# ---------------------------------------------------------------- kayıt


def media_length(path):
    return float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path],
                                capture_output=True, text=True).stdout)


class Recorder:
    """screenrecord parçaları ve parçanın içindeki olayların zamanı."""

    def __init__(self, folder, stage):
        self.folder, self.stage, self.number, self.process, self.part = folder, stage, 0, None, None

    def start(self):
        self.number += 1
        name = f"{self.stage:02d}-{self.number:02d}"
        self.part = {"name": name, "stage": self.stage, "steps": [], "events": [], "masks": []}
        shell("rm -f /sdcard/rv.mp4")
        self.process = subprocess.Popen(
            [ADB, "shell", "screenrecord --bit-rate 10000000 /sdcard/rv.mp4"],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        )
        for _ in range(60):
            if shell("stat -c %s /sdcard/rv.mp4 2>/dev/null").strip():
                break
            time.sleep(0.05)
        else:
            raise Stop("ekran kaydı başlamadı")
        self.began = time.time()

    def now(self):
        return round(time.time() - self.began, 2)

    def stop(self):
        if not self.process:
            return
        self.part["duration"] = self.now()
        # screenrecord'un ilk karesi betiğin saatinden önce gelir ve durgun ekranda son kare geç yazılmaz. Bildirim
        # paneli hareket ederken durdurulunca son karenin zamanı bilinir; kayma buradan ölçülür. Panel kurguya girmez.
        shell("cmd statusbar expand-notifications")
        time.sleep(0.1)
        shell("pkill -INT screenrecord")
        killed = self.now() - 0.03
        self.process.wait(timeout=20)
        time.sleep(0.5)
        target = self.folder / f"{self.part['name']}.mp4"
        adb("pull", "/sdcard/rv.mp4", str(target))
        shell("rm -f /sdcard/rv.mp4; cmd statusbar collapse")
        time.sleep(0.6)
        if not target.is_file() or target.stat().st_size < 1000:
            raise Stop(f"parça alınamadı: {target.name}")
        self.part["offset"] = round(max(0.0, media_length(target) - killed), 2)
        (self.folder / f"{self.part['name']}.json").write_text(
            json.dumps(self.part, ensure_ascii=False, indent=1), encoding="utf-8")
        self.process = None

    def mark(self, index):
        """Yeni adım; parça uzadıysa önce yenisine geçilir."""
        if self.process and self.now() > MAX_PART:
            self.stop()
        if not self.process:
            self.start()
        self.part["steps"].append({"t": 0.0 if not self.part["steps"] else self.now(), "step": index})

    def event(self, kind, x=None, y=None):
        """Ekranı değiştiren işlem; kurgu beklemeleri bu anlara göre kısaltır."""
        event = {"kind": kind, "t": self.now(), "step": self.part["steps"][-1]["step"], "x": x, "y": y}
        self.part["events"].append(event)
        return event

    def done(self, event):
        event["end"] = self.now()


class Actor:
    """Aşama dosyasındaki işlemler."""

    def __init__(self, plan, recorder, folder):
        self.plan, self.recorder, self.folder, self.step = plan, recorder, folder, 0

    def press(self, node):
        x, y = (node["box"][0] + node["box"][2]) // 2, (node["box"][1] + node["box"][3]) // 2
        event = self.recorder.event("tap", x, y)
        shell(f"input tap {x} {y}")
        self.recorder.done(event)
        time.sleep(0.8)

    def need(self, text):
        for _ in range(8):
            node = find(text, buttons=True)
            if node:
                return node
            time.sleep(0.5)
        raise Stop(f'dokunulacak yazı yok: "{text}"')

    def tap(self, text):
        node = self.need(text)
        if is_forbidden(node["text"]):
            raise Stop(f'yasak düğme: {node["text"][:40]}')
        self.press(node)

    def type(self, text):
        if not any(n["focused"] and n["kind"] == "EditText" and not n["password"] for n in nodes()):
            raise Stop("yazı alanı odakta değil")
        event = self.recorder.event("type")
        shell("input text " + shlex.quote(text.replace(" ", "%s")))
        self.recorder.done(event)
        time.sleep(0.8)
        if not find(text):
            raise Stop(f"yazılan metin ekranda yok: {text}")

    def clear(self, count):
        """Odaktaki alanın sonundan count harf siler."""
        if not any(n["focused"] and n["kind"] == "EditText" and not n["password"] for n in nodes()):
            raise Stop("yazı alanı odakta değil")
        event = self.recorder.event("type")
        shell("input keyevent 123; input keyevent " + " ".join(["67"] * count))
        self.recorder.done(event)
        time.sleep(0.5)

    def hide_keyboard(self):
        # Klavye açıkken geri tuşu sayfayı değil klavyeyi kapatır; kapalıyken basılmaz.
        for _ in range(3):
            if not keyboard_open():
                return
            event = self.recorder.event("keyboard")
            shell("input keyevent 4")
            self.recorder.done(event)
            time.sleep(0.9)
        raise Stop("klavye kapanmadı")

    def scroll(self, distance):
        """Artı değer aşağıdaki içeriği getirir. Klavye açıkken kaydırma harf yazar."""
        self.hide_keyboard()
        start = 1500 if distance > 0 else 600
        event = self.recorder.event("scroll")
        shell(f"input swipe 540 {start} 540 {start - distance} 350")
        self.recorder.done(event)
        time.sleep(1.0)

    def back(self):
        self.hide_keyboard()
        event = self.recorder.event("back")
        shell("input keyevent 4")
        self.recorder.done(event)
        time.sleep(0.8)

    def link(self, path):
        event = self.recorder.event("link")
        shell(f"am start -n {PACKAGE}/.MainActivity -a android.intent.action.VIEW -d https://itops.local{path}")
        self.recorder.done(event)
        time.sleep(1.0)

    def absent(self, *texts):
        screen = nodes()
        for text in texts:
            if find(text, screen):
                raise Stop(f'ekranda olmamalıydı: "{text}"')

    def mask(self, label):
        """Satırdaki değeri kurguda kapatır: sayfayı açan dokunuştan sayfadan çıkışa kadar."""
        box = self.need(label)["box"]
        value = [box[0] + (box[2] - box[0]) * 2 // 5, box[1], box[2], box[3]]
        self.recorder.part["masks"].append({"t": self.recorder.part["events"][-1]["t"], "box": value})

    def wait(self, seconds):
        time.sleep(seconds)

    def submit_empty(self):
        """Validasyon hatası için boş form. İnternet kapatılır: istek çıksa bile sunucuya ulaşamaz."""
        if find("Başlık *") is None:
            raise Stop("başlık alanı boş değil")
        self.scroll(900)
        node = self.need("Talebi gönder")
        offline()
        try:
            self.press(node)
            wait_for("Başlık zorunludur")
        finally:
            online()

    def password(self):
        """Kayıt durur, parola yazılır, alan maskeliyken kayıt yeniden başlar."""
        secret = os.environ.get("DEMO_PASSWORD")
        if not secret:
            raise Stop("DEMO_PASSWORD yok")
        failures = self.folder / "basarisiz-giris.txt"
        if failures.is_file() and int(failures.read_text()) >= 2:
            raise Stop("iki başarısız giriş; yeniden denenmez")
        self.recorder.stop()
        fields = [n for n in nodes() if n["kind"] == "EditText"]
        if len(fields) != 2 or not find("Giriş yap") or self.plan["account"] not in fields[0]["text"]:
            raise Stop("giriş ekranı beklenen gibi değil")
        box = fields[1]["box"]
        shell(f"input tap {(box[0] + box[2]) // 2 - 100} {(box[1] + box[3]) // 2}")
        time.sleep(1.2)
        fields = [n for n in nodes() if n["kind"] == "EditText"]
        if not (fields[1]["focused"] and fields[1]["password"]):
            raise Stop("parola alanı odakta veya gizli değil")
        subprocess.run([ADB, "shell"], input="input text " + shlex.quote(secret.replace(" ", "%s")) + "\n",
                       text=True, capture_output=True)
        time.sleep(0.5)
        self.hide_keyboard()
        self.recorder.mark(self.step)

    def sign_in(self):
        failures = self.folder / "basarisiz-giris.txt"
        self.press(self.need("Giriş yap"))
        try:
            wait_for("Ana sayfa", 130)
        except Stop:
            count = int(failures.read_text()) if failures.is_file() else 0
            failures.write_text(str(count + 1))
            raise
        failures.unlink(missing_ok=True)


ACTIONS = ("tap", "type", "clear", "hide_keyboard", "scroll", "back", "link", "absent", "mask", "wait", "submit_empty",
           "password", "sign_in")


def offline():
    shell("svc wifi disable; svc data disable")
    for _ in range(20):
        if "100% packet loss" in shell("ping -c 1 -W 1 8.8.8.8 2>&1") or "unreachable" in shell(
                "ping -c 1 -W 1 8.8.8.8 2>&1"):
            return
        time.sleep(0.3)
    online()
    raise Stop("internet kapanmadı")


def online():
    shell("svc wifi enable; svc data enable")


def ping_loop(stopped):
    """Çekim sürerken sunucu uyumasın; bu uç veritabanına gitmez."""
    while True:
        try:
            urllib.request.urlopen(f"{SERVER}/api/health/live", timeout=110).read()
        except OSError as error:
            print("uyanık tutma isteği başarısız:", error)
        if stopped.wait(300):
            return


# ---------------------------------------------------------------- komutlar


def prepare(plan):
    with urllib.request.urlopen(f"{SERVER}/api/health", timeout=150) as response:
        print("sunucu", response.status)
    if "device" not in adb("get-state"):
        raise Stop("emülatör kapalı: zsh tool/demo.sh")
    # Android yazılan son harfi kısa süre göstermesin; kamera izni penceresi çekime girmesin.
    shell("settings put system show_password 0")
    shell(f"pm grant {PACKAGE} android.permission.CAMERA")
    online()
    shell(f"am force-stop {PACKAGE}")
    shell(f"am start -n {PACKAGE}/.MainActivity")
    wait_for("Giriş yap", 130)
    print("giriş ekranı açık; hesap:", plan["account"])


def shoot(plan, only):
    folder = OUT / plan["id"] / "parcalar"
    folder.mkdir(parents=True, exist_ok=True)
    shell(f"wm size {STYLE['screen']}")
    time.sleep(2)
    stopped = threading.Event()
    threading.Thread(target=ping_loop, args=(stopped,), daemon=True).start()
    try:
        for stage in plan["stages"]:
            if only and stage["no"] not in only:
                continue
            for old in folder.glob(f"{stage['no']:02d}-*"):
                old.unlink()
            recorder = Recorder(folder, stage["no"])
            actor = Actor(plan, recorder, OUT / plan["id"])
            began = time.time()
            try:
                for index, step in enumerate(stage["steps"]):
                    actor.step = index
                    recorder.mark(index)
                    time.sleep(0.5)
                    for name, *args in step.get("do", []):
                        getattr(actor, name)(*args)
                    if step.get("expect"):
                        wait_for(step["expect"])
                    time.sleep(REST)
            except Stop as stop:
                raise Stop(f"aşama {stage['no']}, adım {actor.step + 1}: {stop}") from None
            finally:
                recorder.stop()
            print(f"aşama {stage['no']} ({stage['name']}): {time.time() - began:.0f} sn")
    finally:
        stopped.set()
        online()
        shell("wm size reset")


# ---------------------------------------------------------------- kurgu


def settle_time(shares, fps, start, stop):
    """start anından sonra ekranın son haline ulaştığı an. shares: karelerin stop anındaki kareden farkı (0 - 1)."""
    last = int(start * fps)
    for index in range(int(start * fps), min(int(stop * fps), len(shares))):
        if shares[index] > 0.004:
            last = index + 1
    return min(last / fps, stop)


def cut(begin, end, settled, following, kind, changed, style=STYLE):
    """Bir işlemin videoda kalan parçaları: (kaynak başlangıcı, kaynak bitişi, hız).

    begin - end işlemin kendisi, settled ekranın durulduğu an, following sonraki işlemin anı (yoksa parçanın sonu).
    """
    pieces = []
    if kind == "type":
        settled = max(settled, end)
        pieces.append((begin, settled, max(1.0, (settled - begin) / style["max_typing"])))
    elif settled - begin > style["max_wait"] and kind != "scroll":
        # Yükleme: ilk tepki ve sonucun gelişi kalır, arası atılır.
        pieces.append((begin, begin + style["wait_keep_start"], 1.0))
        pieces.append((settled - style["wait_keep_end"], settled, 1.0))
    else:
        pieces.append((begin, settled, 1.0))
    hold = style["hold_new_screen"] if changed >= style["new_screen_share"] else style["hold_small_change"]
    if kind in ("keyboard", "type"):
        hold = style["tap_lead"]
    lead = style["tap_lead"]
    if following - settled <= hold:
        pieces.append((settled, following, 1.0))
    else:
        pieces.append((settled, settled + hold - lead, 1.0))
        pieces.append((following - lead, following, 1.0))
    return [p for p in pieces if p[1] - p[0] > 0.01]


def font(size, weight="Regular"):
    from PIL import ImageFont

    return ImageFont.truetype(str(REPO / f"assets/fonts/Inter-{weight}.ttf"), size)


def backdrop(plan, stage, text):
    """Düz zemin, üstte tek satırlık cümle, sağ üst köşede aşama etiketi."""
    from PIL import Image, ImageDraw

    image = Image.new("RGB", (STYLE["width"], STYLE["height"]), STYLE["background"])
    draw = ImageDraw.Draw(image)
    middle = STYLE["strip_height"] // 2
    face, small = font(STYLE["text_size"], "SemiBold"), font(STYLE["label_size"])
    label = f"{stage['no']}/{len(plan['stages'])} · {stage['name']}"
    edge = STYLE["width"] - 30 - draw.textlength(label, font=small)
    if STYLE["width"] / 2 + draw.textlength(text, font=face) / 2 > edge - 30:
        raise Stop(f"cümle etikete değiyor: {text}")
    draw.text((STYLE["width"] // 2, middle), text, font=face, fill=STYLE["text_color"], anchor="mm")
    draw.text((STYLE["width"] - 30, middle), label, font=small, fill=STYLE["label_color"], anchor="rm")
    return image


def card(title, lines):
    from PIL import Image, ImageDraw

    image = Image.new("RGB", (STYLE["width"], STYLE["height"]), STYLE["background"])
    draw = ImageDraw.Draw(image)
    y = STYLE["height"] // 2 - 30 * len(lines)
    draw.text((STYLE["width"] // 2, y), title, font=font(64, "Bold"), fill=STYLE["text_color"], anchor="mm")
    for line in lines:
        y += 70
        draw.text((STYLE["width"] // 2, y), line, font=font(34), fill=STYLE["label_color"], anchor="mm")
    return image


def decode(path, width, height, pixels, filters=""):
    """Kareleri sabit hızda, ham olarak sırayla verir."""
    size = width * height * (3 if pixels == "rgb24" else 1)
    process = subprocess.Popen(
        ["ffmpeg", "-v", "error", "-i", str(path), "-vf", f"{filters}fps={STYLE['fps']},scale={width}:{height}:flags=lanczos",
         "-f", "rawvideo", "-pix_fmt", pixels, "-"], stdout=subprocess.PIPE)
    try:
        while len(data := process.stdout.read(size)) == size:
            yield data
    finally:
        process.kill()  # bazı parçaların sonu okunmaz
        process.stdout.close()
        process.wait()


def plan_part(part, path):
    """Parçadan videoda kalacak dilimler: (başlangıç, bitiş, hız, adım)."""
    import numpy as np

    fps, offset = STYLE["fps"], part["offset"]
    # Durum çubuğu (saat, sinyal) ekran değişikliği sayılmaz.
    gray = np.stack([np.frombuffer(f, np.uint8) for f in decode(path, 90, 152, "gray", "crop=iw:ih*0.95:0:ih*0.05,")]).astype(np.int16)

    def frame(t):
        return min(max(int((t + offset) * fps), 0), len(gray) - 1)

    def share(a, b):
        return float((np.abs(gray[a] - gray[b]) > 20).mean())

    # Dokunuşsuz adım da bir olaydır: ekran aynı kalır, cümle değişir.
    acted = {e["step"] for e in part["events"]}
    events = sorted(part["events"] + [
        {"kind": "look", "t": s["t"], "end": s["t"], "step": s["step"]} for s in part["steps"] if s["step"] not in acted
    ], key=lambda e: e["t"])
    pieces = []
    first = events[0]
    if first["kind"] != "look":
        pieces.append((max(0.0, first["t"] - STYLE["tap_lead"]), first["t"], 1.0, first["step"]))
    for index, event in enumerate(events):
        last = index + 1 == len(events)
        following = part["duration"] - 0.1 if last else events[index + 1]["t"]
        after = event["step"] if last else events[index + 1]["step"]
        if event["kind"] == "look":
            pieces.append((event["t"], min(event["t"] + STYLE["hold_look"], following), 1.0, event["step"]))
            if not last:
                pieces.append((following - STYLE["tap_lead"], following, 1.0, after))
            continue
        final = frame(following - 0.1)
        shares = [share(i, final) for i in range(len(gray))[:final + 1]]
        settled = settle_time(shares, fps, event["t"] + offset, following + offset) - offset
        changed = share(frame(event["t"]), final)
        new = cut(event["t"], event["end"], max(settled, event["t"] + 0.1), following, event["kind"], changed)
        for a, b, speed in new:
            # Cümle, sonraki dokunuşun işaretiyle birlikte değişir.
            pieces.append((a, b, speed, after if not last and abs(b - following) < 0.01 and a >= following - STYLE["tap_lead"] - 0.01 else event["step"]))
    return pieces


def build(plan, only=()):
    from PIL import Image, ImageDraw

    source = OUT / plan["id"] / "parcalar"
    parts = [json.loads(p.read_text(encoding="utf-8")) for p in sorted(source.glob("*.json"))]
    parts = [p for p in parts if not only or p["stage"] in only]
    stages = {s["no"]: s for s in plan["stages"]}
    if sorted({p["stage"] for p in parts}) != sorted(only or stages):
        raise Stop("istenen aşamaların hepsi çekilmemiş")
    fps = STYLE["fps"]
    screen_w, screen_h = (int(n) for n in STYLE["screen"].split("x"))
    app_h = (STYLE["height"] - STYLE["strip_height"] - STYLE["bottom_margin"]) // 2 * 2
    app_w = app_h * screen_w // screen_h // 2 * 2
    left, top, scale = (STYLE["width"] - app_w) // 2, STYLE["strip_height"], app_h / screen_h
    ring = Image.new("RGBA", (280, 280), (0, 0, 0, 0))
    ImageDraw.Draw(ring).ellipse([14, 14, 266, 266], outline=STYLE["tap_color"], width=26, fill=STYLE["tap_color"] + "50")
    ring = ring.resize((70, 70), Image.LANCZOS)

    target = OUT / (STYLE["sample_file"] if only else plan["file"])
    encoder = subprocess.Popen(
        ["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{STYLE['width']}x{STYLE['height']}",
         "-r", str(fps), "-i", "-", "-c:v", "libx264", "-preset", "veryfast", "-crf", str(STYLE["crf"]), "-pix_fmt", "yuv420p",
         "-movflags", "+faststart", str(target)], stdin=subprocess.PIPE)
    written = 0

    def put(image, count=1):
        nonlocal written
        data = image.tobytes()
        for _ in range(count):
            encoder.stdin.write(data)
        written += count

    put(card(*plan["intro"]), int(STYLE["intro_seconds"] * fps))
    timeline = []
    for number, part in enumerate(parts):
        # Parola adımında kayıt bölünür; adım, alan dolduktan sonra başlayan parçada gösterilir.
        if number + 1 < len(parts) and parts[number + 1]["stage"] == part["stage"]:
            repeated = parts[number + 1]["steps"][0]["step"]
            part["steps"] = [s for s in part["steps"] if s["step"] != repeated]
        stage = stages[part["stage"]]
        if not timeline or timeline[-1]["no"] != stage["no"]:
            timeline.append({"no": stage["no"], "name": stage["name"], "start": written / fps, "steps": []})
        path = source / f"{part['name']}.mp4"
        frames = decode(path, app_w, app_h, "rgb24")
        position, raw, backs, step = -1, None, {}, None
        taps = [e for e in part["events"] if e["kind"] == "tap"]
        # Kapatma, sayfadan çıkış bitene kadar sürer.
        masks = [(m["t"], next((e["t"] + 0.5 for e in part["events"] if e["kind"] == "back" and e["t"] > m["t"]), part["duration"]), m["box"])
                 for m in part["masks"]]
        for begin, end, speed, index in plan_part(part, path):
            if index != step:
                step = index
                timeline[-1]["steps"].append({"at": round(written / fps, 2), "text": stage["steps"][index]["text"]})
            if index not in backs:
                backs[index] = backdrop(plan, stage, stage["steps"][index]["text"])
            for shown in range(max(1, round((end - begin) / speed * fps))):
                now = begin + shown / fps * speed
                wanted = int((now + part["offset"]) * fps)
                while position < wanted:
                    data = next(frames, None)
                    if data is None:
                        break
                    raw, position = data, position + 1
                image = backs[index].copy()
                app = Image.frombytes("RGB", (app_w, app_h), raw)
                for opened, closed, box in masks:
                    if opened <= now <= closed:
                        ImageDraw.Draw(app).rectangle([round(n * scale) for n in box], fill="#C5CAE9")
                image.paste(app, (left, top))
                for tap in taps:
                    if -STYLE["tap_lead"] <= now - tap["t"] <= 0.12:
                        image.paste(ring, (round(left + tap["x"] * scale) - 35, round(top + tap["y"] * scale) - 35), ring)
                put(image)
        frames.close()
        print("kurgu", part["name"], f"çekim {part['duration']:.0f} sn", f"video {written / fps:.0f}. sn")
    if not only:
        put(card(*plan["outro"]), int(STYLE["outro_seconds"] * fps))
    encoder.stdin.close()
    if encoder.wait():
        raise Stop("kodlama başarısız")
    target.with_suffix(".json").write_text(json.dumps(timeline, ensure_ascii=False, indent=1), encoding="utf-8")
    print(target, f"{written / fps:.1f} sn")


def check(plan, only=()):
    target = OUT / (STYLE["sample_file"] if only else plan["file"])
    probe = json.loads(subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "stream=codec_type,codec_name,width,height,r_frame_rate:format=duration,size", "-of", "json", target],
        capture_output=True, text=True).stdout)
    print(json.dumps(probe, ensure_ascii=False))
    for stage in json.loads(target.with_suffix(".json").read_text(encoding="utf-8")):
        print(f"{int(stage['start']) // 60:02d}:{int(stage['start']) % 60:02d}  {stage['no']}. {stage['name']}")
    frames = OUT / f"{target.stem}-kareler"
    frames.mkdir(exist_ok=True)
    for old in frames.glob("*.png"):
        old.unlink()
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", target, "-vf", "fps=1/5:round=down", "-start_number", "0", frames / "kare-%03d.png"], check=True)
    print("kareler:", frames, len(list(frames.glob("*.png"))))


def main(args):
    if len(args) < 2 or args[0] not in ("prepare", "shoot", "build", "check"):
        print(__doc__)
        return 2
    try:
        plan = load(args[1])
        only = [int(n) for n in args[2:]]
        if args[0] == "prepare":
            prepare(plan)
        else:
            {"shoot": shoot, "build": build, "check": check}[args[0]](plan, only)
    except Stop as stop:
        print("DUR:", stop)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
