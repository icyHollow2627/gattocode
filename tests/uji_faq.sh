#!/bin/bash
# Uji otomatis mesin FAQ GattoCode.
#   bash tests/uji_faq.sh          -> uji mandiri + uji variasi pertanyaan
# Format kasus:  pertanyaan ||| teks yang HARUS ada di jawaban (atau STATUS:NONE / STATUS:SUGGEST)
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENGINE="$ROOT/bot_data/faq_engine.awk"
SYN="$ROOT/bot_data/kamus_sinonim.txt"
# sumber uji = sumber produksi (daftar file eksplisit di gattocode_core.sh), bukan wildcard *.txt
SCRIPT_DIR="$ROOT"; DIM=""; RST=""
# shellcheck disable=SC1091
source "$ROOT/bot_data/gattocode_core.sh"
FILES="$(faq_files_list)"
[[ -n "$FILES" ]] || { echo "GAGAL: daftar file FAQ produksi kosong"; exit 1; }

# uji 1-2: mesin FAQ saja, dengan daftar file produksi yang sama
run() { QRAW="$1" SYN_FILE="$SYN" FAQ_FILES="$FILES" LC_ALL=C awk -f "$ENGINE" 2>/dev/null; }

echo "== 1. Uji mandiri: setiap kata kunci di database harus menjawab dirinya sendiri =="
SYN_FILE="$SYN" FAQ_FILES="$FILES" SELFTEST=1 LC_ALL=C awk -f "$ENGINE" | tail -15

