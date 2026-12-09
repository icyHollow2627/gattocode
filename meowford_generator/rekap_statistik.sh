#!/usr/bin/env bash
# Rekap statistik mahasiswa Meowford University.
# Seluruh keluaran berlabel INTERNAL MU; data sumber: mahasiswa.txt dan prodi.txt.

set -euo pipefail
export LC_ALL=C

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd)"
DATA_DIR="${1:-$SCRIPT_DIR/data}"
DB_DIR="${2:-$PROJECT_DIR/Meowford_University/DATABASE}"

for file in "$DATA_DIR/prodi.txt" "$DATA_DIR/mahasiswa.txt" \
  "$DB_DIR/DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv"; do
  if [[ ! -f "$file" ]]; then
    printf 'GAGAL: file sumber tidak ditemukan: %s\n' "$file" >&2
    exit 1
  fi
done

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

DIRECTORY="$DB_DIR/DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv"
STATISTICS="$DB_DIR/STATISTIK_MAHASISWA_DAN_PRODI.csv"
MASTER="$DB_DIR/MEOWFORD_MASTER_PROFIL_UNIVERSITAS.txt"

# Tambahkan atau perbarui kolom jumlah tercatat dan aktif per prodi. Dapat dijalankan berulang kali.
awk -F',' -v OFS=',' '
  FILENAME==ARGV[1] {
    if (FNR==1) {
      old_nf=NF
      for (i=1;i<=NF;i++) header[i]=$i
      next
    }
    dir_rows++
    for (i=1;i<=NF;i++) directory[dir_rows,i]=$i
    next
  }
  FILENAME==ARGV[2] {
    split($0,p,"|")
    numeric_to_original[p[1]]=p[2]
    numeric_to_faculty[p[1]]=p[4]
    next
  }
  FILENAME==ARGV[3] {
    split($0,s,"|")
    original=numeric_to_original[s[6]]
    faculty=numeric_to_faculty[s[6]]
    if (original=="" || faculty=="") {
      bad++
      next
    }
    recorded[original]++
    faculty_recorded[faculty]++
    if (s[8]=="Aktif") {
      active[original]++
      faculty_active[faculty]++
    }
    total++
    if (s[8]=="Aktif") active_total++
    next
  }
  END {
    if (bad>0 || (old_nf!=12 && old_nf!=13)) {
      printf "GAGAL: %d kode mahasiswa tidak terpetakan atau struktur CSV direktori bukan 12/13 kolom.\n", bad > "/dev/stderr"
      exit 1
    }
    if (old_nf==12) {
      print header[1],header[2],header[3],header[4],header[5],header[6],header[7],\
        "jumlah_mahasiswa_tercatat","jumlah_mahasiswa_aktif",\
        header[9],header[10],"sumber_data","catatan"
    } else {
      print header[1],header[2],header[3],header[4],header[5],header[6],header[7],\
        "jumlah_mahasiswa_tercatat","jumlah_mahasiswa_aktif",\
        header[10],header[11],"sumber_data",header[13]
    }
    for (r=1;r<=dir_rows;r++) {
      code=directory[r,4]
      if (old_nf==12) {
        print directory[r,1],directory[r,2],directory[r,3],directory[r,4],\
          directory[r,5],directory[r,6],directory[r,7],recorded[code]+0,active[code]+0,\
          directory[r,9],directory[r,10],"INTERNAL MU - Master Data MU v3.1; rekap mahasiswa.txt",directory[r,12]
      } else {
        print directory[r,1],directory[r,2],directory[r,3],directory[r,4],\
          directory[r,5],directory[r,6],directory[r,7],recorded[code]+0,active[code]+0,\
          directory[r,10],directory[r,11],"INTERNAL MU - Master Data MU v3.1; rekap mahasiswa.txt",directory[r,13]
      }
    }
  }
' "$DIRECTORY" "$DATA_DIR/prodi.txt" "$DATA_DIR/mahasiswa.txt" > "$TMP_DIR/directory.csv"


