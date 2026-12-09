#!/usr/bin/env bash
#pengayaan DB Meowford University (MU) - deterministik (tanpa rand/waktu), idempoten.
#baca: meowford_generator/data/{prodi,matakuliah,mahasiswa}.txt, katalog_topik_prodi.txt,
#           DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv (kelompok tarif, fakultas).
#tnulis: DATABASE/BIAYA_LAIN_PER_PRODI.csv, KURIKULUM_MATA_KULIAH_PER_PRODI.csv,
#           REKAP_MAHASISWA_PRODI_ANGKATAN_STATUS.csv, KRITERIA_STATUS_MAHASISWA.csv,
#           PROFIL_PRODI.csv, JALUR_MASUK_DAN_KUOTA.csv, FASILITAS_LABORATORIUM_PRODI.csv,
#           KALENDER_PER_JENJANG.csv, KONTAK_PROGRAM_STUDI.csv
#updare isi (header tetap): TARIF_SPP_SEMUA_PROGRAM_STUDI.csv
#backup file lama: meowford_generator/cadangan_pengayaan/ (dibuat sekali, gak ditimpa).
# usafge: bash meowford_generator/enrich_database.sh [AWK_BIN]
set -euo pipefail
export LC_ALL=C

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
DB="$ROOT/Meowford_University/DATABASE"
GEN="$SCRIPT_DIR/data"
KAT="$SCRIPT_DIR/katalog_topik_prodi.txt"
CAD="$SCRIPT_DIR/cadangan_pengayaan"
AWK_BIN="${1:-${AWK_BIN:-awk}}"
SNAP="2026-09-30"

DIR_CSV="$DB/DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv"
TARIF_CSV="$DB/TARIF_SPP_SEMUA_PROGRAM_STUDI.csv"
for f in "$GEN/prodi.txt" "$GEN/matakuliah.txt" "$GEN/mahasiswa.txt" "$KAT" "$DIR_CSV" "$TARIF_CSV"; do
  [[ -r "$f" ]] || { echo "error: berkas gak ditemuin: $f" >&2; exit 1; }
done

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir -p "$CAD"
[[ -e "$CAD/TARIF_SPP_SEMUA_PROGRAM_STUDI.csv.bak" ]] || cp -p "$TARIF_CSV" "$CAD/TARIF_SPP_SEMUA_PROGRAM_STUDI.csv.bak"

#pustaka awk
cat > "$TMP/lib.awk" <<'LIB'
function hs(s, m,   i, v, CH) {            # hash deterministik 0..m-1
  CH = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz- _"
  v = 17
  for (i = 1; i <= length(s); i++) v = (v * 37 + index(CH, substr(s, i, 1))) % 1000003
  return v % m
}
function rp(n,   s, o, i) {                 # 1500000 -> Rp1.500.000
  s = sprintf("%d", n); o = ""
  while (length(s) > 3) { o = "." substr(s, length(s) - 2) o; s = substr(s, 1, length(s) - 3) }
  return "Rp" s o
}
function rnd10(n) { return int((n + 9) / 10) * 10 }
LIB

# peta prodi -> kelompok tarif
#outpput: kode|kelompok_tarif|kode_fakultas|nama_fakultas|email_fakultas
"$AWK_BIN" -F',' '
NR == 1 { for (i = 1; i <= NF; i++) { h = $i; sub(/\r$/, "", h); c[h] = i }; next }
{ for (i = 1; i <= NF; i++) sub(/\r$/, "", $i)
  print $c["kode_prodi"] "|" $c["kelompok_tarif"] "|" $c["kode_fakultas"] "|" $c["nama_fakultas"] "|" $c["email_akademik_fakultas"] }
' "$DIR_CSV" > "$TMP/dir_map.txt"
[[ "$(wc -l < "$TMP/dir_map.txt")" -eq 73 ]] || { echo "Kesalahan: direktori harus 73 prodi" >&2; exit 2; }

