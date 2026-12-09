# =============================================================================
#  GattoCode - mesin pencari FAQ (POSIX awk; jalan di mawk, gawk, busybox awk)
#
#  Dipanggil dari gattocode.sh:
#     QRAW="pertanyaan" SYN_FILE=... FAQ_FILES="file1<LF>file2" awk -f faq_engine.awk
#
#  Keluaran (baris pertama = status):
#     ANSWER   -> jawaban, lalu baris "@@SUMBER@@", lalu detail rujukan
#     CLOSE    -> sama seperti ANSWER, tetapi kecocokannya kurang pasti
#     SUGGEST  -> beberapa saran pertanyaan (satu per baris)
#     NONE     -> tidak ditemukan
#
#  Cara kerja singkat:
#   1. Semua huruf diubah ke huruf kecil, tanda baca dibuang, huruf/angka
#      dipisah ("s1" -> "s 1"), sehingga BESAR/kecil tidak berpengaruh.
#   2. Sinonim & singkatan disamakan (kamus_sinonim.txt) dan kata diubah ke
#      bentuk dasarnya (membayar / pembayaran / dibayar -> bayar).
#   3. Salah ketik diperbaiki otomatis (edit distance) ke kosakata FAQ.
#   4. Setiap kata diberi bobot (kata langka = penting, kata umum = kurang).
#   5. Setiap entri FAQ dinilai dari kata kunci terbaiknya; urutan kata,
#      kata sambung, dan kalimat panjang tidak menjadi masalah.
#   6. Kalimat yang berisi beberapa pertanyaan dipecah dan dijawab satu-satu.
# =============================================================================

# ------------------------------- utilitas ------------------------------------
function trim(s) {
  sub(/^[ \t\r\n]+/, "", s)
  sub(/[ \t\r\n]+$/, "", s)
  return s
}

function basename(p,   a, n) {
  n = split(p, a, "/")
  return a[n]
}

function cap(s) {
  return toupper(substr(s, 1, 1)) substr(s, 2)
}

function thousands(n,   s, out) {
  s = n ""
  out = ""
  while (length(s) > 3) {
    out = "." substr(s, length(s) - 2) out
    s = substr(s, 1, length(s) - 3)
  }
  return s out
}

# huruf kecil, hanya a-z0-9, huruf dan angka dipisah spasi.
function norm(s,   i, c, out, pc, n) {
  s = tolower(s)
  gsub(/[^a-z0-9]+/, " ", s)
  out = ""
  pc = ""
  n = length(s)
  for (i = 1; i <= n; i++) {
    c = substr(s, i, 1)
    if (pc != "" && pc != " " && c != " " && ((pc ~ /[0-9]/) != (c ~ /[0-9]/)))
      out = out " "
    out = out c
    pc = c
  }
  gsub(/ +/, " ", out)
  sub(/^ /, "", out)
  sub(/ $/, "", out)
  return out
}

function isnum(t) {
  return (t ~ /^[0-9]+$/)
}

# jarak edit (Damerau-Levenshtein sederhana)
function editdist(a, b,   la, lb, i, j, cost, d, t, ai, bj) {
  la = length(a); lb = length(b)
  if (la - lb > 2 || lb - la > 2) return 99
  for (i = 0; i <= la; i++) DD[i, 0] = i
  for (j = 0; j <= lb; j++) DD[0, j] = j
  for (i = 1; i <= la; i++) {
    ai = substr(a, i, 1)
    for (j = 1; j <= lb; j++) {
      bj = substr(b, j, 1)
      cost = (ai == bj) ? 0 : 1
      d = DD[i - 1, j] + 1
      t = DD[i, j - 1] + 1;       if (t < d) d = t
      t = DD[i - 1, j - 1] + cost; if (t < d) d = t
      if (i > 1 && j > 1 && ai == substr(b, j - 1, 1) && substr(a, i - 1, 1) == bj) {
        t = DD[i - 2, j - 2] + 1; if (t < d) d = t
      }
      DD[i, j] = d
    }
  }
  return DD[la, lb]
}

# ------------------------- sinonim & normalisasi -----------------------------
# Format kamus: "a,b,c=baku". Kiri satu kata -> diganti per kata;
# kiri lebih dari satu kata -> diganti sebagai frasa. Kanan boleh lebih dari satu kata.
function add_phrase_syn(alias, target,   a, t) {
  a = norm(alias); t = norm(target)
  if (a == "" || t == "") return
  PHK[++NPH] = a; PHV[NPH] = t
}

function add_word_syn(alias, target,   a, t) {
  a = norm(alias); t = norm(target)
  if (a == "" || t == "") return
  if (index(a, " ") > 0) add_phrase_syn(a, t)
  else SYN[a] = t
}

function load_builtin_aliases() {
  # UKM / organisasi mahasiswa
  add_phrase_syn("organisasi kemahasiswaan", "unit kegiatan mahasiswa")
  add_phrase_syn("organisasi mahasiswa", "unit kegiatan mahasiswa")
  add_phrase_syn("kegiatan ekstrakurikuler", "unit kegiatan mahasiswa")
  add_phrase_syn("kelompok minat dan bakat", "unit kegiatan mahasiswa")
  add_phrase_syn("klub mahasiswa", "unit kegiatan mahasiswa")
  add_phrase_syn("klub olahraga", "unit kegiatan mahasiswa olahraga")
  add_phrase_syn("klub seni", "unit kegiatan mahasiswa seni")
  add_phrase_syn("kegiatan minat bakat", "unit kegiatan mahasiswa")
  add_phrase_syn("unit aktivitas mahasiswa", "unit kegiatan mahasiswa")

  # Variasi nama layanan dan cara bertanya
  add_phrase_syn("pusat karir", "pusat karier")
  add_phrase_syn("career center", "pusat karier")
  add_phrase_syn("alamat surel", "email")
  add_phrase_syn("surat elektronik", "email")
  add_phrase_syn("cara menghubungi", "kontak")
  add_phrase_syn("bagaimana menghubungi", "kontak")
  add_phrase_syn("ke mana menghubungi", "kontak")
  add_phrase_syn("nomor kontak", "kontak")
  add_phrase_syn("kartu rencana studi", "krs")
  add_phrase_syn("jadwal pengisian krs", "krs")
  add_phrase_syn("perkuliahan dimulai", "awal kuliah")
  add_phrase_syn("kuliah dimulai", "awal kuliah")
  add_phrase_syn("uang semester", "spp")
  add_phrase_syn("biaya per semester", "spp")
  add_word_syn("surel", "email")
  add_word_syn("karir", "karier")
  add_word_syn("ekskul", "ukm")
}

