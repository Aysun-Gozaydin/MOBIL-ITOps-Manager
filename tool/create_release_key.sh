#!/bin/zsh
# Release imza anahtarını repo dışında, ~/.itops-keys/ içinde oluşturur (docs/prompts/release/final-release.md, Parça 9).
# Parola gizli okunur; ekrana, komut geçmişine ve repoya yazılmaz. Var olan anahtarın üstüne yazmaz.
set -eu
umask 077
dir="${ITOPS_KEY_DIR:-$HOME/.itops-keys}"
store="$dir/itops-release.jks"
props="$dir/key.properties"
if [[ -e "$store" || -e "$props" ]]; then
  echo "Anahtar zaten var: $dir. Hiçbir şey değiştirilmedi."
  exit 1
fi
read -s "pass?Yeni anahtar parolası (en az 12 harf veya rakam): "; echo
read -s "again?Aynı parola, bir daha: "; echo
[[ "$pass" == "$again" ]] || { echo "Parolalar aynı değil. Hiçbir şey oluşturulmadı."; exit 1 }
# Yalnızca harf ve rakam: key.properties dosyasında kaçış karakteri sorunu çıkmasın.
[[ "$pass" =~ '^[A-Za-z0-9]{12,}$' ]] || { echo "Parola en az 12 karakter olmalı, yalnızca İngilizce harf ve rakam içermeli."; exit 1 }
mkdir -p "$dir"
chmod 700 "$dir"
KEY_PASS="$pass" keytool -genkeypair -keystore "$store" -storetype PKCS12 -alias itops \
  -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=ITOps Mobile" \
  -storepass:env KEY_PASS -keypass:env KEY_PASS
print -r -- "storeFile=$store
storePassword=$pass
keyAlias=itops
keyPassword=$pass" > "$props"
echo "Tamam. Oluşan dosyalar (yalnızca sen okuyabilirsin):"
ls -l "$dir"