# Bangun statistik per fakultas, prodi, jenjang, status, dan universitas serta master profil.
awk -F'|' -v OFS=',' -v statistics_file="$TMP_DIR/statistics.csv" \
  -v master_file="$TMP_DIR/master.txt" '
  FILENAME==ARGV[1] {
    pcount++
    numeric[$1]=$1
    original[$1]=$2
    program_name[$1]=$3
    faculty[$1]=$4
    level[$1]=$5
    weight[$1]=$6+0
    program_order[pcount]=$1
    program_count[$4]++
    if (!($4 in faculty_seen)) {
      faculty_seen[$4]=1
      faculty_order[++faculty_total]=$4
    }
    if (!($5 in level_seen)) level_seen[$5]=1
    next
  }
  FILENAME==ARGV[2] {
    code=$6
    status=$8
    if (!(code in original)) {
      bad++
      next
    }
    program_recorded[original[code]]++
    faculty_recorded[faculty[code]]++
    level_recorded[level[code]]++
    status_recorded[status]++
    total++
    if (status=="Aktif") {
      program_active[original[code]]++
      faculty_active[faculty[code]]++
      level_active[level[code]]++
      active_total++
    }
    next
  }
  FILENAME==ARGV[3] {
    if (FNR==1) next
    split($0,c,",")
    faculty_name[c[1]]=c[2]
    next
  }
  END {
    if (bad>0 || pcount!=73) {
      printf "GAGAL: %d kode prodi tidak dikenal atau jumlah prodi bukan 73.\n", bad > "/dev/stderr"
      exit 1
    }

    print "jenis_ringkasan,kode,nama,jumlah_program_studi,jumlah_mahasiswa_tercatat,jumlah_mahasiswa_aktif,sumber_data,snapshot" > statistics_file
    for (i=1;i<=faculty_total;i++) {
      f=faculty_order[i]
      print "FAKULTAS",f,faculty_name[f],program_count[f],faculty_recorded[f]+0,faculty_active[f]+0,\
        "INTERNAL MU - rekap mahasiswa.txt dan prodi.txt","2026-09-30" >> statistics_file
    }
    for (i=1;i<=pcount;i++) {
      code=program_order[i]
      print "PRODI",original[code],program_name[code],1,program_recorded[original[code]]+0,\
        program_active[original[code]]+0,"INTERNAL MU - rekap mahasiswa.txt dan prodi.txt","2026-09-30" >> statistics_file
    }

    level_order[1]="D3"; level_name["D3"]="Diploma Tiga"
    level_order[2]="D4"; level_name["D4"]="Sarjana Terapan"
    level_order[3]="S1"; level_name["S1"]="Sarjana"
    level_order[4]="Profesi"; level_name["Profesi"]="Profesi"
    level_order[5]="S2"; level_name["S2"]="Magister"
    level_order[6]="S3"; level_name["S3"]="Doktor"
    for (i=1;i<=6;i++) {
      l=level_order[i]
      programs=0
      for (p=1;p<=pcount;p++) if (level[program_order[p]]==l) programs++
      print "JENJANG",l,level_name[l],programs,level_recorded[l]+0,level_active[l]+0,\
        "INTERNAL MU - rekap mahasiswa.txt dan prodi.txt","2026-09-30" >> statistics_file
    }

    status_order[1]="Aktif"
    status_order[2]="Cuti Akademik"
    status_order[3]="Evaluasi Studi"
    status_order[4]="Gagal Studi/Drop Out"
    status_order[5]="Lulus"
    status_order[6]="Mengundurkan Diri"
    status_order[7]="Pindah"
    status_order[8]="Terdaftar"
    status_order[9]="Terminal Kuliah"
    status_order[10]="Tidak Terdaftar"
    for (i=1;i<=10;i++) {
      s=status_order[i]
      if (s in status_recorded) {
        active_for_status=(s=="Aktif" ? status_recorded[s] : 0)
        print "STATUS",s,s,"",status_recorded[s],active_for_status,\
          "INTERNAL MU - rekap mahasiswa.txt","2026-09-30" >> statistics_file
      }
    }
    print "UNIVERSITAS","MU","Meowford University",pcount,total,active_total,\
      "INTERNAL MU - rekap mahasiswa.txt dan prodi.txt","2026-09-30" >> statistics_file
    close(statistics_file)

    print "MEOWFORD UNIVERSITY (MU) - MASTER PROFIL UNIVERSITAS" > master_file
    print "Versi data: 3.1 - Statistik dihitung otomatis dari mahasiswa.txt dan prodi.txt" >> master_file
    print "Snapshot statistik mahasiswa: 30 September 2026 (Semester Gasal 2026/2027)" >> master_file
    print "STATUS: SELURUH DATA PADA FILE INI ADALAH DATA INTERNAL PROYEK CHATBOT MEOWFORD UNIVERSITY." >> master_file
    print "" >> master_file
    print "1. PROFIL SINGKAT" >> master_file
    print "Nama institusi: Meowford University (MU)" >> master_file
    print "Jenis perguruan tinggi: Perguruan Tinggi Swasta (PTS)" >> master_file
    print "Jumlah fakultas: " faculty_total >> master_file
    print "Jumlah program studi aktif: " pcount >> master_file
    print "Jumlah mahasiswa tercatat: " total " orang" >> master_file
    print "Jumlah mahasiswa aktif: " active_total " orang" >> master_file
    print "Basis penghitungan: mahasiswa tercatat adalah seluruh record di mahasiswa.txt, lintas semua status akademik termasuk Aktif, Terdaftar, Lulus, Cuti Akademik, Tidak Terdaftar, Evaluasi Studi, Pindah, Mengundurkan Diri, dan Gagal Studi/Drop Out." >> master_file
    print "Definisi status Aktif: sesuai FAQ CUTI AKADEMIK, PINDAH, DAN STATUS MAHASISWA, mahasiswa berstatus Aktif setelah menyelesaikan registrasi administrasi dan registrasi akademik. Hanya record dengan status akhir Aktif dihitung sebagai mahasiswa aktif; status Terdaftar tidak digabungkan ke hitungan Aktif." >> master_file
    print "Jangkauan chatbot: layanan informasi akademik tingkat universitas untuk seluruh fakultas, program studi, dan jenjang yang tercantum pada master data." >> master_file
    print "" >> master_file
    print "2. KOMPOSISI PROGRAM STUDI MENURUT JENJANG" >> master_file
    for (i=1;i<=6;i++) {
      l=level_order[i]
      programs=0
      for (p=1;p<=pcount;p++) if (level[program_order[p]]==l) programs++
      print level_name[l] " (" l "): " programs " program studi" >> master_file
    }
    print "Total: " pcount " program studi" >> master_file
    print "" >> master_file
    print "3. DAFTAR FAKULTAS DAN JUMLAH MAHASISWA" >> master_file
    print "Kolom jumlah mahasiswa tercatat mencakup seluruh status; jumlah mahasiswa aktif hanya status akhir Aktif." >> master_file
    for (i=1;i<=faculty_total;i++) {
      f=faculty_order[i]
      print f " | " faculty_name[f] " | " program_count[f] " program studi | "\
        faculty_recorded[f]+0 " mahasiswa tercatat | " faculty_active[f]+0 " mahasiswa aktif" >> master_file
    }
    print "TOTAL | " faculty_total " fakultas | " pcount " program studi | " total " mahasiswa tercatat | " active_total " mahasiswa aktif" >> master_file
    print "" >> master_file
    print "4. RINGKASAN STATUS MAHASISWA" >> master_file
    for (i=1;i<=10;i++) {
      s=status_order[i]
      if (s in status_recorded) print s ": " status_recorded[s] >> master_file
    }
    print "" >> master_file
    print "5. CATATAN KONSISTENSI DAN PENGGUNAAN" >> master_file
    print "- Seluruh statistik di bagian 1 sampai 4 dihasilkan otomatis oleh rekap_statistik.sh; jangan mengubah angka secara manual." >> master_file
    print "- mahasiswa.txt adalah sumber jumlah record, status akhir, fakultas, dan program studi; prodi.txt menjadi peta kode numerik ke prodi dan fakultas." >> master_file
    print "- Nama-nama prodi Teknik pada pedoman Fakultas Teknik di database lama dipertahankan; ruang lingkup sumber lama tetap mengikuti keterangan masing-masing FAQ." >> master_file
    print "- Untuk tarif Teknik Informatika, gunakan tarif pada spp.txt sebagai acuan; tarif program studi lain mengacu pada tabel di TARIF_SPP_SEMUA_PROGRAM_STUDI.csv." >> master_file
    print "- Kalender akademik yang tersedia secara eksplisit menyebut S1 dan Diploma. Jangan memperluas tanggal kalender lama ke S2, S3, dan Profesi tanpa dokumen khusus." >> master_file
    print "- Data identitas, statistik, alamat layanan, kelompok biaya, dan tarif dikelola sebagai data internal proyek MU." >> master_file
    print "- Email berbasis domain meowford.ac.id merupakan alamat unit layanan MU, bukan alamat orang nyata." >> master_file
    close(master_file)
  }
' "$DATA_DIR/prodi.txt" "$DATA_DIR/mahasiswa.txt" "$TMP_DIR/directory.csv"

mv "$TMP_DIR/directory.csv" "$DIRECTORY"
mv "$TMP_DIR/statistics.csv" "$STATISTICS"
mv "$TMP_DIR/master.txt" "$MASTER"

printf 'Rekap statistik selesai. Sumber: %s dan %s\n' "$DATA_DIR/mahasiswa.txt" "$DATA_DIR/prodi.txt"
printf 'Diperbarui: %s, %s, %s\n' "$DIRECTORY" "$STATISTICS" "$MASTER"
