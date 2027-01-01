#!/usr/bin/env python3
"""Gösterim videosunu çeker ve kurgular (docs/videos/video-plani.md).

Aşamalar, bant cümleleri ve dokunuşlar ayrı dosyadadır (tool/videos/video3.json); üç video aynı betiği kullanır.

  prepare   sunucuyu, uygulamayı ve giriş ekranını denetler
  shoot     aşamaları parça parça kaydeder; ardından aşama numarası yazılırsa yalnızca onları
  build     kartları ve bandı ekleyip tek video yapar
  check     her aşamadan kare çıkarır, süreyi ve kodeği ffprobe ile okur

Çıktı repo dışındadır: ~/itops-videos/. Parola DEMO_PASSWORD değişkeninden okunur, hiçbir yere yazılmaz ve
yazılırken kayıt durur. Buluta kayıt yazan düğmelere dokunmak reddedilir (FORBIDDEN).
Kurgu için Pillow gerekir: ~/itops-videos/.venv/bin/python
"""

import json
import os
import re
import shlex
import shutil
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
MAX_BAND = 118  # bandın ikinci satırına sığan karakter
MAX_PART = 130  # screenrecord 180 sn'de durur; adım ortasında bölünmesin
HOLD = 4.0  # adımdan sonra ekranın duracağı süre
LEAD = 1.2  # bant değişince, dokunmadan önce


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
            if not step.get("band") or len(step["band"]) > MAX_BAND:
                errors.append(f"{where}: bant boş veya {MAX_BAND} karakterden uzun ({len(step.get('band', ''))})")
            if step.get("hold", HOLD) < 2:
                errors.append(f"{where}: bekleme 2 saniyeden kısa")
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
        self.part = {"name": name, "stage": self.stage, "steps": [], "taps": [], "backs": []}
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

    def touch(self, x, y):
        if self.process:
            self.part["taps"].append({"t": self.now(), "x": x, "y": y})

    def leave(self):
        if self.process:
            self.part["backs"].append(self.now())


class Actor:
    """Aşama dosyasındaki işlemler."""

    def __init__(self, plan, recorder, folder):
        self.plan, self.recorder, self.folder, self.step = plan, recorder, folder, 0

    def press(self, node):
        x, y = (node["box"][0] + node["box"][2]) // 2, (node["box"][1] + node["box"][3]) // 2
        self.recorder.touch(x, y)
        shell(f"input tap {x} {y}")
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
        shell("input text " + shlex.quote(text.replace(" ", "%s")))
        time.sleep(0.8)
        if not find(text):
            raise Stop(f"yazılan metin ekranda yok: {text}")

    def hide_keyboard(self):
        # Klavye açıkken geri tuşu sayfayı değil klavyeyi kapatır; kapalıyken basılmaz.
        for _ in range(3):
            if not keyboard_open():
                return
            shell("input keyevent 4")
            time.sleep(0.9)
        raise Stop("klavye kapanmadı")

    def scroll(self, distance):
        """Artı değer aşağıdaki içeriği getirir. Klavye açıkken kaydırma harf yazar."""
        self.hide_keyboard()
        start = 1700 if distance > 0 else 900
        shell(f"input swipe 540 {start} 540 {start - distance} 900")
        time.sleep(0.8)

    def back(self):
        self.hide_keyboard()
        self.recorder.leave()
        shell("input keyevent 4")
        time.sleep(0.8)

    def link(self, path):
        shell(f"am start -n {PACKAGE}/.MainActivity -a android.intent.action.VIEW -d https://itops.local{path}")
        time.sleep(1.0)

    def absent(self, *texts):
        screen = nodes()
        for text in texts:
            if find(text, screen):
                raise Stop(f'ekranda olmamalıydı: "{text}"')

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


