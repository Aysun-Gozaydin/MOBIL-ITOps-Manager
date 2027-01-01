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
import math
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
    "İade al", "Devret", "Onayla", "Reddet", "Değiştir", "Hesabı aç", "Yeniden aç", "Emekliye ayır", "Geri al",
    # Onay sormadan hemen yazanlar
    "İşleme al", "Beklemeye al", "Devam et", "Atamayı kaldır", "Önceliği değiştir", "Kategoriyi değiştir",
    "Türü değiştir", "Talebi çöz", "Talebi kapat", "Bakımı planla", "Başlat", "Tamamla", "İptal et", "Kapat",
    "Hesabı kapat", "Pasife al", "Çöz", "Ata", "Atananı değiştir", "Rolü değiştir",
)
# Yalnızca pencere veya form açan düğmeler: "open" işlemiyle, açılan ekranın adı bilinerek basılır.
# Form veya pencere zaten açıksa aynı adlı düğme gönderme düğmesidir ve reddedilir.
OPENERS = {
    "Zimmetle": "Yeni zimmet", "İade al": "Cihaz iadesi", "Devret": "Cihaz devri",
    "Başlat": "Bakım başlatılsın mı?", "Tamamla": "Bakım tamamlansın mı?", "İptal et": "Bakım iptal edilsin mi?",
    "Çöz": "Çözüm açıklaması *", "Ata": "Talebi ata", "Atananı değiştir": "Talebi ata",
    "Rolü değiştir": "Rol seçin", "Hesabı kapat": "Hesap kapatılsın mı?", "Pasife al": "Departman pasife alınsın mı?",
}
# Satırına dokununca hemen kaydeden paneller: yalnızca gösterilir, geri tuşuyla kapatılır.
LOOK_ONLY = ("Talebi ata", "Yeni durum", "Çözüm açıklaması *")
KEYBOARD_TOP = 1500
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
                elif action[0] == "tap" and is_forbidden(action[1]):
                    errors.append(f"{where}: yasak düğme {action[1]}")
                elif action[0] == "open" and action[1] not in OPENERS:
                    errors.append(f"{where}: pencere açan düğme değil {action[1]}")
                elif action[0] == "type" and not action[1].isascii():
                    errors.append(f"{where}: adb yalnızca ASCII yazar: {action[1]}")
    return errors


def is_forbidden(text):
    """Kısa adlar tam eşleşir ("Sil"), sonunda ayraç veya boşluk olanlar başlangıçtan."""
    first = text.split(" | ")[0].strip()
    return any(first == f or (len(f) > 8 and text.startswith(f)) for f in FORBIDDEN)


def refusal(text, screen):
    """Bu ekranda bu yazıya dokunmak kayıt değiştirebilir mi? Değiştirebilirse nedeni, yoksa None."""
    shown = [n["text"] for n in screen]
    if "Vazgeç" in shown:
        leaving = text == "Çık" and any("Değişiklikler kaybolacak" in t for t in shown)
        return None if text == "Vazgeç" or leaving else f"onay penceresi açık: {text}"
    panel = next((p for p in LOOK_ONLY if any(t == p or t.startswith(p + " |") for t in shown)), None)
    if panel:
        return f"yalnızca gösterilen panel açık: {panel}"
    if "Bildirimler" in shown and " | " in text and "Sekme" not in text:
        return "bildirim satırı okundu yapar"
    return None


# ---------------------------------------------------------------- emülatör


def adb(*args, **kwargs):
    return subprocess.run([ADB, *args], capture_output=True, text=True, **kwargs).stdout


def shell(command):
    return adb("shell", command)


SEEN = []  # adım boyunca okunan ekranlar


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
    SEEN.append(found)
    return found