function load_syn(file,   line, p, l, r, n, i, parts, key) {
  while ((getline line < file) > 0) {
    sub(/\r$/, "", line)
    if (line ~ /^[ \t]*#/) continue
    p = index(line, "=")
    if (p == 0) continue
    l = substr(line, 1, p - 1)
    r = norm(substr(line, p + 1))
    if (r == "") continue
    n = split(l, parts, ",")
    for (i = 1; i <= n; i++) {
      key = norm(parts[i])
      if (key == "") continue
      if (index(key, " ") > 0) { NPH++; PHK[NPH] = key; PHV[NPH] = r }
      else SYN[key] = r
    }
  }
  close(file)
  load_builtin_aliases()
  sort_phrases()
}

# Frasa terpanjang diproses lebih dulu agar tidak "terpotong" frasa yang lebih pendek.
function sort_phrases(   i, j, k, v) {
  for (i = 2; i <= NPH; i++) {
    k = PHK[i]; v = PHV[i]; j = i - 1
    while (j >= 1 && length(PHK[j]) < length(k)) {
      PHK[j + 1] = PHK[j]; PHV[j + 1] = PHV[j]; j--
    }
    PHK[j + 1] = k; PHV[j + 1] = v
  }
}

function expand(s,   i, idx, key, val, rest, out, n, parts, t, res) {
  s = " " s " "
  for (i = 1; i <= NPH; i++) {
    key = " " PHK[i] " "
    val = " " PHV[i] " "
    out = ""
    rest = s
    while ((idx = index(rest, key)) > 0) {
      out = out substr(rest, 1, idx - 1) val
      rest = substr(rest, idx + length(key))
    }
    s = out rest
  }
  n = split(s, parts, " ")
  res = ""
  for (i = 1; i <= n; i++) {
    t = parts[i]
    if (t == "") continue
    if (t in SYN) t = SYN[t]
    res = res " " t
  }
  sub(/^ /, "", res)
  return res
}

# --------------------------- pemotong imbuhan --------------------------------
function vowel_start(s) { return (s ~ /^[aeiou]/) }

function suffix_strip(c) {
  if (length(c) >= 6 && c ~ /kan$/) return substr(c, 1, length(c) - 3)
  if (length(c) >= 5 && c ~ /an$/)  return substr(c, 1, length(c) - 2)
  if (length(c) >= 5 && c ~ /[^aeiou]i$/) return substr(c, 1, length(c) - 1)
  return c
}

function stem(w,   n, r, rest, alt, pref, dflt, a1, a2, ok1, ok2, t) {
  n = length(w)
  if (n <= 4 || (w in PROTECT)) return w
  r = w
  if (length(r) > 5 && r ~ /(lah|kah|pun)$/) r = substr(r, 1, length(r) - 3)
  if (length(r) > 5 && r ~ /nya$/) r = substr(r, 1, length(r) - 3)
  if (r in PROTECT) return r
  n = length(r)

  pref = 0; rest = ""; alt = ""; dflt = 1
  if (n >= 6) {
    if (r ~ /^meng/ || r ~ /^peng/) {
      pref = 1; rest = substr(r, 5)
      if (vowel_start(rest)) { alt = "k" rest; dflt = 1 }
    } else if (r ~ /^meny/ || r ~ /^peny/) {
      pref = 1; rest = substr(r, 5)
      if (vowel_start(rest)) { alt = "s" rest; dflt = 2 }
    } else if (r ~ /^mem/ || r ~ /^pem/) {
      pref = 1; rest = substr(r, 4)
      if (vowel_start(rest)) { alt = "p" rest; dflt = 2 }
    } else if (r ~ /^men/ || r ~ /^pen/) {
      pref = 1; rest = substr(r, 4)
      if (vowel_start(rest)) { alt = "t" rest; dflt = 2 }
    } else if (r ~ /^ber/ || r ~ /^ter/ || r ~ /^per/) {
      pref = 1; rest = substr(r, 4)
    } else if (r ~ /^me/) {
      pref = 1; rest = substr(r, 3)
    } else if (r ~ /^di/) {
      pref = 1; rest = substr(r, 3)
    } else if ((r ~ /^pe/ || r ~ /^ke/) && r ~ /an$/) {
      pref = 1; rest = substr(r, 3)
    }
  }

  if (pref) {
    a1 = suffix_strip(rest)
    ok1 = (length(a1) >= 4 || (length(a1) == 3 && n >= 7))
    ok2 = 0
    if (alt != "") {
      a2 = suffix_strip(alt)
      ok2 = (length(a2) >= 4 || (length(a2) == 3 && n >= 7))
    }
    if (ok1 && ok2) {
      if ((a1 in VRAW) && !(a2 in VRAW)) return a1
      if ((a2 in VRAW) && !(a1 in VRAW)) return a2
      return (dflt == 2) ? a2 : a1
    }
    if (ok1) return a1
    if (ok2) return a2
  }

  if (r ~ /kan$/ && n >= 6) {
    t = substr(r, 1, n - 3)
    if (length(t) >= 3) return t
  }
  if (r ~ /an$/ && n >= 6) {
    t = substr(r, 1, n - 2)
    if (length(t) >= 4) return t
  }
  return r
}

function canon(w) {
  if (w == "" || isnum(w)) return w
  if (w in STEMC) return STEMC[w]
  return (STEMC[w] = stem(w))
}

# ----------------------------- bobot kata ------------------------------------
function weight(c) {
  if (isnum(c)) return 1.6
  if (c in STOPC) return 0.05
  if (c in INTENTC) return 0.6
  if (c in LIGHTC) return 0.25
  if (c in DFX) return log(1 + NE / DFX[c])
  return UNK
}

# kata tidak dikenal -> cari kata terdekat di kosakata FAQ (salah ketik)
function fuzzy(c,   i, v, d, maxd, best, bestd, bestdf, l) {
  l = length(c)
  if (l < 5 || isnum(c)) return c
  maxd = (l >= 10) ? 2 : 1
  best = ""; bestd = 99; bestdf = 0
  for (i = 1; i <= NCV; i++) {
    v = CVL[i]
    if (length(v) < 4) continue
    if (l < 6 && (substr(v, 1, 1) != substr(c, 1, 1) || substr(v, length(v), 1) != substr(c, l, 1))) continue
    d = editdist(c, v)
    if (d > maxd) continue
    if (d < bestd || (d == bestd && DFX[v] > bestdf)) {
      best = v; bestd = d; bestdf = DFX[v]
    }
  }
  return (best == "") ? c : best
}

# -------------------------- memuat database FAQ ------------------------------
function add_entry(kw, ans, src, scope, note, base,   n, i, parts, k, nk0, x) {
  NE++
  EANS[NE] = ans
  ESRC[NE] = src
  ESCOPE[NE] = scope
  ENOTE[NE] = note
  EFILE[NE] = base
  ECONV[NE] = (base == "percakapan.txt" || scope == "percakapan" || note == "percakapan") ? 1 : 0
  if (ECONV[NE]) { src = ""; scope = ""; note = ""; ESRC[NE] = ""; ESCOPE[NE] = ""; ENOTE[NE] = "" }
  ECLAR[NE] = (index(ans, "?") > 0) ? 1 : 0
  n = split(kw, parts, ",")
  k = 0
  for (i = 1; i <= n; i++) {
    x = trim(parts[i])
    if (norm(x) == "") continue
    k++
    KORIG[NE, k] = tolower(x)
    KRAW[NE, k] = expand(norm(x))
    KDEF[NE, k] = ((" " KRAW[NE, k] " ") ~ / (pengertian|singkatan) /) ? 1 : 0
  }
  NK[NE] = k
  if (k == 0) NE--
}

function parse_faq(file, base,   line, n, f, i, field) {
  while ((getline line < file) > 0) {
    sub(/\r$/, "", line)
    n = split(line, f, "|")
    for (i = 1; i <= n; i++) f[i] = trim(f[i])
    if (n < 3 || f[1] == "" || f[2] == "") continue
    if (n >= 5)      add_entry(f[1], f[2], f[3], f[4], f[5], base)
    else if (n == 4) add_entry(f[1], f[2], f[3], "", f[4], base)
    else             add_entry(f[1], f[2], f[3], "", "", base)

    if (base == "UKM_MEOWFORD.txt") {
      field = f[2]
      if (field ~ /bidang:[ \t]*/) {
        sub(/^.*bidang:[ \t]*/, "", field)
        sub(/;.*/, "", field)
        field = trim(field)
        if (field != "" && field != "Minat Bidang Fakultas") {
          EUKM_FIELD[NE] = norm(field)
          EUKM_FIELD_NAME[NE] = field
        }
      }
    }
  }
  close(file)
}

# MEOWFORD_MASTER_PROFIL_UNIVERSITAS.txt bukan format FAQ ("kunci|jawaban|..."),
# melainkan profil + tabel statistik. Diubah menjadi entri FAQ otomatis.
function parse_profil(file, base,   line, sec, n, f, label, val, src, scope, kw, lab, code, nm, ans, p, q, nlab, inner, outer) {
  src = base " (data internal MU)"
  scope = "Snapshot statistik 30 September 2026 (Semester Gasal 2026/2027)"
  sec = 0
  while ((getline line < file) > 0) {
    sub(/\r$/, "", line)
    line = trim(line)
    if (line == "") continue
    if (line ~ /^[0-9]+\. [A-Z0-9 ,\/()&-]+$/) { sec = substr(line, 1, index(line, ".") - 1) + 0; continue }
    if (line ~ /^PEMBARUAN /) { sec = 0; continue }          # catatan perubahan, bukan isi layanan
    if (sec == 17) continue                                   # aturan pemeliharaan internal
    if (sec >= 18) { PKN++; PKL[PKN] = line; continue }       # bagian 18-19: diproses parse_kampus()
    if (sec == 3 && index(line, "|") > 0) {
      n = split(line, f, "|")
      for (p = 1; p <= n; p++) f[p] = trim(f[p])
      if (n >= 5 && f[1] != "TOTAL") {
        code = f[1]; nm = f[2]
        ans = nm " (" code "): " f[3] ", " thousands(f[4] + 0) " " substr(f[4], index(f[4], " ") + 1) ", " thousands(f[5] + 0) " " substr(f[5], index(f[5], " ") + 1) " (snapshot 30 September 2026)."
        kw = tolower(code) "," tolower(nm) ",jumlah mahasiswa " tolower(nm) ",jumlah mahasiswa " tolower(code)
        kw = kw ",jumlah prodi " tolower(nm) ",jumlah program studi " tolower(nm) ",jumlah prodi " tolower(code)
        kw = kw ",mahasiswa aktif " tolower(nm) ",mahasiswa aktif " tolower(code) ",berapa mahasiswa " tolower(nm)
        kw = kw ",berapa prodi " tolower(nm) ",statistik " tolower(nm) ",data " tolower(nm)
        add_entry(kw, ans, src, scope, "Statistik internal dari mahasiswa.txt dan prodi.txt.", base)
      }
      continue
    }
    # bagian 4 (status mahasiswa) sudah dijawab data_engine.awk dari data terstruktur; indeks FAQ-nya menyerobot "mendaftar" ~ "terdaftar"
    if (sec == 0 || sec == 3 || sec == 4 || sec == 5) continue
    p = index(line, ": ")
    if (p == 0 || index(line, "|") > 0 || length(line) > 330) continue
    label = trim(substr(line, 1, p - 1))
    val = trim(substr(line, p + 2))
    if (label == "" || val == "" || length(label) > 45) continue
    lab = tolower(label)
    if (sec == 4) {
      ans = "Jumlah mahasiswa berstatus " label ": " thousands(val + 0) " orang (snapshot 30 September 2026)."
      kw = "mahasiswa " lab ",jumlah mahasiswa " lab ",berapa mahasiswa " lab ",mahasiswa berstatus " lab ",status " lab ",jumlah " lab
      if (lab ~ /drop out/) kw = kw ",jumlah do,mahasiswa do,mahasiswa drop out"
      if (lab == "lulus") kw = kw ",jumlah alumni,jumlah lulusan,mahasiswa lulus,berapa alumni"
      if (lab == "cuti akademik") kw = kw ",jumlah mahasiswa cuti,berapa mahasiswa cuti"
      add_entry(kw, ans, src, scope, "Status akhir mahasiswa dihitung otomatis dari mahasiswa.txt.", base)
    } else if (sec == 2) {
      inner = ""; outer = label
      q = index(label, "(")
      if (q > 0) { outer = trim(substr(label, 1, q - 1)); inner = tolower(substr(label, q + 1)); sub(/\).*/, "", inner) }
      ans = "Program studi jenjang " label ": " val "."
      kw = tolower(outer) ",jumlah prodi " tolower(outer) ",jumlah program studi " tolower(outer) ",berapa prodi " tolower(outer)
      if (inner != "") kw = kw "," inner ",jumlah prodi " inner ",jumlah program studi " inner ",berapa prodi " inner ",prodi " inner
      add_entry(kw, ans, src, scope, "Komposisi program studi menurut jenjang.", base)
    } else {
      if (sec == 1) OVV = OVV (OVV == "" ? "" : "; ") label ": " val
      ans = label ": " val
      kw = lab
      if (lab ~ /^jumlah /) {
        nlab = substr(lab, 8)
        kw = kw ",berapa " nlab ",total " nlab
      }
      if (lab ~ /^jumlah mahasiswa aktif/) kw = kw ",mahasiswa aktif,berapa mahasiswa aktif,total mahasiswa aktif"
      if (lab ~ /^jumlah mahasiswa tercatat/) kw = kw ",mahasiswa tercatat,berapa mahasiswa tercatat"
      if (lab ~ /^nama institusi/) kw = kw ",nama kampus,nama universitas"
      if (lab ~ /^jenis perguruan tinggi/) kw = kw ",kampus negeri atau swasta,status kampus,pts atau ptn"
      add_entry(kw, ans, src, scope, "Profil singkat universitas (data internal MU).", base)
    }
  }
  close(file)
  if (OVV != "")
    add_entry("profil lengkap,profil lengkap mu,profil lengkap universitas,profil lengkap meowford university,informasi lengkap universitas,informasi lengkap mu,informasi umum universitas,informasi umum mu,gambaran umum mu", "Profil singkat Meowford University: " OVV ". Rincian lain tersedia untuk alamat dan koordinat kampus, inventaris gedung, fasilitas, pusat penelitian, serta dokumen institusi.", src, scope, "Ringkasan bagian profil singkat master profil.", base)
  if (PKN > 0) parse_kampus(base, src)
}

