# data_engine.awk - pencarian data terstruktur GattoCode (POSIX awk: mawk/gawk).
# Env: MODE=query|facts|check, QRAW, F_DIR, F_STAT, F_TARIF, F_KONTAK, F_MHS, F_PRODI, F_PROFIL,
#      F_KUR, F_BIAYA, F_PPRODI, F_AKADEMIK, F_KAPRODI, F_JADWAL_PRODI, F_JALUR, F_FASIL, F_KALJEN, F_KONPRODI, F_KRIT, F_REKAP, F_MATRIX
# Keluaran query: status (ANSWER|LOCAL|NONE), jawaban, "@@SUMBER@@", lalu baris Sumber/Catatan.
# Tabel CSV dibaca generik ke V[tabel, baris, kolom]; kolom dirujuk lewat nama header.

# ---------------------------------- utilitas ---------------------------------
function trim(s) { sub(/^[ \t\r\n]+/, "", s); sub(/[ \t\r\n]+$/, "", s); return s }

function thousands(n,   s, out) {
  s = (n + 0) ""
  while (length(s) > 3) { out = "." substr(s, length(s) - 2) out; s = substr(s, 1, length(s) - 3) }
  return s out
}

# huruf kecil, simbol -> spasi, huruf dan angka dipisah ("FT07" -> "ft 07")
function norm(s,   i, c, p, out) {
  s = tolower(s); gsub(/[^a-z0-9]+/, " ", s)
  for (i = 1; i <= length(s); i++) {
    c = substr(s, i, 1)
    if (p != "" && p != " " && c != " " && ((p ~ /[0-9]/) != (c ~ /[0-9]/))) out = out " "
    out = out c; p = c
  }
  gsub(/karir/, "karier", out)
  # Normalisasi ejaan umum pada nama prodi.
  gsub(/akutansi/, "akuntansi", out)
  gsub(/akuntasi/, "akuntansi", out)
  gsub(/ +/, " ", out); return trim(out)
}

# Jarak edit Levenshtein dengan toleransi pertukaran dua huruf bersebelahan.
# Dipakai hanya saat nama prodi tidak ditemukan secara persis.
function edit_distance(a, b,   i, j, la, lb, cost, v) {
  split("", ED)
  la = length(a); lb = length(b)
  for (i = 0; i <= la; i++) ED[i,0] = i
  for (j = 0; j <= lb; j++) ED[0,j] = j
  for (i = 1; i <= la; i++) {
    for (j = 1; j <= lb; j++) {
      cost = (substr(a,i,1) == substr(b,j,1)) ? 0 : 1
      v = ED[i-1,j] + 1
      if (ED[i,j-1] + 1 < v) v = ED[i,j-1] + 1
      if (ED[i-1,j-1] + cost < v) v = ED[i-1,j-1] + cost
      if (i > 1 && j > 1 && substr(a,i,1) == substr(b,j-1,1) && substr(a,i-1,1) == substr(b,j,1))
        if (ED[i-2,j-2] + 1 < v) v = ED[i-2,j-2] + 1
      ED[i,j] = v
    }
  }
  return ED[la,lb]
}

# satu baris CSV (mendukung kolom ber-kutip) -> arr[1..n]; mengembalikan n
function csvsplit(line, arr,   n, i, c, q, cur) {
  sub(/\r$/, "", line)
  for (i = 1; i <= length(line); i++) {
    c = substr(line, i, 1)
    if (q) { if (c != "\"") cur = cur c; else if (substr(line, i + 1, 1) == "\"") { cur = cur c; i++ } else q = 0 }
    else if (c == "\"") q = 1
    else if (c == ",") { arr[++n] = cur; cur = "" }
    else cur = cur c
  }
  arr[++n] = cur
  return n
}

function fmtdate(d,   p, m) {
  split("Januari Februari Maret April Mei Juni Juli Agustus September Oktober November Desember", m, " ")
  if (split(d, p, "-") == 3 && p[2] + 0 >= 1 && p[2] + 0 <= 12) return (p[3] + 0) " " m[p[2] + 0] " " p[1]
  return d
}

function readable(f) { if (f == "" || (getline _x < f) < 0) return 0; close(f); return 1 }

# baca CSV ke tabel t; need = kolom wajib (pisah koma). 1 = berhasil, 0 = hilang/format asing
function loadcsv(file, t, need,   line, f, n, i, h, seen, req, m, k) {
  if (file == "" || (getline line < file) < 0) return 0
  n = csvsplit(line, f)
  for (i = 1; i <= n; i++) {
     h[i] = trim(f[i])
     sub(/^\357\273\277/, "", h[i])
     if (index(h[i], "email_akademik") == 1) h[i] = "email_akademik"
    seen[h[i]] = 1
  }
  m = split(need, req, ",")
  for (i = 1; i <= m; i++) if (!(req[i] in seen)) { close(file); return 0 }
  while ((getline line < file) > 0) {
    if (line ~ /^[ \t\r]*$/) continue
    split("", f); csvsplit(line, f); k = ++N[t]
    for (i = 1; i <= n; i++) V[t, k, h[i]] = f[i]
  }
  close(file)
  return N[t] > 0
}

# prodi.txt (pipe, tanpa header): kode numerik -> kode prodi | fakultas | jenjang
function loadprodi(file,   line, f) {
  if (file == "" || (getline line < file) < 0) return 0
  do {
    sub(/\r$/, "", line)
    if (split(line, f, "|") >= 5) { PN_KD[f[1]] = f[2]; PN_FK[f[1]] = f[4]; PN_JN[f[1]] = f[5] }
  } while ((getline line < file) > 0)
  close(file); return 1
}

function D(i, c) { return V["dir", i, c] }     # direktori prodi
function S(j, c) { return V["stat", j, c] }    # statistik
function has(w) { return index(Q, " " w " ") > 0 }
function anyin(s, list,   a, n, i) { n = split(list, a, ","); for (i = 1; i <= n; i++) if (index(s, " " a[i] " ")) return 1; return 0 }
function anyq(list) { return anyin(Q, list) }
function tokin(t, list) { return index("," list ",", "," t ",") > 0 }

function reply(status, text, src, note) {
  print status; print text; print "@@SUMBER@@"; print "Sumber: " src
  if (note != "") print "Catatan: " note
}
function snap() { return (SNAP != "") ? " (snapshot " fmtdate(SNAP) ")" : "" }
function nl(s) { return (s == "") ? "" : "\n" }

# -------------------------------- pengindeksan -------------------------------
function index_data(   i, k) {
  for (i = 1; i <= N["dir"]; i++) {
    k = D(i, "kode_fakultas")
    if (!(k in FN)) { FN[k] = D(i, "nama_fakultas"); FEM[k] = D(i, "email_akademik"); FK[++NFK] = k }
    PX[D(i, "kode_prodi")] = i
    SUMT += D(i, "jumlah_mahasiswa_tercatat"); SUMA += D(i, "jumlah_mahasiswa_aktif")
  }
  for (i = 1; i <= N["stat"]; i++) {
    k = S(i, "jenis_ringkasan"); ST[k SUBSEP S(i, "kode")] = i
    if (k == "UNIVERSITAS") U = i
    if (k == "FAKULTAS") NSF++
  }
  if (U) { UT = S(U, "jumlah_mahasiswa_tercatat") + 0; UA = S(U, "jumlah_mahasiswa_aktif") + 0; UP = S(U, "jumlah_program_studi") + 0; UNM = S(U, "nama") }
  SNAP = S(1, "snapshot")
  for (i = 1; i <= N["tarif"]; i++) TX[V["tarif", i, "kode_prodi"]] = i
  for (i = 1; i <= N["kon"]; i++) {
    if (index(V["kon", i, "email_unit"], "akademik.") == 1) KF[V["kon", i, "kode_unit"]] = i
    if (V["kon", i, "kode_unit"] == "KEU") KEUMAIL = V["kon", i, "email_unit"]
  }
}

# ------------------------- pengenalan isi pertanyaan -------------------------
# Mengisi: FC[]/NFC (fakultas), PC[]/NPC (indeks prodi), JEN (jenjang), ANG (angkatan)
function find_entities(   k, i, a, b, fn, pn, Q2, p, nc, cand, cn, drop, code_row, name_rows, nn, chosen, longest, row, facmatch, kept, filtered_cand, filtered_cn, qwords, qn, pw, pnw, start, wi, dist, edits, score, best_score, fuzzy_used, fuzzy_seen, base_name, fuzzy_names, exact_nc, max_exact_words, fuzzy_nc, fuzzy_cand, fuzzy_cn, fuzzy_best_words, use_fuzzy, level_rows) {
  Q2 = Q
  ENTITY_CONFLICT = 0
  ENTITY_SCOPE_CONFLICT = 0
  ENTITY_SCOPE_CONFLICT_LIST = ""
  for (k = 1; k <= NFK; k++) {                       # fakultas disebut lengkap
    fn = " " norm(FN[FK[k]]) " "
    if (index(Q, fn)) { FC[++NFC] = FK[k]; while ((p = index(Q2, fn)) > 0) Q2 = substr(Q2, 1, p) substr(Q2, p + length(fn)) }
  }

  # Kumpulkan nama prodi yang disebut secara persis terlebih dahulu.
  nc = 0
  for (i = 1; i <= N["dir"]; i++) {
    pn = " " norm(D(i, "nama_program_studi")) " "
    if (index(Q2, pn)) { cand[++nc] = i; cn[nc] = pn }
  }

  # Fallback fuzzy generik untuk seluruh prodi: maksimal satu salah ketik
  # (sisipan, penghapusan, penggantian, atau pertukaran dua huruf).
  # Nama pendek (<4 karakter) wajib cocok persis agar tidak salah memilih.
  # Jalankan juga ketika ada kecocokan persis yang hanya berupa subnama
  # (contoh: typo "Pendidikan" tidak boleh jatuh ke prodi "Matematika").
  exact_nc = nc
  max_exact_words = 0
  for (a = 1; a <= exact_nc; a++) {
    pn = norm(D(cand[a], "nama_program_studi"))
    split("", pw)
    pnw = split(pn, pw, " ")
    if (pnw > max_exact_words) max_exact_words = pnw
  }

  qn = split(trim(Q2), qwords, " ")
  best_score = 999; fuzzy_best_words = 0; fuzzy_nc = 0
  for (i = 1; i <= N["dir"]; i++) {
    pn = norm(D(i, "nama_program_studi"))
    split("", pw)
    pnw = split(pn, pw, " ")
    if (pnw == 0 || qn < pnw) continue
    for (start = 1; start <= qn - pnw + 1; start++) {
      edits = 0; score = 0; dist = 0
      for (wi = 1; wi <= pnw; wi++) {
        dist = edit_distance(qwords[start + wi - 1], pw[wi])
        if (dist == 0) continue
        if (dist > 1 || length(qwords[start + wi - 1]) < 4 || length(pw[wi]) < 4) {
          edits = 99
          break
        }
        edits++
        score += dist
        if (edits > 1) break
      }
      if (edits != 1) continue
      if (score < best_score || (score == best_score && pnw > fuzzy_best_words)) {
        best_score = score
        fuzzy_best_words = pnw
        fuzzy_nc = 0
        split("", fuzzy_cand); split("", fuzzy_cn); split("", fuzzy_seen)
      }
      if (score == best_score && pnw == fuzzy_best_words && !(i in fuzzy_seen)) {
        fuzzy_cand[++fuzzy_nc] = i
        fuzzy_cn[fuzzy_nc] = " " pn " "
        fuzzy_seen[i] = 1
      }
    }
  }

  # Ambil kandidat typo bila tidak ada kecocokan persis, atau kecocokan
  # typo lebih lengkap daripada potongan nama yang kebetulan cocok persis.
  use_fuzzy = (fuzzy_nc > 0 && (exact_nc == 0 || fuzzy_best_words > max_exact_words))
  if (use_fuzzy) {
    nc = 0; split("", cand); split("", cn)
    for (a = 1; a <= fuzzy_nc; a++) {
      cand[++nc] = fuzzy_cand[a]
      cn[nc] = fuzzy_cn[a]
    }
    fuzzy_used = 1
  }

  # Jika fakultas disebut, batasi kandidat prodi ke fakultas tersebut.
  # Ini mencegah dua prodi bernama sama dari fakultas berbeda tercampur.
  if (NFC && nc > 0) {
    kept = 0
    for (a = 1; a <= nc; a++) {
      facmatch = 0
      for (k = 1; k <= NFC; k++)
        if (D(cand[a], "kode_fakultas") == FC[k]) facmatch = 1
      if (facmatch) {
        filtered_cand[++kept] = cand[a]
        filtered_cn[kept] = cn[a]
      } else {
        ENTITY_SCOPE_CONFLICT_LIST = ENTITY_SCOPE_CONFLICT_LIST           (ENTITY_SCOPE_CONFLICT_LIST == "" ? "" : "; ")           D(cand[a], "nama_program_studi") " (" D(cand[a], "kode_prodi") ")"
      }
    }
    if (kept > 0) {
      split("", cand); split("", cn)
      for (a = 1; a <= kept; a++) { cand[a] = filtered_cand[a]; cn[a] = filtered_cn[a] }
      nc = kept
    } else {
      ENTITY_SCOPE_CONFLICT = 1
      nc = 0
    }
  }

  # Jika typo cocok dengan beberapa nama berbeda pada skor sama, jangan
  # menebak. Nama yang sama pada jenjang/fakultas berbeda tetap ditampilkan
  # sebagai beberapa prodi dan dapat dipersempit lewat kode/fakultas.
  if (fuzzy_used && nc > 1) {
    base_name = norm(D(cand[1], "nama_program_studi"))
    for (a = 2; a <= nc; a++) {
      pn = norm(D(cand[a], "nama_program_studi"))
      if (pn != base_name) {
        ENTITY_FUZZY_AMBIGUOUS = 1
        break
      }
    }
    if (ENTITY_FUZZY_AMBIGUOUS) {
      for (a = 1; a <= nc; a++) {
        pn = norm(D(cand[a], "nama_program_studi"))
        if (index(";" ENTITY_FUZZY_LIST ";", ";" pn " (" D(cand[a], "kode_prodi") ");") == 0)
          ENTITY_FUZZY_LIST = ENTITY_FUZZY_LIST (ENTITY_FUZZY_LIST == "" ? "" : "; ") D(cand[a], "nama_program_studi") " (" D(cand[a], "kode_prodi") ")"
      }
    }
  }

  nn = 0
  for (a = 1; a <= nc; a++) {
    drop = 0
    for (b = 1; b <= nc; b++)
      if (length(cn[b]) > length(cn[a]) && index(cn[b], cn[a])) drop = 1
    if (!drop) name_rows[++nn] = cand[a]
  }

  # Kode prodi tidak boleh mengalahkan nama prodi yang bertentangan.
  code_row = 0
  for (i = 1; i <= N["dir"]; i++)
    if (index(Q, " " norm(D(i, "kode_prodi")) " ")) { code_row = i; break }

  if (code_row && NFC) {
    facmatch = 0
    for (k = 1; k <= NFC; k++)
      if (D(code_row, "kode_fakultas") == FC[k]) facmatch = 1
    if (!facmatch) {
      ENTITY_SCOPE_CONFLICT = 1
      ENTITY_SCOPE_CONFLICT_LIST = D(code_row, "nama_program_studi") " (" D(code_row, "kode_prodi") ")"
      code_row = 0
    }
  }

  if (code_row) {
    if (nn > 0) {
      drop = 0
      for (a = 1; a <= nn; a++) {
        if (name_rows[a] == code_row) drop = 1
        ENTITY_NAME_LIST = ENTITY_NAME_LIST (ENTITY_NAME_LIST == "" ? "" : "; ") D(name_rows[a], "nama_program_studi") " (" D(name_rows[a], "kode_prodi") ")"
      }
      if (!drop) {
        ENTITY_CONFLICT = 1
        ENTITY_CODE = D(code_row, "kode_prodi")
        ENTITY_CODE_NAME = D(code_row, "nama_program_studi")
      }
    }
    PC[++NPC] = code_row
  } else {
    for (a = 1; a <= nn; a++) PC[++NPC] = name_rows[a]
  }

  if (!NPC && !NFC)                                  # kode fakultas, lalu nama tanpa kata "fakultas"
    for (k = 1; k <= NFK; k++) {
      fn = norm(FN[FK[k]]); sub(/^fakultas /, "", fn)
      if (index(Q, " " norm(FK[k]) " ") || (fn != "" && index(Q, " " fn " "))) FC[++NFC] = FK[k]
    }
  if (NPC) NFC = 0

  # Deteksi jenjang juga ketika nama prodi sudah cocok. Ini penting untuk
  # prodi bernama sama lintas jenjang, misalnya Akuntansi S1 dan Akuntansi D3.
  if (has("sarjana terapan") || has("d 4")) JEN = "D4"
  else if (has("s 1") || has("sarjana")) JEN = "S1"
  else if (has("s 2") || has("magister") || has("tesis")) JEN = "S2"
  else if (has("s 3") || has("doktor") || has("disertasi")) JEN = "S3"
  else if (has("d 3") || has("diploma")) JEN = "D3"
  else if (has("profesi")) JEN = "Profesi"

  if (NPC && JEN != "") {
    kept = 0; split("", level_rows)
    for (a = 1; a <= NPC; a++)
      if (D(PC[a], "jenjang") == JEN) level_rows[++kept] = PC[a]
    if (kept > 0) {
      split("", PC)
      NPC = 0
      for (a = 1; a <= kept; a++) PC[++NPC] = level_rows[a]
    } else {
      ENTITY_JENJANG_CONFLICT = 1
      for (a = 1; a <= NPC; a++)
        ENTITY_JENJANG_LIST = ENTITY_JENJANG_LIST (ENTITY_JENJANG_LIST == "" ? "" : "; ") pnama(PC[a])
      NPC = 0
    }
  }
  if (has("angkatan") || has("masuk"))               # angkatan (4 digit)
    for (i = 1; i <= NT; i++) if (TOK[i] ~ /^(19|20)[0-9][0-9]$/ && TOK[i] + 0 <= 2035) { ANG = TOK[i]; break }
}

