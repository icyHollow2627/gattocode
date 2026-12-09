#!/usr/bin/env bash
# Membandingkan MD5 seluruh file keluaran untuk seed dan jumlah record yang sama.
# Jika mawk dan gawk tersedia, pengujian juga membandingkan kedua implementasi AWK.

set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
JUMLAH_MAHASISWA="${1:-50000}"
SEED="${2:-42}"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

write_manifest() {
  local dir="$1"
  local output="$2"
  (cd "$dir" && find . -type f -print0 | sort -z | xargs -0 md5sum) > "$output"
}

if command -v mawk >/dev/null 2>&1 && command -v gawk >/dev/null 2>&1; then
  printf 'Uji reproduksi lintas AWK: mawk vs gawk (jumlah=%s, seed=%s)\n' "$JUMLAH_MAHASISWA" "$SEED"
  COUNT_DIR="$TMP_DIR/mawk"
  AWK_BIN=mawk "$SCRIPT_DIR/generate_data.sh" "$JUMLAH_MAHASISWA" "$SEED" "$TMP_DIR/mawk"
  AWK_BIN=gawk "$SCRIPT_DIR/generate_data.sh" "$JUMLAH_MAHASISWA" "$SEED" "$TMP_DIR/gawk"
  write_manifest "$TMP_DIR/mawk" "$TMP_DIR/mawk.md5"
  write_manifest "$TMP_DIR/gawk" "$TMP_DIR/gawk.md5"
  if cmp -s "$TMP_DIR/mawk.md5" "$TMP_DIR/gawk.md5"; then
    printf 'LULUS | MD5 seluruh file identik antara mawk dan gawk.\n'
  else
    printf 'GAGAL | MD5 keluaran mawk dan gawk berbeda.\n' >&2
    diff -u "$TMP_DIR/mawk.md5" "$TMP_DIR/gawk.md5" || true
    exit 1
  fi
else
  printf 'Uji reproduksi seed yang sama: dua eksekusi AWK tersedia (jumlah=%s, seed=%s)\n' "$JUMLAH_MAHASISWA" "$SEED"
  COUNT_DIR="$TMP_DIR/run1"
  AWK_BIN=awk "$SCRIPT_DIR/generate_data.sh" "$JUMLAH_MAHASISWA" "$SEED" "$TMP_DIR/run1"
  AWK_BIN=awk "$SCRIPT_DIR/generate_data.sh" "$JUMLAH_MAHASISWA" "$SEED" "$TMP_DIR/run2"
  write_manifest "$TMP_DIR/run1" "$TMP_DIR/run1.md5"
  write_manifest "$TMP_DIR/run2" "$TMP_DIR/run2.md5"
  if cmp -s "$TMP_DIR/run1.md5" "$TMP_DIR/run2.md5"; then
    printf 'LULUS | MD5 seluruh file identik pada dua eksekusi.\n'
  else
    printf 'GAGAL | MD5 keluaran dua eksekusi berbeda.\n' >&2
    diff -u "$TMP_DIR/run1.md5" "$TMP_DIR/run2.md5" || true
    exit 1
  fi
fi

printf 'Jumlah file yang dibandingkan: %s\n' "$(find "$COUNT_DIR" -type f | wc -l)"