#1. tarif (isi baru)
"$AWK_BIN" -F'|' -v OFS=',' -f "$TMP/lib.awk" -v dirmap="$TMP/dir_map.txt" -f /dev/stdin "$TARIF_CSV" > "$TMP/tarif.lf" <<'AWK'
BEGIN {
  FS = ","
  split("VOKASI=900000,1800000,3600000,5000000|PENDIDIKAN=1000000,1800000,3600000,5000000|SOSIAL_HUMANIORA=1000000,2000000,4000000,5500000|BISNIS=1000000,2000000,4200000,5800000|PERTANIAN=1000000,2000000,4400000,6000000|SAINS=1000000,2000000,4400000,6200000|TEKNIK=1000000,2000000,4600000,6400000|DESAIN=1200000,2400000,5000000,7000000|KESEHATAN=1500000,3000000,5500000,8000000|KEDOKTERAN=2000000,4000000,8000000,12000000", g, "|")
  for (i = 1; g[i] != ""; i++) { split(g[i], a, "="); K[a[1]] = a[2] }
  split("FT11=10000000|FT12=11000000|FT13=17500000|FEB05=10500000|FEB06=10000000|FEB07=17000000|FH02=9000000|FH03=16000000|FISIP06=8500000|FK02=18000000|FK03=12500000|FIKES06=9000000|FIKES07=8500000|FIKES08=10000000|FKIP09=8500000|FKIP10=8500000|FAPERTA07=8500000|FST07=11000000|FPSI02=12000000", t, "|")
  for (i = 1; t[i] != ""; i++) { split(t[i], a, "="); TT[a[1]] = a[2] }
  while ((getline ln < dirmap) > 0) { split(ln, a, "|"); KEL[a[1]] = a[2] }
  close(dirmap)
}
function num(s,   x) { x = s; gsub(/[^0-9]/, "", x); return x + 0 }
{
  sub(/\r$/, "")
  if (NR == 1) { for (i = 1; i <= NF; i++) c[$i] = i; print; next }
  if (NF != 17) { print "Kesalahan: baris tarif tidak 17 kolom: " NR > "/dev/stderr"; bad = 1; exit 3 }
  k = $c["kode_prodi"]; kel = KEL[k]
  if ($c["skema_tarif"] == "PAKET_SPP_1_SAMPAI_7" && kel in K && kel != "TEKNIK_INFORMATIKA") {
    split(K[kel], s, ",")
    if (s[4] + 0 >= num($c["spp_5_per_semester"])) { print "Kesalahan: SPP 4 >= SPP 5 untuk " k > "/dev/stderr"; bad = 1; exit 4 }
    for (i = 1; i <= 4; i++) $c["spp_" i "_per_semester"] = rp(s[i])
  } else if ($c["skema_tarif"] == "TARIF_TETAP_PROGRAM" && (k in TT)) {
    $c["tarif_tetap_per_semester"] = rp(TT[k])
  }
  print
}
END { if (bad) exit bad }
AWK
sed 's/$/\r/' "$TMP/tarif.lf" > "$TMP/tarif.csv"
cp "$TMP/tarif.csv" "$TARIF_CSV"