# Status yang disebut -> STS[1..NS]; -1 bila "tidak aktif" (ambigu, serahkan ke FAQ)
function detect_status(   s, i, n, p, a) {
  s = Q
  # "Nonaktif" bukan satu status tersendiri pada dataset; jangan jatuh ke entri Aktif.
  if (has("nonaktif") || (has("tidak") && has("aktif")) || (has("bukan") && has("aktif"))) return -1
  n = split("Tidak Terdaftar=tidak terdaftar|Cuti Akademik=cuti akademik,cuti|Evaluasi Studi=evaluasi studi,evaluasi|Gagal Studi/Drop Out=gagal studi,drop out,dropout,putus kuliah|Mengundurkan Diri=mengundurkan diri,mundur,undur diri,resign|Terminal Kuliah=terminal kuliah,terminal|Pindah=pindah|Lulus=lulus,lulusan,alumni|Aktif=aktif|Terdaftar=terdaftar", p, "|")
  for (i = 1; i <= n; i++) {
    split(p[i], a, "=")
    if (anyin(s, a[2])) { STS[++NS] = a[1]; if (i == 1) gsub(/ tidak terdaftar /, " ", s) }
  }
  return NS
}

# "berapa/jumlah/total ... mahasiswa" (berdekatan), bukan "berapa lama/semester/sks/biaya ..."
function count_intent(   i, j, d) {
  if (has("mahasiswa baru") || has("mahasiswa lama")) return 0
  for (i = 1; i <= NT; i++) {
    if (!tokin(TOK[i], "berapa,jumlah,jumlahnya,total,banyak,banyaknya,brp")) continue
    if (tokin(TOK[i + 1], "lama,semester,sks,kali,biaya,tarif,hari,bulan,tahun,minggu,persen,ipk,ips,nilai,maksimal,minimal,batas,uang,spp,ukt,rp,rupiah,mata,matkul,kelas,sesi,jam,prodi,program,fakultas,jenjang,kapasitas,kamar,penghuni,asrama,luas,gedung,ruang")) continue
    for (j = 1; j <= NT; j++)
      if (tokin(TOK[j], "mahasiswa,mahasiswi,mhs,mhsw,lulusan,alumni") && (d = i - j) >= -4 && d <= 4) return 1
  }
  return 0
}

# ------------------------- hitung dari mahasiswa.txt -------------------------
# Memindai dataset: LV_T = total, LV[status] = jumlah, terfilter cakupan (+ ANG)
function live_count(type, key,   line, f, num) {
  split("", LV); LV_T = 0
  if (!MHS_OK) return 0
  while ((getline line < F_MHS) > 0) {
    if (split(line, f, "|") < 8) continue
    num = f[6]
    if (type == "FAK" && PN_FK[num] != key) continue
    if (type == "PRODI" && PN_KD[num] != key) continue
    if (type == "JEN" && PN_JN[num] != key) continue
    if (ANG != "" && f[7] != ANG) continue
    if (SEM != "" && f[10] + 0 != SEM + 0) continue
    LV_T++; LV[f[8]]++
  }
  close(F_MHS)
  return 1
}

# Data rekap saat ini memakai angkatan masuk dan status Lulus. Dataset belum
# menyimpan tahun/tanggal kelulusan, IPK akhir agregat, masa studi aktual, atau
# hasil tracer study. Cegah field yang tidak tersedia dijawab dengan proksi lain.

#  data ketua program studi (dipisahkan dari direktori dosen)
function answer_kaprodi(   i,p,r,out) {
  if (!NPC) return 0
  if (!(has("ketua") || has("kaprodi") || anyq("kepala prodi,kepala program studi,koordinator prodi,koordinator program studi,nip,nidn,nomor sk,masa jabatan,pangkat,golongan,jabatan fungsional"))) return 0
  if (!ld("kaprodi")) return 0
  for (i=1; i<=NPC && i<=3; i++) {
    p=D(PC[i],"kode_prodi"); r=IX["kaprodi",p]
    if (!r) continue
    out=out nl(out) "Ketua Program Studi " pnama(PC[i]) ":\n"
    out=out "Nama: " V["kaprodi",r,"nama_kaprodi"] "\n"
    out=out "NIP: " V["kaprodi",r,"nip"] "\nNIDN: " V["kaprodi",r,"nidn"] "\n"
    out=out "Nomor SK pengangkatan: " V["kaprodi",r,"nomor_sk_pengangkatan"] "\n"
    out=out "Masa jabatan: " fmtdate(V["kaprodi",r,"tanggal_mulai_jabatan"]) " sampai " fmtdate(V["kaprodi",r,"tanggal_akhir_jabatan"]) "\n"
    out=out "Jabatan struktural: " V["kaprodi",r,"jabatan_struktural"] "\nPangkat/golongan: " V["kaprodi",r,"pangkat_golongan"] "\n"
    out=out "Jabatan fungsional: " V["kaprodi",r,"jabatan_fungsional"] "\nPendidikan tertinggi: " V["kaprodi",r,"pendidikan_tertinggi"] "\n"
    out=out "Bidang keahlian: " V["kaprodi",r,"bidang_keahlian"] "\n"
    out=out "Email layanan prodi: " V["kaprodi",r,"email_layanan_prodi"] "\nLokasi kantor: " V["kaprodi",r,"lokasi_kantor"] "."
  }
  if (out=="") return 0
  reply("ANSWER",out more_note(),"KAPRODI_PER_PRODI.csv; DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv","Data ketua program studi dipisahkan dari direktori dosen. " NOTE)
  return 1
}

function dosen_scope_match(i,   j, hit) {
  if (NPC) {
    hit=0
    for (j=1;j<=NPC;j++)
      if (V["dosen",i,"kode_prodi"]==D(PC[j],"kode_prodi")) hit=1
    if (!hit) return 0
  } else if (NFC) {
    hit=0
    for (j=1;j<=NFC;j++)
      if (V["dosen",i,"kode_fakultas"]==FC[j]) hit=1
    if (!hit) return 0
  }

  if (JEN!="" && V["dosen",i,"jenjang_prodi"]!=JEN) return 0
  return 1
}

# ----------------------- pencarian jabatan fungsional dosen -------------------
function detect_jfa_rank() {
  if (has("asisten") && (has("ahli") || has("ahlien"))) return "AA"
  if (has("lektor") && has("kepala")) return "LK"
  if (has("lektor")) return "L"
  if ((has("guru") && has("besar")) || has("profesor") || has("professor")) return "GB"
  return ""
}

function jfa_label(code) {
  if (code == "AA") return "Asisten Ahli"
  if (code == "L") return "Lektor"
  if (code == "LK") return "Lektor Kepala"
  if (code == "GB") return "Guru Besar"
  return ""
}

function jfa_match(i, code, label) {
  if (code == "") return 1
  label = V["dosen",i,"jabatan_fungsional"]
  return (V["dosen",i,"kode_jabatan_fungsional"] == code || label == jfa_label(code))
}


# ---- dataset operasional dosen & kelas (analisis kebutuhan, beban kerja, evaluasi/riwayat/struktur JFA,
# bimbingan akademik, penelitian, penugasan mengajar, rencana kelas paralel). Cakupan: prodi > fakultas > universitas.
function ops_in(t, r,   j) {
  if (NPC) { for (j = 1; j <= NPC; j++) if (V[t, r, "kode_prodi"] == D(PC[j], "kode_prodi")) return 1; return 0 }
  if (NFC) { for (j = 1; j <= NFC; j++) if (V[t, r, "kode_fakultas"] == FC[j] || V[t, r, "kode_prodi"] ~ ("^" FC[j])) return 1; return 0 }
  return 1
}
function ops_scope(   j, s) {
  if (NPC) { for (j = 1; j <= NPC; j++) s = s (j > 1 ? "; " : "") pnama(PC[j]); return s }
  if (NFC) return FN[FC[1]]
  return "seluruh universitas"
}
function answer_ops(   t, r, j, sc, n, a, b, c, d, e, out, seen, ns, sem, nm, f, code, top, k) {
  sc = ops_scope()
  if (anyq("kebutuhan dosen,kekurangan dosen,kurang dosen,dosen tambahan,rasio dosen,rasio mahasiswa,analisis kebutuhan")) {
    if (!ld("kebutuhan")) return 0
    t = "kebutuhan"
    for (r = 1; r <= N[t]; r++) if (ops_in(t, r)) { n++; a += V[t,r,"dosen_eksisting"]; b += V[t,r,"dosen_tambahan"]; c += V[t,r,"dosen_final"]; d += V[t,r,"kebutuhan_puncak_sks"]; e = V[t,r,"rasio_mahasiswa_aktif_per_dosen"] }
    if (!n) return 0
    out = "Kebutuhan dosen " sc ": dosen eksisting " thousands(a) ", dosen tambahan " thousands(b) ", dosen final " thousands(c) "; kebutuhan puncak " thousands(d) " SKS" (n == 1 ? "; rasio mahasiswa aktif per dosen " e : "") " (" n " program studi)."
    reply("ANSWER", out, "ANALISIS_KEBUTUHAN_DOSEN_PER_PRODI.csv", NOTE); return 1
  }
  if (anyq("beban kerja,beban dosen,beban mengajar,beban sks,total beban,sks ekuivalen,status beban,audit beban,kapasitas pendidikan")) {
    if (!ld("beban")) return 0
    t = "beban"
    for (r = 1; r <= N[t]; r++) if (ops_in(t, r)) {
      sem = V[t,r,"semester_akademik"]; SN[sem]++; SS[sem] += V[t,r,"total_beban_sks_ekuivalen"]
      if (V[t,r,"status_beban_kerja"] != "Dalam batas kapasitas") over++
    }
    for (sem in SN) { out = out (out == "" ? "" : "; ") sem ": " SN[sem] " dosen, rata-rata total beban " sprintf("%.1f", SS[sem] / SN[sem]) " SKS ekuivalen"; n++ }
    if (!n) return 0
    reply("ANSWER", "Beban kerja dosen " sc " (TA 2026/2027) - " out ". Dosen di luar batas kapasitas: " (over + 0) ".", "BEBAN_KERJA_DOSEN.csv", NOTE); return 1
  }
  if (jfa_ctx_any() && anyq("evaluasi,kelengkapan,lengkap,tidak lengkap,kesesuaian,administrasi")) {
    if (!ld("evaljfa")) return 0
    t = "evaljfa"
    for (r = 1; r <= N[t]; r++) if (ops_in(t, r)) {
      n++; if (V[t,r,"status_administrasi_jfa"] == "Lengkap") a++
      if (V[t,r,"status_kesesuaian_pendidikan"] == "Sesuai") b++
      if (V[t,r,"status_kesesuaian_pangkat"] == "Sesuai") c++
    }
    if (!n) return 0
    reply("ANSWER", "Kelengkapan JFA pada " sc ": " a " dosen berstatus Lengkap dan " (n - a) " dosen belum lengkap, dari total " n " dosen. Kesesuaian pendidikan: " b " sesuai; kesesuaian pangkat: " c " sesuai.", "EVALUASI_KELENGKAPAN_JFA_DOSEN.csv", NOTE); return 1
  }
  if (anyq("riwayat jabatan,riwayat jfa,riwayat jenjang,riwayat kenaikan,perjalanan karier")) {
    if (!ld("riwayat")) return 0
    t = "riwayat"
    for (r = 1; r <= N[t]; r++) if (ops_in(t, r)) { n++; seen[V[t,r,"id_dosen"]] = 1; if (V[t,r,"status_riwayat"] == "Aktif") a++; else b++ }
    for (k in seen) ns++
    if (!n) return 0
    reply("ANSWER", "Riwayat JFA pada " sc ": " thousands(n) " catatan riwayat untuk " ns " dosen (" a " jabatan aktif dan " b " riwayat jenjang sebelumnya).", "RIWAYAT_JABATAN_FUNGSIONAL_DOSEN.csv", NOTE); return 1
  }
  if (anyq("pembimbing akademik,dosen pa,bimbingan akademik,pembimbingan akademik,kelompok bimbingan,dosen wali")) {
    if (!ld("bimbing")) return 0
    t = "bimbing"
    for (r = 1; r <= N[t]; r++) if (ops_in(t, r)) { n++; a += V[t,r,"jumlah_mahasiswa_kelompok"]; b += V[t,r,"sks_bimbingan"]; if (!(V[t,r,"nama_dosen_pembimbing"] in seen)) { seen[V[t,r,"nama_dosen_pembimbing"]] = 1; ns++; if (ns <= 3) top = top (top == "" ? "" : "; ") V[t,r,"nama_dosen_pembimbing"] } }
    if (!n) return 0
    reply("ANSWER", "Pembimbingan akademik " sc ": " n " kelompok bimbingan, " thousands(a) " mahasiswa, " ns " dosen pembimbing, total " b " SKS bimbingan. Contoh pembimbing: " top ".", "PEMBIMBINGAN_AKADEMIK_DOSEN.csv", NOTE); return 1
  }
  if (anyq("penelitian,peneliti,riset") && anyq("dosen,proyek,judul,peran,ketua peneliti,luaran")) {
    if (!ld("litian")) return 0
    t = "litian"
    for (r = 1; r <= N[t]; r++) if (ops_in(t, r)) { n++; a += V[t,r,"sks_penelitian_per_semester"]; if (!(V[t,r,"kode_proyek"] in seen)) { seen[V[t,r,"kode_proyek"]] = 1; ns++; if (ns <= 2) top = top (top == "" ? "" : "; ") V[t,r,"judul_penelitian"] } }
    if (!n) return 0
    reply("ANSWER", "Penelitian dosen " sc ": " n " penugasan peneliti pada " ns " proyek, total " a " SKS penelitian per semester. Contoh proyek: " top ".", "PENELITIAN_DOSEN.csv", NOTE); return 1
  }
  if (anyq("penugasan mengajar,pengampu,dosen pengampu,siapa pengampu,pengajar mata kuliah,dosen pengajar")) {
    if (!ld("tugas")) return 0
    t = "tugas"
    for (j = 1; j <= NT; j++) if (TOK[j] ~ /^mu[0-9]+$/) code = toupper(TOK[j])
    for (r = 1; r <= N[t]; r++) if (ops_in(t, r)) {
      if (code != "") { if (V[t,r,"kode_mk"] == code && !(V[t,r,"nama_dosen"] in seen)) { seen[V[t,r,"nama_dosen"]] = 1; ns++; top = top (top == "" ? "" : "; ") V[t,r,"nama_dosen"]; nm = V[t,r,"nama_mata_kuliah"] } }
      else { n++; a += V[t,r,"sks_pengajaran_dosen"]; if (!(V[t,r,"nama_dosen"] in seen)) { seen[V[t,r,"nama_dosen"]] = 1; ns++ } }
    }
    if (code != "") { if (!ns) return 0; reply("ANSWER", "Pengampu mata kuliah " nm " (" code ") pada " sc ": " top ".", "PENUGASAN_MENGAJAR_DOSEN.csv", NOTE); return 1 }
    if (!n) return 0
    reply("ANSWER", "Penugasan mengajar " sc ": " thousands(n) " penugasan kelas dengan " ns " dosen pengampu, total " thousands(a) " SKS pengajaran dosen.", "PENUGASAN_MENGAJAR_DOSEN.csv", NOTE); return 1
  }
  if (anyq("kelas paralel,paralel,rencana kelas,jumlah kelas")) {
    if (!ld("kelas")) return 0
    t = "kelas"
    for (r = 1; r <= N[t]; r++) if (ops_in(t, r) && V[t,r,"status_penawaran"] == "Dibuka") { n++; a += V[t,r,"jumlah_kelas_paralel"]; b += V[t,r,"total_sks_pengajaran_mata_kuliah"] }
    if (!n) return 0
    reply("ANSWER", "Rencana kelas paralel " sc " (TA 2026/2027): " thousands(n) " mata kuliah dibuka dengan " thousands(a) " kelas paralel dan total " thousands(b) " SKS pengajaran.", "RENCANA_KELAS_PARALEL_PER_PRODI.csv", NOTE); return 1
  }
  if (anyq("sks penelitian,sks pengabdian,sks pengajaran,sks penunjang,target sks,target beban,masa minimal,struktur jabatan fungsional,tingkat jabatan fungsional")) {
    if (!ld("strukjfa")) return 0
    t = "strukjfa"; code = detect_jfa_rank()
    for (r = 1; r <= N[t]; r++) if (code == "" || V[t,r,"kode_jabatan_fungsional"] == code) {
      out = out (out == "" ? "" : " | ") V[t,r,"nama_jabatan_fungsional"] ": pendidikan minimum " V[t,r,"pendidikan_minimum"] ", pangkat " V[t,r,"rentang_pangkat_golongan"] ", SKS maks. pengajaran " V[t,r,"sks_pengajaran_maksimal_per_semester"] ", target SKS penelitian " V[t,r,"sks_penelitian_target_per_semester"] ", pengabdian " V[t,r,"sks_pengabdian_target_per_semester"] ", penunjang " V[t,r,"sks_penunjang_target_per_semester"] ", total target " V[t,r,"target_total_beban_sks_per_semester"] " SKS/semester, masa minimal dari jenjang sebelumnya " V[t,r,"masa_minimal_dari_jenjang_sebelumnya_tahun"] " tahun"
      n++
    }
    if (!n) return 0
    reply("ANSWER", "Struktur jabatan fungsional dosen - " out ".", "STRUKTUR_JABATAN_FUNGSIONAL_DOSEN.csv", NOTE); return 1
  }
  return 0
}
function jfa_ctx_any() { return anyq("jabatan fungsional,jabatan akademik fungsional,jfa,jabfung,kode jfa,riwayat jfa") }