echo
echo "== 2. Uji variasi pertanyaan =="
pass=0; fail=0
while IFS= read -r line; do
  [[ -z "$line" || "$line" == \#* ]] && continue
  q="${line%%|||*}"; q="${q%"${q##*[![:space:]]}"}"
  want="${line##*|||}"; want="${want#"${want%%[![:space:]]*}"}"
  out="$(run "$q")"
  status="${out%%$'\n'*}"
  if [[ "$want" == STATUS:* ]]; then
    ok=0; [[ "$status" == "${want#STATUS:}" ]] && ok=1
  else
    ok=0; [[ "$status" == ANSWER || "$status" == CLOSE ]] && [[ "${out,,}" == *"${want,,}"* ]] && ok=1
  fi
  if (( ok )); then pass=$((pass+1)); else fail=$((fail+1)); printf 'GAGAL: "%s"\n    harap: %s\n    dapat: %s\n' "$q" "$want" "$(printf '%s' "$out" | head -2 | tr '\n' ' ' | cut -c1-140)"; fi
done < "$ROOT/tests/kasus_pertanyaan.txt"
echo "Lulus: $pass   Gagal: $fail"
rc_faq=$(( fail == 0 ? 0 : 1 ))

echo
echo "== 3. Uji mesin data (data_engine.awk, lewat inti bot: data dulu, lalu FAQ) =="
pass_d=0; fail_d=0
if [[ -r "$ROOT/tests/kasus_data.txt" ]]; then
  SCRIPT_DIR="$ROOT"; DIM=""; RST=""
  # shellcheck disable=SC1091
  source "$ROOT/bot_data/gattocode_core.sh"
  while IFS= read -r line; do
    [[ -z "$line" || "$line" == \#* ]] && continue
    q="${line%%|||*}"; q="${q%"${q##*[![:space:]]}"}"
    want="${line##*|||}"; want="${want#"${want%%[![:space:]]*}"}"
    out="$(search_faq "$q")"; status="${out%%$'\n'*}"
    if [[ ( "$status" == ANSWER || "$status" == LOCAL ) && "${out,,}" == *"${want,,}"* ]]; then pass_d=$((pass_d+1))
    else fail_d=$((fail_d+1)); printf 'GAGAL: "%s"\n    harap: %s\n    dapat: %s\n' "$q" "$want" "$(printf '%s' "$out" | head -2 | tr '\n' ' ' | cut -c1-200)"; fi
  done < "$ROOT/tests/kasus_data.txt"
fi
echo "Lulus: $pass_d   Gagal: $fail_d"
echo
echo "TOTAL kasus: $(( pass + fail + pass_d + fail_d ))   Lulus: $(( pass + pass_d ))   Gagal: $(( fail + fail_d ))"


echo
 echo "== 4. Uji integrasi retrieval lintas database (jalur bersama Standard/Pro) =="
pass_i=0; fail_i=0
check_integration() {
  local q="$1" want="$2" out status
  out="$(search_faq "$q")"; status="${out%%$'\n'*}"
  if [[ ( "$status" == ANSWER || "$status" == CLOSE || "$status" == LOCAL ) && "${out,,}" == *"${want,,}"* ]]; then
    pass_i=$((pass_i+1))
  else
    fail_i=$((fail_i+1))
    printf 'GAGAL: "%s"\n    harap: %s\n    dapat: %s\n' "$q" "$want" "$(printf '%s' "$out" | head -2 | tr '\n' ' ' | cut -c1-200)"
  fi
}
check_integration "Apa saja UKM di Fakultas Teknik" "Robotika dan Elektronika"
check_integration "Sebutkan UKM Fakultas Ekonomi dan Bisnis" "Pasar Modal"
check_integration "UKM di Fakultas Kedokteran apa saja" "Tim Bantuan Medis"
check_integration "Ada berapa total UKM aktif" "48 UKM aktif"
check_integration "berapa SPP teknik informatika" "SPP 1 Rp1.000.000"
check_integration "jadwal KRS mahasiswa lama" "14 Agustus"
check_integration "cakupan kalender akademik untuk S2" "jangan menerapkan tanggal kalender S1/Diploma"

# Seluruh 12 fakultas harus diarahkan ke entri UKM masing-masing, bukan daftar prodi/fakultas.
while IFS='|' read -r keywords answer source scope note; do
  [[ "$answer" == "UKM aktif tingkat fakultas untuk "* ]] || continue
  faculty="${answer#UKM aktif tingkat fakultas untuk }"
  faculty="${faculty%% (*}"
  out="$(search_faq "Apa saja UKM di $faculty")"
  if [[ "$out" == *"$answer"* ]]; then pass_i=$((pass_i+1));
  else fail_i=$((fail_i+1)); printf 'GAGAL: UKM %s\n' "$faculty"; fi
done < "$SCRIPT_DIR/Meowford_University/DATABASE/UKM_MEOWFORD.txt"
# Standard Mode must return the local database answer.
PRO_MODE=0
answer_question "Apa saja UKM di Fakultas Teknik"
if [[ "$REPLY" == *"Robotika dan Elektronika"* ]]; then pass_i=$((pass_i+1)); else fail_i=$((fail_i+1)); printf 'GAGAL: Standard Mode tidak membawa jawaban UKM.\n'; fi

# Mock the network function: assert Pro Mode receives the same local answer as context.
MOCK_GROQ_CONTEXT=""
groq_chat() { MOCK_GROQ_CONTEXT="$3"; GROQ_RESPONSE="MOCK_GROQ_OK"; GROQ_ERROR=""; return 0; }
PRO_MODE=1; PRO_HISTORY='[]'
answer_question "Apa saja UKM di Fakultas Teknik"
if [[ "$REPLY" == "MOCK_GROQ_OK" && "$MOCK_GROQ_CONTEXT" == *"Robotika dan Elektronika"* ]]; then pass_i=$((pass_i+1)); else fail_i=$((fail_i+1)); printf 'GAGAL: Pro Mode tidak menerima jawaban UKM sebagai konteks.\n'; fi
PRO_MODE=0

# Anti-salah-intent: pertanyaan profil universitas tidak boleh dijawab handler JFA
for q in "profil MU" "profil Meowford University" "profil lengkap MU" "profil lengkap meowford university" "informasi lengkap universitas" \
         "alamat MU" "alamat kampus MU" "koordinat kampus" "luas kampus MU" "inventaris gedung MU" "pusat penelitian MU" "dokumen institusi MU"; do
  out="$(search_faq "$q")"
  if [[ "${out%%$'\n'*}" == ANSWER && "${out,,}" != *"jfa"* && "${out,,}" != *"jabatan fungsional"* ]]; then pass_i=$((pass_i+1))
  else fail_i=$((fail_i+1)); printf 'GAGAL (salah intent/tidak terjawab): "%s" -> %s\n' "$q" "$(printf '%s' "$out" | head -2 | tr '\n' ' ' | cut -c1-140)"; fi
done

# Pro Mode (mock, tanpa API): konteks = hasil retrieval Standard; NONE faktual MU tidak ke Groq; pertanyaan umum tetap ke Groq
MOCK_CALLS=0; MOCK_GROQ_CONTEXT=""
groq_chat() { MOCK_CALLS=$((MOCK_CALLS+1)); MOCK_GROQ_CONTEXT="$3"; GROQ_RESPONSE="MOCK_GROQ_OK"; GROQ_ERROR=""; return 0; }
jq() { printf '[]'; }   # riwayat Pro cuma dipakai groq_chat asli; stub supaya uji gak bergantung pada jq
PRO_MODE=1; PRO_HISTORY='[]'
for q in "alamat kampus MU" "luas kampus MU" "Di mana lokasi asrama?" "Bagaimana prosedur daftar ulang?"; do
  PRO_MODE=0; answer_question "$q"; std="$REPLY"
  PRO_MODE=1; MOCK_CALLS=0; answer_question "$q"
  if [[ "$MOCK_CALLS" == 1 && "$REPLY" == MOCK_GROQ_OK && "$MOCK_GROQ_CONTEXT" == *"JAWABAN DARI DATABASE:"* && "$MOCK_GROQ_CONTEXT" == *"${std:0:40}"* && "$MOCK_GROQ_CONTEXT" == *"RUJUKAN DATABASE:"* ]]; then pass_i=$((pass_i+1))
  else fail_i=$((fail_i+1)); printf 'GAGAL: konteks Pro != retrieval Standard untuk "%s"\n' "$q"; fi
done
MOCK_CALLS=0; answer_question "apa slogan mu"
if [[ "$MOCK_CALLS" == 0 && "$REPLY" == *"belum ditemukan"* ]]; then pass_i=$((pass_i+1)); else fail_i=$((fail_i+1)); printf 'GAGAL: Pro Mode memanggil Groq untuk fakta MU yang NONE (calls=%s)\n' "$MOCK_CALLS"; fi
MOCK_CALLS=0; answer_question "jelaskan cara kerja fotosintesis"
if [[ "$MOCK_CALLS" == 1 ]]; then pass_i=$((pass_i+1)); else fail_i=$((fail_i+1)); printf 'GAGAL: pertanyaan umum tidak diteruskan ke Groq\n'; fi
unset -f jq
PRO_MODE=0

echo "Lulus: $pass_i   Gagal: $fail_i"
echo
echo "TOTAL integrasi: $((pass_i + fail_i))   Lulus: $pass_i   Gagal: $fail_i"
(( fail_i == 0 ))

(( rc_faq == 0 && fail_d == 0 ))