#2. biaya lain
{
  printf 'kode_prodi,nama_program_studi,jenjang,kelompok_tarif,biaya_praktikum_per_semester,biaya_kerja_praktik_atau_praktik_riset,biaya_ujian_akhir,biaya_wisuda,biaya_almamater_dan_atribut,biaya_asuransi_mahasiswa_per_tahun,sumber_data\n'
  "$AWK_BIN" -F'|' -v OFS=',' -f "$TMP/lib.awk" -v dirmap="$TMP/dir_map.txt" -f /dev/stdin "$GEN/prodi.txt" <<'AWK'
BEGIN {
  split("TEKNIK=750,1000,1250,900,450,120|TEKNIK_INFORMATIKA=650,900,1200,900,450,120|SAINS=700,900,1100,900,450,120|KESEHATAN=1000,1500,1500,950,500,150|KEDOKTERAN=2000,3000,2500,1000,600,200|PROFESI_DOKTER=2500,4000,3000,1000,600,250|PROFESI_KESEHATAN=1500,2500,2000,950,500,200|BISNIS=400,800,1000,900,450,100|SOSIAL_HUMANIORA=350,700,1000,900,450,100|PENDIDIKAN=400,900,1000,900,450,100|PERTANIAN=800,1200,1250,900,450,120|DESAIN=900,1000,1250,900,450,120|VOKASI=600,1100,900,800,400,100|PASCASARJANA=0,1500,2500,1000,500,120|PASCASARJANA_KEDOKTERAN=1200,2000,3000,1000,500,150|PASCASARJANA_KESMAS=500,1500,2500,1000,500,150|DOKTOR=0,2500,5000,1200,500,150", g, "|")
  for (i = 1; g[i] != ""; i++) { split(g[i], a, "="); B[a[1]] = a[2] }
  while ((getline ln < dirmap) > 0) { split(ln, a, "|"); KEL[a[2] SUBSEP a[1]] = 1; K2[a[1]] = a[2] }
  close(dirmap)
}
{
  kel = K2[$2]; split(B[kel], b, ",")
  v = ""
  for (i = 1; i <= 6; i++) v = v "," rp(b[i] * 1000)
  print $2, $3, $5, kel substr(v, 1) ",INTERNAL MU - biaya Lain per prodi"
}
AWK
} | sed 's/$/\r/' > "$TMP/biaya.csv"
cp "$TMP/biaya.csv" "$DB/BIAYA_LAIN_PER_PRODI.csv"

#3.kurkulum
{
  printf 'kode_mk,kode_prodi,nama_program_studi,jenjang,semester,nama_mata_kuliah,sks,jenis_mata_kuliah,prasyarat,sumber_data\n'
  "$AWK_BIN" -F'|' -v OFS=',' -v prodi="$GEN/prodi.txt" -f /dev/stdin "$GEN/matakuliah.txt" <<'AWK'
BEGIN {
  while ((getline ln < prodi) > 0) { split(ln, a, "|"); KD[a[1]] = a[2]; NM[a[1]] = a[3]; JN[a[1]] = a[5] }
  close(prodi)
}
{
  kode = $1; nama = $2; sks = $3; sem = $4 + 0; pr = $5
  j = substr(kode, 9, 2) + 0                      # MU + prodi(3) + semester(2) + urut(2)
  pre = substr(kode, 1, 5)
  prev = pre sprintf("%02d%02d", sem - 1, j)
  req = "-"
  if (sem >= 2 && sem <= 7 && (j == 1 || j == 2)) req = prev
  else if (sem >= 2 && sem <= 6 && j == 4) req = prev
  else if (sem == 7 && j == 4) req = "Minimal 100 SKS lulus"
  else if (sem == 8 && j == 4) req = pre "0707;Minimal 120 SKS lulus"
  else if (sem == 8 && j == 5) req = pre "0707"
  jenis = "Wajib"
  if ((sem == 5 && j == 2) || (sem == 6 && j == 2) || (sem == 7 && j == 3) || (sem == 6 && j == 7)) jenis = "Pilihan"
  nm = nama; gsub(/,/, " ", nm)
  print kode, KD[pr], NM[pr], JN[pr], sem, nm, sks, jenis, req, "INTERNAL MU - Kurikulum Mata Kuliah per Program Studi"
}
AWK
} | sed 's/$/\r/' > "$TMP/kurikulum.csv"
cp "$TMP/kurikulum.csv" "$DB/KURIKULUM_MATA_KULIAH_PER_PRODI.csv"