function answer_jfa(   jfa_ctx,i,j,r,code,label,total,shown,out,scope,is_count,person_row,asks_breakdown,asks_history,asks_complete,asks_info,rank_order,counts,complete,incomplete,with_history,rows,detail,next_rank) {
  code = detect_jfa_rank()
  is_count = anyq("jumlah,berapa,total,banyak,banyaknya,brp,hitung")
  # kata umum (riwayat, lengkap) cuma dihitung bila ada konteks jabatan fungsional; "profil lengkap MU" bukan JFA
  jfa_ctx = anyq("jabatan fungsional,jabatan akademik fungsional,jfa,jabfung,kode jfa,riwayat jfa")
  asks_history = (has("riwayat") && (jfa_ctx || anyq("jabatan,fungsional,karier"))) || anyq("perjalanan karier,kenaikan jabatan,riwayat kenaikan")
  asks_complete = jfa_ctx && anyq("kelengkapan,lengkap,tidak lengkap")
  asks_breakdown = anyq("distribusi,sebaran,komposisi,berdasarkan,per jenjang,tiap jenjang,masing masing")
  asks_info = anyq("syarat,pangkat,golongan,pendidikan minimum,jenjang berikutnya,setelah")

  if (!(code != "" || jfa_ctx || asks_complete || asks_history)) return 0
  if (!ld("dosen")) {
    reply("ANSWER", "Data jabatan fungsional belum dapat dibaca dari DOSEN_PER_PRODI.csv.", "DOSEN_PER_PRODI.csv", NOTE)
    return 1
  }

  scope = "seluruh universitas"
  if (NPC) {
    scope = ""
    for (j = 1; j <= NPC; j++) scope = scope (j > 1 ? "; " : "") pnama(PC[j])
  } else if (NFC) {
    scope = FN[FC[1]]
  } else if (JEN != "") {
    scope = "jenjang " JEN
  }

  # Profil JFA seseorang: nama dosen harus cocok dengan direktori.
  for (i = 1; i <= N["dosen"]; i++)
    if (index(Q, " " norm(V["dosen",i,"nama"]) " ")) { person_row = i; break }

  if (person_row) {
    r = person_row
    out = V["dosen",r,"nama_dengan_gelar"] "\n"
    out = out "Jabatan fungsional: " V["dosen",r,"jabatan_fungsional"] " (kode " V["dosen",r,"kode_jabatan_fungsional"] ", jenjang " V["dosen",r,"urutan_jabatan_fungsional"] " dari 4)\n"
    out = out "Pangkat/golongan: " V["dosen",r,"pangkat_golongan"] "\n"
    out = out "Tanggal pengangkatan JFA: " fmtdate(V["dosen",r,"tanggal_pengangkatan_jfa"]) "\n"
    out = out "Nomor SK JFA: " V["dosen",r,"nomor_sk_jfa"] "\n"
    out = out "Jabatan fungsional sebelumnya: " (V["dosen",r,"jabatan_fungsional_sebelumnya"] != "" ? V["dosen",r,"jabatan_fungsional_sebelumnya"] : "Belum ada; jenjang awal") "\n"
    if (V["dosen",r,"tanggal_pengangkatan_jfa_sebelumnya"] != "")
      out = out "Tanggal pengangkatan sebelumnya: " fmtdate(V["dosen",r,"tanggal_pengangkatan_jfa_sebelumnya"]) "\n"
    if (V["dosen",r,"nomor_sk_jfa_sebelumnya"] != "")
      out = out "Nomor SK sebelumnya: " V["dosen",r,"nomor_sk_jfa_sebelumnya"] "\n"
    out = out "Riwayat JFA: " V["dosen",r,"riwayat_jabatan_fungsional_lengkap"] "\n"
    out = out "Jenjang berikutnya: " V["dosen",r,"jenjang_jfa_berikutnya"] "\n"
    out = out "Rentang pangkat/golongan jenjang: " V["dosen",r,"rentang_pangkat_golongan_jfa"] "\n"
    out = out "Pendidikan minimum jenjang: " V["dosen",r,"pendidikan_minimum_jfa"] "\n"
    out = out "Kelengkapan data JFA: " V["dosen",r,"status_kelengkapan_jfa"] " (" V["dosen",r,"jumlah_riwayat_jfa"] " riwayat)"
    reply("ANSWER", out, "DOSEN_PER_PRODI.csv", NOTE)
    return 1
  }

  if (asks_complete || asks_history) {
    total = 0; complete = 0; incomplete = 0; with_history = 0
    for (i = 1; i <= N["dosen"]; i++) {
      if (!dosen_scope_match(i)) continue
      total++
      if (V["dosen",i,"status_kelengkapan_jfa"] == "Lengkap") complete++
      else incomplete++
      if (V["dosen",i,"jumlah_riwayat_jfa"] + 0 > 0) with_history++
    }
    if (asks_history && is_count)
      out = "Jumlah dosen dengan riwayat JFA pada " scope ": " thousands(with_history) " dari " thousands(total) " dosen."
    else if (asks_complete)
      out = "Kelengkapan JFA pada " scope ": " thousands(complete) " dosen berstatus Lengkap dan " thousands(incomplete) " dosen belum lengkap, dari total " thousands(total) " dosen."
    else
      out = "Jumlah dosen dengan riwayat JFA pada " scope ": " thousands(with_history) " dari " thousands(total) " dosen."
    reply("ANSWER", out, "DOSEN_PER_PRODI.csv", NOTE)
    return 1
  }

  # Informasi karakteristik satu jenjang JFA, diambil dari kolom jenjang terkait.
  if (code != "" && asks_info) {
    for (i = 1; i <= N["dosen"]; i++)
      if (dosen_scope_match(i) && jfa_match(i, code)) { r = i; break }
    if (!r) {
      reply("ANSWER", "Tidak ada dosen " jfa_label(code) " pada cakupan " scope ".", "DOSEN_PER_PRODI.csv", NOTE)
      return 1
    }
    next_rank = V["dosen",r,"jenjang_jfa_berikutnya"]
    out = "Jabatan fungsional " jfa_label(code) " (kode " code "): rentang pangkat/golongan " V["dosen",r,"rentang_pangkat_golongan_jfa"] "; pendidikan minimum " V["dosen",r,"pendidikan_minimum_jfa"] "; jenjang berikutnya " next_rank "."
    reply("ANSWER", out, "DOSEN_PER_PRODI.csv", NOTE)
    return 1
  }

  if (is_count && code != "") {
    total = 0
    for (i = 1; i <= N["dosen"]; i++)
      if (dosen_scope_match(i) && jfa_match(i, code)) total++
    out = "Jumlah dosen dengan jabatan fungsional " jfa_label(code) " pada " scope ": " thousands(total) " orang."
    reply("ANSWER", out, "DOSEN_PER_PRODI.csv", NOTE)
    return 1
  }

  if (code != "" && !is_count) {
    out = "Daftar dosen dengan jabatan fungsional " jfa_label(code) " pada " scope ":\n"
    total = 0; shown = 0
    for (i = 1; i <= N["dosen"]; i++) {
      if (!dosen_scope_match(i) || !jfa_match(i, code)) continue
      total++
      if (shown < 25) {
        out = out (shown ? "\n" : "") V["dosen",i,"nama_dengan_gelar"] " — " V["dosen",i,"pangkat_golongan"] " — " V["dosen",i,"nama_program_studi"] " (" V["dosen",i,"kode_prodi"] ")"
        shown++
      }
    }
    if (total == 0) out = "Tidak ada dosen dengan jabatan fungsional " jfa_label(code) " pada " scope "."
    else if (total > shown) out = out "\n" (total-shown) " dosen lainnya tidak ditampilkan."
    reply("ANSWER", out, "DOSEN_PER_PRODI.csv", NOTE)
    return 1
  }

  # Distribusi JFA default: tampilkan semua empat jenjang.
  counts["AA"] = 0; counts["L"] = 0; counts["LK"] = 0; counts["GB"] = 0
  total = 0
  for (i = 1; i <= N["dosen"]; i++) {
    if (!dosen_scope_match(i)) continue
    total++
    code = V["dosen",i,"kode_jabatan_fungsional"]
    if (code == "" ) {
      label = V["dosen",i,"jabatan_fungsional"]
      if (label == "Asisten Ahli") code = "AA"
      else if (label == "Lektor") code = "L"
      else if (label == "Lektor Kepala") code = "LK"
      else if (label == "Guru Besar") code = "GB"
    }
    if (code in counts) counts[code]++
  }
  out = "Distribusi jabatan fungsional dosen pada " scope " (" thousands(total) " dosen): " \
        "Asisten Ahli " thousands(counts["AA"]) "; Lektor " thousands(counts["L"]) "; " \
        "Lektor Kepala " thousands(counts["LK"]) "; Guru Besar " thousands(counts["GB"]) "."
  reply("ANSWER", out, "DOSEN_PER_PRODI.csv", NOTE)
  return 1
}

function answer_personel(   i,j,r,p,dr,total,heads,shown,out,scope,is_count,leader_row,person_row,role,ok,mt,ma,dosen_ok,pimpinan_ok,group_total,unique_pimpinan,pimpinan_merangkap,matched) {
  is_count = anyq("jumlah,berapa,total,banyak,banyaknya,brp")
  dosen_ok = ld("dosen")
  pimpinan_ok = ld("pimpinan")

  # Total gabungan: dosen + pimpinan. Kedua sumber wajib tersedia.
  if (is_count && (anyq("personel,pegawai,staf") || (has("dosen") && anyq("rektor,dekan,pimpinan")))) {
    if (!dosen_ok || !pimpinan_ok) {
      out = "Total personel belum dapat dihitung karena "
      if (!dosen_ok) out = out "DOSEN_PER_PRODI.csv "
      if (!dosen_ok && !pimpinan_ok) out = out "dan "
      if (!pimpinan_ok) out = out "PIMPINAN_MU.csv "
      out = out "tidak berhasil dimuat."
      reply("ANSWER", out, "DOSEN_PER_PRODI.csv; PIMPINAN_MU.csv", NOTE)
      return 1
    }

    unique_pimpinan = 0; pimpinan_merangkap = 0
    for (i = 1; i <= N["pimpinan"]; i++) {
      matched = 0
      for (j = 1; j <= N["dosen"]; j++) {
        if (norm(V["pimpinan",i,"nama"]) == norm(V["dosen",j,"nama"]) || \
            (V["pimpinan",i,"id_pegawai_mu"] != "" && V["pimpinan",i,"id_pegawai_mu"] == V["dosen",j,"nip"]) || \
            (V["pimpinan",i,"id_akademik_mu"] != "" && V["pimpinan",i,"id_akademik_mu"] == V["dosen",j,"nidn"])) {
          matched = 1
          break
        }
      }
      if (matched) pimpinan_merangkap++
      else unique_pimpinan++
    }
    total = N["dosen"] + unique_pimpinan
    out = "Jumlah personel unik MU: " thousands(total) " orang, terdiri atas " \
          thousands(N["dosen"]) " dosen (termasuk kaprodi) dan " \
          thousands(N["pimpinan"]) " jabatan pimpinan (1 rektor dan " \
          thousands(N["pimpinan"] - 1) " dekan); " \
          thousands(pimpinan_merangkap) " dekan merangkap dosen dan tidak dihitung ganda."
    reply("ANSWER", out, "DOSEN_PER_PRODI.csv; PIMPINAN_MU.csv", NOTE)
    return 1
  }

  # Hitung pimpinan berdasarkan jabatan dan, bila disebut, fakultas.
  if (is_count && anyq("rektor,dekan,pimpinan")) {
    if (!pimpinan_ok) {
      reply("ANSWER", "Data pimpinan belum dapat dibaca dari PIMPINAN_MU.csv.", "PIMPINAN_MU.csv", NOTE)
      return 1
    }

    total = 0
    for (i = 1; i <= N["pimpinan"]; i++) {
      role = V["pimpinan",i,"jabatan_struktural"]
      ok = 0

      if (has("rektor") && has("dekan"))
        ok = (role == "Rektor" || index(role,"Dekan") == 1)
      else if (has("rektor"))
        ok = (role == "Rektor")
      else if (has("dekan"))
        ok = (index(role,"Dekan") == 1)
      else
        ok = 1

      if (ok && NFC && !(has("rektor") && has("dekan"))) {
        ok = 0
        for (j = 1; j <= NFC; j++)
          if (V["pimpinan",i,"kode_fakultas"] == FC[j]) ok = 1
      }

      if (ok) total++
    }

    if (total == 0 && has("dekan") && NFC)
      out = "Data dekan untuk " FN[FC[1]] " belum tercatat di PIMPINAN_MU.csv."
    else if (has("rektor") && has("dekan"))
      out = "Jumlah pimpinan yang tercatat (rektor dan dekan): " thousands(total) " orang."
    else if (has("rektor"))
      out = "Jumlah rektor yang tercatat: " thousands(total) " orang."
    else if (has("dekan"))
      out = "Jumlah dekan yang tercatat: " thousands(total) " orang."
    else
      out = "Jumlah pimpinan yang tercatat: " thousands(total) " orang."

    reply("ANSWER", out, "PIMPINAN_MU.csv", NOTE)
    return 1
  }

  # Profil rektor/dekan atau pencarian pimpinan berdasarkan nama.
  if (pimpinan_ok) {
    for (i = 1; i <= N["pimpinan"]; i++)
      if (index(Q, " " norm(V["pimpinan",i,"nama"]) " ")) leader_row = i
  }

  if (leader_row || anyq("rektor,dekan,pimpinan")) {
    if (!pimpinan_ok) {
      reply("ANSWER", "Data pimpinan belum dapat dibaca dari PIMPINAN_MU.csv.", "PIMPINAN_MU.csv", NOTE)
      return 1
    }

    out = ""
    for (i = 1; i <= N["pimpinan"]; i++) {
      role = V["pimpinan",i,"jabatan_struktural"]
      ok = 0

      if (leader_row)
        ok = (i == leader_row)
      else if (has("rektor"))
        ok = (role == "Rektor")
      else if (has("dekan")) {
        ok = (index(role,"Dekan") == 1)
        if (NFC) {
          ok = 0
          for (j = 1; j <= NFC; j++)
            if (V["pimpinan",i,"kode_fakultas"] == FC[j]) ok = 1
        }
      } else
        ok = 1

      if (!ok) continue

      out = out nl(out) V["pimpinan",i,"nama_dengan_gelar"] "\n"
      out = out "Jabatan: " role "\nUnit: " V["pimpinan",i,"nama_fakultas"] "\n"
      out = out "ID pegawai MU: " V["pimpinan",i,"id_pegawai_mu"] "\n"
      out = out "ID akademik MU: " V["pimpinan",i,"id_akademik_mu"] "\n"
      out = out "Pendidikan: " V["pimpinan",i,"pendidikan_tertinggi"] "\n"
      out = out "Jabatan fungsional: " V["pimpinan",i,"jabatan_fungsional"] "\n"
      out = out "Pangkat/golongan: " V["pimpinan",i,"pangkat_golongan"] "\n"
      out = out "Bidang keahlian: " V["pimpinan",i,"bidang_keahlian"] "\n"
      out = out "Masa jabatan: " fmtdate(V["pimpinan",i,"tanggal_mulai_jabatan"]) " sampai " fmtdate(V["pimpinan",i,"tanggal_akhir_jabatan"]) "\n"
      out = out "Nomor SK: " V["pimpinan",i,"nomor_sk_pengangkatan"] "\n"
      out = out "Email layanan: " V["pimpinan",i,"email_layanan_unit"] "\n"
      out = out "Lokasi: " V["pimpinan",i,"lokasi_kantor"] "."
    }

    if (out == "") out = "Data pimpinan untuk unit yang diminta belum ditemukan."
    reply("ANSWER", out, "PIMPINAN_MU.csv", NOTE)
    return 1
  }

  # Direktori dan profil dosen tidak bergantung pada file pimpinan.
  if (!dosen_ok) {
    if (anyq("dosen,pengajar,tenaga pengajar,tenaga pendidik,kaprodi,ketua program studi,personel")) {
      reply("ANSWER", "Data dosen belum dapat dibaca dari DOSEN_PER_PRODI.csv.", "DOSEN_PER_PRODI.csv", NOTE)
      return 1
    }
    return 0
  }

  for (i = 1; i <= N["dosen"]; i++)
    if (index(Q, " " norm(V["dosen",i,"nama"]) " ")) {
      person_row = i
      break
    }

  if (!person_row && !anyq("dosen,pengajar,tenaga pengajar,tenaga pendidik,kaprodi,ketua program studi,personel"))
    return 0

  if (person_row) {
    r = person_row
    p = V["dosen",r,"kode_prodi"]
    dr = PX[p]

    out = V["dosen",r,"nama_dengan_gelar"] "\n"
    out = out "ID dosen: " V["dosen",r,"id_dosen"] "\n"
    out = out "NIP/ID pegawai: " V["dosen",r,"nip"] "\n"
    out = out "NIDN/ID akademik: " V["dosen",r,"nidn"] "\n"
    out = out "Fakultas: " V["dosen",r,"nama_fakultas"] " (" V["dosen",r,"kode_fakultas"] ")\n"
    out = out "Program studi: " V["dosen",r,"nama_program_studi"] " (" p ", " V["dosen",r,"jenjang_prodi"] ")\n"
    out = out "Mahasiswa prodi: " thousands(D(dr,"jumlah_mahasiswa_tercatat")) " tercatat, " thousands(D(dr,"jumlah_mahasiswa_aktif")) " aktif\n"
    out = out "Pendidikan: " V["dosen",r,"pendidikan_tertinggi"] "\n"
    out = out "Jabatan: " V["dosen",r,"jabatan_struktural"] "\n"
    out = out "Jabatan fungsional: " V["dosen",r,"jabatan_fungsional"] "\n"
    out = out "Pangkat/golongan: " V["dosen",r,"pangkat_golongan"] "\n"
    out = out "Bidang keahlian: " V["dosen",r,"bidang_keahlian"] "\n"
    out = out "Mata kuliah: " V["dosen",r,"mata_kuliah_pengampu"] "\n"
    out = out "Email layanan prodi: " V["dosen",r,"email_layanan_prodi"] "."

    reply("ANSWER", out, "DOSEN_PER_PRODI.csv; DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv", NOTE)
    return 1
  }

  total = 0; heads = 0; shown = 0; out = ""

  # Untuk pertanyaan yang menyebut satu atau beberapa prodi, tampilkan
  # setiap prodi secara terpisah dan tanpa memotong daftar dosennya.
  if (!is_count && NPC) {
    total = 0; mt = 0; ma = 0
    for (j = 1; j <= NPC; j++) {
      p = D(PC[j], "kode_prodi")
      group_total = 0
      if (NPC > 1) out = out nl(out) "Program Studi: " pnama(PC[j]) " — " FN[D(PC[j], "kode_fakultas")] "\n"
      else out = out "Daftar dosen " pnama(PC[j]) " — " FN[D(PC[j], "kode_fakultas")] ":\n"
      for (i = 1; i <= N["dosen"]; i++) {
        if (V["dosen",i,"kode_prodi"] != p) continue
        if (V["dosen",i,"jabatan_struktural"] == "Ketua Program Studi") heads++
        out = out V["dosen",i,"nama_dengan_gelar"] " — " V["dosen",i,"jabatan_fungsional"] " (" V["dosen",i,"jabatan_struktural"] ")\n"
        out = out "  Bidang: " V["dosen",i,"bidang_keahlian"] "\n"
        out = out "  Mata kuliah: " V["dosen",i,"mata_kuliah_pengampu"] "\n\n"
        group_total++; total++
      }
      out = out "Jumlah dosen pada prodi ini: " thousands(group_total) ".\n"
      mt += D(PC[j], "jumlah_mahasiswa_tercatat")
      ma += D(PC[j], "jumlah_mahasiswa_aktif")
    }
    if (NPC > 1) {
      scope = "prodi yang cocok: "
      for (j = 1; j <= NPC; j++) scope = scope (j > 1 ? "; " : "") pnama(PC[j])
    } else scope = pnama(PC[1])
    out = out "Mahasiswa pada cakupan tersebut: " thousands(mt) " tercatat, " thousands(ma) " aktif."
    reply("ANSWER", out, "DOSEN_PER_PRODI.csv; DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv", NOTE)
    return 1
  }

  for (i = 1; i <= N["dosen"]; i++) {
    if (!dosen_scope_match(i)) continue
    total++
    if (V["dosen",i,"jabatan_struktural"] == "Ketua Program Studi") heads++

    if (!is_count && (NFC || JEN != "") && shown < 15) {
      out = out nl(out) V["dosen",i,"nama_dengan_gelar"] " — " V["dosen",i,"jabatan_fungsional"] " (" V["dosen",i,"jabatan_struktural"] ")"
      out = out "\n  Bidang: " V["dosen",i,"bidang_keahlian"]
      out = out "\n  Mata kuliah: " V["dosen",i,"mata_kuliah_pengampu"] "\n"
      shown++
    }
  }

  if (NPC) {
    scope = ""
    for (j = 1; j <= NPC; j++) scope = scope (j > 1 ? "; " : "") pnama(PC[j])
    for (j = 1; j <= NPC; j++) {
      mt += D(PC[j],"jumlah_mahasiswa_tercatat")
      ma += D(PC[j],"jumlah_mahasiswa_aktif")
    }
  } else if (NFC) {
    scope = FN[FC[1]]
    mt = fak_sum(FC[1],"jumlah_mahasiswa_tercatat")
    ma = fak_sum(FC[1],"jumlah_mahasiswa_aktif")
  } else if (JEN != "") {
    scope = "jenjang " JEN
    for (j = 1; j <= N["dir"]; j++)
      if (D(j,"jenjang") == JEN) {
        mt += D(j,"jumlah_mahasiswa_tercatat")
        ma += D(j,"jumlah_mahasiswa_aktif")
      }
  } else {
    scope = "seluruh universitas"
    mt = SUMT
    ma = SUMA
  }

  if (is_count) {
    out = "Jumlah dosen/personel akademik pada " scope ": " thousands(total) " orang, termasuk " thousands(heads) " kaprodi."
    out = out "\nMahasiswa pada cakupan tersebut: " thousands(mt) " tercatat, " thousands(ma) " aktif."
    if (total > 0) out = out "\nRasio mahasiswa tercatat per personel dosen: " sprintf("%.1f",mt/total) "."
  } else if (NPC || NFC || JEN != "") {
    out = "Daftar dosen " scope ":\n" out
    out = out "\nMahasiswa pada cakupan tersebut: " thousands(mt) " tercatat, " thousands(ma) " aktif."
    if (total > shown) out = out "\n" (total-shown) " personel lainnya tidak ditampilkan."
  } else {
    out = "Direktori memuat " thousands(N["dosen"]) " dosen termasuk " thousands(heads) " kaprodi. Sebutkan fakultas atau prodi untuk melihat daftar."
  }

  reply("ANSWER", out, "DOSEN_PER_PRODI.csv; DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv", NOTE)
  return 1
}

