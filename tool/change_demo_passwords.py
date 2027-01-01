"""Örnek hesapların parolasını tek veritabanı işleminde değiştirir (docs/prompts/release/final-release.md, Parça 10).

  list              Hesapları sayar; hiçbir şey yazmaz.
  dry-run           Bütün işlemi yapar ve geri alır (ROLLBACK).
  apply             Yedekler, değiştirir, doğrular.
  finish            ~/.itops-env: DEMO_PASSWORD yeni değeri alır, NEW_DEMO_PASSWORD silinir.
  restore <dosya>   Yedekteki eski özetleri geri yükler.

Kullanım: source ~/.itops-env && python3 tool/change_demo_passwords.py <komut>

Parola yalnızca ortam değişkeninden okunur; ekrana, komut satırına ve dosyaya yazılmaz. Özetler yalnızca yedek
dosyasındadır: ~/.itops-keys/, yalnızca sahibi okur. Hesaplar e-postayla değil numarayla seçilir.
"""

import datetime
import glob
import json
import os
import pathlib
import random
import re
import subprocess
import sys
import tempfile
import urllib.error
import urllib.parse
import urllib.request

HERE = pathlib.Path(__file__).resolve().parent
KEYS = pathlib.Path.home() / ".itops-keys"
ENV_FILE = pathlib.Path.home() / ".itops-env"
CLOUD = "https://mobil-itops-manager.onrender.com"
# Hocanın kayıt denemesiyle açılacak hesaplar bu listede yoktur; parolalarını başvuran seçer.
IDS = [*range(1, 10), *range(60, 112)]
ROLES = {
    "ahmet.yilmaz@itops.local": "ADMIN",
    "deniz.kurt@itops.local": "IT_STAFF",
    "kerem.erdogan@itops.local": "EMPLOYEE",
}
NOTE = "Örnek hesapların parolası teslim öncesi toplu değiştirildi: {} hesap"
HASH = re.compile(r"\$2[aby]\$[0-9]{2}\$[./A-Za-z0-9]{53}")


class Stop(Exception):
    """Beklenmeyen durum."""


# ------------------------------------------------------------------ veritabanı


def database():
    """Bağlantı bilgisi komut satırında görünmesin diye ortam değişkenleriyle verilir."""
    url = urllib.parse.urlsplit(os.environ["NEON_URL"])
    env = {k: v for k, v in os.environ.items() if k not in ("DEMO_PASSWORD", "NEW_DEMO_PASSWORD", "NEON_URL")}
    env |= {
        "PGHOST": url.hostname,
        "PGPORT": str(url.port or 5432),
        "PGUSER": urllib.parse.unquote(url.username),
        "PGPASSWORD": urllib.parse.unquote(url.password or ""),
        "PGDATABASE": url.path.lstrip("/"),
        "PGSSLMODE": urllib.parse.parse_qs(url.query).get("sslmode", ["prefer"])[0],
    }
    return env


def sql(script):
    done = subprocess.run(
        ["psql", "-X", "-q", "-A", "-t", "-v", "ON_ERROR_STOP=1"],
        input=script, env=database(), capture_output=True, text=True,
    )
    if done.returncode != 0:
        raise Stop("veritabanı: " + HASH.sub("<özet>", done.stderr.strip()))
    return done.stdout.strip()


def accounts():
    rows = sql(
        "SELECT coalesce(json_agg(r ORDER BY r.user_id), '[]') FROM (SELECT u.user_id, e.email, u.role, u.account_status,"
        " u.password_hash, u.must_change_password, u.failed_login_attempts, u.locked_until"
        " FROM users u JOIN employees e USING (employee_id)) r;"
    )
    return json.loads(rows)


def selected(rows, ids):
    """Listedeki hesapların hepsi bulunmalıdır; listede olmayan hesaba dokunulmaz."""
    found = [r for r in rows if r["user_id"] in set(ids)]
    if len(found) != len(ids):
        raise Stop(f"beklenen {len(ids)} hesap, bulunan {len(found)}")
    return found


def count_by(rows, *keys):
    totals = {}
    for row in rows:
        name = " / ".join(row[k] for k in keys)
        totals[name] = totals.get(name, 0) + 1
    return dict(sorted(totals.items()))


def transaction(pairs, note, commit):
    """[pairs]: (numara, şimdiki özet, yeni özet). Arada değişen bir hesap varsa işlem tümüyle geri alınır."""
    for number, old, new in pairs:
        if not isinstance(number, int) or not HASH.fullmatch(old) or not HASH.fullmatch(new):
            raise Stop("geçersiz satır")
    values = ",\n".join(f"({n}, '{old}', '{new}')" for n, old, new in pairs)
    text = json.dumps({"note": note}, ensure_ascii=False).replace("'", "''")
    sql(f"""
BEGIN;
SET LOCAL lock_timeout = '10s';
CREATE TEMP TABLE change (user_id int PRIMARY KEY, old_hash text, new_hash text) ON COMMIT DROP;
INSERT INTO change VALUES
{values};
DO $$
DECLARE changed int;
BEGIN
    UPDATE users u SET password_hash = c.new_hash, failed_login_attempts = 0, locked_until = NULL
      FROM change c WHERE u.user_id = c.user_id AND u.password_hash = c.old_hash;
    GET DIAGNOSTICS changed = ROW_COUNT;
    IF changed <> {len(pairs)} THEN
        RAISE EXCEPTION 'Beklenen {len(pairs)} hesap, değişen %', changed;
    END IF;
END $$;
INSERT INTO audit_logs (actor_user_id, action, entity_type, new_values) VALUES (NULL, 'PASSWORD_RESET', 'users', '{text}');
{'COMMIT' if commit else 'ROLLBACK'};
""")


