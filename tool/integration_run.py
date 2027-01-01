"""Uçtan uca testleri güvenle çalıştırır: önce durumu denetler, testi başlatır, sonra sonucu denetler.

  roles    Üç rolün akışı. Yalnızca LT-0136'nın (bulutta 285 numara) durumu değişir ve geri döner.
  readonly Aynı üç rol, yalnızca okuma: uygulamadan hiçbir yazma isteği çıkamaz.
  ac15     Örnek senaryo, bir kez. En fazla 1 talep ve 1 bakım kalır.
  recover  Test çalıştırmaz; yarıda kalan denemenin kayıtlarını kapatır.

  local      Mac'te, yerel sunucuyla: http://localhost:8099 (emülatör gerekmez)
  rehearsal  Emülatörde, aynı yerel sunucuyla
  cloud      Emülatörde, buluttaki sunucuyla

Bulutta kayıtlar adla değil numarayla seçilir; numara ile etiket birlikte tutmazsa test başlamaz.

Çıkış kodu: 0 başarılı, 1 test başarısız, 2 DUR (durum beklenenden farklı).
"""

import http.server
import json
import pathlib
import signal
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request

PORT = 8765
PACKAGE = "com.itops.itops_mobile"
SERVERS = {
    "local": "http://localhost:8099",
    "rehearsal": "http://localhost:8099",
    "cloud": "https://mobil-itops-manager.onrender.com",
}
ADMIN = "ahmet.yilmaz@itops.local"
STAFF = "deniz.kurt@itops.local"
EMPLOYEE = "kerem.erdogan@itops.local"
# Buluttaki kayıtlar: numara ve beklenen etiket. Yerel kopyada numaralar farklıdır, etiketle aranır.
ROLES_TAG = "LT-0136"
CLOUD_ROLES_ASSET = 285
CLOUD_AC15_ASSET, CLOUD_AC15_TAG = 275, "LT-0126"
# AC-15 bulutta 2026-12-29'da bir kez çalıştı ve bu talebi bıraktı; ikinci kez çalışmaz.
CLOUD_AC15_TICKET = 311
# integration_test/support/write_rules.dart ile aynı.
TITLE = "Bilgisayar açılmıyor"
DESCRIPTION = "Güç tuşuna basınca tepki vermiyor."
# Süren çalıştırmanın başlangıcı; betik ölürse `recover` buradan okur. Parola içermez.
RUN_FILE = pathlib.Path.home() / ".itops-integration-run.json"
CLOSED_MAINTENANCE = ("COMPLETED", "CANCELLED")


class Stop(Exception):
    """Durum beklenenden farklı: hiçbir şey yapılmadan durulur."""


class Api:
    """Betiğin kendi istekleri. Yazma yalnızca `recover_*` içinden, [allowed]'a eklenen kayda yapılır."""

    def __init__(self, server, email, password):
        self.server = server
        self.allowed = set()
        # Yanlış parola yeniden denenmez: üst üste hata hesabı kilitler.
        body = {"email": email, "password": password}
        self.token = None
        try:
            self.token = self._send("POST", "/v1/auth/login", body)["accessToken"]
        except Stop as stop:
            raise Stop(f"{email} giremedi, yeniden denenmez ({stop})") from None

    def _send(self, method, path, body=None):
        headers = {"Content-Type": "application/json"}
        if self.token:
            headers["Authorization"] = "Bearer " + self.token
        data = None if body is None else json.dumps(body).encode()
        request = urllib.request.Request(self.server + "/api" + path, data, headers, method=method)
        try:
            with urllib.request.urlopen(request, timeout=60) as response:
                return json.loads(response.read() or b"null")
        except urllib.error.HTTPError as e:
            raise Stop(f"{method} {path}: {e.code}") from None

    def get(self, path):
        return self._send("GET", path)

    def change_status(self, path, body):
        if path not in self.allowed:
            raise Stop("Betiğin yazmasına izin verilmeyen yol: " + path)
        return self._send("PATCH", path, body)

    def pages(self, path):
        items, page = [], 0
        while True:
            result = self.get(f"{path}{'&' if '?' in path else '?'}page={page}&size=100")
            items += result["content"]
            page += 1
            if page >= result["totalPages"]:
                return items


def wake(server):
    print("Sunucu bekleniyor:", server)
    for _ in range(5):
        try:
            with urllib.request.urlopen(server + "/api/health", timeout=60) as response:
                if json.load(response)["status"] == "UP":
                    return
        except (OSError, ValueError):
            time.sleep(5)
    raise Stop("Sunucu açılmadı")