#jadwal kuliah rinci menurut program studi dan semester
function answer_jadwal_prodi(   i,p,r,want,day,days,j,k,n,out,line,any,semfound) {
  if (!NPC || !anyq("jadwal kuliah,jadwal kelas,jam kuliah,jadwal harian,jadwal mata kuliah,jadwal perkuliahan")) return 0
  if (!ld("jadwal")) return 0
  want=""
  for (i=1;i<NT;i++) if (tokin(TOK[i],"semester,smt,sem")) {
    if (TOK[i+1] ~ /^[0-9]+$/) { want=TOK[i+1]+0; break }
    if (TOK[i+1]=="ke" && TOK[i+2] ~ /^[0-9]+$/) { want=TOK[i+2]+0; break }
  }
  if (want=="") {
    for (i=1;i<NT;i++) if (tokin(TOK[i],"semester,smt,sem")) {
      if (tokin(TOK[i+1],"satu,pertama")) want=1
      else if (tokin(TOK[i+1],"dua,kedua")) want=2
      else if (tokin(TOK[i+1],"tiga,ketiga")) want=3
      else if (tokin(TOK[i+1],"empat,keempat")) want=4
      else if (tokin(TOK[i+1],"lima,kelima")) want=5
      else if (tokin(TOK[i+1],"enam,keenam")) want=6
      else if (tokin(TOK[i+1],"tujuh,ketujuh")) want=7
      else if (tokin(TOK[i+1],"delapan,kedelapan")) want=8
      if (want!="") break
    }
  }
  if (want!="" && (want<1 || want>8)) return 0
  days[1]="Senin"; days[2]="Selasa"; days[3]="Rabu"; days[4]="Kamis"; days[5]="Jumat"
  for (i=1;i<=NPC && i<=3;i++) {
    p=D(PC[i],"kode_prodi"); n=RN["jadwal",p]
    semfound=0
    for (j=1;j<=n;j++) {
      r=RR["jadwal",p,j]
      if (want=="" || V["jadwal",r,"semester"]+0==want) semfound++
    }
    if (want=="") {
      out=out nl(out) "Jadwal kuliah " pnama(PC[i]) " tersedia untuk semester 1 sampai 8. Sebutkan semester yang ingin dilihat agar jadwal harian dapat ditampilkan lengkap."
      continue
    }
    if (!semfound) {
      out=out nl(out) "Jadwal semester " want " untuk " pnama(PC[i]) " belum tercatat."
      continue
    }
    line=""
    for (k=1;k<=5;k++) {
      day=days[k]; line=line (line=="" ? "" : "\n") day ":"
      any=0
      for (j=1;j<=n;j++) {
        r=RR["jadwal",p,j]
        if (V["jadwal",r,"semester"]+0!=want || V["jadwal",r,"hari"]!=day) continue
        line=line "\n  " V["jadwal",r,"jam_mulai"] "-" V["jadwal",r,"jam_selesai"] " | " V["jadwal",r,"nama_mata_kuliah"] " (" V["jadwal",r,"kode_mk"] ", " V["jadwal",r,"sks"] " SKS) | " V["jadwal",r,"jenis_pertemuan"] " | " V["jadwal",r,"ruang"]
        any++
      }
      if (!any) line=line "\n  Tidak ada perkuliahan terjadwal."
    }
    out=out nl(out) "Jadwal kuliah " pnama(PC[i]) " - Semester " want ":\n" line
  }
  if (out=="") return 0
  reply("ANSWER",out more_note(),"JADWAL_KULIAH_PER_PRODI_PER_SEMESTER.csv; KURIKULUM_MATA_KULIAH_PER_PRODI.csv","Jadwal disusun per mata kuliah berdasarkan semester program studi. " NOTE)
  return 1
}

# ---- detail akademik per program studi
function answer_akademik_prodi(   i,p,r,out,parts,attr,field,found) {
  if (!NPC || !ld("akademik")) return 0
  attr = ""
  if (has("ketua") || has("kaprodi") || anyq("kepala prodi,kepala program studi,koordinator prodi,koordinator program studi")) { attr="ketua"; field="ketua_program_studi" }
  else if (has("visi") || has("misi") || has("tujuan")) { attr="visi_misi"; field="" }
  else if ((has("fungsi") || has("kegunaan") || has("peran") || has("digunakan")) && anyq("laboratorium,lab,studio")) { attr="fungsi_lab"; field="fungsi_laboratorium" }
  else if (anyq("jadwal kuliah,jadwal kelas,jam kuliah,hari kuliah,jadwal harian")) { attr="jadwal"; field="jadwal_kuliah_harian" }
  else if (anyq("syarat masuk,persyaratan masuk,ketentuan masuk,kriteria masuk,persyaratan penerimaan,syarat pendaftaran")) { attr="penerimaan"; field="persyaratan_penerimaan" }
  else if (anyq("peminatan,konsentrasi bidang,konsentrasi,kelompok keahlian")) { attr="peminatan"; field="peminatan" }
  if (attr == "" || attr == "ketua" || attr == "jadwal") return 0
  for (i=1; i<=NPC && i<=3; i++) {
    p=D(PC[i],"kode_prodi"); r=IX["akademik",p]
    if (!r) continue
    if (attr == "visi_misi") {
      out=out nl(out) "Program Studi " pnama(PC[i]) ":\nVisi: " V["akademik",r,"visi"] "\nMisi: " V["akademik",r,"misi"]
    } else {
      out=out nl(out) "Program Studi " pnama(PC[i]) ": " V["akademik",r,field]
    }
    found++
  }
  if (!found) return 0
  reply("ANSWER",out,"PROFIL_AKADEMIK_LENGKAP_PER_PRODI.csv",NOTE)
  return 1
}

# Atribut yang belum memiliki field pada seluruh dataset prodi.
# Jangan menggantinya dengan profil umum, daftar fasilitas, atau statistik lain.
function answer_unavailable_prodi_attr(   attr, detail, i, names, p) {
  if (!NPC) return 0
  attr = ""
  if (has("ketua") || has("kaprodi") || anyq("kepala prodi,kepala program studi,koordinator prodi,koordinator program studi"))
    attr = "nama ketua/kaprodi"
  else if (has("visi") || has("misi") || has("tujuan"))
    attr = "visi, misi, atau tujuan program studi"
  else if ((has("fungsi") || has("kegunaan") || has("peran")) && anyq("laboratorium,lab,studio"))
    attr = "fungsi/deskripsi laboratorium atau studio"
  else if (has("dosen") || has("pengajar") || has("pengampu") || anyq("tenaga pendidik,nama dosen,jumlah dosen"))
    attr = "direktori dan jumlah dosen/pengajar"
  else if (anyq("jadwal kuliah,jadwal kelas,jam kuliah,jadwal dosen,jadwal praktikum"))
    attr = "jadwal kelas, dosen, atau praktikum per program studi"
  else if (anyq("syarat masuk,persyaratan masuk,ketentuan masuk,kriteria masuk"))
    attr = "persyaratan akademik/administratif penerimaan per program studi"
  else if (anyq("peminatan,konsentrasi bidang,kelompok keahlian"))
    attr = "peminatan atau konsentrasi program studi"

  if (attr == "") return 0
  for (i = 1; i <= NPC; i++) {
    p = PC[i]
    names = names nl(names) pnama(p)
  }

  detail = "DATA BELUM TERSEDIA untuk " attr ". Data program studi yang tersedia saat ini mencakup direktori, akreditasi, gelar, daya tampung, masa studi, syarat lulus, prospek karier, tarif, biaya lain, jalur masuk dan statistik penerimaan, fasilitas beserta gedung/kapasitas, kontak, kurikulum, serta statistik mahasiswa. "
  if (attr == "nama ketua/kaprodi")
    detail = detail "KAPRODI_PER_PRODI.csv menjadi sumber khusus nama bergelar, NIP, NIDN, nomor SK, masa jabatan, pangkat/golongan, jabatan fungsional, pendidikan, bidang keahlian, dan kanal layanan ketua program studi."
  else if (attr == "visi, misi, atau tujuan program studi")
    detail = detail "PROFIL_PRODI.csv tidak memiliki kolom visi, misi, atau tujuan program studi."
  else if (attr == "fungsi/deskripsi laboratorium atau studio")
    detail = detail "FASILITAS_LABORATORIUM_PRODI.csv hanya memuat nama fasilitas, jenis, gedung, dan kapasitas; tidak memuat fungsi atau deskripsi penggunaannya."
  else if (attr == "direktori dan jumlah dosen/pengajar")
    detail = detail "Dataset yang tersedia tidak memuat nama, bidang keahlian, jumlah, atau daftar dosen/pengampu."
  else if (attr == "jadwal kelas, dosen, atau praktikum per program studi")
    detail = detail "JADWAL_KULIAH_PER_PRODI_PER_SEMESTER.csv memuat jadwal mata kuliah menurut hari dan semester; jadwal dosen individual tidak termasuk cakupan data."
  else if (attr == "persyaratan akademik/administratif penerimaan per program studi")
    detail = detail "JALUR_MASUK_DAN_KUOTA.csv memuat kuota dan statistik pendaftar/seleksi/daftar ulang, bukan persyaratan pendaftaran tiap program studi."
  else
    detail = detail "Dataset profil program studi belum memuat informasi peminatan atau konsentrasi."
  reply("ANSWER", names "\n" detail, "DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv; PROFIL_PRODI.csv; KONTAK_PROGRAM_STUDI.csv; FASILITAS_LABORATORIUM_PRODI.csv; JALUR_MASUK_DAN_KUOTA.csv", NOTE)
  return 1
}

function answer_alumni_gap(   alumni, asks_year, asks_ipk, asks_duration, asks_career, asks_on_time, msg) {
  alumni = has("alumni") || has("lulusan")
  asks_year = ((has("tahun") || anyq("tahun lulus,tahun kelulusan,kelulusan tahun")) && anyq("lulus,lulusan,kelulusan") && !anyq("angkatan masuk,tahun masuk"))
  asks_ipk = has("ipk") && (alumni || anyq("rata rata,rerata,tertinggi,terendah")) && anyq("rata rata,rerata,tertinggi,terendah,alumni,lulusan")
  asks_duration = has("masa") && has("studi") && (alumni || anyq("rata rata,rerata,aktual")) && !anyq("normal,maksimal,batas")
  asks_career = alumni && anyq("masa tunggu,pekerjaan,sektor kerja,bekerja,tracer study,pekerjaan alumni")
  asks_on_time = alumni && anyq("tepat waktu,persentase kelulusan,kelulusan tepat waktu")
  if (!(asks_year || asks_ipk || asks_duration || asks_career || asks_on_time)) return 0

  msg = "DATA BELUM TERSEDIA. Dataset REKAP_MAHASISWA_PRODI_ANGKATAN_STATUS.csv hanya memuat tahun angkatan masuk, status akademik, semester aktif, dan jumlah mahasiswa. Angkatan bukan tahun kelulusan."
  if (asks_year) msg = msg " Tahun atau tanggal kelulusan aktual belum tersedia."
  if (asks_ipk) msg = msg " IPK akhir rata-rata/tertinggi alumni belum tersedia; IPK individual pada dataset contoh tidak dapat dipakai untuk menghitung statistik alumni."
  if (asks_duration) msg = msg " Masa studi aktual rata-rata alumni belum tersedia; masa studi normal prodi bukan masa studi aktual alumni."
  if (asks_career) msg = msg " Masa tunggu kerja, status pekerjaan, dan sektor kerja alumni dari tracer study belum tersedia."
  if (asks_on_time) msg = msg " Persentase kelulusan tepat waktu belum dapat dihitung karena tanggal kelulusan dan masa studi aktual per alumni tidak tersedia."
  msg = msg " Data yang dapat dihitung saat ini adalah jumlah berstatus Lulus menurut angkatan masuk, bukan statistik kelulusan atau tracer study."
  reply("ANSWER", msg, "REKAP_MAHASISWA_PRODI_ANGKATAN_STATUS.csv", NOTE)
  return 1
}