# Bagian 18 (kampus, inventaris, fasilitas) dan 19 (dokumen institusi) master profil.
# Struktur: sub-bagian "18.x judul"; di 18.4 ada blok bertajuk (Perpustakaan, Asrama, ...);
# isi berupa baris "Label: nilai", butir "- Nama: uraian", daftar bernomor, dan paragraf.
function pk_unit(kw, ans, src, note, base) {
  if (ans != "") add_entry(kw, ans, src, "Seluruh sivitas akademika dan pengunjung", note, base)
}
function pk_endlist(   a) {
  if (PKLIST == "") return
  a = PKLISTLAB ": " PKLISTTXT
  pk_unit(PKLISTKW, a, PKSRC, "Bagian " PKSUB " master profil.", PKBASE)
  PKUNIT = PKUNIT (PKUNIT == "" ? "" : " ") a
  PKLIST = ""; PKLISTTXT = ""; PKLISTLAB = ""; PKLISTKW = ""
}
function pk_flush(   a) {
  pk_endlist()
  if (PKUNIT != "") pk_unit(PKUKW, PKUNIT, PKSRC, "Bagian " PKSUB " master profil.", PKBASE)
  PKUNIT = ""
}
function pk_suffix_kw(lab, blk,   out, n, i, sx) {
  out = (blk != "") ? lab " " tolower(blk) : lab     # label polos ("pendaftaran") terlalu umum di dalam blok
  n = split(PKSUFX, sx, ",")
  for (i = 1; i <= n; i++) if (sx[i] != "") {
    out = out "," lab " " sx[i]
    if (index(lab, " ") > 0) out = out "," substr(lab, 1, index(lab, " ") - 1) " " sx[i]   # "koordinat titik pusat kampus" -> "koordinat kampus"
  }
  return out
}
function parse_kampus(base, src,   i, line, p, label, val, lab, lab2, name, desc, q, inner, outer, kw, nb, blklist, first, subs) {
  PKBASE = base; PKSRC = src; PKSUB = ""; PKSUFX = ""; PKUNIT = ""; PKUKW = ""; PKLIST = ""
  nb = 0; blklist = ""; subs = ""
  for (i = 1; i <= PKN; i++) {
    line = PKL[i]
    if (line ~ /^[0-9]+\.[0-9]+ /) {
      pk_flush()
      if (PKSUB == "18.4" && blklist != "")
        pk_unit(tolower(PKTITLE) ",fasilitas layanan mahasiswa,fasilitas umum kampus", PKTITLE " mencakup: " blklist ".", src, "Bagian 18.4 master profil.", base)
      PKSUB = substr(line, 1, index(line, " ") - 1)
      PKTITLE = substr(line, index(line, " ") + 1)
      PKBLK = ""; PKUKW = tolower(PKTITLE); PKSUFX = ""
      if (PKSUB == "18.1") PKSUFX = "kampus,mu,meowford university,universitas"
      if (PKSUB == "19.1") PKSUFX = "mu,meowford university,universitas"
      if (PKSUB != "18.4") subs = subs (subs == "" ? "" : "; ") PKTITLE
      continue
    }
    if (PKSUB == "") continue
    # blok bertajuk di 18.4: baris pendek tanpa titik dua, bukan butir, tidak diakhiri titik
    if (PKSUB == "18.4" && index(line, ":") == 0 && substr(line, 1, 2) != "- " && substr(line, length(line)) != "." && length(line) <= 40) {
      pk_flush()
      PKBLK = line; PKUKW = tolower(line)
      blklist = blklist (blklist == "" ? "" : "; ") line
      continue
    }
    if (substr(line, 1, 2) == "- ") {
      pk_endlist()
      line = trim(substr(line, 3))
      p = index(line, ": ")
      if (p > 0) { name = trim(substr(line, 1, p - 1)); desc = trim(substr(line, p + 2)) } else { name = line; desc = "" }
      outer = name; inner = ""
      q = index(name, "(")
      if (q > 0) { outer = trim(substr(name, 1, q - 1)); inner = tolower(substr(name, q + 1)); sub(/\).*/, "", inner) }
      kw = tolower(outer)
      if (inner != "") kw = kw "," inner
      if (PKBLK != "") kw = kw "," tolower(outer) " " tolower(PKBLK)
      val = name (desc != "" ? ": " desc : "")
      if (substr(val, length(val)) != ".") val = val "."
      if (length(name) <= 70) pk_unit(kw, val, src, "Bagian " PKSUB " master profil.", base)
      PKUNIT = PKUNIT (PKUNIT == "" ? "" : " ") val
      continue
    }
    if (line ~ /^[0-9]+\. /) {                      # butir bernomor milik daftar (mis. Misi)
      if (PKLISTLAB != "") { PKLIST = 1; PKLISTTXT = PKLISTTXT (PKLISTTXT == "" ? "" : " ") line }
      continue
    }
    p = index(line, ": ")
    if (p == 0 && substr(line, length(line)) == ":") { pk_endlist(); PKLISTLAB = substr(line, 1, length(line) - 1); PKLISTKW = pk_suffix_kw(tolower(PKLISTLAB), PKBLK); continue }
    if (p > 0 && p <= 45 && substr(line, 1, 1) ~ /[A-Z]/) {
      pk_endlist()
      label = trim(substr(line, 1, p - 1)); val = trim(substr(line, p + 2)); lab = tolower(label)
      kw = pk_suffix_kw(lab, PKBLK)
      lab2 = lab; sub(/ layanan$/, "", lab2)
      if (lab2 != lab && lab2 != "jam") kw = kw "," pk_suffix_kw(lab2, PKBLK)
      if (substr(val, length(val)) != ".") val = val "."
      pk_unit(kw, (PKBLK != "" ? PKBLK " - " : "") label ": " val, src, "Bagian " PKSUB " master profil.", base)
      PKUNIT = PKUNIT (PKUNIT == "" ? "" : " ") label ": " val
      continue
    }
    pk_endlist()                                     # paragraf penjelas
    PKUNIT = PKUNIT (PKUNIT == "" ? "" : " ") line
  }
  pk_flush()
  if (PKSUB == "18.4" && blklist != "")
    pk_unit(tolower(PKTITLE) ",fasilitas layanan mahasiswa,fasilitas umum kampus", PKTITLE " mencakup: " blklist ".", src, "Bagian 18.4 master profil.", base)
  if (subs != "")
    pk_unit("fasilitas mu,fasilitas kampus,fasilitas universitas,fasilitas meowford university,inventaris kampus", "Profil kampus dan dokumen institusi MU mencakup: " subs "; serta fasilitas layanan mahasiswa dan umum (" blklist ").", src, "Bagian 18 dan 19 master profil.", base)
}

