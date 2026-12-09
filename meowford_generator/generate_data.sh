#!/usr/bin/env bash
#generator data akademik MU
#seluruh data yg dihasilkan itu data contoh internal & bukan data orang sungguhan

set -euo pipefail
export LC_ALL=C

JUMLAH_MAHASISWA="${1:-50000}"
SEED="${2:-42}"

if [[ ! "$JUMLAH_MAHASISWA" =~ ^[1-9][0-9]*$ ]]; then
  printf 'error: JUMLAH_MAHASISWA harus bilangan bulat positif\n' >&2
  exit 1
fi
if [[ ! "$SEED" =~ ^[0-9]+$ ]]; then
  printf 'error: SEED harus bilangan bulat nonnegatif.\n' >&2
  exit 1
fi
if (( JUMLAH_MAHASISWA > 729270 )); then
  printf 'error: batas aman maks itu 729270 mahasiswa biar nomor urut NIM tetap 001-999 per prodi dan angkatan.\n' >&2
  exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="${3:-$SCRIPT_DIR/data}"
AWK_BIN="${AWK_BIN:-awk}"
if ! command -v "$AWK_BIN" >/dev/null 2>/dev/null; then
  printf "error: interpreter AWK gak ditemuin: %s\n" "$AWK_BIN" >&2
  exit 1
fi
mkdir -p "$DATA_DIR"

CATALOG="$DATA_DIR/.catalog.tmp"
cat > "$CATALOG" <<'CATALOG_DATA'
FT|FT01|Teknik Sipil|S1|900
FT|FT02|Teknik Mesin|S1|700
FT|FT03|Teknik Industri|S1|800
FT|FT04|Teknik Kimia|S1|500
FT|FT05|Arsitektur|S1|800
FT|FT06|Teknik Elektro|S1|800
FT|FT07|Teknik Informatika|S1|1300
FT|FT08|Sistem Informasi|S1|800
FT|FT09|Teknik Material|S1|350
FT|FT10|Teknik Logistik|S1|450
FT|FT11|Magister Teknik Sipil|S2|180
FT|FT12|Magister Teknologi Informasi|S2|140
FT|FT13|Doktor Ilmu Teknik|S3|80
FEB|FEB01|Manajemen|S1|2700
FEB|FEB02|Akuntansi|S1|1800
FEB|FEB03|Ekonomi Pembangunan|S1|900
FEB|FEB04|Bisnis Digital|S1|500
FEB|FEB05|Magister Manajemen|S2|200
FEB|FEB06|Magister Akuntansi|S2|70
FEB|FEB07|Doktor Ilmu Ekonomi|S3|30
FH|FH01|Ilmu Hukum|S1|2600
FH|FH02|Magister Hukum|S2|300
FH|FH03|Doktor Ilmu Hukum|S3|100
FISIP|FISIP01|Administrasi Publik|S1|1250
FISIP|FISIP02|Ilmu Komunikasi|S1|1100
FISIP|FISIP03|Ilmu Politik|S1|600
FISIP|FISIP04|Sosiologi|S1|650
FISIP|FISIP05|Hubungan Internasional|S1|500
FISIP|FISIP06|Magister Administrasi Publik|S2|300
FK|FK01|Pendidikan Dokter|S1|1900
FK|FK02|Profesi Dokter|Profesi|700
FK|FK03|Magister Ilmu Biomedis|S2|200
FIKES|FIKES01|Keperawatan|S1|1400
FIKES|FIKES02|Kebidanan|S1|650
FIKES|FIKES03|Kesehatan Masyarakat|S1|1100
FIKES|FIKES04|Gizi|S1|600
FIKES|FIKES05|Farmasi|S1|650
FIKES|FIKES06|Profesi Ners|Profesi|450
FIKES|FIKES07|Profesi Bidan|Profesi|150
FIKES|FIKES08|Magister Kesehatan Masyarakat|S2|200
FKIP|FKIP01|Pendidikan Matematika|S1|650
FKIP|FKIP02|Pendidikan Bahasa Inggris|S1|700
FKIP|FKIP03|Pendidikan Bahasa Indonesia|S1|650
FKIP|FKIP04|Pendidikan Biologi|S1|550
FKIP|FKIP05|Pendidikan Guru Sekolah Dasar|S1|1900
FKIP|FKIP06|Pendidikan Anak Usia Dini|S1|450
FKIP|FKIP07|Pendidikan Jasmani|S1|750
FKIP|FKIP08|Bimbingan dan Konseling|S1|550
FKIP|FKIP09|Magister Teknologi Pendidikan|S2|250
FKIP|FKIP10|Magister Pendidikan Bahasa|S2|150
FAPERTA|FAPERTA01|Agroteknologi|S1|900
FAPERTA|FAPERTA02|Agribisnis|S1|1000
FAPERTA|FAPERTA03|Peternakan|S1|600
FAPERTA|FAPERTA04|Budidaya Perairan|S1|450
FAPERTA|FAPERTA05|Ilmu Kelautan|S1|350
FAPERTA|FAPERTA06|Kehutanan|S1|350
FAPERTA|FAPERTA07|Magister Agribisnis|S2|250
FST|FST01|Matematika|S1|500
FST|FST02|Biologi|S1|650
FST|FST03|Kimia|S1|550
FST|FST04|Fisika|S1|400
FST|FST05|Statistika|S1|800
FST|FST06|Sains Data|S1|1000
FST|FST07|Magister Sains Data|S2|400
FPSI|FPSI01|Psikologi|S1|2000
FPSI|FPSI02|Magister Psikologi|S2|300
FDKV|FDKV01|Desain Komunikasi Visual|S1|1000
FDKV|FDKV02|Desain Produk|S1|500
FDKV|FDKV03|Film dan Televisi|S1|400
FV|FV01|Manajemen Informatika|D3|450
FV|FV02|Akuntansi|D3|400
FV|FV03|Teknologi Rekayasa Perangkat Lunak|D4|450
FV|FV04|Akuntansi Sektor Publik|D4|300
CATALOG_DATA