#4. rekap
{
  printf 'kode_prodi,nama_program_studi,jenjang,angkatan,status,semester_aktif,jumlah_mahasiswa,sumber_data,snapshot\n'
  "$AWK_BIN" -F'|' -v prodi="$GEN/prodi.txt" -v snap="$SNAP" -f /dev/stdin "$GEN/mahasiswa.txt" <<'AWK' | LC_ALL=C sort | cut -d'|' -f5-
BEGIN {
  while ((getline ln < prodi) > 0) { split(ln, a, "|"); KD[a[1]] = a[2]; NM[a[1]] = a[3]; JN[a[1]] = a[5] }
  close(prodi)
  n = split("Aktif,Terdaftar,Cuti Akademik,Terminal Kuliah,Evaluasi Studi,Lulus,Pindah,Mengundurkan Diri,Gagal Studi/Drop Out,Tidak Terdaftar", so, ",")
  for (i = 1; i <= n; i++) SOI[so[i]] = i
}
{ C[$6 "|" $7 "|" $8 "|" $10]++ }
END {
  for (k in C) {
    split(k, a, "|")
    key = sprintf("%05d|%04d|%02d|%02d", a[1], a[2], SOI[a[3]], a[4])
    printf "%s|%s,%s,%s,%s,%s,%d,%d,INTERNAL MU - Rekap Mahasiswa per Program Studi,%s\n", key, KD[a[1]], NM[a[1]], JN[a[1]], a[2], a[3], a[4], C[k], snap
  }
}
AWK
} | sed 's/$/\r/' > "$TMP/rekap.csv"
cp "$TMP/rekap.csv" "$DB/REKAP_MAHASISWA_PRODI_ANGKATAN_STATUS.csv"

#5. Kriteria
"$AWK_BIN" -F'|' '{ c[$8]++ } END { for (k in c) print k "|" c[k] }' "$GEN/mahasiswa.txt" | LC_ALL=C sort > "$TMP/status_count.txt"
{
  printf 'status,jumlah_mahasiswa_tercatat,kriteria_status,batas_dan_ketentuan,tindak_lanjut,sumber_data\n'
  "$AWK_BIN" -F'|' -f /dev/stdin "$TMP/status_count.txt" <<'AWK'
BEGIN {
  OFS = ","
  R["Aktif"]     = "Sudah menyelesaikan registrasi administrasi (pembayaran SPP) dan registrasi akademik (pengisian KRS) pada semester berjalan.|Masa studi maksimal 14 semester; semester cuti dan terminal kuliah tidak dihitung.|Mengikuti perkuliahan, ujian, dan evaluasi studi sesuai kalender akademik."
  R["Terdaftar"] = "Sudah menyelesaikan registrasi administrasi tetapi belum menyelesaikan registrasi akademik sehingga belum berstatus Aktif.|Kategori tersendiri dan tidak dihitung sebagai mahasiswa Aktif.|Menyelesaikan registrasi akademik (KRS) agar berstatus Aktif."
  R["Tidak Terdaftar"] = "Belum melakukan registrasi administrasi pada semester berjalan.|Tidak registrasi lebih dari 2 semester secara kumulatif atau berturut-turut dapat dikenai status Gagal Studi atau Drop Out.|Segera menyelesaikan registrasi atau mengajukan cuti akademik pada masa pengajuan."
  R["Cuti Akademik"] = "Penundaan studi satu semester atas izin Rektor; diajukan paling lambat 1 bulan setelah masa daftar ulang berakhir dan tanpa biaya pendidikan.|Maksimal 4 semester untuk vokasi dan sarjana serta 2 semester untuk pascasarjana; tidak dihitung masa studi.|Mengajukan cuti secara online per semester dengan persetujuan tertulis Rektor."
  R["Terminal Kuliah"] = "Penundaan registrasi satu semester atas izin Rektor; diajukan setelah lewat 1 bulan dari berakhirnya masa daftar ulang dan dikenai biaya pendidikan.|Maksimal 4 semester untuk vokasi dan sarjana serta 2 semester untuk pascasarjana; tidak dihitung masa studi.|Mengajukan secara online per semester dengan persetujuan Rektor."
  R["Evaluasi Studi"] = "Belum memenuhi persyaratan keberhasilan studi pada evaluasi akhir tahun pertama, kedua, ketiga, atau keempat.|Evaluasi dilakukan pada akhir tahun ke-1 sampai ke-4, setelah mencapai 144 SKS, dan pada akhir batas 14 semester.|Menerima pemberitahuan akademik dan pembimbingan; yg tidak memenuhi syarat tidak dapat melanjutkan studi."
  R["Gagal Studi/Drop Out"] = "Melampaui batas studi 14 semester aktif, atau tidak registrasi lebih dari 2 semester, atau tidak memenuhi persyaratan evaluasi studi.|Ditetapkan melalui proses yg ditetapkan universitas.|Tidak dapat melanjutkan studi; informasi lanjutan melalui bagian akademik."
  R["Mengundurkan Diri"] = "Mahasiswa yg mengajukan pengunduran diri secara tertulis dan telah ditetapkan statusnya.|Pengunduran diri diproses melalui fakultas dan unit akademik.|Menyelesaikan administrasi akademik dan keuangan."
  R["Pindah"] = "Mahasiswa yg telah ditetapkan pindah ke perguruan tinggi lain atas usulan Dekan melalui Surat Keputusan Rektor.|Dapat diajukan setelah mengikuti kegiatan akademik minimal 2 semester; yg telah ditetapkan pindah tidak dapat diterima kembali di MU.|Mengajukan permohonan tertulis kepada Dekan."
  R["Lulus"] = "Menyelesaikan seluruh mata kuliah pada struktur kurikulum MU (56 mata kuliah, 144 SKS), IPK minimal 2,00, tanpa nilai E, dan lulus tugas akhir.|Masa studi tercepat 8 semester aktif; batas maksimal 14 semester.|Yudisium dan wisuda sesuai jadwal universitas."
}
{
  st = $1
  if (!(st in R)) next
  split(R[st], a, "|")
  printf "%s,%s,\"%s\",\"%s\",\"%s\",INTERNAL MU - Kriteria Status Mahasiswa\n", st, $2, a[1], a[2], a[3]
}
END {
  printf "Calon Mahasiswa,,\"pendaftar jalur masuk (JPM, UTM, SMM, seleksi pascasarjana, atau seleksi profesi) beserta calon yg membuat akun PMB tetapi tidak mendaftar ke jalur masuk manapun.\",\"Berada di luar 50.000 mahasiswa tercatat; yg telah daftar ulang menjadi mahasiswa angkatan baru.\",\"Mengikuti tahapan seleksi dan daftar ulang sesuai kalender penerimaan.\",INTERNAL MU - Kriteria Status Mahasiswa\n"
}
AWK
} | sed 's/$/\r/' > "$TMP/kriteria.csv"
cp "$TMP/kriteria.csv" "$DB/KRITERIA_STATUS_MAHASISWA.csv"