# ---------------------- membangun indeks setelah dimuat ----------------------
function build_index(   e, k, n, i, j, t, parts, c, seen, toks, ctoks) {
  # 1) kosakata mentah (untuk memilih bentuk dasar yang tepat)
  for (e = 1; e <= NE; e++) {
    ARAW[e] = expand(norm(EANS[e]))
    for (k = 1; k <= NK[e]; k++) {
      n = split(KRAW[e, k], parts, " ")
      for (i = 1; i <= n; i++) VRAW[parts[i]] = 1
    }
    n = split(ARAW[e], parts, " ")
    for (i = 1; i <= n; i++) VRAW[parts[i]] = 1
  }
  # 2) token kanonik, df, kosakata kanonik
  for (e = 1; e <= NE; e++) {
    split("", seen)
    for (k = 1; k <= NK[e]; k++) {
      n = split(KRAW[e, k], parts, " ")
      j = 0
      split("", ctoks)
      KJ[e, k] = " "
      for (i = 1; i <= n; i++) {
        c = canon(parts[i])
        if (c == "" || (c in ctoks)) continue
        ctoks[c] = 1
        j++
        KT[e, k, j] = c
        KJ[e, k] = KJ[e, k] c " "
        KHAS[e, c] = 1
        seen[c] = 1
        if (!(c in CVOC)) { CVOC[c] = 1; NCV++; CVL[NCV] = c }
      }
      KNT[e, k] = j
    }
    n = split(ARAW[e], parts, " ")
    for (i = 1; i <= n; i++) {
      c = canon(parts[i])
      if (c == "") continue
      AHAS[e, c] = 1
      seen[c] = 1
      if (!(c in CVOC)) { CVOC[c] = 1; NCV++; CVL[NCV] = c }
    }
    for (c in seen) DFX[c]++
  }
}