# "Nonaktif" bukan nilai status tersendiri. Tampilkan kategori yang benar-benar
# tercatat dan jumlah gabungannya, tanpa mengubahnya menjadi status resmi baru.
function answer_nonactive(   type, key, label, total, i, k, parts, n) {
  type = ""; key = ""; label = "seluruh universitas"
  if (NPC) {
    type = "PRODI"; key = D(PC[1], "kode_prodi")
    label = D(PC[1], "nama_program_studi") " (" key ")"
  } else if (NFC) {
    type = "FAK"; key = FC[1]; label = FN[key] " (" key ")"
  } else if (JEN != "") {
    type = "JEN"; key = JEN; label = "jenjang " JEN
  }
  if (!live_count(type, key)) {
    reply("ANSWER", "Dataset mahasiswa untuk menghitung status selain Aktif tidak tersedia. Dataset yang ada tidak mendefinisikan satu status tunggal bernama Nonaktif.", "REKAP_MAHASISWA_PRODI_ANGKATAN_STATUS.csv / mahasiswa.txt", NOTE)
    return 1
  }
  total = 0
  for (i = 1; i <= NSO; i++) {
    k = SO[i]
    if (k == "Aktif" || LV[k] <= 0) continue
    total += LV[k]
    parts = parts (parts == "" ? "" : "; ") k " " thousands(LV[k])
  }
  reply("ANSWER", "Dataset tidak memiliki satu kategori status bernama Nonaktif. Untuk " label ", jumlah seluruh record dengan status selain Aktif adalah " thousands(total) " (gabungan, bukan status tunggal). Rincian kategori yang tercatat: " (parts != "" ? parts : "tidak ada record pada status selain Aktif yang ditemukan") ".", "REKAP_MAHASISWA_PRODI_ANGKATAN_STATUS.csv / mahasiswa.txt (perhitungan langsung)", SCOPE_NOTE " " NOTE)
  return 1
}

function breakdown(   i, s, k, live) {            # rincian per status (CSV universitas atau hasil live)
  for (i = 1; i <= NSO; i++) {
    k = SO[i]
    if (BD_LIVE) { if (LV[k] > 0) s = s (s == "" ? "" : "; ") k " " thousands(LV[k]) }
    else if (("STATUS" SUBSEP k) in ST) s = s (s == "" ? "" : "; ") k " " thousands(S(ST["STATUS" SUBSEP k], "jumlah_mahasiswa_tercatat"))
  }
  return s
}

# Jawaban jumlah mahasiswa untuk satu cakupan. type: "" (universitas) | ALL | FAK | PRODI | JEN
function scope_answer(type, key, label, tot, akt,   live, out, i, st, k, sa) {
  live = (ANG != "") || (SEM != "") || (type != "" && BRK)
  if (type != "") for (i = 1; i <= NS; i++) if (STS[i] != "Aktif") live = 1
  if (live) {
    if (!live_count(type, key)) return label ": dataset mahasiswa (meowford_generator/data/mahasiswa.txt) tidak ditemukan, sehingga rincian ini tidak dapat dihitung."
    LIVEUSED = 1; BD_LIVE = 1
    if (ANG != "") label = label ", angkatan " ANG
    if (SEM != "") label = label ", semester aktif ke-" SEM
    out = label ": " thousands(LV_T) " mahasiswa tercatat (seluruh status)"
    if (NS > 0 && !BRK) for (i = 1; i <= NS; i++) out = out "; berstatus " STS[i] " " thousands(LV[STS[i]] + 0)
    else if ((st = breakdown()) != "") out = out ". Rincian status: " st
    return out "."
  }
  if (BRK && type == "") { BD_LIVE = 0; return label ": " thousands(tot) " mahasiswa tercatat (seluruh status). Rincian status: " breakdown() "." }
  if (NS == 0) return label ": " thousands(tot) " mahasiswa tercatat (seluruh status) dan " thousands(akt) " mahasiswa berstatus Aktif" snap() ". Kedua angka ini berbeda: tercatat mencakup semua status, sedangkan Aktif hanya status akhir Aktif."
  for (i = 1; i <= NS; i++) {
    k = "STATUS" SUBSEP STS[i]
    sa = (type == "") ? ((k in ST) ? S(ST[k], "jumlah_mahasiswa_tercatat") : 0) : akt
    out = out (i > 1 ? " " : "") label ": " thousands(sa) " mahasiswa berstatus " STS[i] " dari " thousands(tot) " mahasiswa tercatat" snap() "."
  }
  return out
}

function fak_sum(code, col,   i, s) { for (i = 1; i <= N["dir"]; i++) if (D(i, "kode_fakultas") == code) s += D(i, col); return s }

#jawaban 
function answer_count(   i, j, k, out, lab) {
  if (NPC) {
    for (i = 1; i <= NPC && i <= 3; i++) {
      j = PC[i]
      lab = D(j, "nama_program_studi") " (" D(j, "kode_prodi") ", " D(j, "jenjang") ", " FN[D(j, "kode_fakultas")] ")"
      out = out nl(out) (NPC > 1 ? i ") " : "") scope_answer("PRODI", D(j, "kode_prodi"), lab, D(j, "jumlah_mahasiswa_tercatat"), D(j, "jumlah_mahasiswa_aktif"))
    }
    if (NPC > 3) out = out "\n(" (NPC - 3) " program studi lain yang cocok tidak ditampilkan; sebutkan nama lengkap atau kodenya.)"
  } else if (NFC) {
    for (i = 1; i <= NFC; i++) {
      k = FC[i]; j = ST["FAKULTAS" SUBSEP k]
      out = out nl(out) scope_answer("FAK", k, FN[k] " (" k ")", j ? S(j, "jumlah_mahasiswa_tercatat") : fak_sum(k, "jumlah_mahasiswa_tercatat"), j ? S(j, "jumlah_mahasiswa_aktif") : fak_sum(k, "jumlah_mahasiswa_aktif"))
    }
  } else if (JEN != "") {
    j = ST["JENJANG" SUBSEP JEN]; if (!j) return 0
    out = scope_answer("JEN", JEN, "Jenjang " JEN " (" S(j, "nama") ", " S(j, "jumlah_program_studi") " program studi)", S(j, "jumlah_mahasiswa_tercatat"), S(j, "jumlah_mahasiswa_aktif"))
  } else if (U) {
    if (!NS && ANG == "" && SEM == "" && !BRK) {                   # pertanyaan umum: selalu jelaskan dua angka
      out = "Ada dua angka yang berbeda" snap() ": (1) " thousands(UT) " mahasiswa TERCATAT = seluruh record mahasiswa lintas semua status (Aktif, Terdaftar, Lulus, Cuti Akademik, dan status lain); (2) " thousands(UA) " mahasiswa berstatus AKTIF = mahasiswa yang sudah menyelesaikan registrasi administrasi dan registrasi akademik. Angka " thousands(UT) " bukan jumlah mahasiswa aktif. Status Terdaftar"
      if (("STATUS" SUBSEP "Terdaftar") in ST) out = out " (" thousands(S(ST["STATUS" SUBSEP "Terdaftar"], "jumlah_mahasiswa_tercatat")) " orang)"
      reply("ANSWER", out " adalah kategori tersendiri dan tidak dihitung sebagai Aktif.", "STATISTIK_MAHASISWA_DAN_PRODI.csv", NOTE)
      return 1
    }
    out = scope_answer((ANG != "" || SEM != "") ? "ALL" : "", "", UNM, UT, UA)
  } else return 0
  reply("ANSWER", out, "STATISTIK_MAHASISWA_DAN_PRODI.csv / DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv" (LIVEUSED ? " dan mahasiswa.txt (dihitung langsung)" : ""), SCOPE_NOTE " " NOTE)
  return 1
}

function answer_explain(   out, k) {
  k = "STATUS" SUBSEP "Terdaftar"
  out = "Perbedaannya" snap() ": " thousands(UT) " adalah jumlah mahasiswa TERCATAT, yaitu seluruh record di dataset mahasiswa dari semua status (Aktif, Terdaftar, Lulus, Cuti Akademik, Evaluasi Studi, Pindah, Mengundurkan Diri, Gagal Studi/Drop Out, Terminal Kuliah, Tidak Terdaftar). Sedangkan " thousands(UA) " adalah mahasiswa berstatus AKTIF saja, yaitu yang telah menyelesaikan registrasi administrasi dan registrasi akademik."
  if (k in ST) out = out " Status Terdaftar (" thousands(S(ST[k], "jumlah_mahasiswa_tercatat")) " orang) adalah kategori tersendiri dan tidak digabung ke Aktif."
  reply("ANSWER", out, "STATISTIK_MAHASISWA_DAN_PRODI.csv; MEOWFORD_MASTER_PROFIL_UNIVERSITAS.txt", NOTE)
}

# NIM -> data ringkas (LOCAL: dijawab lokal, tidak dikirim ke Groq)
function answer_nim(num,   line, f, j, out) {
  if (!MHS_OK) return reply("LOCAL", "Dataset mahasiswa (meowford_generator/data/mahasiswa.txt) tidak ditemukan, sehingga pencarian NIM tidak dapat dilakukan.", "-")
  while ((getline line < F_MHS) > 0) {
    if (index(line, num "|") != 1) continue
    close(F_MHS); split(line, f, "|")
    j = (f[6] in PN_KD) ? PX[PN_KD[f[6]]] : 0
    out = "NIM " f[1] " (data contoh internal): " f[2]
    out = out (j ? "; program studi " D(j, "nama_program_studi") " (" D(j, "kode_prodi") ", " D(j, "jenjang") ", " FN[D(j, "kode_fakultas")] ")" : "; kode prodi numerik " f[6])
    out = out "; angkatan " f[7] "; status akhir " f[8] "; semester aktif " f[10] "; semester cuti " f[11] "; SKS lulus " f[12] "; IPK " f[13] " (semester kalender terakhir " f[9] ")."
    return reply("LOCAL", out, "mahasiswa.txt (meowford_generator/data)", "Pencarian dilakukan berdasarkan NIM; data pribadi lain tidak ditampilkan.")
  }
  close(F_MHS)
  reply("LOCAL", "NIM " num " tidak ditemukan pada dataset mahasiswa contoh MU.", "mahasiswa.txt (meowford_generator/data)", "Format NIM: 12 digit (angkatan, kode prodi numerik, nomor urut).")
}

function tarif_text(k,   i, s) {
  if (V["tarif", TX[k], "skema_tarif"] == "TARIF_TETAP_PROGRAM")
    return "tarif tetap per semester " V["tarif", TX[k], "tarif_tetap_per_semester"] (V["tarif", TX[k], "ipi_smm_sekali_bayar"] != "" ? "; keterangan IPI: " V["tarif", TX[k], "ipi_smm_sekali_bayar"] : "")
  for (i = 1; i <= 7; i++) s = s (i > 1 ? "; " : "") "SPP " i " " V["tarif", TX[k], "spp_" i "_per_semester"]
  return s (V["tarif", TX[k], "ipi_smm_sekali_bayar"] != "" ? "; IPI SMM sekali bayar " V["tarif", TX[k], "ipi_smm_sekali_bayar"] : "")
}

# Tarif hanya untuk prodi yang disebut. Teknik Informatika (FT07) dijawab FAQ (spp.txt).
function answer_tarif(   i, j, n, out, ti, list) {
  if (NPC) {
    for (i = 1; i <= NPC; i++) {
      j = D(PC[i], "kode_prodi")
      if (j == "FT07") { ti = 1; continue }
      if (!(j in TX)) continue
      if (++n <= 3) out = out nl(out) "Tarif " D(PC[i], "nama_program_studi") " (" j ", " D(PC[i], "jenjang") "): " tarif_text(j) "."
    }
    if (out == "") return 0
    if (n > 3) out = out "\n(" (n - 3) " program studi lain yang cocok tidak ditampilkan; sebutkan nama lengkap atau kodenya.)"
    if (ti) out = out "\nUntuk Teknik Informatika, tanyakan secara terpisah (rujukannya spp.txt)."
    reply("ANSWER", out, "TARIF_SPP_SEMUA_PROGRAM_STUDI.csv", "Tarif internal referensi MU, PERLU KONFIRMASI ke unit keuangan" (KEUMAIL != "" ? " (" KEUMAIL ")" : "") ". Tarif merupakan referensi internal dan perlu dikonfirmasi ke unit keuangan. Tarif prodi lain tidak sama dengan tarif Teknik Informatika.")
    return 1
  }
  if (NFC) {                                          # fakultas saja: tarif berbeda per prodi
    for (i = 1; i <= N["dir"]; i++) if (D(i, "kode_fakultas") == FC[1]) list = list (list == "" ? "" : "; ") D(i, "nama_program_studi") " (" D(i, "kode_prodi") ")"
    reply("ANSWER", "Tarif SPP berbeda untuk setiap program studi. Program studi di " FN[FC[1]] ": " list ". Sebutkan nama atau kode salah satunya untuk melihat tarifnya.", "DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv; TARIF_SPP_SEMUA_PROGRAM_STUDI.csv", "Tarif internal referensi MU, PERLU KONFIRMASI ke unit keuangan.")
    return 1
  }
  return 0
}

function unit_text(i) { return V["kon", i, "nama_unit"] ": " V["kon", i, "email_unit"] (V["kon", i, "cakupan_layanan"] != "" ? ". Cakupan layanan: " V["kon", i, "cakupan_layanan"] : "") "." }

function answer_kontak(   i, j, fc, a, n, w, lp, nm, score, bestscore, best, ties, localpart) {
  fc = NPC ? D(PC[1], "kode_fakultas") : (NFC ? FC[1] : "")
  if (fc in KF) { reply("ANSWER", unit_text(KF[fc]), "KONTAK_UNIT_AKADEMIK.csv", EMAIL_NOTE); return 1 }
  if (fc in FEM) { reply("ANSWER", "Email akademik " FN[fc] ": " FEM[fc] ".", "DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv", EMAIL_NOTE); return 1 }

  best = 0; bestscore = 0; ties = 0
  for (i = 1; i <= N["kon"]; i++) {
    lp = V["kon", i, "email_unit"]; sub(/@.*/, "", lp); nm = norm(V["kon", i, "nama_unit"])
    score = 0
    if (has(norm(V["kon", i, "kode_unit"]))) score += 12
    if (nm != "" && index(Q, " " nm " ")) score += 12

    n = split(nm, a, " ")
    for (j = 1; j <= n; j++) if (length(a[j]) >= 4 && has(a[j])) score += 3
    n = split(norm(lp), a, ".")
    for (j = 1; j <= n; j++) if (length(a[j]) >= 3 && has(a[j])) score += 4

    if (score > bestscore) { best = i; bestscore = score; ties = 1 }
    else if (score > 0 && score == bestscore) ties++
  }
  # Kata umum seperti "pusat" atau "kontak" tidak cukup untuk memilih satu unit.
  if (best == 0 || bestscore < 4 || ties > 1) return 0
  reply("ANSWER", unit_text(best), "KONTAK_UNIT_AKADEMIK.csv", EMAIL_NOTE)
  return 1
}

function answer_program_count(   i, n, j, list, byjen, jen, out) {
  if (!anyq("berapa,jumlah,jumlahnya,total,banyak,banyaknya,brp")) return 0
  if (!anyq("prodi,program studi,program studinya,jurusan")) return 0

  if (NPC) {
    n = NPC
    out = "Pertanyaan menyebut " n " program studi: "
    for (i = 1; i <= NPC; i++) out = out (i > 1 ? "; " : "") pnama(PC[i])
  } else if (NFC) {
    for (i = 1; i <= N["dir"]; i++) if (D(i, "kode_fakultas") == FC[1]) {
      n++
      list = list (list == "" ? "" : "; ") D(i, "nama_program_studi") " (" D(i, "kode_prodi") ", " D(i, "jenjang") ")"
    }
    out = FN[FC[1]] " memiliki " n " program studi"
    if (anyq("daftar,nama,sebutkan,apa saja")) out = out ": " list
  } else if (JEN != "") {
    for (i = 1; i <= N["dir"]; i++) if (D(i, "jenjang") == JEN) n++
    out = "Terdapat " n " program studi jenjang " JEN "."
  } else if (U) {
    n = N["dir"]
    for (i = 1; i <= N["dir"]; i++) byjen[D(i, "jenjang")]++
    out = "Meowford University memiliki " n " program studi aktif: "
    out = out byjen["D3"] " D3, " byjen["D4"] " D4, " byjen["S1"] " S1, " byjen["Profesi"] " Profesi, " byjen["S2"] " S2, dan " byjen["S3"] " S3."
  } else return 0

  reply("ANSWER", out, "DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv", NOTE)
  return 1
}