ACTIONS = ("tap", "type", "hide_keyboard", "scroll", "back", "link", "absent", "wait", "submit_empty",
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
                    time.sleep(LEAD)
                    for name, *args in step.get("do", []):
                        getattr(actor, name)(*args)
                    if step.get("expect"):
                        wait_for(step["expect"])
                    time.sleep(step.get("hold", HOLD))
            except Stop as stop:
                raise Stop(f"aşama {stage['no']}, adım {actor.step + 1}: {stop}") from None
            finally:
                recorder.stop()
            print(f"aşama {stage['no']} ({stage['name']}): {time.time() - began:.0f} sn")
    finally:
        stopped.set()
        online()


# ---------------------------------------------------------------- kurgu

W, H = 1920, 1080
BAND = 148
PHONE_H = H - BAND - 12
PHONE_W = PHONE_H * 1080 // 2400 // 2 * 2
PHONE_X = (W - PHONE_W) // 2
INK, PAPER, MUTED, BRAND, ACCENT = "#1B1B2F", "#F3F4FA", "#5C6079", "#283593", "#FFB300"
ENCODE = ["-c:v", "libx264", "-preset", "veryfast", "-crf", "20", "-pix_fmt", "yuv420p", "-r", "30",
          "-video_track_timescale", "15360", "-an"]


def font(size, weight="Regular"):
    from PIL import ImageFont

    return ImageFont.truetype(str(REPO / f"assets/fonts/Inter-{weight}.ttf"), size)


def wrap(draw, text, face, width):
    lines, line = [], ""
    for word in text.split():
        trial = f"{line} {word}".strip()
        if draw.textlength(trial, font=face) > width and line:
            lines.append(line)
            line = word
        else:
            line = trial
    return lines + [line]


def frame_image(plan, stage, step, path):
    """Uygulamanın arkasındaki kare: bant, aşama listesi, gereksinimler."""
    from PIL import Image, ImageDraw

    image = Image.new("RGB", (W, H), PAPER)
    draw = ImageDraw.Draw(image)
    draw.rectangle([0, 0, W, BAND - 10], fill=BRAND)
    head = f"Video {plan['number']} · {plan['role']} ({plan['person']}) · Aşama {stage['no']}/{len(plan['stages'])}: {stage['name']}"
    draw.text((40, 18), head, font=font(34, "Bold"), fill="white")
    size = 31
    while draw.textlength(step["band"], font=font(size)) > W - 80:
        size -= 1
    if size < 26:
        raise Stop(f"bant sığmıyor: {step['band']}")
    draw.text((40, 76), step["band"], font=font(size), fill="white")
    draw.rectangle([0, BAND - 10, W, BAND - 2], fill="#C5CAE9")
    y = BAND + 50
    draw.text((70, y), "Aşamalar", font=font(30, "Bold"), fill=INK)
    for item in plan["stages"]:
        y += 62
        if item is stage:
            draw.rounded_rectangle([56, y - 10, PHONE_X - 70, y + 46], 14, fill="#DDE1F7")
        done = item["no"] < stage["no"]
        color = BRAND if item is stage else MUTED if done else INK
        draw.text((76, y), f"{item['no']}. {item['name']}" + ("  ✓" if done else ""),
                  font=font(28, "SemiBold" if item is stage else "Regular"), fill=color)
    x, y = PHONE_X + PHONE_W + 70, BAND + 50
    draw.text((x, y), "Gösterilen gereksinimler", font=font(30, "Bold"), fill=INK)
    for reference in stage["refs"]:
        y += 54 if y == BAND + 50 else 10
        for line in wrap(draw, reference, font(24), W - x - 50):
            draw.text((x, y), line, font=font(24), fill=MUTED)
            y += 34
    if step.get("zoom"):
        title = ZOOM_BOTTOM - zoom_size(step)[1] - 44
        if y > title:
            raise Stop(f"yakın görünüm gereksinim listesine biniyor: {step['band']}")
        draw.text((x, title), "Yakından", font=font(26, "SemiBold"), fill=BRAND)
    image.save(path)


ZOOM_W = 660
ZOOM_BOTTOM = H - 40


ZOOM_MAX = 470  # üstündeki gereksinim listesine binmesin; uzun bölge genişliğiyle birlikte küçülür


def zoom_size(step):
    top, bottom = step["zoom"]
    scale = min(ZOOM_W / 1080, ZOOM_MAX / (bottom - top))
    return int(1080 * scale) // 2 * 2, int((bottom - top) * scale) // 2 * 2


def card_image(title, subtitle, columns, path):
    from PIL import Image, ImageDraw

    image = Image.new("RGB", (W, H), BRAND)
    draw = ImageDraw.Draw(image)
    draw.text((120, 110), title, font=font(60, "Bold"), fill="white")
    draw.text((120, 200), subtitle, font=font(34), fill="#DDE1F7")
    draw.rectangle([120, 270, 320, 276], fill=ACCENT)
    width = (W - 240) // len(columns)
    for index, (heading, lines) in enumerate(columns):
        x, y = 120 + index * width, 330
        draw.text((x, y), heading, font=font(36, "SemiBold"), fill="white")
        y += 70
        for item in lines:
            for number, line in enumerate(wrap(draw, item, font(30), width - 90)):
                if not number:
                    draw.ellipse([x + 2, y + 14, x + 12, y + 24], fill=ACCENT)
                draw.text((x + 30, y), line, font=font(30), fill="white")
                y += 42
            y += 14
        if y > H - 30:
            raise Stop("kart sığmıyor")
    image.save(path)


def ring_image(path):
    from PIL import Image, ImageDraw

    image = Image.new("RGBA", (264, 264), (0, 0, 0, 0))
    ImageDraw.Draw(image).ellipse([12, 12, 252, 252], outline=(255, 145, 0, 255), width=26, fill=(255, 179, 0, 90))
    image.resize((66, 66), Image.LANCZOS).save(path)


def ffmpeg(*args):
    result = subprocess.run(["ffmpeg", "-y", "-v", "error", *map(str, args)], capture_output=True, text=True)
    if result.returncode:
        raise Stop(result.stderr[-1500:])


def build(plan):
    from PIL import Image

    work = OUT / plan["id"] / "kurgu"
    shutil.rmtree(work, ignore_errors=True)
    work.mkdir(parents=True)
    parts = [json.loads(p.read_text(encoding="utf-8")) for p in sorted((OUT / plan["id"] / "parcalar").glob("*.json"))]
    stages = {s["no"]: s for s in plan["stages"]}
    if sorted({p["stage"] for p in parts}) != sorted(stages):
        raise Stop("bütün aşamalar çekilmemiş")
    intro, outro = 6.0, 8.0
    total = intro + outro + sum(p["duration"] for p in parts)
    scale = PHONE_H / 2400
    ring_image(work / "ring.png")
    Image.new("RGB", (W, 8), ACCENT).save(work / "bar.png")

    names = [f"{s['no']}. {s['name']}" for s in plan["stages"]]
    half = (len(names) + 1) // 2
    card_image(f"ITOps Mobile · Video {plan['number']} · {plan['role']} rolü", f"Hesap: {plan['full_name']} · {plan['account']}",
               [("Bu videoda", names[:half]), ("", names[half:])], work / "intro.png")
    card_image(f"Özet · {plan['role']} rolü", "Yetkiler hem uygulamada hem sunucuda denetlenir.",
               [("Gösterilen", plan["shown"]), ("Bu role kapalı veya gösterilmeyen", plan["hidden"])], work / "outro.png")

    def card(name, seconds):
        ffmpeg("-loop", 1, "-t", seconds, "-i", work / f"{name}.png", *ENCODE, work / f"{name}.mp4")

    card("intro", intro)
    card("outro", outro)
    clock, clips, timeline = intro, ["intro.mp4"], []
    for part in parts:
        stage, length = stages[part["stage"]], part["duration"]
        steps = part["steps"]
        if part["stage"] not in [t["no"] for t in timeline]:
            timeline.append({"no": part["stage"], "name": stage["name"], "start": clock, "frame": 0})
        listing, filters = [], []
        for index, mark in enumerate(steps):
            image = work / f"{part['name']}-{index}.png"
            frame_image(plan, stage, stage["steps"][mark["step"]], image)
            mark["end"] = steps[index + 1]["t"] if index + 1 < len(steps) else length
            listing += [f"file '{image}'", f"duration {mark['end'] - mark['t']:.3f}"]
        listing.append(listing[-2])
        (work / f"{part['name']}.txt").write_text("\n".join(listing))
        filters.append(f"[1:v]setpts=PTS-STARTPTS,fps=30,tpad=stop_mode=clone:stop_duration={length + part['offset']:.2f},trim=start={part['offset']}:duration={length:.2f},setpts=PTS-STARTPTS[app0]")
        app = "app0"
        # Kişisel bilgi, sayfa açılırken (ilk dokunuş) kapatılır ve sayfadan çıkılana kadar kapalı kalır. Yakın
        # görünüm de kapatılmış görüntüden alınır.
        for n, mark in enumerate(steps):
            box = stage["steps"][mark["step"]].get("mask")
            if not box:
                continue
            opened = next((t["t"] for t in part["taps"] if t["t"] >= mark["t"]), mark["t"])
            closed = next((t + 0.5 for t in part["backs"] if t >= opened), length)
            x1, y1, x2, y2 = box
            filters.append(f"[{app}]drawbox={x1}:{y1}:{x2 - x1}:{y2 - y1}:color=0xC5CAE9:t=fill:"
                           f"enable='between(t,{opened:.2f},{closed:.2f})'[mask{n}]")
            app = f"mask{n}"
        zooms = [(m, stage["steps"][m["step"]]) for m in steps if stage["steps"][m["step"]].get("zoom")]
        copies = "".join(f"[z{n}]" for n in range(len(zooms)))
        filters.append(f"[{app}]split={len(zooms) + 1}[main]{copies}" if zooms else f"[{app}]null[main]")
        filters.append("[0:v]fps=30,format=yuv420p[back]")
        filters.append(f"[main]scale={PHONE_W}:{PHONE_H}:flags=lanczos[phone];[back][phone]overlay={PHONE_X}:{BAND + 4}:shortest=0[v0]")
        last = "v0"
        for n, (mark, step) in enumerate(zooms):
            top, bottom = step["zoom"]
            width, height = zoom_size(step)
            filters.append(f"[z{n}]crop=1080:{bottom - top}:0:{top},scale={width}:{height}:flags=lanczos[zz{n}];"
                           f"[{last}][zz{n}]overlay={PHONE_X + PHONE_W + 70}:{ZOOM_BOTTOM - height}:enable='between(t,{mark['t']},{mark['end']})'[zo{n}]")
            last = f"zo{n}"
        for n, tap in enumerate(part["taps"]):
            x, y = PHONE_X + tap["x"] * scale - 33, BAND + 4 + tap["y"] * scale - 33
            filters.append(f"[{last}][2:v]overlay={x:.0f}:{y:.0f}:enable='between(t,{max(0, tap['t'] - 0.6):.2f},{tap['t'] + 0.05:.2f})'[t{n}]")
            last = f"t{n}"
        filters.append(f"[{last}][3:v]overlay=x='-{W}+{W}*({clock:.2f}+t)/{total:.2f}':y={BAND - 10}:eval=frame[out]")
        ffmpeg("-f", "concat", "-safe", 0, "-i", work / f"{part['name']}.txt",
               "-i", OUT / plan["id"] / "parcalar" / f"{part['name']}.mp4", "-i", work / "ring.png", "-i", work / "bar.png",
               "-filter_complex", ";".join(filters), "-map", "[out]", "-t", f"{length:.2f}", *ENCODE, work / f"{part['name']}.mp4")
        clips.append(f"{part['name']}.mp4")
        # Denetim karesi: ortadaki adımın sonu; bant ile ekran orada aynı şeyi anlatır.
        timeline[-1]["frame"] = clock + steps[len(steps) // 2]["end"] - 0.5
        clock += length
        print("kurgu", part["name"], f"{length:.0f} sn")
    clips.append("outro.mp4")
    (work / "hepsi.txt").write_text("\n".join(f"file '{work / c}'" for c in clips))
    target = OUT / plan["file"]
    ffmpeg("-f", "concat", "-safe", 0, "-i", work / "hepsi.txt", "-c", "copy", "-movflags", "+faststart", target)
    (OUT / plan["id"] / "zaman.json").write_text(json.dumps(timeline, ensure_ascii=False, indent=1), encoding="utf-8")
    print(target)


def check(plan):
    target = OUT / plan["file"]
    probe = json.loads(subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "stream=codec_type,codec_name,width,height,r_frame_rate:format=duration,size", "-of", "json", target],
        capture_output=True, text=True).stdout)
    print(json.dumps(probe, ensure_ascii=False))
    frames = OUT / f"{plan['id']}-kareler"
    frames.mkdir(exist_ok=True)
    for old in frames.glob("*.png"):
        old.unlink()
    timeline = json.loads((OUT / plan["id"] / "zaman.json").read_text(encoding="utf-8"))
    duration = float(probe["format"]["duration"])
    for stage in timeline:
        at = int(stage["start"])
        print(f"{at // 60:02d}:{at % 60:02d}  {stage['no']}. {stage['name']}")
        ffmpeg("-ss", f"{stage['frame']:.2f}", "-i", target, "-frames:v", 1, frames / f"asama-{stage['no']}.png")
    ffmpeg("-ss", 3, "-i", target, "-frames:v", 1, frames / "acilis.png")
    ffmpeg("-ss", duration - 4, "-i", target, "-frames:v", 1, frames / "kapanis.png")
    print("kareler:", frames)


def main(args):
    if len(args) < 2 or args[0] not in ("prepare", "shoot", "build", "check"):
        print(__doc__)
        return 2
    try:
        plan = load(args[1])
        if args[0] == "shoot":
            shoot(plan, [int(n) for n in args[2:]])
        else:
            {"prepare": prepare, "build": build, "check": check}[args[0]](plan)
    except Stop as stop:
        print("DUR:", stop)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
