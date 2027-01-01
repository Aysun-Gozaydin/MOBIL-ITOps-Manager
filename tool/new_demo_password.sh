#!/bin/zsh
# Örnek hesapların yeni parolasını gizli okur ve ~/.itops-env'e NEW_DEMO_PASSWORD olarak yazar (Parça 10).
# Kendi terminalinizde çalıştırın: zsh tool/new_demo_password.sh
# Parola ekrana, komut satırına ve repoya yazılmaz. Veritabanına dokunmaz.
set -eu
umask 077
env_file="$HOME/.itops-env"
[[ -t 0 ]] || { echo "Etkileşimli terminal gerekir: Terminal uygulamasını açıp orada çalıştırın."; exit 1 }
[[ -f "$env_file" ]] || { echo "$env_file yok."; exit 1 }
source "$env_file"
while true; do
  read -rs "pass?Yeni parola (en az 12 karakter): "; echo
  read -rs "again?Aynı parola, bir daha: "; echo
  if [[ "$pass" != "$again" ]]; then echo "İki giriş aynı değil, yeniden deneyin."; continue; fi
  if (( ${#pass} < 12 )); then echo "En az 12 karakter olmalı, yeniden deneyin."; continue; fi
  # adb "input text" ve ortam dosyası yalnızca bu karakterleri sorunsuz taşır.
  if [[ ! "$pass" =~ '^[A-Za-z0-9._-]{12,64}$' ]]; then
    echo "Yalnızca İngilizce harf, rakam ve . _ - kullanın (boşluk ve Türkçe harf olmaz), yeniden deneyin."; continue
  fi
  if [[ "$pass" == "${DEMO_PASSWORD:-}" ]]; then echo "Eski parolayla aynı olamaz, yeniden deneyin."; continue; fi
  break
done
new_file="$(mktemp "$HOME/.itops-env.XXXXXX")"
{ grep -v '^export NEW_DEMO_PASSWORD=' "$env_file" || true; print -r -- "export NEW_DEMO_PASSWORD='$pass'" } > "$new_file"
chmod 600 "$new_file"
mv "$new_file" "$env_file"
unset pass again
echo "Tamam, kaydedildi. Hesapların parolası henüz değişmedi."