function answer_faklist(   i, n, list) {
  for (i = 1; i <= N["dir"]; i++) if (D(i, "kode_fakultas") == FC[1]) { n++; list = list (list == "" ? "" : "; ") D(i, "nama_program_studi") " (" D(i, "kode_prodi") ", " D(i, "jenjang") ")" }
  if (!n) return 0
  reply("ANSWER", FN[FC[1]] " (" FC[1] ") memiliki " n " program studi: " list ".", "DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv", NOTE)
  return 1
}

function answer_prodiinfo(   i, j, p, r, out, detail) {
  if (!NPC) return 0
  if (ld("profil")) {
    for (i = 1; i <= NPC && i <= 3; i++) {
      j = PC[i]; p = D(j, "kode_prodi"); r = IX["profil", p]
      detail = ""
      if (r) {
        detail = " Akreditasi " V["profil", r, "akreditasi"] " (berlaku hingga " V["profil", r, "akreditasi_berlaku_hingga"] "); gelar lulusan " V["profil", r, "gelar_lulusan"] "; daya tampung " V["profil", r, "daya_tampung_per_angkatan"] " per angkatan; masa studi normal " V["profil", r, "masa_studi_normal_semester"] " semester dan maksimal " V["profil", r, "batas_studi_maksimal_semester"] " semester; syarat lulus: " V["profil", r, "syarat_lulus"] "; prospek karier: " V["profil", r, "prospek_karier"] "."
      }
      out = out nl(out) (NPC > 1 ? i ") " : "") D(j, "nama_program_studi") " (kode " p "): jenjang " D(j, "jenjang") " di " FN[D(j, "kode_fakultas")] " (" D(j, "kode_fakultas") "). Mahasiswa tercatat " thousands(D(j, "jumlah_mahasiswa_tercatat")) " (seluruh status), berstatus Aktif " thousands(D(j, "jumlah_mahasiswa_aktif")) snap() ". Email akademik fakultas: " FEM[D(j, "kode_fakultas")] "." detail
    }
  } else {
    for (i = 1; i <= NPC && i <= 3; i++) {
      j = PC[i]
      out = out nl(out) (NPC > 1 ? i ") " : "") D(j, "nama_program_studi") " (kode " D(j, "kode_prodi") "): program studi jenjang " D(j, "jenjang") " di " FN[D(j, "kode_fakultas")] " (" D(j, "kode_fakultas") "). Mahasiswa tercatat " thousands(D(j, "jumlah_mahasiswa_tercatat")) " (seluruh status), berstatus Aktif " thousands(D(j, "jumlah_mahasiswa_aktif")) snap() ". Email akademik fakultas: " FEM[D(j, "kode_fakultas")] "."
    }
  }
  reply("ANSWER", out more_note(), "DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv; PROFIL_PRODI.csv", "Alamat email adalah alamat layanan unit, bukan staf perorangan. " NOTE)
  return 1
}
# ------------------------- dataset tambahan (dimuat saat dibutuhkan) ----------
function ld(t,   r, k, c) {
  if (LD[t] != "") return LD[t] > 0
  LD[t] = loadcsv(DSF[t], t, DSN[t]) ? 1 : -1
  if (LD[t] > 0) {
    c = DSK[t]
    for (r = 1; r <= N[t]; r++) {
      k = V[t, r, c]
      if (t == "kur" || t == "jalur" || t == "fasil" || t == "kaljen" || t == "jadwal") { RN[t, k]++; RR[t, k, RN[t, k]] = r }
      else IX[t, k] = r
      if (t == "kur") KIX[V[t, r, "kode_mk"]] = r
    }
  }
  return LD[t] > 0
}

function pnama(j) { return D(j, "nama_program_studi") " (" D(j, "kode_prodi") ", " D(j, "jenjang") ")" }
function more_note() { return (NPC > 2) ? "\n(" (NPC - 2) " program studi lain yang cocok tidak ditampilkan; sebutkan nama lengkap atau kodenya.)" : "" }
function keu_note() { return "PERLU KONFIRMASI ke unit keuangan" (KEUMAIL != "" ? " (" KEUMAIL ")" : "") "." }

function detect_sem(   i) {
  SEM = ""
  for (i = 1; i < NT; i++)
    if (tokin(TOK[i], "semester,smt,sem")) {
      if (TOK[i + 1] ~ /^[0-9]+$/) { SEM = TOK[i + 1] + 0; break }
      if (TOK[i + 1] == "ke" && TOK[i + 2] ~ /^[0-9]+$/) { SEM = TOK[i + 2] + 0; break }
    }
  if (SEM != "" && (SEM < 1 || SEM > 14)) SEM = ""
}

# ---- biaya di luar SPP
function answer_biaya(   i, p, r, k, s, out, all, F, LB, CL) {
  if (!NPC || !ld("biaya")) return 0
  split("praktikum per semester|kerja praktik atau praktik riset|ujian akhir|wisuda|almamater dan atribut|asuransi per tahun", LB, "|")
  split("biaya_praktikum_per_semester,biaya_kerja_praktik_atau_praktik_riset,biaya_ujian_akhir,biaya_wisuda,biaya_almamater_dan_atribut,biaya_asuransi_mahasiswa_per_tahun", CL, ",")
  F[1] = anyq("praktikum,praktek"); F[2] = anyq("kerja praktik,praktik riset,magang"); F[3] = anyq("ujian akhir,sidang,tugas akhir")
  F[4] = has("wisuda"); F[5] = anyq("almamater,atribut,jaket"); F[6] = has("asuransi")
  all = !(F[1] || F[2] || F[3] || F[4] || F[5] || F[6])
  for (i = 1; i <= NPC && i <= 2; i++) {
    r = IX["biaya", D(PC[i], "kode_prodi")]; if (!r) continue
    s = ""
    for (k = 1; k <= 6; k++) if (all || F[k]) s = s (s == "" ? "" : "; ") LB[k] " " V["biaya", r, CL[k]]
    out = out nl(out) "Biaya lain " pnama(PC[i]) ": " s "."
  }
  if (out == "") return 0
  reply("ANSWER", out more_note(), "BIAYA_LAIN_PER_PRODI.csv", "Biaya di luar SPP, tarif internal referensi MU, " keu_note() " " NOTE)
  return 1
}

# ---- profil prodi: akreditasi, gelar, daya tampung, masa studi, syarat lulus, karier
function answer_profil(   i, r, s, out, any, f) {
  if (!NPC || !ld("profil")) return 0
  f["akr"] = anyq("akreditasi,terakreditasi"); f["gel"] = has("gelar"); f["dt"] = anyq("daya tampung,kapasitas")
  f["ms"] = anyq("masa studi,lama studi,batas studi"); f["sl"] = anyq("syarat lulus,syarat kelulusan,syarat wisuda,syarat lulus kuliah")
  f["kar"] = anyq("prospek,karier,karir,lulusan jadi"); f["thn"] = anyq("tahun berdiri,berdiri sejak,didirikan,berdiri")
  any = f["akr"] || f["gel"] || f["dt"] || f["ms"] || f["sl"] || f["kar"] || f["thn"]
  if (!any) return 0
  for (i = 1; i <= NPC && i <= 2; i++) {
    r = IX["profil", D(PC[i], "kode_prodi")]; if (!r) continue
    s = ""
    if (f["akr"]) s = s "akreditasi " V["profil", r, "akreditasi"] " (berlaku hingga " V["profil", r, "akreditasi_berlaku_hingga"] "); "
    if (f["gel"]) s = s "gelar lulusan " V["profil", r, "gelar_lulusan"] "; "
    if (f["dt"]) s = s "daya tampung " V["profil", r, "daya_tampung_per_angkatan"] " mahasiswa per angkatan; "
    if (f["ms"]) s = s "masa studi normal " V["profil", r, "masa_studi_normal_semester"] " semester, batas maksimal " V["profil", r, "batas_studi_maksimal_semester"] " semester; "
    if (f["sl"]) s = s "syarat lulus: " V["profil", r, "syarat_lulus"] "; "
    if (f["kar"]) s = s "prospek karier: " V["profil", r, "prospek_karier"] "; "
    if (f["thn"]) s = s "berdiri sejak " V["profil", r, "tahun_berdiri"] "; "
    sub(/; $/, "", s)
    out = out nl(out) pnama(PC[i]) ": " s (s ~ /\.$/ ? "" : ".")
  }
  if (out == "") return 0
  reply("ANSWER", out more_note(), "PROFIL_PRODI.csv", NOTE)
  return 1
}

# ---- mata kuliah per prodi: daftar semester, detail satu mata kuliah, ringkasan
function mk_ref(code,   r) { r = KIX[code]; return r ? V["kur", r, "nama_mata_kuliah"] " (" code ")" : code }
function answer_mk(   i, p, j, n, r, k, out, sm, best, bl, nm, req, sks, wj, pl, list, parts, a, x, hasmatch) {
  if (!NPC || !ld("kur")) return 0
  detect_sem(); sm = SEM
  for (i = 1; i <= NPC && i <= 2; i++) {
    j = PC[i]; p = D(j, "kode_prodi"); n = RN["kur", p]; if (!n) continue
    best = 0; bl = 0
    if (anyq("prasyarat,sks") || sm == "")
      for (k = 1; k <= n; k++) {
        r = RR["kur", p, k]; nm = " " norm(V["kur", r, "nama_mata_kuliah"]) " "
        if (length(nm) > 8 && index(Q, nm) && length(nm) > bl) { best = r; bl = length(nm) }
      }
    if (best) {
      r = best; req = V["kur", r, "prasyarat"]
      if (req == "-") req = "tidak ada prasyarat"
      else { split(req, a, ";"); req = "prasyarat "; for (x = 1; a[x] != ""; x++) req = req (x > 1 ? "; " : "") (a[x] ~ /^MU/ ? mk_ref(a[x]) : a[x]) }
      out = out nl(out) V["kur", r, "nama_mata_kuliah"] " di " pnama(j) " (kode " V["kur", r, "kode_mk"] "): semester " V["kur", r, "semester"] ", " V["kur", r, "sks"] " SKS, " tolower(V["kur", r, "jenis_mata_kuliah"]) ", " req "."
    } else if (sm != "") {
      if (sm > 8) { out = out nl(out) "Struktur kurikulum MU hanya sampai semester 8; semester " sm " tidak memiliki daftar mata kuliah."; continue }
      list = ""; sks = 0
      for (k = 1; k <= n; k++) {
        r = RR["kur", p, k]
        if (V["kur", r, "semester"] + 0 != sm) continue
        list = list (list == "" ? "" : "; ") V["kur", r, "nama_mata_kuliah"] " (" V["kur", r, "sks"] " SKS, " tolower(V["kur", r, "jenis_mata_kuliah"]) ")"
        sks += V["kur", r, "sks"]
      }
      out = out nl(out) "Mata kuliah semester " sm " " pnama(j) ": " list ". Total " sks " SKS."
    } else {
      wj = 0; pl = 0; sks = 0
      for (k = 1; k <= n; k++) { r = RR["kur", p, k]; sks += V["kur", r, "sks"]; if (V["kur", r, "jenis_mata_kuliah"] == "Pilihan") pl++; else wj++ }
      out = out nl(out) pnama(j) " memiliki " n " mata kuliah (" sks " SKS) dalam 8 semester: " wj " wajib dan " pl " pilihan. Sebutkan semester (misalnya \"mata kuliah semester 3 " tolower(D(j, "nama_program_studi")) "\") atau nama mata kuliahnya untuk melihat detail dan prasyarat."
    }
    if (ld("profil") && (IX["profil", p] + 0) && V["profil", IX["profil", p], "masa_studi_normal_semester"] + 0 != 8 && !NOTED[p]) {
      NOTED[p] = 1
      out = out "\n(Struktur data kurikulum MU memakai 8 semester x 7 mata kuliah untuk semua jenjang; masa studi normal jenjang " D(j, "jenjang") " adalah " V["profil", IX["profil", p], "masa_studi_normal_semester"] " semester, lihat profil program studi.)"
    }
    hasmatch = 1
  }
  if (out == "") return 0
  reply("ANSWER", out more_note(), "KURIKULUM_MATA_KULIAH_PER_PRODI.csv", NOTE)
  return 1
}

# ---- jalur masuk dan kuota (TA 2026/2027), termasuk calon tanpa jalur
function answer_jalur(   i, p, n, k, r, jl, out, s, t, f1, f2, f3, sel, ok, nm) {
  if (!NPC || !ld("jalur")) return 0
  f1 = anyq("jpm,snbp"); f2 = anyq("utm,snbt"); f3 = anyq("smm,seleksi mandiri,mandiri"); sel = f1 || f2 || f3
  for (i = 1; i <= NPC && i <= 2; i++) {
    p = D(PC[i], "kode_prodi"); n = RN["jalur", p]; if (!n) continue
    s = ""; t = ""
    for (k = 1; k <= n; k++) {
      r = RR["jalur", p, k]; jl = V["jalur", r, "jalur"]
      if (jl == "Tanpa Jalur Masuk") { t = V["jalur", r, "jumlah_pendaftar"]; continue }
      ok = !sel || (f1 && jl ~ /JPM/) || (f2 && jl ~ /UTM/) || (f3 && jl ~ /SMM/) || (sel && jl !~ /JPM|UTM|SMM/)
      if (ok) s = s (s == "" ? "" : "; ") jl ": kuota " V["jalur", r, "kuota"] ", pendaftar " V["jalur", r, "jumlah_pendaftar"] ", lulus seleksi " V["jalur", r, "jumlah_lulus_seleksi"] ", daftar ulang " V["jalur", r, "jumlah_daftar_ulang"] ", tidak daftar ulang " V["jalur", r, "jumlah_tidak_daftar_ulang"]
    }
    out = out nl(out) "Jalur masuk TA 2026/2027 " pnama(PC[i]) ": " s ". Calon yang membuat akun penerimaan tetapi tidak mendaftar ke jalur masuk manapun: " t " orang (di luar mahasiswa tercatat)."
  }
  if (out == "") return 0
  reply("ANSWER", out more_note(), "JALUR_MASUK_DAN_KUOTA.csv", "Pendaftar yang daftar ulang menjadi mahasiswa angkatan 2026. " NOTE)
  return 1
}

# ---- fasilitas dan laboratorium
function answer_fasil(   i, p, n, k, r, s, out) {
  if (!NPC || !ld("fasil")) return 0
  for (i = 1; i <= NPC && i <= 2; i++) {
    p = D(PC[i], "kode_prodi"); n = RN["fasil", p]; if (!n) continue
    s = ""
    for (k = 1; k <= n; k++) { r = RR["fasil", p, k]; s = s (s == "" ? "" : "; ") V["fasil", r, "nama_fasilitas"] " (" V["fasil", r, "jenis_fasilitas"] ", " V["fasil", r, "gedung"] ", kapasitas " V["fasil", r, "kapasitas_orang"] " orang)" }
    out = out nl(out) "Fasilitas " pnama(PC[i]) ": " s "."
  }
  if (out == "") return 0
  reply("ANSWER", out more_note(), "FASILITAS_LABORATORIUM_PRODI.csv", NOTE)
  return 1
}

# ---- kalender akademik per jenjang
function answer_kaljen(   jn, i, k, n, r, pat, np, sm, kg, per, out, ok, m, a, b, hit) {
  jn = NPC ? D(PC[1], "jenjang") : JEN
  if (jn == "" || !ld("kaljen")) return 0
  np = 0
  if (anyq("uts,ujian tengah")) pat[++np] = "uts|ujian tengah"
  if (anyq("uas,ujian akhir semester")) pat[++np] = "uas|ujian akhir blok"
  if (anyq("krs,perwalian,bimbingan akademik")) pat[++np] = "krs"
  if (has("cuti")) pat[++np] = "cuti"
  if (anyq("spp,bayar,pembayaran,registrasi") || (has("daftar ulang") && !has("mahasiswa baru"))) pat[++np] = "pembayaran spp"
  if (anyq("mulai,dimulai,awal kuliah,awal perkuliahan")) pat[++np] = "dimulai"
  if (anyq("input nilai,sanggah nilai,nilai")) pat[++np] = "nilai"
  # S2/S3/Profesi
  if (anyq("seminar proposal,proposal,sempro")) pat[++np] = "seminar proposal"
  if (anyq("seminar hasil")) pat[++np] = "seminar hasil"
  if (anyq("ujian tesis,sidang tesis")) pat[++np] = "ujian tesis"
  if (anyq("ujian tertutup")) pat[++np] = "ujian tertutup"
  if (anyq("ujian terbuka,promosi")) pat[++np] = "ujian terbuka"
  if (anyq("sidang,ujian disertasi") && !anyq("ujian tesis,sidang tesis,ujian tertutup,ujian terbuka,promosi")) pat[++np] = "ujian tesis|ujian tertutup|ujian terbuka"
  if (anyq("kualifikasi")) pat[++np] = "kualifikasi"
  if (anyq("kemajuan studi,pemantauan")) pat[++np] = "kemajuan studi"
  if (anyq("judul,pembimbing")) pat[++np] = "judul"
  if (anyq("yudisium")) pat[++np] = "yudisium"
  if (anyq("wisuda")) pat[++np] = "wisuda"
  if (anyq("seleksi,penerimaan,mahasiswa baru,gelombang,pendaftaran,daftar ulang")) pat[++np] = "seleksi mahasiswa baru|hasil seleksi|daftar ulang mahasiswa baru"
  if (anyq("orientasi,pembekalan")) pat[++np] = "orientasi"
  if (anyq("uji kompetensi,ukmppd,ukni,ukom,try out")) pat[++np] = "uji kompetensi|try out"
  if (anyq("sumpah,pelantikan")) pat[++np] = "sumpah"
  if (anyq("osce,keterampilan klinis")) pat[++np] = "osce"
  if (anyq("remedial")) pat[++np] = "remedial"
  if (anyq("stase,lahan praktik,penempatan")) pat[++np] = "stase"
  if (!np) return 0
  sm = anyq("gasal,ganjil") ? "Gasal" : (has("genap") ? "Genap" : "")
  n = RN["kaljen", jn]
  for (k = 1; k <= n; k++) {
    r = RR["kaljen", jn, k]; kg = V["kaljen", r, "kegiatan"]
    if (sm != "" && V["kaljen", r, "semester"] != sm) continue
    ok = 0; for (m = 1; m <= np; m++) if (tolower(kg) ~ pat[m]) ok = 1
    if (!ok) continue
    a = V["kaljen", r, "tanggal_mulai"]; b = V["kaljen", r, "tanggal_selesai"]
    per = (a == b) ? fmtdate(a) : fmtdate(a) " sampai " fmtdate(b)
    out = out (out == "" ? "" : "; ") kg " semester " V["kaljen", r, "semester"] ": " per
    hit++
  }
  if (!hit) return 0
  reply("ANSWER", "Kalender akademik jenjang " jn " TA 2026/2027 - " out ".", "KALENDER_PER_JENJANG.csv", (jn == "S1" || jn == "D3" || jn == "D4") ? "Mengikuti kalender akademik MU TA 2026/2027 (SK Rektor) untuk S1 dan Diploma. " NOTE : "Jadwal jenjang " jn " adalah data internal MU tersendiri, bukan kalender S1 dan Diploma; konfirmasi ke bagian akademik. " NOTE)
  return 1
}