"$AWK_BIN" -F'|' -v OFS='|' -v jumlah="$JUMLAH_MAHASISWA" -v seed="$SEED" -v out="$DATA_DIR" -v topik_file="$SCRIPT_DIR/katalog_topik_prodi.txt" '
function acak() {
  rng_state=(48271*rng_state)%2147483647
  return rng_state/2147483647
}

function add_names(    n) {
  male_count=split("Aditya|Agung|Aji|Akbar|Alif|Andika|Ardi|Arif|Bagas|Bima|Bintang|Daffa|Damar|Dani|Dimas|Dion|Eka|Fajar|Farhan|Fauzan|Galih|Gilang|Hadi|Hafiz|Hanif|Ilham|Indra|Iqbal|Irfan|Jaya|Kevin|Mahendra|Malik|Miko|Mukti|Naufal|Rafi|Raka|Rangga|Reza|Rizal|Rizki|Rudi|Ryan|Satria|Surya|Teguh|Wahyu|Yogi|Yoga|Yudha|Aldo|Anwar|Arman|Bayu|Danu|Fikri|Gema|Haris|Ilyas|Johan|Kresna|Lukman|Nanda|Pratama|Rendra|Rian|Ridho|Rifqi|Robby|Sandi|Taufik|Tegar|Tri|Wildan|Yusuf|Zaki|Abimanyu|Adnan|Alam|Alfian|Arkan|Banyu|Bram|Damar|Dhani|Fathan|Fauzi|Ghani|Ibrahim|Jefri|Kamal|Nabil|Radit|Rasyid|Samudra|Tama|Wiratama|Yazid|Zidan|Ammar|Darel|Faris|Haikal|Niko|Rafif|Rizwan|Syahrul|Tio", male, "|")
  female_count=split("Adelia|Adinda|Aisyah|Alya|Amalia|Amara|Anindya|Annisa|Aurelia|Ayu|Azizah|Belinda|Bella|Cahaya|Citra|Clarissa|Dahlia|Dara|Dewi|Dinda|Eka|Elisa|Elsa|Farah|Fathia|Feby|Fitri|Ghina|Intan|Ira|Jihan|Kirana|Laras|Lestari|Lina|Maharani|Maya|Melati|Nadia|Nadira|Nabila|Nadya|Nanda|Natasya|Nisa|Noura|Putri|Qonita|Rania|Rara|Ratih|Raisa|Raniah|Rika|Salma|Salsabila|Sarah|Sekar|Silvia|Sinta|Tiara|Utami|Vania|Winda|Yasmin|Zahra|Zahira|Ainun|Alika|Amanda|Amira|Anisa|Aulia|Azzahra|Clarita|Dian|Dira|Elma|Erina|Fania|Fira|Hana|Hasna|Indah|Kayla|Keisha|Laila|Marsha|Naura|Nayla|Niken|Nirmala|Puspa|Raisa|Safira|Shafira|Syifa|Tasya|Vira|Wulan|Aqila|Arumi|Ayesha|Bening|Desi|Fadila|Halimah|Kamila|Mutiara|Nayara|Prameswari|Sabrina|Tika", female, "|")
  last_count=split("Abdullah|Abidin|Adinata|Adriansyah|Agustian|Ananda|Anwar|Ardiansyah|Arifin|Asmara|Atmaja|Aulia|Baskara|Basri|Cahyadi|Cahyono|Darmawan|Darmawijaya|Dewantara|Dirgantara|Firmansyah|Gunawan|Halim|Hamdan|Hanafiah|Hardiansyah|Hartono|Hasibuan|Hidayat|Irawan|Iskandar|Ismail|Kurniawan|Kusuma|Kusumah|Laksono|Mahardika|Maulana|Maulida|Mulyadi|Nugraha|Nugroho|Pangestu|Permana|Prabowo|Prakoso|Pranata|Prasetya|Pratama|Purnama|Putra|Putri|Rahadian|Rahardjo|Rahman|Ramadhan|Rasyid|Rizaldi|Rochman|Sanjaya|Saputra|Sari|Setiawan|Setyawan|Siregar|Sitorus|Soedrajat|Subekti|Suharto|Sulaiman|Susanto|Syahputra|Syahreza|Tanjung|Wibowo|Wijaya|Wirawan|Yulianto|Yunus|Zakaria|Zulkarnain|Alamsyah|Anggraini|Ariani|Astuti|Berliana|Dalimunthe|Damanik|Dewi|Fauziah|Fitriyani|Handayani|Hasanah|Kusnadi|Larasati|Maharani|Marbun|Melinda|Nasution|Pertiwi|Prameswari|Rahmawati|Rosalina|Safitri|Sasmita|Siregar|Suryani|Utami|Wahyuni|Wulandari|Yuliana|Zahra|Zulkifli|Mardiana|Situmorang|Harahap|Lubis|Panjaitan|Simanjuntak|Manurung|Sinaga|Batubara|Daulay|Pane|Pohan|Saragih|Tobing", last, "|")
  city_count=split("Banda Aceh|Langsa|Lhokseumawe|Medan|Binjai|Pematangsiantar|Padang|Bukittinggi|Pekanbaru|Dumai|Jambi|Palembang|Prabumulih|Bengkulu|Bandar Lampung|Metro|Jakarta|Bandung|Bogor|Bekasi|Depok|Cirebon|Semarang|Surakarta|Yogyakarta|Surabaya|Malang|Kediri|Denpasar|Mataram|Pontianak|Singkawang|Palangka Raya|Banjarmasin|Balikpapan|Samarinda|Tarakan|Makassar|Parepare|Manado|Bitung|Gorontalo|Palu|Kendari|Ambon|Ternate|Jayapura|Sorong|Kupang|Waingapu|Tanjungpinang|Batam|Bima", city, "|")
}
function grade_for(ability, force_pass,    score,g) {
  score=ability+(acak()*26-13)
  if(score>=86) g="A"
  else if(score>=80) g="A-"
  else if(score>=75) g="B+"
  else if(score>=70) g="B"
  else if(score>=65) g="B-"
  else if(score>=60) g="C+"
  else if(score>=55) g="C"
  else if(score>=45) g="D"
  else g="E"
  if(force_pass && (g=="D" || g=="E")) g="C"
  return g
}
function grade_point(g) {
  if(g=="A") return 4.0
  if(g=="A-") return 3.7
  if(g=="B+") return 3.3
  if(g=="B") return 3.0
  if(g=="B-") return 2.7
  if(g=="C+") return 2.3
  if(g=="C") return 2.0
  if(g=="D") return 1.0
  return 0.0
}
function random_position(limit,    pos) {
  if(limit<=1) return 1
  return 1+int(acak()*limit)
}
function final_name(p) {
  if(level[p]=="S1") return "Skripsi"
  if(level[p]=="D3") return "Tugas Akhir"
  if(level[p]=="D4") return "Skripsi Terapan"
  if(level[p]=="S2") return "Tesis"
  if(level[p]=="S3") return "Disertasi"
  return "Karya Akhir Profesi"
}
function awalan(p,pref,t) {
  if(t ~ /^(Pengantar|Dasar)/) return t
  if(level[p]=="S2" || level[p]=="S3" || level[p]=="Profesi") return (pref=="Pengantar" ? "Kajian" : "Telaah") " " t
  return pref " " t
}
function katalog_name(p,s,j,    c,pr,kp) {
  c=original_code[p]
  if(!(c in tk_n)) return ""
  pr=tk_prak[c]; kp=tk_kp[c]
  if(s==1) { if(j==1) return awalan(p,"Pengantar",tk_t[c,1]); if(j==2) return awalan(p,"Dasar-Dasar",tk_t[c,2]); if(j==3) return awalan(p,"Dasar-Dasar",tk_t[c,3]); if(j==4) return pr " " tk_t[c,1] }
  if(s==2) { if(j==1) return tk_t[c,4]; if(j==2) return tk_t[c,5]; if(j==4) return pr " " tk_t[c,2] }
  if(s==3) { if(j==1) return tk_t[c,6]; if(j==2) return tk_t[c,7]; if(j==4) return pr " " tk_t[c,3] }
  if(s==4) { if(j==1) return tk_t[c,8]; if(j==2) return tk_t[c,9]; if(j==4) return pr " " tk_t[c,4] }
  if(s==5) { if(j==1) return tk_t[c,10]; if(j==2) return tk_t[c,11]; if(j==4) return pr " " tk_t[c,6] }
  if(s==6) { if(j==1) return tk_t[c,12]; if(j==2) return tk_t[c,13]; if(j==4) return pr " " tk_t[c,8] }
  if(s==7) { if(j==1) return "Topik Lanjut " tk_t[c,1]; if(j==3) return tk_t[c,14]; if(j==4) return kp }
  if(s==8) { if(j==1) return "Seminar " tk_t[c,10]; if(j==2) return "Topik Khusus " tk_t[c,12]; if(j==4) return final_name(p); if(j==6) return "Inovasi " tk_t[c,14] }
  return ""
}
function override_name(nm,p) {
  if(nm=="Skripsi") return final_name(p)
  if(level[p]=="S2" || level[p]=="S3") {
    if(nm=="Proposal Penelitian") return (level[p]=="S2" ? "Proposal Tesis" : "Proposal Disertasi")
    if(nm in ov_pasca) return ov_pasca[nm]
  }
  if(level[p]=="Profesi" && (nm in ov_prof)) return ov_prof[nm]
  return nm
}
function build_course_name(p,s,j,    nm) {
  nm=katalog_name(p,s,j)
  if(nm=="") nm=build_course_name_dasar(p,s,j)
  return override_name(nm,p)
}
function load_katalog(    tl,tf,nt,tt,ti,kc) {
  if(topik_file=="") return
  while((getline tl < topik_file)>0) {
    if(tl ~ /^#/ || tl=="") continue
    if(split(tl,tf,"|")<7) continue
    kc=tf[1]; tk_prak[kc]=tf[3]; tk_kp[kc]=tf[4]
    if(tf[5]!="-") { nt=split(tf[5],tt,";"); for(ti=1;ti<=nt;ti++) tk_t[kc,ti]=tt[ti]; tk_n[kc]=nt }
  }
  close(topik_file)
  split("Literasi Digital=Literasi Data dan Riset Digital|Bahasa Indonesia Akademik=Penulisan Ilmiah|Pendidikan Pancasila=Filsafat Ilmu|Statistika Dasar=Statistika Lanjut|Aplikasi Komputer=Perangkat Lunak Riset|Bahasa Inggris Akademik=Bahasa Inggris Ilmiah|Kewarganegaraan=Etika dan Integritas Akademik|Metode Kuantitatif Terapan=Metode Penelitian Kuantitatif|Komunikasi Akademik=Komunikasi Ilmiah|Agama dan Etika=Etika Keilmuan|Kreativitas dan Inovasi=Inovasi dan Hilirisasi Riset|Analisis Data Bidang Studi=Analisis Data Lanjut|Kewirausahaan=Kewirausahaan Berbasis Riset|Hukum dan Kebijakan=Kebijakan dan Regulasi Bidang Ilmu|Bahasa Inggris Profesi=Bahasa Inggris untuk Publikasi|Pemodelan Sistem=Pemodelan Lanjut|Etika Profesi=Etika Riset dan Profesi|Kepemimpinan=Kepemimpinan Akademik|Manajemen Proyek=Manajemen Riset|Metodologi Penelitian=Metodologi Penelitian Lanjut|Pengembangan Karier=Pengembangan Karier Akademik|Seminar Bidang Studi=Seminar Kemajuan Penelitian|Riset Terapan=Riset Mandiri Terbimbing|Manajemen Mutu=Manajemen Mutu Riset|Magang atau Praktik Industri=Praktik Riset di Lembaga Mitra",tt,"|")
  for(ti=1;ti in tt;ti++) { split(tt[ti],tf,"="); ov_pasca[tf[1]]=tf[2] }
  split("Pendidikan Pancasila=Etika dan Hukum Profesi|Literasi Digital=Literasi Informasi Profesi|Kewarganegaraan=Keselamatan dan Hak Pasien|Bahasa Indonesia Akademik=Komunikasi Profesional|Magang atau Praktik Industri=Praktik Profesi Terbimbing",tt,"|")
  for(ti=1;ti in tt;ti++) { split(tt[ti],tf,"="); ov_prof[tf[1]]=tf[2] }
}
function build_course_name_dasar(p,s,j,    program,t) {
  if(p==7) {
    split(it_course[s],it_parts,"|")
    return it_parts[j]
  }
  if(s==8 && j==4) return "Skripsi"
  if(s==1) {
    if(j==1) return "Pengantar " progname[p]
    if(j==2) return "Konsep Dasar " progname[p]
    if(j==3) return "Matematika Dasar untuk " progname[p]
    if(j==4) return "Praktikum Dasar " progname[p]
    if(j==5) return "Literasi Digital"
    if(j==6) return "Bahasa Indonesia Akademik"
    return "Pendidikan Pancasila"
  }
  if(s==2) {
    if(j==1) return "Teori dan Praktik " progname[p]
    if(j==2) return "Metode Analisis " progname[p]
    if(j==3) return "Statistika Dasar"
    if(j==4) return "Praktikum " progname[p]
    if(j==5) return "Aplikasi Komputer"
    if(j==6) return "Bahasa Inggris Akademik"
    return "Kewarganegaraan"
  }
  if(s==3) {
    if(j==1) return "Analisis Lanjut " progname[p]
    if(j==2) return "Perancangan " progname[p]
    if(j==3) return "Metode Kuantitatif Terapan"
    if(j==4) return "Laboratorium " progname[p]
    if(j==5) return "Komunikasi Akademik"
    if(j==6) return "Agama dan Etika"
    return "Kreativitas dan Inovasi"
  }
  if(s==4) {
    if(j==1) return "Aplikasi Terapan " progname[p]
    if(j==2) return "Manajemen " progname[p]
    if(j==3) return "Analisis Data Bidang Studi"
    if(j==4) return "Praktik Lapangan " progname[p]
    if(j==5) return "Kewirausahaan"
    if(j==6) return "Hukum dan Kebijakan"
    return "Bahasa Inggris Profesi"
  }
  if(s==5) {
    if(j==1) return "Pengembangan " progname[p]
    if(j==2) return "Evaluasi " progname[p]
    if(j==3) return "Pemodelan Sistem"
    if(j==4) return "Praktikum Lanjut " progname[p]
    if(j==5) return "Etika Profesi"
    if(j==6) return "Kepemimpinan"
    return "Manajemen Proyek"
  }
  if(s==6) {
    if(j==1) return "Integrasi Keilmuan " progname[p]
    if(j==2) return "Inovasi " progname[p]
    if(j==3) return "Metodologi Penelitian"
    if(j==4) return "Studio Terapan " progname[p]
    if(j==5) return "Analitik dan Pengambilan Keputusan"
    if(j==6) return "Pengembangan Karier"
    return "Pilihan Bidang Studi"
  }
  if(s==7) {
    if(j==1) return "Proyek Terapan " progname[p]
    if(j==2) return "Seminar Bidang Studi"
    if(j==3) return "Riset Terapan"
    if(j==4) return "Praktik Profesional " progname[p]
    if(j==5) return "Manajemen Mutu"
    if(j==6) return "Magang atau Praktik Industri"
    return "Proposal Penelitian"
  }
  if(j==1) return "Seminar dan Pendalaman " progname[p]
  if(j==2) return "Topik Khusus " progname[p]
  if(j==3) return "Publikasi Ilmiah"
  if(j==4) return "Skripsi"
  if(j==5) return "Seminar Hasil"
  if(j==6) return "Inovasi Bidang Studi"
  return "Etika Penelitian"
}
function choose_student_status(year,    x) {
  if(year==2026) return "Aktif"
  if(year<=2020 && acak()<0.80) return "Lulus"
  x=acak()
  if(x<0.4655) return "Aktif"
  if(x<0.5689) return "Gagal Studi/Drop Out"
  if(x<0.6465) return (acak()<0.5 ? "Mengundurkan Diri" : "Pindah")
  if(x<0.7068) return (acak()<0.72 ? "Cuti Akademik" : "Terminal Kuliah")
  if(x<0.8241) return "Terdaftar"
  if(x<0.9267) return "Tidak Terdaftar"
  return "Evaluasi Studi"
}
function add_semester_record(nim,k,year,stype,semactive,    acad,gy,term,sempts,semcr,ipsval,ipkval) {
  gy=year+int((k-1)/2)
  term=(k%2 ? "G" : "P")
  acad=sprintf("%d/%d-%s",gy,gy+1,term)
  sempts=0
  semcr=0
  if(stype=="Aktif") {
    if(semactive<=8) {
      for(coursej=1;coursej<=7;coursej++) {
        cc=(semactive-1)*7+coursej
        code=course_code[pidx,cc]
        credit=course_credit[pidx,cc]
        if(forced_course[cc]) g="E"
        else g=grade_for(ability,is_grad)
        gp=grade_point(g)
        print nim,k,code,g,sprintf("%.1f",gp) >> nilai_file
        sempts+=gp*credit
        semcr+=credit
        if(latest_seen[cc]) {
          point_total-=latest_point[cc]*latest_credit[cc]
          denom_total-=latest_credit[cc]
          if(latest_grade[cc]!="E") passed_total-=latest_credit[cc]
        }
        latest_seen[cc]=1
        latest_grade[cc]=g
        latest_point[cc]=gp
        latest_credit[cc]=credit
        point_total+=gp*credit
        denom_total+=credit
        if(g!="E") passed_total+=credit
      }
    } else {
      rr=semactive-8
      cc=repeat_course[rr]
      if(cc>0) {
        code=course_code[pidx,cc]
        credit=course_credit[pidx,cc]
        if(!is_grad && rr==1 && cc==53) g="E"
        else g=grade_for(ability,is_grad)
        gp=grade_point(g)
        print nim,k,code,g,sprintf("%.1f",gp) >> nilai_file
        sempts+=gp*credit
        semcr+=credit
        if(latest_seen[cc]) {
          point_total-=latest_point[cc]*latest_credit[cc]
          denom_total-=latest_credit[cc]
          if(latest_grade[cc]!="E") passed_total-=latest_credit[cc]
        }
        latest_seen[cc]=1
        latest_grade[cc]=g
        latest_point[cc]=gp
        latest_credit[cc]=credit
        point_total+=gp*credit
        denom_total+=credit
        if(g!="E") passed_total+=credit
      }
    }
  }
  ipsval=(semcr>0 ? sempts/semcr : 0)
  ipkval=(denom_total>0 ? point_total/denom_total : 0)
  print nim,k,acad,stype,semcr,sprintf("%.2f",ipsval),passed_total,sprintf("%.2f",ipkval) >> ips_file
}
BEGIN {
  rng_state=0
  for(seed_pos=1;seed_pos<=length(seed);seed_pos++) {
    rng_state=(rng_state*10+(substr(seed,seed_pos,1)+0))%2147483647
  }
  if(rng_state==0) rng_state=1
  add_names()
  load_katalog()
  it_course[1]="Pengantar Teknologi Informasi|Matematika Diskrit|Logika Informatika|Algoritma dan Pemrograman I|Sistem Digital|Bahasa Indonesia Akademik|Pendidikan Pancasila"
  it_course[2]="Struktur Data|Kalkulus|Algoritma dan Pemrograman II|Arsitektur dan Organisasi Komputer|Sistem Operasi|Bahasa Inggris Akademik|Kewarganegaraan"
  it_course[3]="Pemrograman Berorientasi Objek|Basis Data|Jaringan Komputer|Statistika dan Probabilitas|Analisis Algoritma|Interaksi Manusia dan Komputer|Etika Profesi"
  it_course[4]="Pemrograman Web|Rekayasa Perangkat Lunak|Sistem Manajemen Basis Data|Administrasi Sistem|Jaringan Komputer Lanjut|Pemrograman Mobile|Matematika Komputasi"
  it_course[5]="Kecerdasan Buatan|Pembelajaran Mesin|Keamanan Informasi|Komputasi Awan|Data Mining|Analisis dan Desain Sistem|Metodologi Penelitian"
  it_course[6]="Pembelajaran Mendalam|Sistem Terdistribusi|DevOps dan Otomasi|Rekayasa Data|Desain Pengalaman Pengguna|Pengujian Perangkat Lunak|Kewirausahaan Digital"
  it_course[7]="Big Data Analytics|Pemrosesan Bahasa Alami|Computer Vision|Manajemen Proyek TI|Proposal Penelitian|Tata Kelola TI|Kerja Praktik"
  it_course[8]="Arsitektur Enterprise|Forensik Digital|Audit Sistem Informasi|Skripsi|Seminar Hasil|Inovasi Produk Digital|Etika Penelitian"
  nilai_file=out "/nilai.txt"
  ips_file=out "/ips.txt"
  mahasiswa_file=out "/mahasiswa.txt"
  matakuliah_file=out "/matakuliah.txt"
  prodi_file=out "/prodi.txt"
  readme_file=out "/README.txt"
  printf "" > nilai_file; close(nilai_file)
  printf "" > ips_file; close(ips_file)
  printf "" > mahasiswa_file; close(mahasiswa_file)
}
{
  pcount++
  fac[pcount]=$1
  original_code[pcount]=$2
  progname[pcount]=$3
  level[pcount]=$4
  weight[pcount]=$5+0
  numeric_code[pcount]=sprintf("%05d",pcount)
  total_weight+=$5
}
END {
  if(pcount!=73) {
    print "Kesalahan: katalog program studi harus berisi tepat 73 prodi." > "/dev/stderr"
    exit 2
  }
  for(p=1;p<=pcount;p++) {
    print numeric_code[p],original_code[p],progname[p],fac[p],level[p],weight[p] > prodi_file
    for(s=1;s<=8;s++) {
      for(j=1;j<=7;j++) {
        idx=(s-1)*7+j
        code=sprintf("MU%03d%02d%02d",p,s,j)
        course_code[p,idx]=code
        course_credit[p,idx]=(j<=4 ? 3 : 2)
        cname=build_course_name(p,s,j)
        print code,cname,course_credit[p,idx],s,numeric_code[p] > matakuliah_file
      }
    }
  }
  close(prodi_file)
  close(matakuliah_file)

  allocated=0
  for(p=1;p<=pcount;p++) {
    exact_quota=jumlah*weight[p]/total_weight
    quota[p]=int(exact_quota)
    remainder[p]=exact_quota-quota[p]
    allocated+=quota[p]
  }
  leftover=jumlah-allocated
  for(j=1;j<=leftover;j++) {
    best=1
    for(p=2;p<=pcount;p++) if(remainder[p]>remainder[best]) best=p
    quota[best]++
    remainder[best]=-1
  }
  students_remaining=jumlah
  for(i=1;i<=jumlah;i++) {
    r=acak()*students_remaining
    cumulative=0
    pidx=1
    for(p=1;p<=pcount;p++) {
      cumulative+=quota[p]
      if(r<cumulative) {pidx=p; break}
    }
    quota[pidx]--
    students_remaining--
    year=2017+int(acak()*10)
    key=pidx SUBSEP year
    seqno=++cohort_seq[key]
    if(seqno>999) {
      print "Kesalahan: nomor urut NIM melebihi 999 untuk prodi dan angkatan." > "/dev/stderr"
      exit 3
    }
    nim=sprintf("%04d%05d%03d",year,pidx,seqno)
    status=choose_student_status(year)
    maxcal=2*(2026-year)+1
    if(year==2026) maxcal=1
    is_grad=(status=="Lulus" ? 1 : 0)

    if(is_grad) {
      if(acak()<0.70) target_active=8+int(acak()*2)
      else target_active=10+int(acak()*5)
      if(target_active>maxcal) target_active=maxcal
      max_cuti=maxcal-target_active
      cuti_target=(max_cuti>0 ? int(acak()*( (max_cuti<4 ? max_cuti : 4)+1 )) : 0)
      nr_target=0
      endcal=target_active+cuti_target
      final_type="Aktif"
    } else if(status=="Gagal Studi/Drop Out") {
      if(maxcal>=15) {
        target_active=15
        cuti_target=maxcal-15
        nr_target=0
        endcal=maxcal
        final_type="Aktif"
      } else {
        nr_target=3
        cuti_target=0
        target_active=maxcal-3
        if(target_active<0) target_active=0
        endcal=maxcal
        final_type="Tidak Terdaftar"
      }
    } else if(status=="Cuti Akademik" || status=="Terminal Kuliah") {
      nr_min=maxcal-18
      if(nr_min<0) nr_min=0
      nr_max=maxcal-2
      if(nr_max>2) nr_max=2
      if(nr_max<nr_min) nr_max=nr_min
      nr_target=nr_min+(nr_max>nr_min ? int(acak()*(nr_max-nr_min+1)) : 0)
      base_cuti=maxcal-nr_target-14
      if(base_cuti<1) base_cuti=1
      max_cuti=maxcal-nr_target-1
      if(max_cuti>4) max_cuti=4
      if(max_cuti<1) max_cuti=1
      if(base_cuti>max_cuti) base_cuti=max_cuti
      cuti_target=base_cuti+(max_cuti>base_cuti ? int(acak()*(max_cuti-base_cuti+1)) : 0)
      target_active=maxcal-nr_target-cuti_target
      if(target_active<0) target_active=0
      endcal=maxcal
      final_type="Cuti"
    } else if(status=="Tidak Terdaftar") {
      nr_target=(maxcal>1 ? 1+int(acak()*2) : 1)
      if(nr_target>maxcal) nr_target=maxcal
      base_cuti=maxcal-nr_target-14
      if(base_cuti<0) base_cuti=0
      if(base_cuti>4) base_cuti=4
      max_cuti=maxcal-nr_target-1
      if(max_cuti>4) max_cuti=4
      if(max_cuti<base_cuti) max_cuti=base_cuti
      cuti_target=base_cuti+(max_cuti>base_cuti ? int(acak()*(max_cuti-base_cuti+1)) : 0)
      target_active=maxcal-nr_target-cuti_target
      if(target_active<0) target_active=0
      endcal=maxcal
      final_type="Tidak Terdaftar"
    } else if(status=="Mengundurkan Diri" || status=="Pindah") {
      endcal=(maxcal>1 ? 1+int(acak()*maxcal) : 1)
      if(endcal>14) {
        nr_target=endcal-18
        if(nr_target<0) nr_target=0
        cuti_target=endcal-14-nr_target
      } else {
        nr_target=(endcal>2 ? int(acak()*3) : 0)
        if(nr_target>endcal-1) nr_target=endcal-1
        max_cuti=endcal-nr_target-1
        if(max_cuti>4) max_cuti=4
        cuti_target=(max_cuti>0 ? int(acak()*(max_cuti+1)) : 0)
      }
      target_active=endcal-nr_target-cuti_target
      if(target_active<1) {target_active=1; nr_target=endcal-cuti_target-1}
      if(nr_target<0) nr_target=0
      final_type="Aktif"
    } else {
      lower=maxcal-6
      if(lower<1) lower=1
      upper=(maxcal<14 ? maxcal : 14)
      if(upper<lower) upper=lower
      target_active=lower+int(acak()*(upper-lower+1))
      remaining=maxcal-target_active
      nr_min=remaining-4
      if(nr_min<0) nr_min=0
      nr_max=(remaining<2 ? remaining : 2)
      if(nr_max<nr_min) nr_max=nr_min
      nr_target=nr_min+(nr_max>nr_min ? int(acak()*(nr_max-nr_min+1)) : 0)
      cuti_target=remaining-nr_target
      endcal=maxcal
      final_type="Aktif"
    }

    if(cuti_target>4) cuti_target=4
    if(cuti_target<0) cuti_target=0
    if(nr_target<0) nr_target=0
    if(nr_target>3) nr_target=3
    if(target_active<0) target_active=0
    if(target_active+cuti_target+nr_target>endcal) {
      nr_target=endcal-target_active-cuti_target
      if(nr_target<0) nr_target=0
    }
    if(target_active+cuti_target+nr_target<endcal) {
      extra=endcal-target_active-cuti_target-nr_target
      if(final_type=="Cuti") cuti_target+=extra
      else nr_target+=extra
    }
    if(cuti_target>4) {
      overflow=cuti_target-4
      cuti_target=4
      target_active+=overflow
    }
    if(target_active+cuti_target+nr_target>endcal) target_active=endcal-cuti_target-nr_target
    if(target_active<0) target_active=0

    # Pastikan semester terakhir sesuai status administratif.
    for(k=1;k<=endcal;k++) sem_type[k]="Aktif"
    if(final_type=="Cuti") sem_type[endcal]="Cuti"
    else if(final_type=="Tidak Terdaftar") sem_type[endcal]="Tidak Terdaftar"
    left_cuti=cuti_target-(final_type=="Cuti" ? 1 : 0)
    left_nr=nr_target-(final_type=="Tidak Terdaftar" ? 1 : 0)
    if(left_cuti<0) left_cuti=0
    if(left_nr<0) left_nr=0
    attempts=0
    while(left_cuti>0 && attempts<100) {
      pos=random_position(endcal-1)
      if(sem_type[pos]=="Aktif") {sem_type[pos]="Cuti"; left_cuti--}
      attempts++
    }
    attempts=0
    while(left_nr>0 && attempts<100) {
      pos=random_position(endcal-1)
      if(sem_type[pos]=="Aktif") {sem_type[pos]="Tidak Terdaftar"; left_nr--}
      attempts++
    }
    actual_active=0
    actual_cuti=0
    actual_nr=0
    for(k=1;k<=endcal;k++) {
      if(sem_type[k]=="Aktif") actual_active++
      else if(sem_type[k]=="Cuti") actual_cuti++
      else actual_nr++
    }
    # Jika jumlah slot tidak cocok karena batas cuti, gunakan hitungan hasil timeline sebagai nilai final.
    target_active=actual_active
    cuti_target=actual_cuti
    nr_target=actual_nr

    if(is_grad) {
      ability=76+acak()*17
    } else if(status=="Evaluasi Studi") {
      ability=48+acak()*25
    } else {
      ability=52+acak()*37
    }

    # Setiap mahasiswa diproses terpisah; seluruh catatan nilai terakhir dihitung ulang dari percobaan sebelumnya.
    for(cc=1;cc<=56;cc++) {
      forced_course[cc]=0
      latest_seen[cc]=0
      latest_grade[cc]=""
      latest_point[cc]=0
      latest_credit[cc]=0
      repeat_course[cc]=0
    }
    point_total=0
    denom_total=0
    passed_total=0
    repeat_count=0
    if(is_grad && target_active>8) repeat_count=target_active-8
    if(!is_grad && target_active>=8) repeat_count=target_active-8
    if(repeat_count>0 && !is_grad) {
      forced_course[53]=1
      repeat_course[1]=53
      used_repeat[53]=1
      for(rr=2;rr<=repeat_count;rr++) {
        cc=random_position(56)
        while(used_repeat[cc]) cc=random_position(56)
        used_repeat[cc]=1
        forced_course[cc]=1
        repeat_course[rr]=cc
      }
      for(cc=1;cc<=56;cc++) used_repeat[cc]=0
    } else if(repeat_count>0 && is_grad) {
      for(rr=1;rr<=repeat_count;rr++) {
        cc=random_position(56)
        while(used_repeat[cc]) cc=random_position(56)
        used_repeat[cc]=1
        forced_course[cc]=1
        repeat_course[rr]=cc
      }
      for(cc=1;cc<=56;cc++) used_repeat[cc]=0
    } else if(!is_grad && target_active>=8) {
      forced_course[53]=1
    }

    active_no=0
    for(k=1;k<=endcal;k++) {
      stype=sem_type[k]
      if(stype=="Aktif") active_no++
      add_semester_record(nim,k,year,stype,active_no)
    }

    ipk_final=(denom_total>0 ? point_total/denom_total : 0)
    sks_final=passed_total
    if(is_grad && (sks_final<144 || ipk_final<2.00)) {
      print "Kesalahan internal: mahasiswa berstatus Lulus tidak memenuhi syarat akademik." > "/dev/stderr"
      exit 4
    }

    if(acak()<0.5) {gender="Laki-laki"; fname=male[1+int(acak()*male_count)]}
    else {gender="Perempuan"; fname=female[1+int(acak()*female_count)]}
    lname=last[1+int(acak()*last_count)]
    fullname=fname " " lname
    emailname=tolower(fullname)
    gsub(/[[:space:]]/,"",emailname)
    email=emailname nim "@meowford.ac.id"
    birthyear=year-(18+int(acak()*7))
    cityname=city[1+int(acak()*city_count)]

    print nim,fullname,gender,birthyear,cityname,numeric_code[pidx],year,status,endcal,actual_active,actual_cuti,sks_final,sprintf("%.2f",ipk_final),email,"DATA_CONTOH_INTERNAL" >> mahasiswa_file

    for(k=1;k<=endcal;k++) sem_type[k]=""
  }
  close(nilai_file)
  close(ips_file)
  close(mahasiswa_file)

  print "MEOWFORD UNIVERSITY (MU) - GENERATOR DATA AKADEMIK" > readme_file
  print "STATUS: DATA INTERNAL PROYEK GATTOCODE." >> readme_file
  print "Jumlah mahasiswa dibuat: " jumlah " (jumlah seluruh record mahasiswa lintas status, bukan jumlah mahasiswa aktif)" >> readme_file
  print "Seed MINSTD deterministik: " seed >> readme_file
  print "Snapshot acuan kalender: Semester Gasal 2026/2027." >> readme_file
  print "Katalog program studi mengikuti direktori Meowford University yang digunakan dalam proyek: 12 fakultas dan 73 program studi." >> readme_file
  print "" >> readme_file
  print "CATATAN PEMODELAN PENTING" >> readme_file
  print "1. kode_prodi numerik lima digit pada NIM dan matakuliah dipetakan melalui prodi.txt ke kode asli fakultas/prodi." >> readme_file
  print "2. Dataset menggunakan struktur normalisasi internal 8 semester x 7 mata kuliah dan total 144 SKS per program studi untuk menjaga konsistensi format data." >> readme_file
  print "3. Struktur normalisasi 8 semester/144 SKS pada D3, D4, Profesi, S2, dan S3 bukan klaim kurikulum resmi. Penempatan mata kuliah dan SKS tetap memerlukan verifikasi dokumen kurikulum tiap program studi." >> readme_file
  print "4. Lulusan 6-7 semester tidak dibuat karena bertentangan dengan ketentuan 56 mata kuliah (7 per semester selama 8 semester) dan 144 SKS. Masa studi lulusan tercepat adalah 8 semester." >> readme_file
  print "5. Sekitar 70 persen mahasiswa Lulus dirancang selesai pada 8-9 semester aktif; sisanya dirancang pada 10-14 semester aktif." >> readme_file
  print "6. Semester cuti tidak menambah semester_aktif. Mahasiswa dapat memiliki sampai 4 semester Cuti." >> readme_file
  print "7. Nilai ulangan pada semester aktif ke-9 dan seterusnya hanya mengambil mata kuliah yang sebelumnya bernilai D/E atau perbaikan Skripsi; generator menggunakan 1 mata kuliah per semester ulangan." >> readme_file
  print "8. Bobot IPK dihitung berdasarkan nilai terakhir setiap kode mata kuliah. SKS lulus menghitung SKS dengan nilai terakhir selain E." >> readme_file
  print "9. Untuk mahasiswa Lulus, nilai terakhir semua 56 mata kuliah bukan E, SKS lulus 144, dan IPK minimal 2.00." >> readme_file
  print "10. Status Gagal Studi/Drop Out dapat muncul karena lebih dari 14 semester aktif atau lebih dari 2 semester Tidak Terdaftar." >> readme_file
  print "11. Alokasi per prodi mengikuti bobot_penerimaan secara tepat apabila jumlah mahasiswa sama dengan total bobot; untuk jumlah lain, kuota dibagi proporsional dengan metode sisa terbesar. Urutan pemilihan prodi dan sebaran angkatan tetap acak secara deterministik." >> readme_file
  print "12. semester_kalender pada mahasiswa.txt adalah semester kalender terakhir dalam riwayat; mahasiswa yang masih berjalan berakhir pada semester gasal 2026/2027, sedangkan Lulus/keluar berhenti pada semester status akhirnya." >> readme_file
  print "13. Nama, NIM, email mahasiswa, dan riwayat akademik merupakan data contoh internal, bukan identitas mahasiswa sungguhan. Dataset tidak memuat NIK, nomor telepon, atau alamat rumah." >> readme_file
  print "" >> readme_file
  print "FORMAT FILE (tanpa header; delimiter |; tanpa spasi di sekitar delimiter)" >> readme_file
  print "prodi.txt: kode_prodi_numerik|kode_prodi_asli|nama_prodi|kode_fakultas|jenjang|bobot_distribusi_referensi" >> readme_file
  print "matakuliah.txt: kode_mk|nama_mk|sks|semester_kurikulum|kode_prodi_numerik" >> readme_file
  print "mahasiswa.txt: nim|nama|jenis_kelamin|tahun_lahir|kota_asal|kode_prodi_numerik|angkatan|status|semester_kalender|semester_aktif|semester_cuti|sks_lulus|ipk|email|penanda_data" >> readme_file
  print "ips.txt: nim|semester_kalender|tahun_akademik|status_semester|sks_semester|ips|sks_kumulatif|ipk_kumulatif" >> readme_file
  print "nilai.txt: nim|semester_kalender|kode_mk|nilai_huruf|bobot" >> readme_file
  print "" >> readme_file
  print "KODE PRODI NUMERIK" >> readme_file
  for(p=1;p<=pcount;p++) print numeric_code[p] "=" original_code[p] " - " progname[p] " (" fac[p] ")" >> readme_file
  close(readme_file)
}
' "$CATALOG"

rm -f "$CATALOG"
printf 'selesai. data disimpan di: %s\n' "$DATA_DIR"
printf 'jumlah mahasiswa: %s | Seed: %s\n' "$JUMLAH_MAHASISWA" "$SEED"
