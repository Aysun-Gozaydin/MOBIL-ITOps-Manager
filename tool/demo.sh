#!/bin/zsh
# Gösterim hazırlığı: emülatörü açar, imzalı APK'yı Release'ten indirip kurar, sunucuyu uyandırır, uygulamayı başlatır.
# Kullanım: zsh tool/demo.sh   (README "Gösterim günü kontrol listesi")
# Parola istemez ve yazmaz. Yalnızca emülatöre kurar, bağlı telefona dokunmaz.
set -u
avd="${AVD:-Pixel_8}"
sdk="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
adb="$sdk/platform-tools/adb"
package="com.itops.itops_mobile"
apk="itops-mobile-1.0.1-arm64-v8a.apk"
release="https://github.com/Aysun-Gozaydin/MOBIL-ITOps-Manager/releases/download/v1.0.1"
server="https://mobil-itops-manager.onrender.com"
dir="${0:A:h}/../build/demo"
fail() { echo "HATA: $1"; exit 1 }

[[ -x "$adb" ]] || fail "Android SDK bulunamadı: $sdk"
pgrep -qf "com.docker.backend" && echo "UYARI: Docker açık. Emülatör yavaşlayabilir; menüsünden kapatın."

echo "1/4 APK"
mkdir -p "$dir" && cd "$dir" || fail "Klasör açılamadı: $dir"
valid() { [[ -f "$apk" && -f SHA256SUMS.txt ]] && grep " $apk\$" SHA256SUMS.txt | shasum -a 256 -c - >/dev/null 2>&1 }
if ! valid; then
  curl -fsSL -O "$release/SHA256SUMS.txt" && curl -fL --progress-bar -O "$release/$apk" || fail "APK indirilemedi, interneti kontrol edin."
  valid || fail "İndirilen APK'nın özeti tutmuyor."
fi
echo "    hazır, özeti doğru"

# Sunucu, emülatör açılırken arka planda uyandırılır.
( curl -s -o /dev/null -m 180 -w '%{http_code}' "$server/api/health" > health.txt ) &
wake=$!

echo "2/4 Emülatör ($avd)"
serial() { "$adb" devices | awk '/^emulator-.*device$/ {print $1; exit}' }
if [[ -z "$(serial)" ]]; then
  # Eski anlık görüntü eski uygulamayı geri getirmesin diye temiz açılır.
  nohup "$sdk/emulator/emulator" -avd "$avd" -gpu host -dns-server 8.8.8.8 -no-snapshot > emulator.log 2>&1 &!
fi
for i in {1..90}; do
  device="$(serial)"
  [[ -n "$device" && "$("$adb" -s "$device" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == 1 ]] && break
  sleep 2
done
[[ -n "${device:-}" ]] || fail "Emülatör açılmadı: $dir/emulator.log"
echo "    açık: $device"

echo "3/4 Kurulum"
if ! "$adb" -s "$device" install -r "$apk" > install.log 2>&1; then
  grep -q "UPDATE_INCOMPATIBLE" install.log || fail "Kurulamadı: $(tail -1 install.log)"
  echo "    farklı imzalı eski sürüm kaldırılıyor"
  "$adb" -s "$device" uninstall "$package" >/dev/null
  "$adb" -s "$device" install "$apk" > install.log 2>&1 || fail "Kurulamadı: $(tail -1 install.log)"
fi
echo "    kuruldu"

echo "4/4 Sunucu (uyuyorsa 1-2 dakika sürebilir)"
wait $wake
[[ "$(cat health.txt)" == 200 ]] && echo "    hazır" || echo "    UYARI: cevap yok ($(cat health.txt)). Uygulamada 'Tekrar dene' ile yeniden deneyin."
"$adb" -s "$device" shell am start -n "$package/.MainActivity" >/dev/null || fail "Uygulama açılmadı."
echo "Hazır. Hesaplar README 'Giriş hesapları' bölümünde."