# ---- kontak program studi (ditambah email akademik fakultas)
function answer_kontakprodi(   i, r, j, out, fc) {
  if (!NPC || !ld("konprodi")) return 0
  for (i = 1; i <= NPC && i <= 2; i++) {
    j = PC[i]; r = IX["konprodi", D(j, "kode_prodi")]; if (!r) continue
    fc = D(j, "kode_fakultas")
    out = out nl(out) "Program Studi " D(j, "nama_program_studi") " (" D(j, "kode_prodi") "): email " V["konprodi", r, "email_program_studi"] "; lokasi layanan " V["konprodi", r, "lokasi_layanan"] "; jam layanan " V["konprodi", r, "jam_layanan"] "."
    out = out "\n" ((fc in KF) ? unit_text(KF[fc]) : "Email akademik " FN[fc] ": " FEM[fc] ".")
  }
  if (out == "") return 0
  reply("ANSWER", out more_note(), "KONTAK_PROGRAM_STUDI.csv; KONTAK_UNIT_AKADEMIK.csv", EMAIL_NOTE)
  return 1
}

# ---- kriteria status mahasiswa
function answer_kriteria(   i, k, out, st, r, all) {
  if (!ld("krit")) return 0
  if (has("calon mahasiswa") || has("calon")) { NS = 0; STS[++NS] = "Calon Mahasiswa" }
  all = (!NS && has("status"))
  if (!NS && !all) return 0
  if (all) {
    if (has("nonaktif") || (has("tidak") && has("aktif")) || (has("bukan") && has("aktif")))
      out = "Dataset tidak mendefinisikan 'Nonaktif' sebagai satu status akademik. Status dibedakan menjadi beberapa kategori berikut; jangan menyamakan seluruh kategori selain Aktif dengan satu status resmi Nonaktif. "
    NS = 0; for (i = 1; i <= NSO; i++) STS[++NS] = SO[i]
  }
  for (i = 1; i <= NS; i++) {
    r = IX["krit", STS[i]]; if (!r) continue
    out = out nl(out) "Status " STS[i] (V["krit", r, "jumlah_mahasiswa_tercatat"] != "" ? " (" thousands(V["krit", r, "jumlah_mahasiswa_tercatat"]) " mahasiswa tercatat)" : "") ": " V["krit", r, "kriteria_status"] " Ketentuan: " V["krit", r, "batas_dan_ketentuan"] " Tindak lanjut: " V["krit", r, "tindak_lanjut"]
  }
  if (out == "") return 0
  reply("ANSWER", out, "KRITERIA_STATUS_MAHASISWA.csv", SCOPE_NOTE " " NOTE)
  return 1
}

# ---- rincian per angkatan dari rekap (dibaca berurutan, tidak dimuat penuh)
# ---- matriks cakupan: batas penerapan layanan menurut jenjang
function answer_matrix(   i, cat, hit, out) {
  if (!ld("matrix")) return 0
  if (!anyq("cakupan,berlaku,aturan,seluruh,semua,antar,lintas,per jenjang,tiap jenjang")) return 0
  for (i = 1; i <= N["matrix"]; i++) {
    cat = V["matrix", i, "kategori_layanan"]
    hit = 0
    if (cat ~ /Kalender/ && anyq("kalender,jadwal,tanggal")) hit = 1
    else if (cat ~ /KRS/ && anyq("krs,perwalian")) hit = 1
    else if (cat ~ /UKT/ && anyq("ukt,spp,tarif")) hit = 1
    else if (cat ~ /Beasiswa/ && has("beasiswa")) hit = 1
    else if (cat ~ /E-learning/ && anyq("elearning,e learning,portal,upt tik")) hit = 1
    else if (cat ~ /Cuti/ && anyq("cuti,pindah,status")) hit = 1
    else if (cat ~ /Skripsi/ && anyq("skripsi,tugas akhir,tesis,disertasi")) hit = 1
    else if (cat ~ /Yudisium/ && anyq("yudisium,wisuda")) hit = 1
    if (hit) {
      out = cat ". Cakupan yang tersedia: " V["matrix", i, "cakupan_yang_sudah_tersedia"] ". Cakupan tambahan: " V["matrix", i, "cakupan_tambahan_v3"] ". Aturan penggunaan: " V["matrix", i, "aturan_penggunaan_chatbot"]
      reply("ANSWER", out, "MATRIKS_CAKUPAN_LAYANAN_PER_JENJANG.csv", NOTE)
      return 1
    }
  }
  return 0
}

function answer_rekap(   i, j, line, f, n, h, code, ang, st, qty, ok, status_ok, total, selected, label, out, detail, a, k, count, status_label, found) {
  if (DSF["rekap"] == "" || (getline line < DSF["rekap"]) < 0) return 0
  n = csvsplit(line, f)
  for (i = 1; i <= n; i++) h[trim(f[i])] = i

  if (NPC) {
    for (i = 1; i <= NPC; i++) selected[D(PC[i], "kode_prodi")] = 1
    label = "prodi "
    for (i = 1; i <= NPC; i++) label = label (i > 1 ? ", " : "") pnama(PC[i])
  } else if (NFC) {
    for (i = 1; i <= NFC; i++) selected[FC[i]] = 1
    label = "fakultas "
    for (i = 1; i <= NFC; i++) label = label (i > 1 ? ", " : "") FN[FC[i]]
  } else if (JEN != "") label = "jenjang " JEN
  else label = "seluruh universitas"

  while ((getline line < DSF["rekap"]) > 0) {
    split("", f); csvsplit(line, f)
    code = f[h["kode_prodi"]]; ang = f[h["angkatan"]]; st = f[h["status"]]; qty = f[h["jumlah_mahasiswa"]] + 0
    if (NPC && !(code in selected)) continue
    if (!NPC && NFC && !(D(PX[code], "kode_fakultas") in selected)) continue
    if (!NPC && !NFC && JEN != "" && D(PX[code], "jenjang") != JEN) continue
    if (ANG != "" && ang != ANG) continue

    status_ok = (NS == 0)
    if (NS > 0) for (i = 1; i <= NS; i++) if (st == STS[i]) status_ok = 1
    if (!status_ok) continue

    TOTAL[ang] += qty
    BY_STATUS[ang, st] += qty
    if (NS > 0) SELECTED_TOTAL[ang] += qty
    found++
  }
  close(DSF["rekap"])
  if (!found) return 0

  for (a = 2000; a <= 2035; a++) if (a in TOTAL) {
    if (NS > 0) {
      detail = ""
      for (i = 1; i <= NS; i++) {
        st = STS[i]; count = BY_STATUS[a, st]
        if (count > 0) detail = detail (detail == "" ? "" : "; ") thousands(count) " " st
      }
      if (detail != "") out = out (out == "" ? "" : "; ") a ": " detail
    } else {
      detail = ""
      for (i = 1; i <= NSO; i++) {
        st = SO[i]; count = BY_STATUS[a, st]
        if (count > 0) detail = detail (detail == "" ? "" : "; ") st " " thousands(count)
      }
      out = out (out == "" ? "" : "; ") a ": " thousands(TOTAL[a]) " tercatat (" detail ")"
    }
  }
  if (out == "") return 0

  if (NS > 0) {
    status_label = ""
    for (i = 1; i <= NS; i++) status_label = status_label (i > 1 ? "/" : "") STS[i]
    reply("ANSWER", "Jumlah mahasiswa berstatus " status_label " per angkatan untuk " label ": " out ".", "REKAP_MAHASISWA_PRODI_ANGKATAN_STATUS.csv", "Angkatan adalah tahun masuk, bukan tahun kelulusan. " NOTE)
  } else {
    reply("ANSWER", "Rekap status mahasiswa per angkatan untuk " label ": " out ".", "REKAP_MAHASISWA_PRODI_ANGKATAN_STATUS.csv", "Angkatan adalah tahun masuk. Jumlah tercatat menjumlahkan kategori status pada dataset; status dirinci di dalam kurung. " NOTE)
  }
  return 1
}

function colsum(file, col, fc, fv,   line, f, n, i, h, s) {
  if (file == "" || (getline line < file) < 0) return -1
  n = csvsplit(line, f); for (i = 1; i <= n; i++) h[trim(f[i])] = i
  while ((getline line < file) > 0) { split("", f); csvsplit(line, f); if (fc == "" || f[h[fc]] == fv) s += f[h[col]] }
  close(file); return s + 0
}
function rowcount(file,   line, n) { if (file == "" || (getline line < file) < 0) return -1; while ((getline line < file) > 0) n++; close(file); return n + 0 }

# ------------------------------ mode facts / check ---------------------------
# Fakta inti untuk system prompt Groq: dibaca dari CSV, bukan ditulis manual
function do_facts(   k) {
  if (!U) return
  print "FAKTA INTI DATABASE (dibaca otomatis dari STATISTIK_MAHASISWA_DAN_PRODI.csv" (SNAP != "" ? ", snapshot " fmtdate(SNAP) : "") "):"
  print "- Jumlah fakultas: " NSF "; jumlah program studi aktif: " UP "."
  print "- Mahasiswa TERCATAT (seluruh record, semua status akademik): " thousands(UT) " orang."
  print "- Mahasiswa berstatus AKTIF: " thousands(UA) " orang. Angka ini BERBEDA dari " thousands(UT) "; jangan pernah menyamakan keduanya atau menyebut " thousands(UT) " sebagai mahasiswa aktif."
  k = "STATUS" SUBSEP "Terdaftar"
  if (k in ST) print "- Status Terdaftar (" thousands(S(ST[k], "jumlah_mahasiswa_tercatat")) " orang) adalah kategori tersendiri, bukan Aktif."
  print "- Jumlah per fakultas/prodi/status/jenjang hanya boleh disebut jika ada di hasil pencarian database."
}

# Bandingkan angka total antar sumber: mahasiswa.txt, STATISTIK, DIREKTORI, MASTER_PROFIL
function do_check(   line, f, tot, akt, ok, miss, pt, pa, m) {
  ok = 1
  if (MHS_OK) {
    while ((getline line < F_MHS) > 0) { split(line, f, "|"); tot++; if (f[8] == "Aktif") akt++; if (f[7] == 2026) a26++ }
    close(F_MHS); print "mahasiswa.txt        : " thousands(tot) " record, " thousands(akt) " berstatus Aktif"
  } else { print "mahasiswa.txt        : TIDAK DITEMUKAN (atau prodi.txt hilang)"; miss = 1 }
  if (U) {
    print "STATISTIK (UNIVERSITAS): " thousands(UT) " tercatat, " thousands(UA) " Aktif"
    if (MHS_OK && (UT != tot || UA != akt)) { print "  !! BEDA dengan mahasiswa.txt"; ok = 0 }
  } else { print "STATISTIK_MAHASISWA_DAN_PRODI.csv: tidak tersedia/format tidak dikenali"; miss = 1 }
  if (N["dir"]) {
    print "DIREKTORI            : " N["dir"] " prodi, jumlah " thousands(SUMT) " tercatat, " thousands(SUMA) " Aktif"
    if (U && (SUMT != UT || SUMA != UA || N["dir"] != UP)) { print "  !! BEDA dengan STATISTIK"; ok = 0 }
  } else { print "DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv: tidak tersedia/format tidak dikenali"; miss = 1 }
  rk = colsum(ENVIRON["F_REKAP"], "jumlah_mahasiswa"); ra = colsum(ENVIRON["F_REKAP"], "jumlah_mahasiswa", "status", "Aktif")
  if (rk >= 0) {
    print "REKAP_MAHASISWA      : " thousands(rk) " tercatat, " thousands(ra) " Aktif"
    if (U && (rk != UT || ra != UA)) { print "  !! BEDA dengan STATISTIK"; ok = 0 }
  } else { print "REKAP_MAHASISWA_PRODI_ANGKATAN_STATUS.csv: tidak tersedia"; miss = 1 }
  kr = rowcount(ENVIRON["F_KUR"])
  if (kr >= 0) {
    print "KURIKULUM            : " thousands(kr) " mata kuliah (" N["dir"] " prodi x 56 = " thousands(N["dir"] * 56) ")"
    if (kr != N["dir"] * 56) { print "  !! jumlah mata kuliah tidak sama dengan jumlah prodi x 56"; ok = 0 }
  } else { print "KURIKULUM_MATA_KULIAH_PER_PRODI.csv: tidak tersedia"; miss = 1 }
  jd = colsum(ENVIRON["F_JALUR"], "jumlah_daftar_ulang")
  if (jd >= 0) {
    print "JALUR_MASUK          : " thousands(jd) " daftar ulang 2026/2027 (angkatan 2026 di mahasiswa.txt: " thousands(a26) ")"
    if (MHS_OK && jd != a26) { print "  !! BEDA dengan angkatan 2026 di mahasiswa.txt"; ok = 0 }
  } else { print "JALUR_MASUK_DAN_KUOTA.csv: tidak tersedia"; miss = 1 }
  while ((getline line < F_PROFIL) > 0) {
    m = line; gsub(/[^0-9]/, "", m)
    if (line ~ /^Jumlah mahasiswa tercatat:/) pt = m + 0
    if (line ~ /^Jumlah mahasiswa aktif:/) pa = m + 0
  }
  close(F_PROFIL)
  if (pt > 0) {
    print "MASTER_PROFIL        : " thousands(pt) " tercatat, " thousands(pa) " Aktif"
    if (U && (pt != UT || pa != UA)) { print "  !! BEDA dengan STATISTIK"; ok = 0 }
  }
  if (ld("kaprodi")) {
    kap_ok = (N["kaprodi"] == N["dir"])
    for (i=1;i<=N["kaprodi"];i++) {
      p=V["kaprodi",i,"kode_prodi"]
      if (!(p in PX) || V["kaprodi",i,"nama_kaprodi"]=="" || length(V["kaprodi",i,"nip"])!=18 || V["kaprodi",i,"nidn"]=="") kap_ok=0
    }
    print "KAPRODI_PER_PRODI    : " N["kaprodi"] " record untuk " N["dir"] " prodi"
    if (!kap_ok) { print "  !! cakupan atau identitas kaprodi tidak lengkap"; ok=0 }
  } else { print "KAPRODI_PER_PRODI.csv: tidak tersedia/format tidak dikenali"; miss=1 }
  if (ld("dosen")) {
  dosen_ok=1
  dosen_heads=0

  for (i=1;i<=N["dosen"];i++) {
    p=V["dosen",i,"kode_prodi"]

    if (!(p in PX) ||
        V["dosen",i,"kode_fakultas"]!=D(PX[p],"kode_fakultas") ||
        V["dosen",i,"nama_program_studi"]!=D(PX[p],"nama_program_studi") ||
        V["dosen",i,"jenjang_prodi"]!=D(PX[p],"jenjang"))
      dosen_ok=0

    if (V["dosen",i,"jabatan_struktural"]=="Ketua Program Studi")
      dosen_heads++
  }

  print "DOSEN_PER_PRODI      : " N["dosen"] " record; " dosen_heads " kaprodi"

  if (!dosen_ok || dosen_heads!=N["dir"]) {
    print "  !! relasi dosen/prodi/fakultas/jenjang tidak konsisten"
    ok=0
  }
} else {
  print "DOSEN_PER_PRODI.csv: tidak tersedia/format tidak dikenali"
  miss=1
}

if (ld("pimpinan")) {
  print "PIMPINAN_MU          : " N["pimpinan"] " record"
  if (N["pimpinan"]<2) {
    print "  !! data pimpinan belum lengkap"
    ok=0
  }
} else {
  print "PIMPINAN_MU.csv: tidak tersedia/format tidak dikenali"
  miss=1
}
  if (ld("jadwal")) {
    sched_ok = 1; sched_seen = 0
    for (i=1;i<=N["jadwal"];i++) {
      p=V["jadwal",i,"kode_prodi"]; sem=V["jadwal",i,"semester"]+0
      sched_count[p,sem]++; sched_seen++
      if (!(p in PX) || sem<1 || sem>8 || V["jadwal",i,"kode_mk"]=="" || V["jadwal",i,"hari"]=="" || V["jadwal",i,"jam_mulai"]=="" || V["jadwal",i,"jam_selesai"]=="") sched_ok=0
    }
    for (i=1;i<=N["dir"];i++) for (sem=1;sem<=8;sem++) if (sched_count[D(i,"kode_prodi"),sem]!=7) sched_ok=0
    print "JADWAL_KULIAH        : " sched_seen " record; target " (N["dir"]*8*7) " record (" N["dir"] " prodi x 8 semester x 7 mata kuliah)"
    if (!sched_ok || sched_seen != N["dir"]*8*7) { print "  !! jadwal tidak lengkap atau tidak konsisten"; ok=0 }
  } else { print "JADWAL_KULIAH_PER_PRODI_PER_SEMESTER.csv: tidak tersedia/format tidak dikenali"; miss=1 }
  print (!ok ? "HASIL: ADA KETIDAKSESUAIAN" : miss ? "HASIL: belum dapat diverifikasi penuh (ada file hilang)" : "HASIL: konsisten")
}

