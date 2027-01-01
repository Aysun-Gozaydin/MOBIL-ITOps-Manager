"""Gösterim: aynı istek yöneticiden kabul edilir, çalışandan backend tarafından reddedilir (docs/gosterim-gunu.md).

  source ~/.itops-env && python3 tool/show_forbidden.py

Kayıt oluşturmaz: okuma istekleri iki hesapla, tek ekleme isteği yalnızca çalışanla ve boş gövdeyle gönderilir.
Yalnızca giriş kayıtları eklenir. Parola ve token yazılmaz.
"""

import os
import sys

import change_demo_passwords as api

READS = [
    ("/v1/users", "Kullanıcı listesi"),
    ("/v1/reports/costs", "Maliyet raporu"),
    ("/v1/audit-logs", "Denetim kaydı"),
]
ADMIN, EMPLOYEE = "ahmet.yilmaz@itops.local", "kerem.erdogan@itops.local"


def main():
    password = os.environ.get("DEMO_PASSWORD")
    if not password:
        sys.exit("DEMO_PASSWORD yok: source ~/.itops-env")
    tokens = {}
    for email in (ADMIN, EMPLOYEE):
        status, tokens[email] = api.login(api.CLOUD, email, password)
        if status != 200:
            sys.exit(f"{email} giremedi ({status}); yeniden denemeyin")
    ok = True
    print(f"{'İstek':<34}{'Yönetici':<12}Çalışan")
    for path, name in READS:
        admin = api.call(api.CLOUD, "GET", path, token=tokens[ADMIN])[0]
        employee = api.call(api.CLOUD, "GET", path, token=tokens[EMPLOYEE])[0]
        ok &= (admin, employee) == (200, 403)
        print(f"{'Oku: ' + name:<34}{admin:<12}{employee}")
    employee = api.call(api.CLOUD, "POST", "/v1/departments", {}, tokens[EMPLOYEE])[0]
    ok &= employee == 403
    print(f"{'Ekle: Departman':<34}{'-':<12}{employee}")
    print("200: kabul edildi · 403: backend reddetti")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