# ------------------------- analisis pertanyaan -------------------------------
# Mengisi QT[1..QN] (token kanonik unik), QW[], QI[token]=indeks, QJ, QTOT.
function analyze(q,   n, i, parts, t, c, s) {
  split("", QT); split("", QW); split("", QI)
  s = expand(norm(q))
  n = split(s, parts, " ")
  QN = 0; QTOT = 0; QUNK = 0; QJ = " "; QCONTENT = 0
  for (i = 1; i <= n; i++) {
    t = parts[i]
    c = canon(t)
    if (c == "") continue
    if (!(c in DFX) && !(c in STOPC) && !(c in LIGHTC) && !isnum(c)) c = fuzzy(c)
    if (c in QI) continue
    QN++
    QT[QN] = c
    QI[c] = QN
    QW[QN] = weight(c)
    QTOT += QW[QN]
    if (!(c in DFX) && !(c in STOPC) && !(c in LIGHTC) && !(c in INTENTC) && !isnum(c) && length(c) >= 4) QUNK += QW[QN]
    QJ = QJ c " "
    if (QW[QN] > 0.3) QCONTENT++
  }
  DEFQ = ((" " s " ") ~ / (pengertian|singkatan) /)
}

# Menilai semua entri terhadap pertanyaan yang sudah di-analyze().
function score_all(   unkf, imatch, imiss, e, k, j, t, Wm, Wp, prec, rec, conf, bonus, numpen, nt, i, matched, best, bk, bwm, wt) {
  unkf = 1 - 0.6 * (QUNK / QTOT)
  for (e = 1; e <= NE; e++) {
    best = 0; bk = 0; bwm = 0
    for (k = 1; k <= NK[e]; k++) {
      nt = KNT[e, k]
      if (nt == 0) continue
      Wm = 0; Wp = 0; numpen = 0; imatch = 0; imiss = 0
      split("", matched)
      for (j = 1; j <= nt; j++) {
        t = KT[e, k, j]
        wt = weight(t)
        Wp += wt
        if (t in QI) { Wm += wt; matched[t] = 1; if (t in INTENTC) imatch = 1 }
        else {
          if (isnum(t)) numpen = 1
          if (t in INTENTC) imiss = 1
        }
      }
      if (Wm == 0) continue
      bonus = 0
      for (i = 1; i <= QN; i++) {
        t = QT[i]
        if (!(t in matched) && ((e, t) in AHAS)) bonus += 0.5 * QW[i]
      }
      prec = Wm / Wp
      rec = (Wm + bonus) / QTOT
      if (rec > 1) rec = 1
      conf = prec * (0.5 + 0.5 * rec)
      if (nt >= 2 && index(QJ, KJ[e, k]) > 0) conf *= 1.15
      if (numpen) conf *= 0.3
      if (imatch) conf *= 1.08
      if (imiss) conf *= 0.9
      conf *= unkf
      if (DEFQ) {
        if (KDEF[e, k]) conf *= 1.25
        if (ECLAR[e]) conf *= 0.7
      }
      if (conf > best || (conf == best && Wm > bwm)) { best = conf; bk = k; bwm = Wm }
    }
    ECONF[e] = best
    EKB[e] = bk
    EWM[e] = bwm
  }
}