#utama 
BEGIN {
  MODE = ENVIRON["MODE"]; F_MHS = ENVIRON["F_MHS"]; F_PROFIL = ENVIRON["F_PROFIL"]
  NOTE = "Data internal proyek MU."
  EMAIL_NOTE = "Alamat layanan unit institusi (domain meowford.ac.id), bukan alamat staf perorangan. " NOTE
  SCOPE_NOTE = "Mahasiswa tercatat = seluruh record mahasiswa lintas status; mahasiswa Aktif = status akhir Aktif (sudah registrasi administrasi dan akademik). Status Terdaftar adalah kategori tersendiri, bukan Aktif."
  NSO = split("Aktif,Terdaftar,Cuti Akademik,Evaluasi Studi,Lulus,Pindah,Mengundurkan Diri,Gagal Studi/Drop Out,Terminal Kuliah,Tidak Terdaftar", SO, ",")

  HD = loadcsv(ENVIRON["F_DIR"], "dir", "kode_fakultas,nama_fakultas,kode_prodi,nama_program_studi,jenjang,jumlah_mahasiswa_tercatat,jumlah_mahasiswa_aktif,email_akademik")
  loadcsv(ENVIRON["F_STAT"], "stat", "jenis_ringkasan,kode,nama,jumlah_mahasiswa_tercatat,jumlah_mahasiswa_aktif")
  loadcsv(ENVIRON["F_TARIF"], "tarif", "kode_prodi,skema_tarif,tarif_tetap_per_semester,spp_1_per_semester,spp_7_per_semester")
  loadcsv(ENVIRON["F_KONTAK"], "kon", "kode_unit,nama_unit,email_unit")
  MHS_OK = loadprodi(ENVIRON["F_PRODI"]) && readable(F_MHS)
  DSF["kur"] = ENVIRON["F_KUR"];       DSN["kur"] = "kode_mk,kode_prodi,semester,nama_mata_kuliah,sks,jenis_mata_kuliah,prasyarat";   DSK["kur"] = "kode_prodi"
  DSF["biaya"] = ENVIRON["F_BIAYA"];   DSN["biaya"] = "kode_prodi,biaya_praktikum_per_semester,biaya_wisuda";                          DSK["biaya"] = "kode_prodi"
  DSF["akademik"] = ENVIRON["F_AKADEMIK"]; DSN["akademik"] = "kode_prodi,ketua_program_studi,visi,misi,fungsi_laboratorium,jadwal_kuliah_harian,persyaratan_penerimaan,peminatan"; DSK["akademik"] = "kode_prodi"
  DSF["kaprodi"] = ENVIRON["F_KAPRODI"]; DSN["kaprodi"] = "kode_prodi,nama_program_studi,nama_kaprodi,nip,nidn,nomor_sk_pengangkatan,tanggal_mulai_jabatan,tanggal_akhir_jabatan,jabatan_struktural,pangkat_golongan,jabatan_fungsional,pendidikan_tertinggi,bidang_keahlian,email_layanan_prodi,lokasi_kantor"; DSK["kaprodi"] = "kode_prodi"
  DSF["dosen"] = ENVIRON["F_DOSEN"]
  DSN["dosen"] = "id_dosen,nama,nama_dengan_gelar,nip,nidn,kode_fakultas,nama_fakultas,kode_prodi,nama_program_studi,jenjang_prodi,pendidikan_tertinggi,jabatan_fungsional,pangkat_golongan,status_kepegawaian,jabatan_struktural,rumpun_keahlian,bidang_keahlian,mata_kuliah_pengampu,email_layanan_prodi,kode_jabatan_fungsional,urutan_jabatan_fungsional,tanggal_pengangkatan_jfa,nomor_sk_jfa,riwayat_jabatan_fungsional_lengkap,jabatan_fungsional_sebelumnya,tanggal_pengangkatan_jfa_sebelumnya,nomor_sk_jfa_sebelumnya,jenjang_jfa_berikutnya,rentang_pangkat_golongan_jfa,pendidikan_minimum_jfa,status_kelengkapan_jfa,jumlah_riwayat_jfa"
  DSK["dosen"] = "id_dosen"
  DSF["pimpinan"] = ENVIRON["F_PIMPINAN"]
  DSN["pimpinan"] = "id_personel,nama,nama_dengan_gelar,id_pegawai_mu,id_akademik_mu,kode_fakultas,nama_fakultas,jabatan_struktural,pendidikan_tertinggi,jabatan_fungsional,pangkat_golongan,status_kepegawaian,rumpun_keahlian,bidang_keahlian,email_layanan_unit,tanggal_mulai_jabatan,tanggal_akhir_jabatan,nomor_sk_pengangkatan,lokasi_kantor"
  DSK["pimpinan"] = "id_personel"
  DSF["jadwal"] = ENVIRON["F_JADWAL_PRODI"]; DSN["jadwal"] = "kode_prodi,nama_program_studi,jenjang,semester,hari,jam_mulai,jam_selesai,kode_mk,nama_mata_kuliah,sks,jenis_pertemuan,jenis_mata_kuliah,ruang"; DSK["jadwal"] = "kode_prodi"
  DSF["profil"] = ENVIRON["F_PPRODI"]; DSN["profil"] = "kode_prodi,akreditasi,gelar_lulusan,daya_tampung_per_angkatan,masa_studi_normal_semester"; DSK["profil"] = "kode_prodi"
  DSF["jalur"] = ENVIRON["F_JALUR"];   DSN["jalur"] = "kode_prodi,jalur,kuota,jumlah_pendaftar,jumlah_daftar_ulang";                  DSK["jalur"] = "kode_prodi"
  DSF["fasil"] = ENVIRON["F_FASIL"];   DSN["fasil"] = "kode_prodi,nama_fasilitas,kapasitas_orang";                                     DSK["fasil"] = "kode_prodi"
  DSF["kaljen"] = ENVIRON["F_KALJEN"]; DSN["kaljen"] = "jenjang,semester,kegiatan,tanggal_mulai,tanggal_selesai";                      DSK["kaljen"] = "jenjang"
  DSF["konprodi"] = ENVIRON["F_KONPRODI"]; DSN["konprodi"] = "kode_prodi,email_program_studi,jam_layanan";                             DSK["konprodi"] = "kode_prodi"
  DSF["krit"] = ENVIRON["F_KRIT"];     DSN["krit"] = "status,kriteria_status,batas_dan_ketentuan,tindak_lanjut";                       DSK["krit"] = "status"
  DSF["matrix"] = ENVIRON["F_MATRIX"]; DSN["matrix"] = "kategori_layanan,cakupan_yang_sudah_tersedia,cakupan_tambahan_v3,aturan_penggunaan_chatbot"; DSK["matrix"] = "kategori_layanan"
  DSF["kebutuhan"] = ENVIRON["F_KEBUTUHAN"]; DSN["kebutuhan"] = "kode_prodi,dosen_eksisting,dosen_tambahan,dosen_final,kebutuhan_puncak_sks,rasio_mahasiswa_aktif_per_dosen"; DSK["kebutuhan"] = "kode_prodi"
  DSF["beban"] = ENVIRON["F_BEBAN"];         DSN["beban"] = "semester_akademik,id_dosen,kode_prodi,total_beban_sks_ekuivalen,status_beban_kerja";                  DSK["beban"] = "id_dosen"
  DSF["evaljfa"] = ENVIRON["F_EVALJFA"];     DSN["evaljfa"] = "id_dosen,kode_prodi,status_kesesuaian_pendidikan,status_kesesuaian_pangkat,status_administrasi_jfa,status_beban_kerja"; DSK["evaljfa"] = "id_dosen"
  DSF["bimbing"] = ENVIRON["F_BIMBING"];     DSN["bimbing"] = "id_bimbingan,kode_prodi,jumlah_mahasiswa_kelompok,nama_dosen_pembimbing,sks_bimbingan";           DSK["bimbing"] = "id_bimbingan"
  DSF["litian"] = ENVIRON["F_LITIAN"];       DSN["litian"] = "id_penugasan_penelitian,kode_proyek,judul_penelitian,kode_prodi,nama_dosen,peran_penelitian,sks_penelitian_per_semester"; DSK["litian"] = "id_penugasan_penelitian"
  DSF["tugas"] = ENVIRON["F_TUGAS"];         DSN["tugas"] = "id_penugasan,kode_prodi,kode_mk,nama_mata_kuliah,nama_dosen,kode_kelas,sks_pengajaran_dosen,semester_akademik"; DSK["tugas"] = "id_penugasan"
  DSF["kelas"] = ENVIRON["F_KELAS"];         DSN["kelas"] = "kode_prodi,kode_mk,semester_akademik,jumlah_kelas_paralel,total_sks_pengajaran_mata_kuliah,status_penawaran"; DSK["kelas"] = "kode_mk"
  DSF["riwayat"] = ENVIRON["F_RIWAYAT"];     DSN["riwayat"] = "id_riwayat_jfa,id_dosen,kode_prodi,status_riwayat";                                               DSK["riwayat"] = "id_riwayat_jfa"
  DSF["strukjfa"] = ENVIRON["F_STRUKJFA"];   DSN["strukjfa"] = "kode_jabatan_fungsional,nama_jabatan_fungsional,pendidikan_minimum,rentang_pangkat_golongan,sks_pengajaran_maksimal_per_semester,sks_penelitian_target_per_semester,sks_pengabdian_target_per_semester,sks_penunjang_target_per_semester,target_total_beban_sks_per_semester,masa_minimal_dari_jenjang_sebelumnya_tahun"; DSK["strukjfa"] = "kode_jabatan_fungsional"
  DSF["rekap"] = ENVIRON["F_REKAP"]
  index_data()

  if (MODE == "facts") { do_facts(); exit }
  if (MODE == "check") { do_check(); exit }

  NQ = norm(ENVIRON["QRAW"])
  sub(/^siap dosen/, "siapa dosen", NQ)
  Q = " " NQ " "
  NT = split(NQ, TOK, " ")
  for (i = 1; i <= NT; i++)                           # 1. NIM (12 digit)
    if (TOK[i] ~ /^[0-9]+$/ && length(TOK[i]) == 12) { answer_nim(TOK[i]); exit }
  if (NQ == "" || !HD) { print "NONE"; exit }
  # UKM memiliki database FAQ tersendiri; jangan salah menjawab dengan daftar fakultas/prodi.
  if (index(" " NQ " ", " ukm ") || index(NQ, "unit kegiatan mahasiswa") || index(NQ, "organisasi mahasiswa") || index(NQ, "ekstrakurikuler")) { print "NONE"; exit }

  find_entities()
  if (ENTITY_JENJANG_CONFLICT) {
    reply("ANSWER", "Nama program studi ditemukan, tetapi tidak pada jenjang " JEN ". Kandidat berdasarkan nama: " ENTITY_JENJANG_LIST ". Periksa kembali jenjang atau gunakan kode prodi.", "DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv", NOTE)
    exit
  }
  if (ENTITY_FUZZY_AMBIGUOUS && !NPC) {
    reply("ANSWER", "Ejaan nama program studi belum cukup spesifik. Kandidat terdekat: " ENTITY_FUZZY_LIST ". Sebutkan kode prodi atau nama fakultas agar pencarian tepat.", "DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv", NOTE)
    exit
  }
  if (ENTITY_SCOPE_CONFLICT) {
    reply("ANSWER", "Program studi " ENTITY_SCOPE_CONFLICT_LIST " tidak berada di " FN[FC[1]] ". Periksa kembali fakultas atau gunakan kode program studi yang sesuai.", "DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv", NOTE)
    exit
  }
  if (ENTITY_CONFLICT) {
    reply("ANSWER", "IDENTITAS PROGRAM STUDI TIDAK COCOK. Kode " ENTITY_CODE " terdaftar untuk " ENTITY_CODE_NAME " (" ENTITY_CODE "), sedangkan nama prodi yang disebut cocok dengan: " ENTITY_NAME_LIST ". Ulangi pertanyaan menggunakan nama dan kode yang sama dari salah satu entri tersebut.", "DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv", NOTE)
    exit
  }
  if (answer_kaprodi()) exit
  if (answer_ops()) exit
  if (answer_jfa()) exit
  if (answer_personel()) exit
  if (answer_jadwal_prodi()) exit
  if (answer_akademik_prodi()) exit
  if (answer_unavailable_prodi_attr()) exit
  if (answer_alumni_gap()) exit
  if (detect_status() < 0) {
    if (count_intent() && answer_nonactive()) exit
    if (anyq("kriteria,kriterianya,definisi") && answer_kriteria()) exit
    NS = 0
  }
  if (answer_matrix()) exit
  BRK = anyq("rincian,ringkasan,sebaran,distribusi,komposisi,breakdown,per status,masing masing") && anyq("mahasiswa,status")
  if (answer_program_count()) exit
  CI = count_intent()
  if (CI || BRK) detect_sem()
  if (!CI && !NPC && anyq("kriteria,kriterianya,definisi") && answer_kriteria()) exit                                   # 1b. kriteria status
  if (!CI && NPC && anyq("wisuda,almamater,atribut,asuransi,praktikum,praktek,kerja praktik,ujian akhir,biaya lain,biaya lainnya,biaya tambahan,di luar spp") && anyq("biaya,bayar,tarif,berapa,harga,uang,rincian,lain,lainnya,tambahan,luar") && answer_biaya()) exit   # 1c. biaya lain
  if (!CI && NPC && (anyq("kuota,jalur,pendaftar,jpm,utm,smm,snbp,snbt,seleksi mandiri") || has("calon")) && answer_jalur()) exit   # 1d. jalur masuk
  if (!CI && NPC && anyq("laboratorium,lab,fasilitas,studio,sarana") && answer_fasil()) exit                              # 1e. fasilitas
  if (!CI && NPC && answer_profil()) exit                                                                                  # 1f. profil prodi
  if (!CI && NPC && anyq("mata kuliah,matkul,kurikulum,prasyarat,sks") && answer_mk()) exit                                # 1g. mata kuliah
  if (!CI && (NPC || JEN != "") && anyq("jadwal,kalender,kapan,tanggal,periode,batas waktu") && !anyq("pkkmb,kkn,pindah,beasiswa") && (!anyq("wisuda") || JEN ~ /^(S2|S3|Profesi)$/ || (NPC && D(PC[1], "jenjang") ~ /^(S2|S3|Profesi)$/)) && answer_kaljen()) exit   # 1h. kalender jenjang
  if (anyq("per angkatan,tiap angkatan,setiap angkatan,masing masing angkatan,sebaran angkatan,menurut angkatan,berdasarkan angkatan,rekap angkatan") && answer_rekap()) exit   # 1i. rekap angkatan/status

  if (U && !NPC && !NFC && has("aktif") && anyq("tercatat,total,seluruh,semua,terdaftar,50 000,50000") && anyq("beda,perbedaan,bedanya,selisih,bandingkan,banding,sama,vs,kenapa,mengapa")) { answer_explain(); exit }
  if (anyq("spp,ukt,tarif,biaya,ipi") && !CI && answer_tarif()) exit                          # 2. tarif
  if ((CI || (BRK && N["stat"])) && answer_count()) exit                                      # 3. jumlah mahasiswa
  if (anyq("email,surel,kontak,hubungi,menghubungi,hubung,mail,contact,jam layanan,jam kerja,alamat") && NPC && answer_kontakprodi()) exit
  if (anyq("email,surel,kontak,hubungi,menghubungi,hubung,mail,contact,jam layanan,jam kerja,alamat,telepon,nomor") && answer_kontak()) exit                # 4. kontak
  if (NFC && anyq("prodi,program,jurusan") && !anyq("berapa,jumlah,total,banyak,brp") && answer_faklist()) exit   # 5. daftar prodi
  if (NPC && (anyq("kode,jenjang,fakultas,induk,naungan,statistik,profil") || (anyq("prodi,program,jurusan") && anyq("info,informasi,data,detail,tentang,profil,apa"))) && answer_prodiinfo()) exit   # 6. info prodi
  print "NONE"
}