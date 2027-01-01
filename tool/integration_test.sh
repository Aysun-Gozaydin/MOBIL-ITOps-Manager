#!/bin/bash
# Uçtan uca testler (docs/prompts/testing/testing.md "Buluta yazma güvenliği"). Ayrıntı: tool/integration_run.py
#   tool/integration_test.sh roles|readonly|ac15|recover local|rehearsal|cloud
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck disable=SC1090
source ~/.itops-env
# Parola komut satırında görünmesin diye standart girdiden verilir; diğer gizli değerler alt süreçlere geçmez.
secret="$DEMO_PASSWORD"
unset DEMO_PASSWORD DB_PASSWORD JWT_SECRET NEON_URL RENDER_API_KEY
printf '%s' "$secret" | exec python3 tool/integration_run.py "$@"
