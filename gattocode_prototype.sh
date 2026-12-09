#!/bin/bash
# GattoCode (prototype) - prototype. logic nya tetep sama dgn yg asli
# search, pro mode (Groq), dan db ada di bot_data/gattocode_core.sh

SCRIPT_PATH="${BASH_SOURCE[0]}"
command -v readlink >/dev/null 2>&1 && SCRIPT_PATH="$(readlink -f -- "$SCRIPT_PATH" 2>/dev/null || printf '%s' "$SCRIPT_PATH")"
SCRIPT_DIR="$(cd -- "$(dirname -- "$SCRIPT_PATH")" 2>/dev/null && pwd -P)" || { echo "gagal nentuin lokasi skrip" >&2; exit 1; }

TERRA=$'\e[38;2;255;255;255m'
CHAR=$'\e[38;2;255;255;255m'
DIM=$'\e[38;2;255;145;77m'
BOLD=$'\e[1m'
RST=$'\e[0m'
MENU=("Room Chat" "Riwayat Chat" "Exit")

CORE="$SCRIPT_DIR/bot_data/gattocode_core.sh"
[[ -r "$CORE" ]] || { echo "file inti gak ditemuin: bot_data/gattocode_core.sh" >&2; exit 1; }
source "$CORE"

render_menu() {
  local sel=$1 i
  clear
  printf '\n%s%sGattoCode%s\n\n%sSelect Action:%s\n\n' "$BOLD" "$CHAR" "$RST" "$CHAR" "$RST"
  for i in "${!MENU[@]}"; do
    if (( i == sel )); then printf '  %s●%s %s%s%s\n' "$TERRA" "$RST" "$BOLD$CHAR" "${MENU[$i]}" "$RST"
    else printf '    %s%s%s\n' "$CHAR" "${MENU[$i]}" "$RST"; fi
  done
}

# panah atas/bawah at[] enter. hasil pilihan ada di CHOICE
select_menu() {
  local sel=0 n=${#MENU[@]} key
  while true; do
    render_menu "$sel"
    IFS= read -rsn1 key
    if [[ $key == $'\e' ]]; then
      read -rsn2 -t 0.01 key
      case "$key" in
        '[A') sel=$(( (sel - 1 + n) % n )) ;;
        '[B') sel=$(( (sel + 1) % n )) ;;
      esac
    elif [[ -z $key ]]; then CHOICE=$sel; return
    fi
  done
}

bot_speak() {
  local width=$(( $(tput cols) - 4 ))
  (( width < 20 )) && width=20
  printf '%s%sGattoCode%s\n%s' "$BOLD" "$TERRA" "$RST" "$CHAR"
  fold -s -w "$width" <<<"$1" | sed 's/^/  /'
  printf '\n%s' "$RST"
}

run_chat() {
  local q missing
  tput cnorm; clear
  printf '%s%sRoom Chat%s  %s(ketik /keluar untuk balik, /sumber untuk detail rujukan)%s\n\n' "$BOLD" "$CHAR" "$RST" "$DIM" "$RST"
  bot_speak "Haloooo! aku GattoCode, asisten informasi akademik Meowford University (MU). Tanyain soal SPP, KRS, kalender akademik, wisuda, ato cuti ya. Bisa juga tanyain statistik mahasiswa, direktori fakultas/prodi, tarif per prodi, dan kontak unit."
  missing=$(db_missing)
  [[ -n "$missing" ]] && printf '%s  Warning: file database berikut gak ditemuin, jadi fitur terkait dibatasi: %s%s\n' "$DIM" "$missing" "$RST"

  while true; do
    printf '\n%sKamu%s > ' "$TERRA" "$RST"
    IFS= read -re q || break
    q="${q#"${q%%[![:space:]]*}"}"; q="${q%"${q##*[![:space:]]}"}"          # trim
    [[ -z "$q" ]] && continue
    case "${q,,}" in /keluar|keluar|exit) break ;; esac

    chat_turn "$q" || continue
    echo
    bot_speak "$REPLY"
    [[ -n "$REF_LINE" ]] && printf '%s  %s%s\n' "$DIM" "$REF_LINE" "$RST"
    save_chat_entry "$q" "$REPLY"
  done
  tput civis
}

show_chat_history() {
  local -a entries=()
  local page=0 page_size=3 start end i key timestamp question answer confirm total_pages

  if [[ ! -s "$HISTORY_FILE" ]]; then
    clear; printf '%s%sRiwayat Chat%s\n\nbelum ada history chat\n' "$BOLD" "$CHAR" "$RST"
    read -rsn1 -p "tekan tombol utk balik ke menu..."; return
  fi
  mapfile -t entries < <(tac -- "$HISTORY_FILE")

  while true; do
    clear; printf '%s%sRiwayat Chat%s\n' "$BOLD" "$CHAR" "$RST"
    total_pages=$(( (${#entries[@]} + page_size - 1) / page_size ))
    start=$((page * page_size)); end=$((start + page_size)); (( end > ${#entries[@]} )) && end=${#entries[@]}

    for ((i = start; i < end; i++)); do
      IFS=$'\t' read -r timestamp question answer <<< "${entries[$i]}"
      printf '\n%s\nUser: %s\nGattoCode: %s\n' "$timestamp" "$question" "$answer"
    done

    printf '\nHalaman %s/%s\n[n] Berikutnya  [p] Sebelumnya  [d] Hapus history  [q] balik\n' "$((page + 1))" "$total_pages"
    IFS= read -rsn1 key
    case "$key" in
      n) (( page + 1 < total_pages )) && page=$((page + 1)) ;;
      p) (( page > 0 )) && page=$((page - 1)) ;;
      d) printf '\nhapus semua history? Ketik y utk konfirmasi: '
         IFS= read -r confirm
         if [[ "${confirm,,}" == y ]]; then
           : > "$HISTORY_FILE"; clear; printf 'history chat udah dihapus.\n'
           read -rsn1 -p "tekan tombol utk balik  ke menu..."; return
         fi ;;
      q|$'\e') return ;;
    esac
  done
}

cli_mode "$@" && exit 0          # --cari "pertanyaan" | --cek-db (tanpa menu)

tput civis
trap 'tput cnorm' EXIT
while true; do
  select_menu
  case "$CHOICE" in
    0) run_chat ;;
    1) show_chat_history ;;
    2) clear; echo "Sampai jumpa, nyawwwwww~"; break ;;
  esac
done