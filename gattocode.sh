#!/bin/bash
#GattoCode - chatbot informasi akademik Meowford University
#search enggine, Pro Mode (pake Groq), dan db  ada di bot_data/gattocode_core.sh

SCRIPT_PATH="${BASH_SOURCE[0]}"
command -v readlink >/dev/null 2>&1 && SCRIPT_PATH="$(readlink -f -- "$SCRIPT_PATH" 2>/dev/null || printf '%s' "$SCRIPT_PATH")"
SCRIPT_DIR="$(cd -- "$(dirname -- "$SCRIPT_PATH")" 2>/dev/null && pwd -P)" || { echo "gagal nentuin lokasi skrip" >&2; exit 1; }

#palet warna: black/dark brown/orange 
TERRA=$'\e[38;2;255;145;77m'       #orange utama
CHAR=$'\e[38;2;255;230;210m'      #warm white
DIM=$'\e[38;2;190;120;80m'         #muted orange
SELECT_BG=$'\e[48;2;255;145;77m'   #sorotan menu
SELECT_FG=$'\e[38;2;35;24;19m'    #text highlighted
BOLD=$'\e[1m'
RST=$'\e[0m'

LOGO="$SCRIPT_DIR/assets/logo.png"
CAT_DIR="$SCRIPT_DIR/assets/gattocode_cat_assets"
MENU=("room chat" "history chat" "about GattoCode" "exit")

CORE="$SCRIPT_DIR/bot_data/gattocode_core.sh"
[[ -r "$CORE" ]] || { echo "file inti gak ditemuin: bot_data/gattocode_core.sh" >&2; exit 1; }
source "$CORE"


#biar jawaban Pro Mode rapi 
pro_clean_inline() {
  local s="$1"
  s="${s//\*\*/}"
  s="${s//__/}"
  s="${s//~~/}"
  s="${s//\`/}"

  printf '%s' "$s" |
    sed -E 's/\[([^]]+)\]\(([^)]+)\)/\1 (\2)/g; s/<br[[:space:]]*\/?>/ /Ig; s/\*([^*[:space:]]|[^*[:space:]][^*]*[^*[:space:]])\*/\1/g'
}

pro_terminal_width() {
  local cols
  cols=$(tput cols 2>/dev/null || printf '80')
  [[ "$cols" =~ ^[0-9]+$ ]] || cols=80
  (( cols > 8 )) || cols=80
  printf '%s' "$((cols - 6))"
}