# Kecocokan dengan isi jawaban (cadangan bila kata kunci tidak ada yang cocok).
function text_cover(e,   i, t, hit, Wt, cnt) {
  Wt = 0; cnt = 0
  for (i = 1; i <= QN; i++) {
    t = QT[i]
    if ((e, t) in AHAS || (e, t) in KHAS) {
      Wt += QW[i]
      if (QW[i] > 0.5) cnt++
    }
  }
  TCNT = cnt
  return (QTOT > 0) ? Wt / QTOT : 0
}

function rank_better(e, b) {
  if (b == 0) return 1
  if (ECONF[e] > ECONF[b] + 0.0001) return 1
  if (ECONF[e] < ECONF[b] - 0.0001) return 0
  if (EWM[e] > EWM[b] + 0.0001) return 1
  if (EWM[e] < EWM[b] - 0.0001) return 0
  if (ECLAR[b] && !ECLAR[e]) return 1
  return 0
}

function best_entry(   e, b) {
  b = 0
  for (e = 1; e <= NE; e++) if (ECONF[e] > 0 && rank_better(e, b)) b = e
  return b
}

# Pecah kalimat menjadi beberapa pertanyaan bila ada kata penghubung.
function split_clauses(q, out,   s, n, i, parts, c) {
  s = tolower(q)
  gsub(/[?;,]|&| (dan|serta|sekaligus|juga|terus|trus|lalu|kemudian|plus) /, "|", s)
  n = split(s, parts, "|")
  c = 0
  for (i = 1; i <= n; i++) {
    if (norm(parts[i]) == "") continue
    out[++c] = parts[i]
  }
  return c
}

# ------------------------------ keluaran -------------------------------------
function emit_sources(e, prefix,   out) {
  out = ""
  if (ESRC[e] != "" && ESRC[e] != "-")     out = out prefix "Sumber: " ESRC[e] "\n"
  if (ESCOPE[e] != "" && ESCOPE[e] != "-") out = out prefix "Cakupan: " ESCOPE[e] "\n"
  if (ENOTE[e] != "" && ENOTE[e] != "-")   out = out prefix "Catatan: " ENOTE[e] "\n"
  return out
}

function print_answers(status, list, cnt,   i, src, tmp) {
  print status
  for (i = 1; i <= cnt; i++) {
    if (cnt > 1) printf "%d) ", i
    print EANS[list[i]]
    if (i < cnt) print ""
  }
  print "@@SUMBER@@"
  for (i = 1; i <= cnt; i++) {
    tmp = emit_sources(list[i], (cnt > 1) ? "[" i "] " : "")
    printf "%s", tmp
  }
}

function suggest_text(e,   k) {
  k = EKB[e]
  if (k == 0) k = 1
  return cap(KORIG[e, k])
}