def counts(admin):
    total = lambda path: admin.get(path + "?page=0&size=1")["totalElements"]
    return {
        "talep": total("/v1/tickets"),
        "bakım": total("/v1/maintenance"),
        "zimmet": total("/v1/assignments"),
        "cihaz": total("/v1/assets"),
        "kullanıcı": len(admin.get("/v1/users")),
        "kategori": len(admin.get("/v1/asset-categories")),
        "departman": len(admin.get("/v1/departments")),
    }


def roles_asset(admin, target):
    """Bulutta numarayla bulunur ve etiketi de tutmalıdır; yerelde etiketle aranır."""
    if target == "cloud":
        asset = admin.get(f"/v1/assets/{CLOUD_ROLES_ASSET}")
        if asset["assetTag"] != ROLES_TAG:
            raise Stop(f"{CLOUD_ROLES_ASSET} numaralı cihazın etiketi {ROLES_TAG} değil: {asset['assetTag']}")
        return asset
    found = [a for a in admin.pages("/v1/assets?q=" + ROLES_TAG) if a["assetTag"] == ROLES_TAG]
    if len(found) != 1:
        raise Stop(ROLES_TAG + " bulunamadı")
    return found[0]


def snapshot(admin, asset_id):
    """Cihazın deneme sonunda aynı kalması gereken hali."""
    asset = admin.get(f"/v1/assets/{asset_id}")
    return {k: asset[k] for k in ("assetTag", "status", "physicalCondition", "holderName", "activeAssignmentId")}


def last_ticket_id(admin):
    return max((t["ticketId"] for t in admin.pages("/v1/tickets")), default=0)


def refuse_second_ac15(admin, target, asset_id):
    """AC-15 yalnızca bir kez yapılır. Bulutta #311 kilittir; okunamasa da başlamaz."""
    if target == "cloud":
        admin.get(f"/v1/tickets/{CLOUD_AC15_TICKET}")
        raise Stop(f"AC-15 bulutta zaten yapıldı (talep #{CLOUD_AC15_TICKET}); yeniden çalıştırılmaz")
    same = [t for t in admin.pages("/v1/tickets") if t["title"] == TITLE and t["assetId"] == asset_id]
    if any(admin.get(f"/v1/tickets/{t['ticketId']}")["description"] == DESCRIPTION for t in same):
        raise Stop("AC-15 talebi zaten var; deneme yalnızca bir kez yapılır (yarıda kaldıysa: recover)")


def remember_run(started):
    RUN_FILE.write_text(json.dumps(started))


def started_run(target):
    """Bu hedefte başlamış son AC-15; yoksa None."""
    if not RUN_FILE.exists():
        return None
    started = json.loads(RUN_FILE.read_text())
    return started if started["target"] == target else None


def scenario_tickets(admin, started):
    """Bu çalıştırmanın açtığı talep: başlangıçtan sonraki numara, aynı cihaz, aynı başlık."""
    return [
        t
        for t in admin.pages("/v1/tickets")
        if t["ticketId"] > started["lastTicketId"] and t["assetId"] == started["assetId"] and t["title"] == TITLE
    ]


def scenario_maintenance(admin, tickets):
    ids = {t["ticketId"] for t in tickets}
    return [m for m in admin.pages("/v1/maintenance") if m["ticketId"] in ids]


def employee_asset(admin, employee, target):
    """Çalışanın açık talebi, açık bakımı ve bekleyen teslim onayı olmayan zimmetli cihazı; bulutta yalnızca 275."""
    busy = {t["assetId"] for t in admin.pages("/v1/tickets") if t["status"] != "CLOSED"}
    busy |= {m["assetId"] for m in admin.pages("/v1/maintenance") if m["status"] not in CLOSED_MAINTENANCE}
    for item in employee.get("/v1/assignments/my"):
        if (
            item["returnedAt"] is None
            and item["acknowledgedAt"]
            and item["assetStatus"] == "ASSIGNED"
            and item["assetId"] not in busy
            and (target != "cloud" or (item["assetId"], item["assetTag"]) == (CLOUD_AC15_ASSET, CLOUD_AC15_TAG))
        ):
            return item["assetId"]
    raise Stop(f"{EMPLOYEE} için uygun cihaz yok")


# ------------------------------------------------------------------ yarıda kalanı kapatma


