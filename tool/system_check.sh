#!/bin/zsh
# Sistemin durumunu tek komutla gösterir: sunucu, veritabanı, Release, ortam değişkenleri, bu bilgisayar.
#   zsh tool/system_check.sh           yaklaşık 10 saniye; hiçbir şey yazmaz
#   zsh tool/system_check.sh giris     üç hesapla da girer (denetim kaydına üç giriş satırı eklenir)
#   zsh tool/system_check.sh neon      sunucunun Neon bağlantısını bırakıp bırakmadığını gösterir (önce 4 dakika uygulama kullanılmaz)
# Parola, anahtar veya bağlantı adresi yazmaz.
set -u
repo="${0:A:h}/.."
server="https://mobil-itops-manager.onrender.com"
github="https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/releases"
problems=0
ok() { echo "  TAMAM  $1" }
warn() { echo "  DİKKAT $1" }
bad() { echo "  SORUN  $1"; problems=$((problems + 1)) }

mode="${1:-}"
[[ -z "$mode" || "$mode" == giris || "$mode" == neon ]] || { sed -n '2,6p' "$0"; exit 2 }

if [[ "$mode" == neon ]]; then
  source ~/.itops-env
  cd "$repo/tool" && exec python3 - <<'P'
import change_demo_passwords as db
count, started = db.sql(
    "select (select count(*) from pg_stat_activity where application_name like 'PostgreSQL JDBC%'),"
    " to_char(pg_postmaster_start_time() at time zone 'Europe/Istanbul', 'DD.MM HH24:MI');").split("|")
print("  Veritabanının son uyanması:", started)
if count == "0":
    print("  TAMAM  Sunucunun açık bağlantısı yok; 5 dakika kullanılmazsa Neon uyur")
else:
    print(f"  DİKKAT Sunucunun {count} açık bağlantısı var; son 3 dakikada uygulama kullanıldıysa normaldir")
P
fi

echo "Sunucu ve veritabanı"
live=$(curl -s -o /dev/null -m 120 -w '%{http_code} %{time_total}' "$server/api/health/live") || true
if [[ "$live" == 200* ]]; then ok "Sunucu uyanık (${${live#* }%????} sn)"; else bad "Sunucu cevap vermiyor (${live%% *}); 2 dakika sonra yeniden deneyin"; fi
# Bu uç veritabanından üç küçük sayı okur; Neon uyuyorsa uyandırır.
db=$(curl -s -m 60 -w '\n%{http_code} %{time_total}' "$server/api/health") || true
result="${db##*$'\n'}"
if [[ "$result" == 200* && "$db" == *departmentCount* ]]; then ok "Veritabanı cevap veriyor (${${result#* }%????} sn)"; else bad "Veritabanı cevap vermiyor (${result%% *}); Neon panelinde kotaya bakın"; fi

echo "Release"
latest=$(curl -s -o /dev/null -m 30 -w '%{redirect_url}' "$github/latest") || true
version="${latest##*/v}"
if [[ "$latest" == */tag/v* ]]; then
  ok "Son sürüm v$version"
  for file in "itops-mobile-$version-arm64-v8a.apk" 1-yonetici.mp4 2-bt-personeli.mp4 3-calisan.mp4; do
    code=$(curl -sL -r 0-0 -o /dev/null -m 30 -w '%{http_code}' "$github/download/v$version/$file") || true
    [[ "$code" == 20[06] ]] && ok "$file girişsiz iniyor" || bad "$file inmiyor ($code)"
  done
else
  bad "Release sayfası açılmadı; interneti kontrol edin"
fi

echo "Ortam değişkenleri (~/.itops-env; değerleri gösterilmez)"
if [[ -f ~/.itops-env ]]; then
  missing=$(source ~/.itops-env >/dev/null 2>&1; for name in DEMO_PASSWORD NEON_URL RENDER_API_KEY DB_PASSWORD JWT_SECRET; do [[ -n "${(P)name:-}" ]] || echo -n "$name "; done)
  [[ -z "$missing" ]] && ok "Beş değişkenin hepsi tanımlı" || bad "Eksik: $missing"
else
  bad "Dosya yok"
fi

echo "Bu bilgisayar"
[[ -s "$repo/videolar/1-yonetici.mp4" && -s "$repo/videolar/2-bt-personeli.mp4" && -s "$repo/videolar/3-calisan.mp4" ]] && ok "Üç video videolar/ klasöründe" || bad "videolar/ klasöründe eksik video var"
ls "$repo"/build/demo/itops-mobile-*-arm64-v8a.apk >/dev/null 2>&1 && ok "APK önceden indirilmiş" || warn "APK indirilmemiş; tool/demo.sh indirir"
adb="${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb"
"$adb" devices 2>/dev/null | grep -q '^emulator-.*device$' && ok "Emülatör açık" || warn "Emülatör kapalı; tool/demo.sh açar"
pgrep -qf "com.docker.backend" && warn "Docker açık; emülatörü yavaşlatır" || ok "Docker kapalı"

if [[ "$mode" == giris ]]; then
  echo "Giriş"
  source ~/.itops-env
  (cd "$repo/tool" && python3 - <<'P'
import os, sys
import change_demo_passwords as api
failed = 0
for email, role in (("ahmet.yilmaz@itops.local", "Yönetici"), ("deniz.kurt@itops.local", "BT personeli"), ("kerem.erdogan@itops.local", "Çalışan")):
    status = api.login(api.CLOUD, email, os.environ["DEMO_PASSWORD"])[0]
    failed += status != 200
    print(f"  {'TAMAM ' if status == 200 else 'SORUN '} {role} " + ("giriyor" if status == 200 else f"giremedi ({status}); yeniden denemeyin, 5 hatada hesap kilitlenir"))
sys.exit(failed > 0)
P
  ) || problems=$((problems + 1))
fi

echo
(( problems == 0 )) && echo "SONUÇ: sistem hazır." || echo "SONUÇ: $problems sorun var; docs/gosterim-gunu.md \"Bir şey ters giderse\"."
exit $(( problems > 0 ))