#6. profil
#jumlah mahasiswa per prodi per angkatan -> daya tampung
"$AWK_BIN" -F'|' '{ c[$6 "|" $7]++; if ($7 == 2026) n26[$6]++ } END { for (k in c) { split(k, a, "|"); if (c[k] > m[a[1]]) m[a[1]] = c[k] } for (p in m) print p "|" m[p] "|" (n26[p] + 0) }' "$GEN/mahasiswa.txt" | LC_ALL=C sort > "$TMP/intake.txt"

"$AWK_BIN" -F'|' -f "$TMP/lib.awk" -v dirmap="$TMP/dir_map.txt" -v intake="$TMP/intake.txt" -v kat="$KAT" -v snap="$SNAP" -f /dev/stdin "$GEN/prodi.txt" > "$TMP/profil_pipe.txt" <<'AWK'
BEGIN {
  while ((getline ln < dirmap) > 0) { split(ln, a, "|"); FK[a[1]] = a[3] }
  close(dirmap)
  while ((getline ln < intake) > 0) { split(ln, a, "|"); MX[a[1]] = a[2] + 0 }
  close(intake)
  while ((getline ln < kat) > 0) {
    if (ln ~ /^#/ || ln == "") continue
    n = split(ln, a, "|"); GL[a[1]] = a[2]; KR[a[1]] = a[7]
  }
  close(kat)
}
{
  num = $1; kode = $2; nama = $3; jn = $5
  r = hs(kode "AKR", 100); ak = (r < 22 ? "Unggul" : (r < 72 ? "Baik Sekali" : "Baik"))
  hingga = 2027 + hs(kode "THN", 5)
  if (jn == "S2") th = 2004 + hs(kode "BRD", 16); else if (jn == "S3") th = 2010 + hs(kode "BRD", 12)
  else if (jn == "Profesi") th = 2008 + hs(kode "BRD", 12); else th = 1996 + hs(kode "BRD", 24)
  daya = rnd10(MX[num] * 1.15)
  if (jn == "D3") { normal = 6; fin = "Tugas Akhir" }
  else if (jn == "D4") { normal = 8; fin = "Skripsi Terapan" }
  else if (jn == "S1") { normal = 8; fin = "Skripsi" }
  else if (jn == "S2") { normal = 4; fin = "Tesis" }
  else if (jn == "S3") { normal = 6; fin = "Disertasi" }
  else { normal = (kode == "FK02" ? 4 : 2); fin = "Karya Akhir Profesi" }
  syarat = "Menyelesaikan 56 mata kuliah (144 SKS) pada struktur kurikulum MU tanpa nilai E, IPK minimal 2,00, lulus " fin ", dan bebas tanggungan administrasi dan keuangan"
  print kode "|" nama "|" FK[kode] "|" jn "|" ak "|" hingga "|" th "|" GL[kode] "|" daya "|" normal "|14|" syarat "|" KR[kode] "|" num
}
AWK
{
  printf 'kode_prodi,nama_program_studi,kode_fakultas,jenjang,akreditasi,akreditasi_berlaku_hingga,tahun_berdiri,gelar_lulusan,daya_tampung_per_angkatan,masa_studi_normal_semester,batas_studi_maksimal_semester,syarat_lulus,prospek_karier,sumber_data\n'
  "$AWK_BIN" -F'|' '{ gsub(/;/, ",", $13); k = $13; printf "%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,\"%s\",\"%s\",INTERNAL MU - Profil Program Studi\n", $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, k }' "$TMP/profil_pipe.txt"
} | sed 's/$/\r/' > "$TMP/profil.csv"
cp "$TMP/profil.csv" "$DB/PROFIL_PRODI.csv"

#7. jalur
{
  printf 'kode_prodi,nama_program_studi,jenjang,tahun_akademik,jalur,kuota,jumlah_pendaftar,jumlah_lulus_seleksi,jumlah_daftar_ulang,jumlah_tidak_daftar_ulang,sumber_data\n'
  "$AWK_BIN" -F'|' -f "$TMP/lib.awk" -v intake="$TMP/intake.txt" -f /dev/stdin "$TMP/profil_pipe.txt" <<'AWK'
BEGIN {
  while ((getline ln < intake) > 0) { split(ln, a, "|"); N26[a[1]] = a[3] + 0 }
  close(intake)
  SRC = "INTERNAL MU - Jalur Masuk dan Kuota"
}
function baris(kode, nama, jn, jalur, q, fac, du,   pd, ls) {
  ls = du + int(du * (8 + hs(kode jalur "LS", 9)) / 100) + 1
  if (du == 0) ls = 0
  pd = int(q * fac / 10) + ls
  printf "%s,%s,%s,2026/2027,%s,%d,%d,%d,%d,%d,%s\n", kode, nama, jn, jalur, q, pd, ls, du, ls - du, SRC
}
{
  kode = $1; nama = $2; jn = $4; D = $9 + 0; num = $14
  A = N26[num]; fac = 20 + hs(kode "FAC", 40)
  if (kode == "FK01") fac = 110
  if (jn == "S1" || jn == "D3" || jn == "D4") {
    q1 = int(D * 30 / 100); q2 = int(D * 40 / 100); q3 = D - q1 - q2
    d1 = int(A * 30 / 100); d2 = int(A * 40 / 100); d3 = A - d1 - d2
    baris(kode, nama, jn, "JPM (SNBP)", q1, fac, d1)
    baris(kode, nama, jn, "UTM (SNBT)", q2, fac, d2)
    baris(kode, nama, jn, "SMM (Seleksi Mandiri)", q3, fac, d3)
  } else {
    pn = (jn == "Profesi" ? "Seleksi Profesi" : "Seleksi Pascasarjana")
    q1 = int(D / 2); q2 = D - q1
    d1 = int(A / 2); d2 = A - d1
    baris(kode, nama, jn, pn " Gelombang 1", q1, fac, d1)
    baris(kode, nama, jn, pn " Gelombang 2", q2, fac, d2)
  }
  tj = 3 + hs(kode "TJ", int(D / 10) + 4)
  printf "%s,%s,%s,2026/2027,Tanpa Jalur Masuk,0,%d,0,0,0,%s\n", kode, nama, jn, tj, SRC
}
AWK
} | sed 's/$/\r/' > "$TMP/jalur.csv"
cp "$TMP/jalur.csv" "$DB/JALUR_MASUK_DAN_KUOTA.csv"

#8.fasilitas
{
  printf 'kode_prodi,nama_program_studi,jenis_fasilitas,nama_fasilitas,gedung,kapasitas_orang,sumber_data\n'
  "$AWK_BIN" -F'|' -f "$TMP/lib.awk" -v dirmap="$TMP/dir_map.txt" -v prodif="$GEN/prodi.txt" -f /dev/stdin "$KAT" <<'AWK'
BEGIN {
  while ((getline ln < dirmap) > 0) { split(ln, a, "|"); FK[a[1]] = a[3] }
  close(dirmap)
  while ((getline ln < prodif) > 0) { split(ln, a, "|"); NM[a[2]] = a[3] }
}
/^#/ || NF < 7 { next }
{
  kode = $1; n = split($6, f, ";")
  for (i = 1; i <= n; i++) {
    jenis = "Fasilitas Pendukung"
    if (f[i] ~ /^Laboratorium/) jenis = "Laboratorium"
    else if (f[i] ~ /^Studio/) jenis = "Studio"
    else if (f[i] ~ /^Rumah Sakit/) jenis = "Rumah Sakit Jejaring"
    else if (f[i] ~ /^Kebun|^Kandang|^Kolam|^Hutan|^Hatchery|^Kapal/) jenis = "Lapangan dan Unit Produksi"
    cap = 20 + 5 * hs(kode f[i], 21)
    printf "%s,%s,%s,%s,Gedung %s,%d,INTERNAL MU - Fasilitas dan Laboratorium Program Studi\n", kode, NM[kode], jenis, f[i], FK[kode], cap
  }
}
AWK
} | sed 's/$/\r/' > "$TMP/fasilitas.csv"
cp "$TMP/fasilitas.csv" "$DB/FASILITAS_LABORATORIUM_PRODI.csv"

#9. caLender
{
  printf 'jenjang,tahun_akademik,semester,kegiatan,tanggal_mulai,tanggal_selesai,sumber_data\n'
  "$AWK_BIN" -F'|' -f /dev/stdin /dev/null <<'AWK'
BEGIN {
  S = "INTERNAL MU - Kalender Akademik per Jenjang"
  # kegiatan|semester|mulai|selesai   (S1, D3, D4 mengikuti SK Rektor kalender TA 2026/2027)
  n = split("Pembayaran SPP mahasiswa lama|Gasal|2026-08-14|2026-09-03;Pengisian KRS dan perwalian|Gasal|2026-08-14|2026-09-04;Pengajuan cuti akademik|Gasal|2026-08-14|2026-09-18;Perkuliahan dimulai|Gasal|2026-09-07|2026-09-07;UTS|Gasal|2026-10-26|2026-10-30;UAS|Gasal|2026-12-28|2027-01-08;Input dan sanggah nilai|Gasal|2026-12-29|2027-01-15;Pembayaran SPP atau daftar ulang|Genap|2027-01-18|2027-02-26;Pengisian KRS dan bimbingan akademik|Genap|2027-01-18|2027-03-04;Pengajuan cuti akademik|Genap|2027-01-18|2027-03-25;Perkuliahan dimulai|Genap|2027-03-22|2027-03-22;UTS|Genap|2027-05-10|2027-05-28;UAS|Genap|2027-07-26|2027-08-06", e, ";")
  split("S1 D3 D4", J, " ")
  for (j = 1; j <= 3; j++) for (i = 1; i <= n; i++) { split(e[i], a, "|"); printf "%s,2026/2027,%s,%s,%s,%s,%s\n", J[j], a[2], a[1], a[3], a[4], S }
  # pascasarjana dan profesi: jadwal tersendiri (perkuliahan satu minggu lebih lambat)
  m = split("Pembayaran SPP mahasiswa lama|Gasal|2026-08-17|2026-09-10;Pengisian KRS dan bimbingan|Gasal|2026-08-17|2026-09-11;Pengajuan cuti akademik|Gasal|2026-08-17|2026-09-18;Perkuliahan dimulai|Gasal|2026-09-14|2026-09-14;UTS|Gasal|2026-11-02|2026-11-06;UAS|Gasal|2027-01-04|2027-01-15;Input nilai|Gasal|2027-01-05|2027-01-22;Pembayaran SPP atau daftar ulang|Genap|2027-01-25|2027-03-05;Pengisian KRS dan bimbingan|Genap|2027-01-25|2027-03-11;Pengajuan cuti akademik|Genap|2027-01-25|2027-03-25;Perkuliahan dimulai|Genap|2027-03-29|2027-03-29;UTS|Genap|2027-05-17|2027-05-28;UAS|Genap|2027-08-02|2027-08-13", p, ";")
  split("S2 S3 Profesi", Q, " ")
  for (j = 1; j <= 3; j++) for (i = 1; i <= m; i++) {
    split(p[i], a, "|"); kg = a[1]
    if (Q[j] == "Profesi") { if (kg == "UTS") kg = "Ujian tengah blok"; if (kg == "UAS") kg = "Ujian akhir blok"; if (kg == "Perkuliahan dimulai") kg = "Blok atau stase dimulai" }
    printf "%s,2026/2027,%s,%s,%s,%s,%s\n", Q[j], a[2], kg, a[3], a[4], S
  }
}
AWK
} | sed 's/$/\r/' > "$TMP/kalender.csv"
cp "$TMP/kalender.csv" "$DB/KALENDER_PER_JENJANG.csv"

#10.kontak prodi
{
  printf 'kode_prodi,nama_program_studi,kode_fakultas,email_program_studi,lokasi_layanan,jam_layanan,sumber_data\n'
  "$AWK_BIN" -F'|' -v dirmap="$TMP/dir_map.txt" -f /dev/stdin "$GEN/prodi.txt" <<'AWK'
BEGIN { while ((getline ln < dirmap) > 0) { split(ln, a, "|"); FK[a[1]] = a[3] }; close(dirmap) }
{
  kode = $2; lk = tolower(kode)
  jam = ($5 == "S2" || $5 == "S3" ? "Senin sampe Jumat 09.00-16.00 WIB" : "Senin sampe Jumat 08.00-16.00 WIB")
  printf "%s,%s,%s,%s@meowford.ac.id,Sekretariat Program Studi Gedung %s,%s,INTERNAL MU - Kontak program studi\n", kode, $3, FK[kode], lk, FK[kode], jam
}
AWK
} | sed 's/$/\r/' > "$TMP/kontak_prodi.csv"
cp "$TMP/kontak_prodi.csv" "$DB/KONTAK_PROGRAM_STUDI.csv"

echo "pengayaan selesai. berkas ditulis ke: ${DB#"$ROOT"/}"
for f in TARIF_SPP_SEMUA_PROGRAM_STUDI BIAYA_LAIN_PER_PRODI KURIKULUM_MATA_KULIAH_PER_PRODI REKAP_MAHASISWA_PRODI_ANGKATAN_STATUS KRITERIA_STATUS_MAHASISWA PROFIL_PRODI JALUR_MASUK_DAN_KUOTA FASILITAS_LABORATORIUM_PRODI KALENDER_PER_JENJANG KONTAK_PROGRAM_STUDI; do
  printf '  %-45s %6s baris  md5 %s\n' "$f.csv" "$(wc -l < "$DB/$f.csv")" "$(md5sum "$DB/$f.csv" | cut -c1-12)"
done