def recover_roles(admin, staff, target):
    """Cihaz "Arızalı" kaldıysa "Müsait" yapar. Döner: düzeltme yapıldı mı?"""
    asset = roles_asset(admin, target)
    if asset["status"] == "AVAILABLE":
        return False
    if asset["status"] != "FAULTY":
        raise Stop(f"{ROLES_TAG} beklenmeyen durumda: {asset['status']}")
    path = f"/v1/assets/{asset['assetId']}/status"
    staff.allowed = {path}
    staff.change_status(path, {"status": "AVAILABLE"})
    print(f"DÜZELTİLDİ: {ROLES_TAG} yeniden Müsait")
    return True


def recover_ac15(admin, staff, started):
    """Önce bakımı iptal eder (cihaz sahibinde "Zimmetli" olur), sonra talebi kapatır.

    Yalnızca [started] çalıştırmasının açtığı kayıtlara yazar; başlamış çalıştırma yoksa hiçbir şey yapmaz.
    """
    if started is None:
        return False
    fixed = False
    tickets = scenario_tickets(admin, started)
    records = scenario_maintenance(admin, tickets)
    staff.allowed = {f"/v1/maintenance/{m['maintenanceId']}/status" for m in records}
    staff.allowed |= {f"/v1/tickets/{t['ticketId']}/status" for t in tickets}
    for record in records:
        if record["status"] not in CLOSED_MAINTENANCE:
            path = f"/v1/maintenance/{record['maintenanceId']}/status"
            staff.change_status(path, {"status": "CANCELLED"})
            print(f"DÜZELTİLDİ: bakım #{record['maintenanceId']} iptal edildi")
            fixed = True
    for ticket in tickets:
        if ticket["status"] != "CLOSED":
            body = {"status": "CLOSED", "note": "Yarıda kaldı, kapatıldı."}
            staff.change_status(f"/v1/tickets/{ticket['ticketId']}/status", body)
            print(f"DÜZELTİLDİ: talep #{ticket['ticketId']} kapatıldı")
            fixed = True
    return fixed


# ------------------------------------------------------------------ testi çalıştırma