# ------------------------------------------------------------------ özet, yedek, API


def hashes(password, count):
    repo = str(pathlib.Path.home() / ".m2/repository/org/springframework")
    crypto = sorted(glob.glob(repo + "/security/spring-security-crypto/6.5.*/spring-security-crypto-6.5.?.jar"))
    logging = sorted(glob.glob(repo + "/spring-jcl/6.2.*/spring-jcl-6.2.??.jar"))
    if not crypto or not logging:
        raise Stop("Spring Security kütüphanesi yok: backend klasöründe mvn compile çalıştırın")
    env = {k: v for k, v in os.environ.items() if k in ("PATH", "HOME", "JAVA_HOME")}
    done = subprocess.run(
        ["java", "-cp", crypto[-1] + ":" + logging[-1], str(HERE / "BcryptBatch.java"), str(count)],
        input=password.encode(), env=env, capture_output=True,
    )
    result = done.stdout.decode().split()
    if done.returncode != 0 or len(set(result)) != count or not all(re.match(r"\$2a\$10\$", h) for h in result):
        raise Stop("özetler üretilemedi")
    return result


def backup(rows):
    KEYS.mkdir(mode=0o700, exist_ok=True)
    path = KEYS / f"parola-yedek-{datetime.datetime.now():%Y%m%d-%H%M%S}.json"
    with os.fdopen(os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w") as file:
        json.dump(rows, file, ensure_ascii=False, indent=1)
        file.flush()
        os.fsync(file.fileno())
    if json.loads(path.read_text()) != rows:
        raise Stop("yedek okunamadı")
    return path


def call(server, method, path, body=None, token=None):
    headers = {"Content-Type": "application/json"} | ({"Authorization": "Bearer " + token} if token else {})
    data = None if body is None else json.dumps(body).encode()
    request = urllib.request.Request(server + "/api" + path, data, headers, method=method)
    try:
        with urllib.request.urlopen(request, timeout=150) as response:
            return response.status, json.loads(response.read() or b"null")
    except urllib.error.HTTPError as error:
        return error.code, None


def login(server, email, password):
    status, body = call(server, "POST", "/v1/auth/login", {"email": email, "password": password})
    return status, body and body["accessToken"]


def me(server, token):
    return call(server, "GET", "/v1/auth/me", token=token)


# ------------------------------------------------------------------ komutlar


def passwords():
    old, new = os.environ.get("DEMO_PASSWORD"), os.environ.get("NEW_DEMO_PASSWORD")
    if not old or not new:
        raise Stop("DEMO_PASSWORD ve NEW_DEMO_PASSWORD gerekir (zsh tool/new_demo_password.sh)")
    if old == new or len(new) < 12 or len(new.encode()) > 72:
        raise Stop("yeni parola kurallara uymuyor")
    return old, new


def show(rows, ids):
    chosen = selected(rows, ids)
    print(f"Seçilen: {len(chosen)} hesap, numaralar {ids}")
    print("Rol:", count_by(chosen, "role"))
    print("Durum:", count_by(chosen, "role", "account_status"))
    print("Listede olmayan hesap:", len(rows) - len(chosen))
    return chosen


def apply(server, ids):
    old, new = passwords()
    if call(server, "GET", "/health")[0] != 200:
        raise Stop("sunucu hazır değil")
    chosen = show(accounts(), ids)
    tokens = {}
    for email in ROLES:
        status, token = login(server, email, old)
        if status != 200 or me(server, token)[0] != 200:
            raise Stop(f"{email} eski parolayla giremedi ({status}); hiçbir şey değişmedi")
        tokens[email] = token
    print("Eski token: 3 alındı, üçü de 200")

    before = accounts()  # girişlerden sonraki son durum
    chosen = selected(before, ids)
    path = backup(chosen)
    print("Yedek:", path)
    fresh = dict(zip(ids, hashes(new, len(ids))))
    transaction([(r["user_id"], r["password_hash"], fresh[r["user_id"]]) for r in chosen], NOTE.format(len(ids)), True)
    print(f"DEĞİŞTİ: {len(ids)} hesap, tek işlem")
    verify(server, before, fresh, tokens, old, new)


def verify(server, before, fresh, tokens, old, new):
    failures = []

    def expect(what, actual, expected):
        print(f"  {'✓' if actual == expected else '✗'} {what}: {actual}")
        if actual != expected:
            failures.append(what)

    print("Doğrulama:")
    for email, role in ROLES.items():
        expect(f"{role} eski token", me(server, tokens[email])[0], 401)
        # Eski parola önce ve bir kez denenir; ardından gelen başarılı giriş sayacı sıfırlar.
        expect(f"{role} eski parola", login(server, email, old)[0], 401)
        status, token = login(server, email, new)
        expect(f"{role} yeni parola", status, 200)
        expect(f"{role} dönen rol", (me(server, token)[1] or {}).get("role"), role)
    active = [r for r in before if r["user_id"] in fresh and r["account_status"] == "ACTIVE" and r["email"] not in ROLES]
    for row in random.sample(active, 5):
        status, token = login(server, row["email"], new)
        role = (me(server, token)[1] or {}).get("role")
        expect(f"rastgele hesap #{row['user_id']}", (status, role), (200, row["role"]))

    after = accounts()
    chosen = selected(after, list(fresh))
    kept = ("user_id", "email", "role", "account_status", "must_change_password")
    others = lambda rows: [r for r in rows if r["user_id"] not in fresh]
    expect("özeti yenilenen hesap", sum(r["password_hash"] == fresh[r["user_id"]] for r in chosen), len(fresh))
    expect("rol, durum ve zorunlu değişim bayrağı aynı",
           [{k: r[k] for k in kept} for r in after] == [{k: r[k] for k in kept} for r in before], True)
    expect("listede olmayan hesaplar aynı", others(after) == others(before), True)
    expect("sayacı dolu veya kilitli hesap",
           sum(bool(r["failed_login_attempts"] or r["locked_until"]) for r in chosen), 0)
    row = sql("SELECT count(*) FROM audit_logs WHERE action = 'PASSWORD_RESET' AND actor_user_id IS NULL;")
    expect("denetim kaydında Sistem satırı", int(row) >= 1, True)
    if failures:
        raise Stop("doğrulanamadı: " + ", ".join(failures) + ". Geri dönüş: restore <yedek dosyası>")
    print("TAMAM")


def restore(file):
    saved = {r["user_id"]: r["password_hash"] for r in json.loads(pathlib.Path(file).read_text())}
    chosen = selected(accounts(), list(saved))
    transaction([(r["user_id"], r["password_hash"], saved[r["user_id"]]) for r in chosen],
                f"Parola değişimi geri alındı: {len(saved)} hesap", True)
    print(f"GERİ YÜKLENDİ: {len(saved)} hesap. ~/.itops-env içindeki DEMO_PASSWORD'u eski parolaya siz çevirin.")


def finished(text):
    """Ortam dosyasının yeni hali: NEW_DEMO_PASSWORD'un değeri DEMO_PASSWORD'a geçer."""
    lines = text.splitlines()
    value = [l.split("=", 1)[1] for l in lines if l.startswith("export NEW_DEMO_PASSWORD=")]
    if len(value) != 1 or sum(l.startswith("export DEMO_PASSWORD=") for l in lines) != 1:
        raise Stop("ortam dosyası beklenen gibi değil")
    kept = [l for l in lines if not l.startswith("export NEW_DEMO_PASSWORD=")]
    return "\n".join("export DEMO_PASSWORD=" + value[0] if l.startswith("export DEMO_PASSWORD=") else l for l in kept) + "\n"


def finish():
    text = finished(ENV_FILE.read_text())
    handle, name = tempfile.mkstemp(prefix=".itops-env.", dir=ENV_FILE.parent)  # 600 ile açılır
    with os.fdopen(handle, "w") as file:
        file.write(text)
    os.replace(name, ENV_FILE)
    print("~/.itops-env güncellendi")


def main(args):
    # Prova: yerel sunucu ve geçici veritabanı; oradaki bütün hesaplar seçilir.
    server = os.environ.get("ITOPS_REHEARSAL_SERVER", CLOUD)
    command = args[0] if args else ""
    if server != CLOUD and urllib.parse.urlsplit(os.environ["NEON_URL"]).hostname != "localhost":
        raise Stop("prova yalnızca yerel veritabanıyla yapılır")
    ids = IDS if server == CLOUD else [r["user_id"] for r in accounts()]
    if command == "list":
        show(accounts(), ids)
    elif command == "dry-run":
        chosen = show(accounts(), ids)
        fresh = hashes("prova-icin-rastgele-" + os.urandom(8).hex(), len(ids))
        transaction([(r["user_id"], r["password_hash"], h) for r, h in zip(chosen, fresh)], NOTE.format(len(ids)), False)
        if selected(accounts(), ids) != chosen:
            raise Stop("geri alma sonrası fark var")
        print("PROVA TAMAM: işlem çalıştı ve geri alındı, kayıtlar aynı")
    elif command == "apply":
        apply(server, ids)
    elif command == "finish":
        finish()
    elif command == "restore" and len(args) == 2:
        restore(args[1])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    try:
        main(sys.argv[1:])
    except Stop as stop:
        print("DUR:", stop)
        sys.exit(2)