# UKM tingkat universitas mempunyai klasifikasi bidang eksplisit. Untuk UKM
# fakultas, sumber hanya mencatat "Minat Bidang Fakultas"; jangan menebak bidangnya.
function ukm_field_answer(raw,   q, targets, order, ntarget, i, j, n, list, isukm, asksfield, counts, names, f, out, requested, target, target_name) {
  q = " " expand(norm(raw)) " "
  isukm = (index(q, " ukm ") || index(q, " unit kegiatan mahasiswa ") || index(q, " organisasi mahasiswa "))
  if (!isukm) return 0
  if (index(q, " pendaftaran ") || index(q, " mendaftar ") || index(q, " cara daftar ") || index(q, " bergabung ") || index(q, " jadwal ") || index(q, " latihan ") || index(q, " pengurus ") || index(q, " ketua ") || index(q, " biaya ") || index(q, " iuran ") || index(q, " oprec ") || index(q, " recruitment ")) return 0

  # Klasifikasi bidang yang benar-benar tersedia pada 19 UKM universitas.
  if (index(q, " olahraga ") || index(q, " sport ") || index(q, " atlet ")) targets["olahraga"] = 1
  if (index(q, " seni ") || index(q, " budaya ") || index(q, " tari ") || index(q, " teater ")) targets["seni dan budaya"] = 1
  if (index(q, " penalaran ") || index(q, " karya ilmiah ") || index(q, " penelitian ") || index(q, " riset ")) targets["penalaran dan karya ilmiah"] = 1
  if (index(q, " media ") || index(q, " jurnalistik ") || index(q, " pers ") || index(q, " fotografi ")) targets["media"] = 1
  if (index(q, " kerohanian ") || index(q, " rohani ") || index(q, " spiritual ") || index(q, " keagamaan ") || index(q, " agama ")) targets["kerohanian"] = 1
  if (index(q, " kepedulian sosial ") || index(q, " kegiatan sosial ") || index(q, " relawan ") || index(q, " pecinta alam ") || index(q, " palang merah ")) targets["kepedulian sosial"] = 1

  asksfield = (index(q, " bidang ") || ("olahraga" in targets) || ("seni dan budaya" in targets) || ("penalaran dan karya ilmiah" in targets) || ("media" in targets) || ("kerohanian" in targets) || ("kepedulian sosial" in targets) || ((index(q, " fakultas ") == 0) && (index(q, " teknologi ") || index(q, " kesehatan ") || index(q, " bisnis "))) || index(q, " bidang teknologi ") || index(q, " bidang kesehatan ") || index(q, " bidang bisnis "))
  if (!asksfield) return 0

  if (index(q, " fakultas ")) {
    print "ANSWER"
    print "Database mencatat 29 UKM tingkat fakultas, tetapi kolom bidang untuk entri tersebut masih berisi 'Minat Bidang Fakultas'. Karena itu UKM fakultas belum dapat dikelompokkan secara terverifikasi berdasarkan bidang. Daftar UKM per fakultas tersedia di database."
    print "@@SUMBER@@"
    print "Sumber: UKM_MEOWFORD.txt"
    print "Catatan: Klasifikasi bidang hanya tersedia untuk 19 UKM tingkat universitas."
    return 1
  }

  split("olahraga|seni dan budaya|penalaran dan karya ilmiah|media|kerohanian|kepedulian sosial", order, "|")
  for (j = 1; j <= 6; j++) {
    target = order[j]
    if (!(target in targets)) continue
    n = 0; list = ""; target_name = ""
    for (i = 1; i <= NE; i++) if (EFILE[i] == "UKM_MEOWFORD.txt" && EUKM_FIELD[i] == target) {
      n++
      if (target_name == "") target_name = EUKM_FIELD_NAME[i]
      f = EANS[i]; sub(/ — bidang:.*/, "", f)
      list = list (list == "" ? "" : "; ") f
    }
    if (n > 0) out = out (out == "" ? "" : "\n") "UKM bidang " target_name " tingkat universitas (" n "): " list "."
  }
  if (out != "") {
    print "ANSWER"
    print out
    print "@@SUMBER@@"
    print "Sumber: UKM_MEOWFORD.txt"
    print "Catatan: Daftar mengikuti klasifikasi bidang yang tersedia pada dataset UKM tingkat universitas."
    return 1
  }

  # Ringkasan bidang sumber, sekaligus jawaban jujur untuk kategori yang tidak ada.
  for (i = 1; i <= NE; i++) if (EFILE[i] == "UKM_MEOWFORD.txt" && EUKM_FIELD[i] != "") {
    f = EUKM_FIELD[i]
    counts[f]++
    names[f] = EUKM_FIELD_NAME[i]
  }
  out = "Bidang yang tercatat untuk 19 UKM tingkat universitas: "
  for (i = 1; i <= NE; i++) {
    f = EUKM_FIELD[i]
    if (f != "" && !(f in SEEN_FIELD)) {
      SEEN_FIELD[f] = 1
      out = out (substr(out, length(out), 1) == " " ? "" : "; ") names[f] " (" counts[f] ")"
    }
  }
  out = out ". Untuk 29 UKM tingkat fakultas, sumber hanya memberi label 'Minat Bidang Fakultas', bukan kategori bidang yang lebih spesifik."
  requested = ""
  if (index(q, " teknologi ")) requested = "teknologi"
  else if (index(q, " kesehatan ")) requested = "kesehatan"
  else if (index(q, " bisnis ")) requested = "bisnis"
  else if (index(q, " bidang ")) requested = "bidang yang ditanyakan"
  if (requested != "") out = out " Kategori '" requested "' tidak tercantum sebagai klasifikasi bidang eksplisit dalam dataset."
  print "ANSWER"
  print out
  print "@@SUMBER@@"
  print "Sumber: UKM_MEOWFORD.txt"
  print "Catatan: Kategori bidang diambil dari kolom bidang UKM tingkat universitas; klasifikasi bidang UKM fakultas belum tersedia."
  return 1
}

# Mengisi LST[] dengan entri terbaik dan mengembalikan statusnya.
function solve(q,   b, wb, wc, nc, i, cl, cb, cc, nl, list, dup, j, nonconv, e, tc, shown, sug, ns, bestt, cand, x) {
  analyze(q)
  if (ukm_field_answer(q)) return
  if (QN == 0 || QTOT == 0) { print "NONE"; return }
  score_all()
  wb = best_entry()
  wc = (wb > 0) ? ECONF[wb] : 0
  if (wb > 0 && ECONV[wb] && QUNK / QTOT > 0.3) { wb = 0; wc = 0 }

  # kalimat berisi beberapa pertanyaan?
  if (wc < 1.0) {
    nc = split_clauses(q, cl)
    if (nc >= 2) {
      nl = 0
      for (i = 1; i <= nc && i <= 4; i++) {
        analyze(cl[i])
        if (QN == 0 || QTOT == 0) continue
        score_all()
        cb = best_entry()
        cc = (cb > 0) ? ECONF[cb] : 0
        if (cc >= THRESH_ANS + 0.05) {
          dup = 0
          for (j = 1; j <= nl; j++) if (list[j] == cb) dup = 1
          if (!dup) list[++nl] = cb
        }
      }
      nonconv = 0
      for (j = 1; j <= nl; j++) if (!ECONV[list[j]]) nonconv++
      if (nl >= 2 && nonconv >= 2) {
        n2 = 0
        for (j = 1; j <= nl; j++) if (!ECONV[list[j]]) final[++n2] = list[j]
        print_answers("ANSWER", final, n2)
        return
      }
    }
    analyze(q)
    score_all()
    wb = best_entry()
    wc = (wb > 0) ? ECONF[wb] : 0
  }

  if (DEBUG != "") debug_top()

  if (wc < 1.0 && (("beda" in QI) || ("vs" in QI) || ("banding" in QI))) {
    nc = split(tolower(q), cl, / sama | dengan | dan | atau | vs | dari /)
    nl = 0
    for (i = 1; i <= nc; i++) {
      x2 = cl[i]
      gsub(/(apa|beda|bedanya|perbedaan|bandingan|perbandingan|antara)/, " ", x2)
      if (norm(x2) == "") continue
      analyze("pengertian " x2)
      if (QN == 0 || QTOT == 0) continue
      score_all()
      cb = best_entry()
      if (cb > 0 && ECONF[cb] >= THRESH_ANS) {
        dup = 0
        for (j = 1; j <= nl; j++) if (list[j] == cb) dup = 1
        if (!dup) list[++nl] = cb
      }
    }
    if (nl >= 2) { print_answers("ANSWER", list, nl); return }
    analyze(q)
    score_all()
  }

  if (wb > 0 && wc >= THRESH_ANS) {
    list[1] = wb
    print_answers("ANSWER", list, 1)
    return
  }

  # cadangan: cocokkan dengan isi jawaban
  bestt = 0; cand = 0
  for (e = 1; e <= NE; e++) {
    tc = text_cover(e)
    ETC[e] = tc
    if (TCNT >= 2 && tc >= 0.8 && (tc > bestt + 0.0001 || (tc > bestt - 0.0001 && cand > 0 && ECONF[e] > ECONF[cand]))) { bestt = tc; cand = e }
  }
  if (cand > 0 && QCONTENT >= 2) {
    list[1] = cand
    print_answers("CLOSE", list, 1)
    return
  }

  # saran
  ns = 0
  for (x = 1; x <= 3; x++) {
    b = 0
    for (e = 1; e <= NE; e++) {
      if (ECLAR[e] && ECONV[e]) continue
      if (e in SEL) continue
      if (ECONF[e] < THRESH_SUG || EWM[e] < 1.0) continue
      if (rank_better(e, b)) b = e
    }
    if (b == 0) break
    SEL[b] = 1
    sug[++ns] = suggest_text(b)
  }
  if (ns > 0) {
    print "SUGGEST"
    for (x = 1; x <= ns; x++) print sug[x]
  } else {
    print "NONE"
  }
}