def serve_plan(plan):
    """Planı yalnızca bu bilgisayardan okunur biçimde verir. Kapı doluysa başka deneme sürüyordur."""
    body = json.dumps(plan).encode()

    class Handler(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            found = self.path == "/plan"
            self.send_response(200 if found else 404)
            self.end_headers()
            if found:
                self.wfile.write(body)

        def log_message(self, *args):
            pass

    try:
        server = http.server.HTTPServer(("127.0.0.1", PORT), Handler)
    except OSError:
        raise Stop(f"{PORT} kapısı dolu: başka bir deneme sürüyor olabilir") from None
    threading.Thread(target=server.serve_forever, daemon=True).start()
    return server


def emulator():
    lines = subprocess.run(["adb", "devices"], capture_output=True, text=True, check=True).stdout.splitlines()
    devices = [line.split()[0] for line in lines[1:] if line.endswith("\tdevice")]
    if len(devices) != 1 or not devices[0].startswith("emulator-"):
        raise Stop(f"Tek bir açık emülatör gerekir, bulunan: {devices}")
    return devices[0]


def run_test(command, target, password):
    name = {"roles": "roles", "readonly": "roles", "ac15": "scenario"}[command]
    if target == "local":
        args = ["flutter", "test", "--no-pub", f"tool/local_run/{name}_test.dart"]
        args += ["--dart-define=API_BASE_URL=" + SERVERS["local"], "--timeout=10m"]
        return stream(args, password)
    device = emulator()
    adb = ["adb", "-s", device]
    ports = [PORT] if target == "cloud" else [PORT, 8099]
    for port in ports:
        subprocess.run(adb + ["reverse", f"tcp:{port}", f"tcp:{port}"], check=True, capture_output=True)
    try:
        return stream(
            ["flutter", "drive", "--profile", "-d", device, "--no-pub"]
            + ["--driver=test_driver/integration_test.dart", f"--target=integration_test/{name}_test.dart"]
            + ["--dart-define=API_BASE_URL=" + SERVERS[target]],
            password,
        )
    finally:
        # Test yarıda kaldıysa uygulama yeni istek göndermesin.
        subprocess.run(adb + ["shell", "am", "force-stop", PACKAGE], check=False)
        for port in ports:
            subprocess.run(adb + ["reverse", "--remove", f"tcp:{port}"], check=False, capture_output=True)


def stream(args, password):
    """Testin çıktısını gösterir; parola bir hata metnine girse bile yazılmaz."""
    process = subprocess.Popen(args, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    try:
        for line in process.stdout:
            print(line.replace(password, "***"), end="", flush=True)
        return process.wait()
    finally:
        if process.poll() is None:
            process.terminate()
            process.wait()


# ------------------------------------------------------------------ denetim


def expect(differences, what, actual, expected):
    print(f"  {'✓' if actual == expected else '✗'} {what}: {actual}")
    if actual != expected:
        differences.append(f"{what}: beklenen {expected}, bulunan {actual}")


def main(command, target):
    password = sys.stdin.read()
    if not password:
        raise Stop("DEMO_PASSWORD boş")
    server = SERVERS[target]
    wake(server)
    admin, staff, employee = (Api(server, email, password) for email in (ADMIN, STAFF, EMPLOYEE))

    if command == "recover":
        fixed = [recover_ac15(admin, staff, started_run(target)), recover_roles(admin, staff, target)]
        print("Kapatılan kayıt var" if any(fixed) else "Yarıda kalan kayıt yok")
        return 0

    started = None
    # Önce durum: uygun değilse hiçbir şey yazılmadan durulur.
    if command in ("roles", "readonly"):
        asset_id = roles_asset(admin, target)["assetId"]
        before = snapshot(admin, asset_id)
        if (before["status"], before["physicalCondition"]) != ("AVAILABLE", "GOOD"):
            raise Stop(f"{ROLES_TAG} Müsait ve İyi değil: {before}")
    else:
        asset_id = employee_asset(admin, employee, target)
        refuse_second_ac15(admin, target, asset_id)
        before = snapshot(admin, asset_id)
        started = {"target": target, "assetId": asset_id, "lastTicketId": last_ticket_id(admin)}
        remember_run(started)
    totals = counts(admin)
    print("Başlangıç:", totals, before)

    own = {t["ticketId"] for t in employee.pages("/v1/tickets")}
    plan = {
        "apiBaseUrl": server,
        "scenario": command,
        "password": password,
        "admin": ADMIN,
        "itStaff": STAFF,
        "employee": EMPLOYEE,
        "assetId": asset_id,
        "assetTag": before["assetTag"],
        "foreignTicketId": next(t["ticketId"] for t in admin.pages("/v1/tickets") if t["ticketId"] not in own),
    }
    plan_server = serve_plan(plan)
    result, fixed = 1, False
    try:
        result = run_test(command, target, password)
    finally:
        plan_server.shutdown()
        plan_server.server_close()
        if result != 0:
            # Yolda kalmış son istek sunucuya ulaşmış olabilir.
            time.sleep(5)
        if command == "roles":
            fixed = recover_roles(admin, staff, target)
        elif command == "ac15":
            fixed = recover_ac15(admin, staff, started)

    print("Sonuç denetimi:")
    differences = []
    expected = dict(totals)
    if command == "ac15":
        tickets = scenario_tickets(admin, started)
        records = scenario_maintenance(admin, tickets)
        done = result == 0
        expected["talep"] += 1 if done else len(tickets)
        expected["bakım"] += 1 if done else len(records)
        expect(differences, "en fazla 1 talep ve 1 bakım", len(tickets) <= 1 and len(records) <= 1, True)
        expect(differences, "talepler kapalı", all(t["status"] == "CLOSED" for t in tickets), True)
        expect(differences, "bakımlar kapalı", all(m["status"] in CLOSED_MAINTENANCE for m in records), True)
        print("  Kalıcı:", [f"talep #{t['ticketId']}" for t in tickets], [f"bakım #{m['maintenanceId']}" for m in records])
    expect(differences, "kayıt sayıları", counts(admin), expected)
    expect(differences, "cihaz", snapshot(admin, asset_id), before)
    if differences:
        raise Stop("; ".join(differences))
    if result != 0:
        print("TEST BAŞARISIZ; bulunan durum temiz")
        return 1
    if fixed:
        raise Stop("Test geçti ama açık kayıt bırakmıştı; kapatıldı, nedeni incelenmeli")
    print("TEST GEÇTİ")
    return 0


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in ("roles", "readonly", "ac15", "recover") or sys.argv[2] not in SERVERS:
        sys.exit(__doc__)
    # Dışarıdan kapatılırsa da `finally` çalışsın, açık kayıt kalmasın.
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
    try:
        sys.exit(main(sys.argv[1], sys.argv[2]))
    except Stop as stop:
        print("DUR:", stop)
        sys.exit(2)
