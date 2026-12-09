#!/usr/bin/env bash
# Sinkronisasi penuh DATABASE MU: generate data contoh -> pengayaan CSV -> pemeriksaan.
# Aman dijalankan berulang (deterministik, idempoten). Pemakaian: bash meowford_generator/sinkronkan_database.sh [JUMLAH] [SEED]
set -euo pipefail
export LC_ALL=C
D="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$D/.." && pwd)"
bash "$D/generate_data.sh" "${1:-50000}" "${2:-42}"
bash "$D/enrich_database.sh"
bash "$D/verify_data.sh" "$D/data" "${1:-50000}" | tail -3
bash "$ROOT/gattocode.sh" --cek-db | tail -9
bash "$ROOT/tests/uji_faq.sh" | tail -3