function debug_top(   x, b, e, ns, used) {
  for (x = 1; x <= 5; x++) {
    b = 0
    for (e = 1; e <= NE; e++) {
      if (e in USED) continue
      if (ECONF[e] > 0 && rank_better(e, b)) b = e
    }
    if (b == 0) break
    USED[b] = 1
    printf "  [dbg] %.3f  #%d %s :: %s\n", ECONF[b], b, EFILE[b], KORIG[b, EKB[b]] > "/dev/stderr"
  }
  split("", USED)
}

# ------------------------------ uji mandiri ----------------------------------
# SELFTEST=1: setiap kata kunci di database dipakai sebagai pertanyaan dan harus
# mengembalikan jawaban dari entri yang sama (atau entri lain yang berkata
# kunci sama persis).
function selftest(   e, k, q, b, ok, fail, total, e2, k2, same) {
  total = 0; fail = 0
  for (e = 1; e <= NE; e++) {
    for (k = 1; k <= NK[e]; k++) {
      q = KORIG[e, k]
      total++
      analyze(q)
      score_all()
      b = best_entry()
      ok = (b == e)
      if (!ok && b > 0) {
        # kata kunci identik di entri lain dianggap benar
        for (k2 = 1; k2 <= NK[b]; k2++) if (KJ[b, k2] == KJ[e, k]) ok = 1
        if (EANS[b] == EANS[e]) ok = 1
      }
      if (!ok) {
        fail++
        printf "GAGAL: \"%s\" (%s #%d) -> #%d %s\n", q, EFILE[e], e, b, (b > 0 ? substr(EANS[b], 1, 60) : "-")
      }
    }
  }
  printf "SELFTEST: %d kata kunci diuji, %d gagal\n", total, fail
}

# main 
BEGIN {
  THRESH_ANS = 0.62
  THRESH_SUG = 0.30
  UNK = 2.7
  DEBUG = ENVIRON["DEBUG"]

  # kata yang tidak boleh dipotong imbuhannya
  np = split("semester seleksi peserta diploma terminal meowford universitas berapa bagaimana mengapa kenapa dimana mengenai kemahasiswaan berikut selamat sebelum sesudah perguruan pertama kedua ketiga sekolah salah mudah permisi perihal terkait pindahan", pp, " ")
  for (i = 1; i <= np; i++) PROTECT[pp[i]] = 1

  # kata sambung / pengisi kalimat: bobot hampir nol
  ns = split("apa apakah yang dan atau untuk dengan saya aku kamu anda kami kita nya itu ini ada adalah ya yah yaa dong deh sih tolong mohon saja aja kah dari di ke pada oleh akan agar supaya bisa dapat boleh mau ingin pengen pingin tanya nanya bertanya tahu tau kak kakak min admin bot gatto gattocode mas mbak pak bu bang bro sis nih tuh kok lah the is do does can my me please", st, " ")
  for (i = 1; i <= ns; i++) { PROTECT[st[i]] = 1; STOPW[st[i]] = 1 }

  # kata tanya, sapaan, dan kata umum: bobot kecil
  ni = split("kapan berapa mengapa dimana siapa cara", it, " ")
  for (i = 1; i <= ni; i++) { PROTECT[it[i]] = 1; INTENTW[it[i]] = 1 }
  nl = split("bagaimana mana lewat melalui juga sudah belum masih lebih sangat banget kalau kalo jika bila info informasi soal tentang mengenai terkait perihal seperti jadi buat bagi karena sebab tapi namun ketika saat sedang lagi halo hai hi hello hallo hey pagi siang sore malam selamat permisi assalamualaikum salam", lt, " ")
  for (i = 1; i <= nl; i++) { PROTECT[lt[i]] = 1; LIGHTW[lt[i]] = 1 }

  load_syn(ENVIRON["SYN_FILE"])

  nf = split(ENVIRON["FAQ_FILES"], files, "\n")
  for (i = 1; i <= nf; i++) {
    if (files[i] == "") continue
    base = basename(files[i])
    if (base ~ /^README/ || base ~ /^Informasi lain/) continue
    if (base ~ /PROFIL/) parse_profil(files[i], base)
    else parse_faq(files[i], base)
  }
  if (NE == 0) { print "NONE"; exit }

  build_index()
  for (w in STOPW)  STOPC[canon(expand(w))] = 1
  for (w in LIGHTW) LIGHTC[canon(expand(w))] = 1
  for (w in INTENTW) INTENTC[canon(expand(w))] = 1

  if (ENVIRON["SELFTEST"] != "") { selftest(); exit }

  solve(ENVIRON["QRAW"])
}