pro_print_wrapped() {
  local text="$1" prefix="$2" continuation="${3:-      }"
  local width max first=1 part

  width=$(pro_terminal_width)
  max=$((width - ${#prefix}))
  (( max < 12 )) && max=12

  while IFS= read -r part; do
    if (( first )); then
      printf '%s%s\n' "$prefix" "$part"
      first=0
    else
      printf '%s%s\n' "$continuation" "$part"
    fi
  done < <(printf '%s\n' "$text" | fold -s -w "$max")
}


#wrap dgn indent lanjutan (hanging indent)
std_wrap() {
  local pfx="$1" cont="$2" text="$3" cols w
  cols=$(tput cols 2>/dev/null); [[ "$cols" =~ ^[0-9]+$ ]] || cols=80
  w=$(( cols - ${#cont} - 2 )); (( w < 20 )) && w=20
  fold -s -w "$w" <<<"$text" |
    awk -v p="$pfx" -v c="$cont" 'NR==1{print p $0; next} {print c $0}'
}

#rapiin jawaban Standard Mode
format_std_response() {
  local line indent body rest item
  local -a items
  while IFS= read -r line; do
    if [[ -z "${line//[[:space:]]/}" ]]; then echo; continue; fi
    indent="${line%%[![:space:]]*}"; body="${line#"$indent"}"

    if [[ "$body" == *": "*"; "* ]]; then      #"label: a; b; c" -> label + bullet per item
      printf '  %s%s:\n' "$indent" "${body%%: *}"
      rest="${body#*: }"
      IFS=';' read -ra items <<< "$rest"
      for item in "${items[@]}"; do
        item="${item#"${item%%[![:space:]]*}"}"; item="${item%"${item##*[![:space:]]}"}"
        [[ -n "$item" ]] && std_wrap "  $indent  • " "  $indent    " "$item"
      done
    else                                       #teks biasa -> wrap rapi
      std_wrap "  $indent" "  $indent" "$body"
    fi
  done <<< "$1"
}

pro_render_table_row() {
  local -n _pro_cells=$1 _pro_headers=$2
  local count=${#_pro_cells[@]} i label value

  (( count == 0 )) && return

  if (( count == 2 )); then
    label=$(pro_clean_inline "${_pro_cells[0]}")
    value=$(pro_clean_inline "${_pro_cells[1]}")
    [[ -z "$label" && -z "$value" ]] && return
    pro_print_wrapped "$label: $value" '  • ' '    '
  else
    label=$(pro_clean_inline "${_pro_cells[0]}")
    [[ -n "$label" ]] && pro_print_wrapped "$label" '  • ' '    '

    for ((i=1; i<count; i++)); do
      value=$(pro_clean_inline "${_pro_cells[$i]}")
      [[ -z "$value" ]] && continue

      if (( i < ${#_pro_headers[@]} )); then
        label=$(pro_clean_inline "${_pro_headers[$i]}")
      else
        label="Kolom $((i + 1))"
      fi

      pro_print_wrapped "$label: $value" '      ' '        '
    done
  fi
}

format_pro_response() {
  local input="$1" raw line clean in_code=0
  local pending_header=0 table_mode=0 last_blank=0
  local cell i all_sep
  local -a cells=() headers=()

  printf '%s' "$CHAR"

  while IFS= read -r raw || [[ -n "$raw" ]]; do
    line="$raw"
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"

    # Code block
    if [[ "$line" == '```'* || "$line" == '~~~'* ]]; then
      if (( in_code )); then
        printf '%s' "$CHAR"
        in_code=0
      else
        printf '%s' "$DIM"
        in_code=1
      fi
      continue
    fi

    if (( in_code )); then
      pro_print_wrapped "$raw" '    ' '    '
      continue
    fi

    #markdown table
    if [[ "$line" == *'|'* ]]; then
      line="${line#|}"
      line="${line%|}"

      IFS='|' read -r -a cells <<< "$line"

      for i in "${!cells[@]}"; do
        cell="${cells[$i]}"
        cell="${cell#"${cell%%[![:space:]]*}"}"
        cell="${cell%"${cell##*[![:space:]]}"}"
        cells[$i]="$cell"
      done

      all_sep=1
      for cell in "${cells[@]}"; do
        [[ "$cell" =~ ^:?-{3,}:?$ ]] || {
          all_sep=0
          break
        }
      done

      if (( all_sep )); then
        pending_header=0
        table_mode=1
        continue
      fi

      if (( ! table_mode )); then
        if (( pending_header )); then
          pro_render_table_row cells headers
        fi

        headers=("${cells[@]}")
        pending_header=1
      else
        pro_render_table_row cells headers
      fi

      continue
    else
      if (( pending_header )); then
        pro_render_table_row headers headers
        pending_header=0
      fi

      table_mode=0
    fi

    #baris kosong dan pemisah
    if [[ -z "$line" || "$line" =~ ^[-*_]{3,}$ ]]; then
      (( last_blank )) || printf '\n'
      last_blank=1
      continue
    fi
    last_blank=0

    #heading bold
    if [[ "$line" =~ ^\*\*.+\*\*$ ]]; then
      clean=$(pro_clean_inline "$line")
      printf '\n%s%s%s%s%s\n' \
        "$BOLD" "$TERRA" "$clean" "$RST" "$CHAR"

    else
      clean=$(pro_clean_inline "$line")

      #Hhading markdown
      if [[ "$clean" =~ ^#{1,6}[[:space:]]+ ]]; then
        clean="${clean#"${clean%%[!#]*}"}"
        clean="${clean# }"

        printf '\n%s%s%s%s%s\n' \
          "$BOLD" "$TERRA" "$clean" "$RST" "$CHAR"

      # Blockquote
      elif [[ "$clean" =~ ^\>[[:space:]]? ]]; then
        clean="${clean#>}"
        clean="${clean# }"
        pro_print_wrapped "$clean" '  │ ' '    '

      # Bullet
      elif [[ "$clean" =~ ^[-+*][[:space:]]+ ]]; then
        clean="${clean:2}"
        pro_print_wrapped "$clean" '  • ' '    '

      # Numbered list
      elif [[ "$clean" =~ ^[0-9]+\.[[:space:]]+ ]]; then
        local number="${clean%%.*}."
        clean="${clean#*.}"
        clean="${clean# }"
        pro_print_wrapped "$clean" "  $number " '     '

      # Paragraf biasa
      else
        pro_print_wrapped "$clean" '  ' '  '
      fi
    fi
  done <<< "$input"

  if (( pending_header )); then
    pro_render_table_row headers headers
  fi

  (( in_code )) && printf '%s' "$CHAR"

  printf '%s' "$RST"
}



#tampilan
print_centered() { printf '%*s%s\n' $(( ($(tput cols) - ${#1}) / 2 )) '' "$1"; }

render_logo() {
  if command -v chafa >/dev/null && [ -f "$LOGO" ]; then
   chafa --font-ratio="${FONT_RATIO:-0.40}" -s "${LOGO_SIZE:-27x18}" --symbols=block --dither=none "$LOGO"
  else
    printf '%s' "$DIM"; print_centered "[ logo: butuh chafa + logo.png ]"; printf '%s' "$RST"
  fi
}

render_menu() {
  local sel=$1 i
  clear; render_logo
  printf '\n%s%sGattoCode%s\n\n%s%sSelect action:%s\n\n' "$BOLD" "$TERRA" "$RST" "$BOLD" "$TERRA" "$RST"
  for i in "${!MENU[@]}"; do
    if (( i == sel )); then printf '  %s%s %s%s%s\n' "$SELECT_BG" "$SELECT_FG" "$BOLD" "${MENU[$i]}" "$RST"
    else printf '    %s%s%s\n' "$CHAR" "${MENU[$i]}" "$RST"; fi
  done
}

#panah  atas/bawah, enter, atau angka 1-4. hasil pilihan ada di CHOICE
select_menu() {
  local sel=0 n=${#MENU[@]} key
  while true; do
    render_menu "$sel"
    IFS= read -rsn1 key
    if [[ $key == $'\e' ]]; then
      key=""; read -rsn2 -t 0.15 key          #waktu lebih longgar utk terminal WSL
      case "$key" in
        '[A') sel=$(( (sel - 1 + n) % n )) ;;
        '[B') sel=$(( (sel + 1) % n )) ;;
      esac
    elif [[ $key =~ ^[1-9]$ ]] && (( key <= n )); then CHOICE=$((key - 1)); return
    elif [[ -z $key ]]; then CHOICE=$sel; return
    fi
  done
}

#waktu/lama bot ngetik
#animasi ketik maks 2,5 dtk; tekan tombol apa aja utk lewati
type_text() {
  local text="$1" i char delay
  delay=$(awk -v n="${#text}" -v d="${TYPE_DELAY:-0.025}" 'BEGIN{m=2.5/(n>0?n:1); printf "%.4f", (m<d?m:d)}')
  for ((i = 0; i < ${#text}; i++)); do
    char="${text:i:1}"; printf '%s' "$char"
    [[ "$char" == $'\n' ]] && continue
    if IFS= read -rsn1 -t "$delay" _skip 2>/dev/null; then printf '%s' "${text:i+1}"; break; fi
  done
}



bot_speak() {
  local width=$(( $(tput cols) - 4 ))
  (( width < 20 )) && width=20

  if command -v chafa >/dev/null &&
     [[ -f "$CAT_DIR/frame1.png" ]]; then
    chafa --font-ratio="${FONT_RATIO:-1/1}" \
      -s 18x8 --symbols=block --dither=none \
      "$CAT_DIR/frame1.png"
  fi

  printf '%s%sGattoCode%s\n%s' \
    "$BOLD" "$TERRA" "$RST" "$CHAR"

  if (( PRO_MODE )); then
    format_pro_response "$1"
  else
    type_text "$(format_std_response "$1")"
  fi

  printf '%s\n' "$RST"
}


#room chat 
run_chat() {
  local q missing prompt
  # \001 dan \002 = penanda readline utk kode warna (biar prompt gak ikut kehapus saat backspace)
  prompt=$'\001'"${BOLD}${TERRA}"$'\002'"user"$'\001'"${RST}"$'\002'" > "
  tput cnorm; clear
  printf '%s%sRoom Chat%s  %s(ketik /keluar untuk balik, /sumber untuk detail rujukan)%s\n\n' "$BOLD" "$TERRA" "$RST" "$DIM" "$RST"
  bot_speak "halooooo! aku GattoCode, asisten informasi akademik Meowford University (MU). Tanyain soal SPP, KRS, kalender akademik, wisuda, atau cuti, skripsi. Aku juga bisa cek statistik mahasiswa, hal tentang UKM dan organisasi kemahasiswaan, fakultas/prodi, tarif per prodi, fasilitas kampus, jadwal kuliah harian & mata kuliah per prodi, profil singkat MU,  dan kontak unit atau lain lain seeputaran data kampus yg ada saat ini"
  missing=$(db_missing)
  [[ -n "$missing" ]] && printf '%s  warning: file database berikut gak ditemuin, jadi fitur terkait dibatasi: %s%s\n' "$DIM" "$missing" "$RST"
  while true; do
    printf '\n'
    IFS= read -rep "$prompt" q || break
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

#history chat
show_chat_history() {
  local -a entries=()
  local page=0 page_size=3 start end i key timestamp question answer confirm total_pages cols

  if [[ ! -s "$HISTORY_FILE" ]]; then
    clear
    printf '%s%shistory chat%s\n\nblm ada history chat.\n' "$BOLD" "$TERRA" "$RST"
    read -rsn1 -p "tekan tombol utk balik ke menu..."
    return
  fi

  mapfile -t entries < <(tac -- "$HISTORY_FILE")

  while true; do
    clear
    cols=$(tput cols 2>/dev/null)
    [[ "$cols" =~ ^[0-9]+$ ]] || cols=80
    (( cols < 30 )) && cols=30

    printf '%s%sHistory Chat%s\n' "$BOLD" "$TERRA" "$RST"

    total_pages=$(( (${#entries[@]} + page_size - 1) / page_size ))
    start=$((page * page_size))
    end=$((start + page_size))
    (( end > ${#entries[@]} )) && end=${#entries[@]}

    for ((i = start; i < end; i++)); do
      IFS=$'\t' read -r timestamp question answer <<< "${entries[$i]}"
      answer="${answer//\\n/$'\n'}"

      printf '\n%s\nKamu:\n' "$timestamp"
      printf '%s\n' "$question" |
        fold -s -w $((cols - 6)) |
        sed '2,$s/^/      /'

      printf '%s%sGattoCode:%s' "$BOLD" "$TERRA" "$RST"

      if (( PRO_MODE )); then
        printf '\n'
        format_pro_response "$answer"
      else
        printf '\n'
        format_std_response "$answer"
      fi
    done

    printf '\nHalaman %s/%s\n[n] berikutnya  [p] sebelumnya  [d] hapus history  [q] balik\n' "$((page + 1))" "$total_pages"

    IFS= read -rsn1 key

    case "$key" in
      n) (( page + 1 < total_pages )) && page=$((page + 1)) ;;
      p) (( page > 0 )) && page=$((page - 1)) ;;
      d)
        printf '\nhapus semua history? Ketik y utk konfirmasi: '
        IFS= read -r confirm

        if [[ "${confirm,,}" == y ]]; then
          : > "$HISTORY_FILE"
          clear
          printf 'history chat udah dihapus.\n'
          read -rsn1 -p "tekan tombol utk balik ke menu..."
          return
        fi
        ;;
      q|$'\e') return ;;
    esac
  done
}


#about 
about_section() { printf '%s%s%s%s\n' "$BOLD" "$TERRA" "$1" "$RST"; shift; printf '%s\n' "$@"; echo; }

show_about_gattocode() {
  local key
  clear; printf '%s%sabout GattoCode%s\n\n' "$BOLD" "$TERRA" "$RST"
  about_section "GattoCode" "Asisten informasi akademik Meowford University (MU)."
  about_section "Tentang GattoCode" \
    "GattoCode yaitu  chatbot informasi akademik berbasis Bash Shell." \
    "Apk ini dirancang utk bantu user cari informasi" \
    "akademik dari percakapan sederhana di terminal Linux."
  about_section "Cara kerja" \
    "GattoCode pake enggine pencarian FAQ dan database lokal." \
    "Pertanyaan dicocokkan dgn informasi yg ada; jika maksud" \
    "pertanyaan blm jelas, GattoCode dpt nampilin saran untuk" \
    "bantu user memperjelas pertanyaannya."
  about_section "Ruang lingkup informasi" \
    "informasi akademik yg jadi fokus terdiri SPP dan pembayaran," \
    "KRS, kalender akademik, cuti, wisuda, skripsi dan yudisium, beasiswa," \
    "serta e-learning dan layanan akademik lainnya yg ada di database." \
    "tersedia juga statistik mahasiswa, direktori fakultas dan program studi," \
    "tarif per prodi, kontak unit, dan pencarian NIM di dataset contoh."
  about_section "Mode operasi" \
    "versi ini pake Standard Mode dgn engine FAQ lokal dan Pro Mode dgn AI API." \
    "jawaban tergantung pada data yg ada di dlm database projek."
  about_section "Catatan data" \
    "Meowford University (MU) yaitu universitas swasta (PTS) bergengsi." \
    "informasi, nama unit, kontak, jadwal, dan tarif yg ditampilin" \
    "merupakan data internal MU, bukan ketetapan resmi perguruan tinggi nyata." \
    "jumlah mahasiswa tercatat (seluruh status) berbeda dgn jumlah" \
    "mahasiswa status Aktif; GattoCode bedain keduanya."
  printf '%sTekan tombol apa aja untuk balik ke menu utama...%s' "$DIM" "$RST"
  IFS= read -rsn1 key
}

#startmenu
cli_mode "$@" && exit 0          # --cari "pertanyaan" | --cek-db (tanpa menu)

tput civis
trap 'tput cnorm' EXIT
while true; do
  select_menu
  case "$CHOICE" in
    0) run_chat ;;
    1) show_chat_history ;;
    2) show_about_gattocode ;;
    3) clear; echo "Sampai jumpa, nyawwwwww~"; break ;;
  esac
done