def important(screens, expected=None):
    """Yazı kutusunun kapatmaması gereken yerler: düğme, giriş alanı, sayfa başlığı ve adımda beklenen yazı."""
    boxes = []
    for screen in screens:
        dialog = any(n["text"] == "Vazgeç" for n in screen)  # onay penceresinin bütün yazıları açık kalır
        for n in screen:
            x1, y1, x2, y2 = n["box"]
            small = y2 - y1 <= 170  # daha yükseği kart veya satırdır, tamamı düğme sayılmaz
            title = n["text"] and 130 < y2 and y1 < 300
            if n["kind"] == "EditText" or dialog and y2 - y1 <= 500 or small and (n["kind"] == "Button" or title or (expected and expected in n["text"])):
                boxes.append([x1, y1, x2, y2])
    return [list(b) for b in sorted({tuple(b) for b in boxes})]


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


class Recorder:
    """screenrecord parçaları ve parçanın içindeki olayların zamanı."""

    def __init__(self, folder, stage):
        self.folder, self.stage, self.number, self.process, self.part, self.seen = folder, stage, 0, None, None, 0

    def start(self):
        self.number += 1
        name = f"{self.stage:02d}-{self.number:02d}"
        self.part = {"name": name, "stage": self.stage, "steps": [], "events": [], "masks": []}
        shell("rm -f /sdcard/rv.mp4")
        self.process = subprocess.Popen(
            [ADB, "shell", "screenrecord --bit-rate 16000000 /sdcard/rv.mp4"],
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
        # Durgun ekranda son kare geç yazılır; bildirim paneli hareket ederken durdurulunca kaydın sonu okunur. Panel kurguya girmez.
        shell("cmd statusbar expand-notifications")
        time.sleep(0.1)
        shell("pkill -INT screenrecord")
        self.process.wait(timeout=20)
        time.sleep(0.5)
        target = self.folder / f"{self.part['name']}.mp4"
        adb("pull", "/sdcard/rv.mp4", str(target))
        shell("rm -f /sdcard/rv.mp4; cmd statusbar collapse")
        time.sleep(0.6)
        if not target.is_file() or target.stat().st_size < 1000:
            raise Stop(f"parça alınamadı: {target.name}")
        (self.folder / f"{self.part['name']}.json").write_text(
            json.dumps(self.part, ensure_ascii=False, indent=1), encoding="utf-8")
        self.process = None

    def mark(self, index):
        """Yeni adım; parça uzadıysa önce yenisine geçilir."""
        if self.process and self.now() > MAX_PART:
            self.stop()
        if not self.process:
            self.start()
        self.look()
        self.part["steps"].append({"t": 0.0 if not self.part["steps"] else self.now(), "step": index})

    def look(self, expected=None):
        """Son işlemden sonraki ekranda yazı kutusunun kapatmayacağı yerleri o işleme yazar."""
        if not self.part or not self.part["events"] or "keep" in self.part["events"][-1]:
            return
        if len(SEEN) == self.seen:
            nodes()
        keep = important(SEEN[-1:], expected)
        if keyboard_open():
            keep = [b for b in keep if b[1] < KEYBOARD_TOP] + [[0, KEYBOARD_TOP, STYLE["width"], STYLE["height"]]]
        self.part["events"][-1]["keep"] = keep

    def event(self, kind, x=None, y=None):
        """Ekranı değiştiren işlem; kurgu beklemeleri bu anlara göre kısaltır."""
        self.look()
        event = {"kind": kind, "t": self.now(), "step": self.part["steps"][-1]["step"], "x": x, "y": y}
        self.part["events"].append(event)
        return event

    def done(self, event):
        event["end"] = self.now()
        self.seen = len(SEEN)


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
        reason = f'yasak düğme: {node["text"][:40]}' if is_forbidden(node["text"]) else refusal(node["text"], SEEN[-1])
        if reason:
            raise Stop(reason)
        self.press(node)

    def open(self, text):
        """Onay penceresi, panel veya form açan düğme. Açılan ekranda gönderme düğmesine dokunulmaz."""
        opened = OPENERS[text]
        node = self.need(text)
        screen = SEEN[-1]
        if node["text"] != text or find(opened, screen) or refusal(text, screen):
            raise Stop(f'"{text}" bu ekranda gönderme düğmesi olabilir')
        self.press(node)
        wait_for(opened)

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


ACTIONS = ("tap", "open", "type", "clear", "hide_keyboard", "scroll", "back", "link", "absent", "mask", "wait", "submit_empty",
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
    screen = shell("wm size").split()
    if "Override" in screen or screen[-1] != f"{STYLE['width']}x{STYLE['height']}":
        raise Stop(f"emülatörün ekranı özgün boyutta değil: {' '.join(screen)}")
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
                    else:
                        nodes()
                    recorder.look(step.get("expect"))
                    recorder.part["steps"][-1]["keep"] = important(SEEN[-1:], step.get("expect"))
                    time.sleep(REST)
            except Stop as stop:
                raise Stop(f"aşama {stage['no']}, adım {actor.step + 1}: {stop}") from None
            finally:
                recorder.stop()
            print(f"aşama {stage['no']} ({stage['name']}): {time.time() - began:.0f} sn")
    finally:
        stopped.set()
        online()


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
    elif settled - begin > style["max_wait"] + (kind == "scroll"):
        # Yükleme: ilk tepki ve sonucun gelişi kalır, arası atılır. Kaydırmanın kendisi kesilmez.
        pieces.append((begin, begin + style["wait_keep_start"] + (kind == "scroll"), 1.0))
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


def caption(plan, stage, text):
    """Yarı saydam koyu kutuda kısa cümle, altında aşama etiketi."""
    from PIL import Image, ImageColor, ImageDraw

    face, small = font(STYLE["text_size"], "SemiBold"), font(STYLE["label_size"])
    label = f"{stage['no']}/{len(plan['stages'])} · {stage['name']}"
    side, top = STYLE["box_padding"]
    width = round(max(face.getlength(text), small.getlength(label))) + 2 * side
    height = 2 * top + STYLE["text_size"] + STYLE["label_size"] + 16
    if width > STYLE["width"] - 40:
        raise Stop(f"cümle uzun: {text}")
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    fill = ImageColor.getrgb(STYLE["box_color"]) + (round(255 * STYLE["box_opacity"]),)
    draw.rounded_rectangle([0, 0, width - 1, height - 1], STYLE["box_radius"], fill=fill, outline=(255, 255, 255, 70), width=2)
    draw.text((width // 2, top + STYLE["text_size"] // 2 + 2), text, font=face, fill=STYLE["text_color"], anchor="mm")
    draw.text((width // 2, height - top - STYLE["label_size"] // 2), label, font=small, fill=STYLE["text_color"], anchor="mm")
    return image


def place(size, keep, busy, current=None):
    """Kutunun sol üst köşesi. Önce durum çubuğunun altı, orta; orası doluysa menünün üstünden yukarı doğru en boş yer.

    keep: kapatılmayacak kutular. current: aynı cümlenin şimdiki yeri; boşsa kutu orada kalır.
    busy(x, y): kutunun altında kalacak ayrıntı oranı (0 - 1). Ortada boş yer yoksa kutu sağa veya sola yaslanır.
    """
    width, height = size
    center = (STYLE["width"] - width) // 2

    def covers(x, y):
        return sum(x1 < x + width and x2 > x and y1 < y + height and y2 > y for x1, y1, x2, y2 in keep)

    def free(x, y, limit):
        return not covers(x, y) and busy(x, y) < limit

    if current is not None and free(*current, 0.003):
        return current
    if free(center, STYLE["box_top"], 0.02):
        return center, STYLE["box_top"]
    lowest = STYLE["box_bottom"] - height
    sides = {x: 0.3 + abs(x - center) / 600 for x in range(40, STYLE["width"] - width - 39, 40)} | {center: 0}
    return min(((x, y) for y in range(lowest, STYLE["box_top"], -8) for x in sides),
               key=lambda p: covers(*p) * 1000 + busy(*p) * 3000 + (lowest - p[1]) / 700 + sides[p[0]])


def card(title, lines):
    from PIL import Image, ImageDraw

    image = Image.new("RGB", (STYLE["width"], STYLE["height"]), STYLE["card_color"])
    draw = ImageDraw.Draw(image)
    y = STYLE["height"] // 2 - 40 * len(lines)
    draw.text((STYLE["width"] // 2, y), title, font=font(96, "Bold"), fill=STYLE["text_color"], anchor="mm")
    y += 40
    for line in lines:
        y += 76
        if font(38).getlength(line) > STYLE["width"] - 80:
            raise Stop(f"kart satırı uzun: {line}")
        draw.text((STYLE["width"] // 2, y), line, font=font(38), fill=STYLE["text_color"], anchor="mm")
    return image


def decode(path, width, height, pixels, filters="", fps=None):
    """Kareleri sabit hızda, ham olarak sırayla verir."""
    size = width * height * (3 if pixels == "rgb24" else 1)
    process = subprocess.Popen(
        ["ffmpeg", "-v", "error", "-i", str(path), "-vf", f"{filters}fps={fps or STYLE['fps']},scale={width}:{height}:flags=lanczos",
         "-f", "rawvideo", "-pix_fmt", pixels, "-"], stdout=subprocess.PIPE)
    try:
        while len(data := process.stdout.read(size)) == size:
            yield data
    finally:
        process.kill()  # bazı parçaların sonu okunmaz
        process.stdout.close()
        process.wait()


def sync(events, reactions):
    """Kayıt ile betik saati arasındaki fark: işlemlerden hemen sonra en çok ekran tepkisi denk gelen kayma."""
    def score(offset):
        return sum(max((math.exp(-(((r - t - offset) - 0.07) / 0.1) ** 2) for r in reactions if abs(r - t - offset) < 0.5), default=0)
                   for t in events)

    # Eşitlikte sıfıra yakın olan seçilir.
    return max((n / 50 for n in range(-75, 226)), key=lambda offset: score(offset) - abs(offset) * 0.5)


def screen_reactions(path):
    """Durgun ekranda değişimin başladığı anlar (videonun saatiyle). Durum çubuğu sayılmaz."""
    import numpy as np

    before, last, found = None, -99, []
    for number, data in enumerate(decode(path, 90, 190, "gray", "crop=iw:ih*0.95:0:ih*0.05,")):
        image = np.frombuffer(data, np.uint8).astype(np.int16)
        if before is not None and (np.abs(image - before) > 12).mean() > 0.002:
            if number - last > 4:
                found.append(number / STYLE["fps"])
            last = number
        before = image
    return found


def ordered(part):
    """Parçanın olayları, sırayla. Dokunuşsuz adım da bir olaydır: ekran aynı kalır, cümle değişir."""
    acted = {e["step"] for e in part["events"]}
    return sorted(part["events"] + [
        {"kind": "look", "t": s["t"], "end": s["t"], "step": s["step"]} for s in part["steps"] if s["step"] not in acted
    ], key=lambda e: e["t"])


def plan_part(part, path):
    """Parçadan videoda kalacak dilimler: (başlangıç, bitiş, hız, adım, görüntü). Aynı görüntüde yazı kutusu yer değiştirmez."""
    import numpy as np

    fps, offset = STYLE["fps"], part["offset"]
    # Durum çubuğu (saat, sinyal) ekran değişikliği sayılmaz.
    gray = np.stack([np.frombuffer(f, np.uint8) for f in decode(path, 90, 190, "gray", "crop=iw:ih*0.95:0:ih*0.05,")]).astype(np.int16)

    def frame(t):
        return min(max(int((t + offset) * fps), 0), len(gray) - 1)

    def share(a, b):
        return float((np.abs(gray[a] - gray[b]) > 20).mean())

    events = ordered(part)
    pieces = []
    first = events[0]
    if first["kind"] != "look":
        pieces.append((max(0.0, first["t"] - STYLE["tap_lead"]), first["t"], 1.0, first["step"], -1))
    for index, event in enumerate(events):
        last = index + 1 == len(events)
        following = part["duration"] - 0.1 if last else events[index + 1]["t"]
        after = event["step"] if last else events[index + 1]["step"]
        if event["kind"] == "look":
            pieces.append((event["t"], min(event["t"] + STYLE["hold_look"], following), 1.0, event["step"], index * 2))
            if not last:
                pieces.append((following - STYLE["tap_lead"], following, 1.0, after, index * 2 + (after != event["step"])))
            continue
        final = frame(following - 0.1)
        shares = [share(i, final) for i in range(len(gray))[:final + 1]]
        settled = settle_time(shares, fps, event["t"] + offset, following + offset) - offset
        changed = share(frame(event["t"]), final)
        new = cut(event["t"], event["end"], max(settled, event["t"] + 0.1), following, event["kind"], changed)
        for a, b, speed in new:
            # Cümle, sonraki dokunuşun işaretiyle birlikte değişir.
            leads = not last and abs(b - following) < 0.01 and a >= following - STYLE["tap_lead"] - 0.01
            step = after if leads else event["step"]
            pieces.append((a, b, speed, step, index * 2 + (step != event["step"])))
    return pieces


def without(pieces, windows):
    """Verilen zaman aralıklarını dilimlerden çıkarır."""
    for start, stop in windows:
        kept = []
        for a, b, *rest in pieces:
            kept += [(x, y, *rest) for x, y in ((a, min(b, start)), (max(a, stop), b)) if y - x > 0.01]
        pieces = kept
    return pieces


def busy_rows(path, offset, pieces):
    """Her görüntünün son halinde, ekranın hangi satırında ne kadar yazı ve çizgi olduğu (dörtte bir ölçekte)."""
    import numpy as np

    rate, found = 5, {}
    last = {view: (max(a, b - 0.5) + offset, b + offset) for a, b, _, _, view in pieces}
    for number, data in enumerate(decode(path, STYLE["width"] // 4, STYLE["height"] // 4, "gray", fps=rate)):
        views = {view for view, (a, b) in last.items() if a - 0.1 <= number / rate <= b + 0.1}
        if not views:
            continue
        image = np.frombuffer(data, np.uint8).reshape(STYLE["height"] // 4, -1).astype(np.int16)
        edges = np.zeros(image.shape, bool)
        edges[:, 1:] |= np.abs(np.diff(image, axis=1)) > 24
        edges[1:] |= np.abs(np.diff(image, axis=0)) > 24
        for view in views:
            total, count = found.get(view, (0, 0))
            found[view] = (total + edges, count + 1)
    return {view: total / count for view, (total, count) in found.items()}


def build(plan, only=()):
    from PIL import Image, ImageChops, ImageDraw, ImageStat

    source = OUT / plan["id"] / "parcalar"
    parts = [json.loads(p.read_text(encoding="utf-8")) for p in sorted(source.glob("*.json"))]
    parts = [p for p in parts if not only or p["stage"] in only]
    stages = {s["no"]: s for s in plan["stages"]}
    if sorted({p["stage"] for p in parts}) != sorted(only or stages):
        raise Stop("istenen aşamaların hepsi çekilmemiş")
    fps = STYLE["fps"]
    width, height = STYLE["width"], STYLE["height"]
    ring = Image.new("RGBA", (280, 280), (0, 0, 0, 0))
    ImageDraw.Draw(ring).ellipse([14, 14, 266, 266], outline=STYLE["tap_color"], width=26, fill=STYLE["tap_color"] + "50")
    ring = ring.resize((90, 90), Image.LANCZOS)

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
        frames = decode(path, width, height, "rgb24")
        position, raw, step = -1, None, None
        taps = [e for e in part["events"] if e["kind"] == "tap"]
        # Kapatma, sayfadan çıkış bitene kadar sürer. Sayfanın açılış ve kapanış geçişi atılır: kutu başka sayfada görünmesin.
        masks = [(m["t"], next((e["t"] + 0.5 for e in part["events"] if e["kind"] == "back" and e["t"] > m["t"]), part["duration"]), m["box"])
                 for m in part["masks"]]
        part["offset"] = sync([e["t"] for e in part["events"]], screen_reactions(path))
        pieces = without(plan_part(part, path), [(t, t + 0.6) for opened, closed, _ in masks for t in (opened, closed - 0.5)])
        rows = busy_rows(path, part["offset"], pieces)
        keeps = {s["step"]: s.get("keep", []) for s in part["steps"]}
        final = {index: view for *_, index, view in pieces}
        events = ordered(part)
        boxes, waiting = {}, None
        for begin, end, speed, index, view in pieces:
            if index != step:
                before, step, top = step, index, None
                timeline[-1]["steps"].append({"at": round(written / fps, 2), "text": stage["steps"][index]["text"]})
            if (index, view) not in boxes:
                box = caption(plan, stage, stage["steps"][index]["text"])

                def busy(x, y, edges=rows.get(view)):
                    area = [] if edges is None else edges[y // 4:(y + box.height) // 4, x // 4:(x + box.width) // 4]
                    return float(area.mean()) if len(area) else 0.0

                # Düğme ve başlıkların yeri adımların son ekranında bilinir; cümle değişince ekran hâlâ önceki adımındır.
                # Dokunulan yer her görüntüde açık kalır.
                keep = list(keeps.get(index, [])) if view == final[index] else list(keeps.get(before, [])) if top is None else []
                if view >= 0 and "keep" in events[view // 2]:
                    keep = list(events[view // 2]["keep"])
                elif view < 0 and number and parts[number - 1]["events"]:
                    # Aşamanın ilk anında ekran hâlâ önceki aşamanın son ekranıdır.
                    keep = list(parts[number - 1]["events"][-1].get("keep", []))
                own = [(a, b) for a, b, _, i, v in pieces if (i, v) == (index, view)]
                keep += [[t["x"] - 60, t["y"] - 60, t["x"] + 60, t["y"] + 60] for t in taps
                         if own[0][0] - 0.05 <= t["t"] <= own[-1][1] + 0.05]
                previous = (box, *top) if top else None
                top = place(box.size, keep, busy, top)
                boxes[index, view] = (box, *top)
                # Dokunuştan sonra eski ekran kısa süre durur; kutu, ekran değişince yer değiştirir.
                waiting = previous if previous and previous[1:] != top else None
                still = None
            for shown in range(max(1, round((end - begin) / speed * fps))):
                now = begin + shown / fps * speed
                wanted = max(0, int((now + part["offset"]) * fps))
                while position < wanted:
                    data = next(frames, None)
                    if data is None:
                        break
                    raw, position = data, position + 1
                image = Image.frombytes("RGB", (width, height), raw)
                if waiting:
                    small = image.resize((90, 200)).convert("L")
                    still = still or small
                    if ImageStat.Stat(ImageChops.difference(small, still)).mean[0] > 2:
                        waiting = None
                for opened, closed, box in masks:
                    if opened <= now <= closed:
                        ImageDraw.Draw(image).rectangle(box, fill="#C5CAE9")
                for tap in taps:
                    if -STYLE["tap_lead"] <= now - tap["t"] <= 0.12:
                        image.paste(ring, (tap["x"] - 45, tap["y"] - 45), ring)
                note, x, y = waiting or boxes[index, view]
                image.paste(note, (x, y), note)
                put(image)
        frames.close()
        print("kurgu", part["name"], f"çekim {part['duration']:.0f} sn", f"kayma {part['offset']:+.2f}", f"video {written / fps:.0f}. sn")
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
