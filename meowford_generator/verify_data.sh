#!/usr/bin/env bash
# Pemeriksa konsistensi basis data akademik Meowford University.
# Seluruh data yang diperiksa merupakan data contoh internal.

set -euo pipefail
export LC_ALL=C

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
DATABASE_DIR="$PROJECT_ROOT/Meowford_University/DATABASE"
DATA_DIR="${1:-$SCRIPT_DIR/data}"
EXPECTED_STUDENTS="${2:-}"
FAILED=0

pass() {
  printf 'LULUS | %s\n' "$1"
}
fail() {
  printf 'GAGAL | %s\n' "$1"
  FAILED=$((FAILED + 1))
}

required=(prodi.txt matakuliah.txt mahasiswa.txt ips.txt nilai.txt README.txt)
missing=0
for f in "${required[@]}"; do
  if [[ ! -f "$DATA_DIR/$f" ]]; then
    printf 'GAGAL | File tidak ditemukan: %s\n' "$f"
    missing=1
    FAILED=$((FAILED + 1))
  fi
done
if (( missing )); then
  printf '\nPemeriksaan dihentikan karena ada file yang hilang.\n'
  exit 1
fi

if awk -F'|' '
  NF!=15 || length($1)!=12 || $1 !~ /^[0-9]+$/ || seen[$1]++ {bad++}
  END {if (bad==0) exit 0; exit 1}
' "$DATA_DIR/mahasiswa.txt"; then
  pass 'NIM unik, 12 digit, dan struktur mahasiswa minimal 15 kolom'
else
  fail 'NIM duplikat/tidak 12 digit atau struktur mahasiswa tidak valid'
fi

if awk -F'|' '
  FILENAME==ARGV[1] {prodi[$1]=1; prodi_count++; next}
  {
    nim=$1
    angkatan=$7
    kode=$6
    urut=substr(nim,10,3)+0
    grup=angkatan SUBSEP kode
    if (substr(nim,1,4)!=angkatan || substr(nim,5,5)!=kode || !(kode in prodi)) bad++
    if (urut<1 || urut>999 || sequence[grup SUBSEP urut]++) bad++
    count[grup]++
    if (!(grup in maksimum) || urut>maksimum[grup]) maksimum[grup]=urut
    if (!(grup in minimum) || urut<minimum[grup]) minimum[grup]=urut
  }
  END {
    if (prodi_count!=73) bad++
    for (grup in count) if (minimum[grup]!=1 || maksimum[grup]!=count[grup]) bad++
    if (bad==0) exit 0
    exit 1
  }
' "$DATA_DIR/prodi.txt" "$DATA_DIR/mahasiswa.txt"; then
  pass 'Susunan NIM cocok dengan angkatan dan kode prodi; nomor urut unik, berurutan, dan dipetakan ke 73 prodi'
else
  fail 'Struktur NIM, urutan nomor per prodi/angkatan, atau pemetaan kode prodi tidak valid'
fi

if awk -F'|' '
  {
    expected=tolower($2)
    gsub(/[[:space:]]/,"",expected)
    expected=expected $1 "@meowford.ac.id"
    if ($14!=expected || $14 !~ /^[a-z0-9]+@meowford\.ac\.id$/) bad++
  }
  END {if (bad==0) exit 0; exit 1}
' "$DATA_DIR/mahasiswa.txt"; then
  pass 'Format email sesuai nama tanpa spasi + NIM + domain meowford.ac.id'
else
  fail 'Ada email yang tidak sesuai format email MU'
fi

if awk -F'|' '
  $10>14 && $8!="Gagal Studi/Drop Out" {bad++}
  END {if (bad==0) exit 0; exit 1}
' "$DATA_DIR/mahasiswa.txt"; then
  pass 'Tidak ada mahasiswa >14 semester aktif dengan status selain Gagal Studi/Drop Out'
else
  fail 'Mahasiswa >14 semester aktif belum berstatus Gagal Studi/Drop Out'
fi

if awk -F'|' '$11>4 {bad++} END {if (bad==0) exit 0; exit 1}' "$DATA_DIR/mahasiswa.txt"; then
  pass 'Jumlah semester cuti setiap mahasiswa maksimal 4'
else
  fail 'Ditemukan mahasiswa dengan semester cuti lebih dari 4'
fi

if awk -F'|' '
  FILENAME==ARGV[1] {if ($4=="Tidak Terdaftar") nr[$1]++; next}
  FILENAME==ARGV[2] {status[$1]=$8; next}
  END {
    bad=0
    for (nim in nr) if (nr[nim]>2 && status[nim]!="Gagal Studi/Drop Out") bad++
    if (bad==0) exit 0
    exit 1
  }
' "$DATA_DIR/ips.txt" "$DATA_DIR/mahasiswa.txt"; then
  pass 'Mahasiswa dengan lebih dari 2 semester Tidak Terdaftar berstatus Gagal Studi/Drop Out'
else
  fail 'Ada mahasiswa dengan lebih dari 2 semester Tidak Terdaftar yang bukan Gagal Studi/Drop Out'
fi

if awk -F'|' '
  FILENAME==ARGV[1] {
    semester_count[$1]++
    if ($4=="Aktif") active_order[$1 SUBSEP $2]=++active_count[$1]
    status[$1 SUBSEP $2]=$4
    next
  }
  FILENAME==ARGV[2] {
    key=$1 SUBSEP $2
    nilai_count[key]++
    if (status[key]!="Aktif") bad++
    next
  }
  FILENAME==ARGV[3] {
    nim=$1
    if (semester_count[nim]!=$9) bad++
    next
  }
  END {
    for (key in status) {
      count=nilai_count[key]+0
      order=active_order[key]+0
      if (status[key]=="Aktif" && order>0 && order<=8 && count!=7) bad++
      if (status[key]=="Aktif" && order>8 && (count<1 || count>3)) bad++
      if (status[key]!="Aktif" && count!=0) bad++
    }
    if (bad==0) exit 0
    exit 1
  }
' "$DATA_DIR/ips.txt" "$DATA_DIR/nilai.txt" "$DATA_DIR/mahasiswa.txt"; then
  pass 'Setiap semester aktif 1-8 memiliki 7 nilai; semester aktif setelah 8 memiliki 1-3 nilai; IPS mencakup seluruh semester kalender'
else
  fail 'Jumlah nilai per semester atau jumlah baris IPS per mahasiswa tidak sesuai aturan'
fi

if awk -F'|' '
  FILENAME==ARGV[1] {if ($6=="2026" && ($9!=1 || $10!=1 || $8=="Lulus")) bad++ ; next}
  END {if (bad==0) exit 0; exit 1}
' "$DATA_DIR/mahasiswa.txt"; then
  pass 'Seluruh mahasiswa angkatan 2026 berada pada semester kalender 1 dan bukan Lulus'
else
  fail 'Ada mahasiswa angkatan 2026 yang tidak sesuai aturan semester 1'
fi

if awk -F'|' '
  {sks[$5]+=$3; jumlah[$5]++; if ($3<2 || $3>4) bad++}
  END {
    bad=0
    for (p in sks) if (sks[p]!=144 || jumlah[p]!=56) bad++
    if (length(sks)!=73) bad++
    if (bad==0) exit 0
    exit 1
  }
' "$DATA_DIR/matakuliah.txt"; then
  pass 'Setiap 73 prodi memiliki 56 mata kuliah dengan total tepat 144 SKS'
else
  fail 'Kurikulum prodi tidak berjumlah 56 mata kuliah/144 SKS atau jumlah prodi bukan 73'
fi

if awk -F'|' -v nilai_file="$DATA_DIR/nilai.txt" '
  function absolute(x) {return x<0 ? -x : x}
  FILENAME==ARGV[1] {
    credit[$1]=$3+0
    p=$5
    course_count[p]++
    course_by_prodi[p SUBSEP course_count[p]]=$1
    next
  }
  FILENAME==ARGV[2] {
    key=$1 SUBSEP $2
    if (claim_seen[key]++) bad++
    claim_status[key]=$4
    claim_sem_sks[key]=$5+0
    claim_ips[key]=$6+0
    claim_cum_sks[key]=$7+0
    claim_cum_ipk[key]=$8+0
    claim_rows[$1]++
    if ($4=="Aktif") claim_active[$1]++
    if ($4=="Cuti") claim_cuti[$1]++
    next
  }
  FILENAME==ARGV[3] {
    nim=$1
    student_order[++student_total]=nim
    student_prodi[nim]=$6
    student_semcal[nim]=$9+0
    student_active[nim]=$10+0
    student_cuti[nim]=$11+0
    student_claim_sks[nim]=$12+0
    student_claim_ipk[nim]=$13+0
    student_status[nim]=$8
    next
  }
  END {
    grade_point["A"]=4.0; grade_point["A-"]=3.7; grade_point["B+"]=3.3
    grade_point["B"]=3.0; grade_point["B-"]=2.7; grade_point["C+"]=2.3
    grade_point["C"]=2.0; grade_point["D"]=1.0; grade_point["E"]=0.0
    has_line=(getline line < nilai_file)>0
    if (has_line) split(line,v,"|")
    for (i=1;i<=student_total;i++) {
      nim=student_order[i]
      p=student_prodi[nim]
      if (course_count[p]!=56) bad++
      for (c=1;c<=course_count[p];c++) {
        mk=course_by_prodi[p SUBSEP c]
        latest_seen[mk]=0
        latest_grade[mk]=""
        latest_point[mk]=0
        latest_credit[mk]=0
      }
      point_total=0
      total_credit=0
      passed_total=0
      for (sem=1;sem<=student_semcal[nim];sem++) {
        sem_points=0
        sem_credits=0
        while (has_line && v[1]==nim && (v[2]+0)==sem) {
          mk=v[3]
          g=v[4]
          if (!(g in grade_point) || !(mk in credit)) {
            bad++
          } else {
            gp=grade_point[g]
            cr=credit[mk]
            sem_points+=gp*cr
            sem_credits+=cr
            if (latest_seen[mk]) {
              point_total-=latest_point[mk]*latest_credit[mk]
              total_credit-=latest_credit[mk]
              if (latest_grade[mk]!="E") passed_total-=latest_credit[mk]
            }
            latest_seen[mk]=1
            latest_grade[mk]=g
            latest_point[mk]=gp
            latest_credit[mk]=cr
            point_total+=gp*cr
            total_credit+=cr
            if (g!="E") passed_total+=cr
          }
          nilai_rows++
          has_line=(getline line < nilai_file)>0
          if (has_line) split(line,v,"|")
        }
        if (has_line && v[1]==nim && (v[2]+0)<sem) {
          bad++
          while (has_line && v[1]==nim && (v[2]+0)<sem) {
            nilai_rows++
            has_line=(getline line < nilai_file)>0
            if (has_line) split(line,v,"|")
          }
        }
        ckey=nim SUBSEP sem
        if (!(ckey in claim_seen)) {
          bad++
        } else {
          calc_ips=(sem_credits>0 ? sem_points/sem_credits : 0)
          calc_ipk=(total_credit>0 ? point_total/total_credit : 0)
          if (absolute(calc_ips-claim_ips[ckey])>0.010001) bad++
          if (sem_credits!=claim_sem_sks[ckey]) bad++
          if (passed_total!=claim_cum_sks[ckey]) bad++
          if (absolute(calc_ipk-claim_cum_ipk[ckey])>0.010001) bad++
        }
      }
      final_ipk=(total_credit>0 ? point_total/total_credit : 0)
      if (student_claim_sks[nim]!=passed_total) bad++
      if (absolute(final_ipk-student_claim_ipk[nim])>0.010001) bad++
      if (claim_rows[nim]!=student_semcal[nim]) bad++
      if (claim_active[nim]!=student_active[nim]) bad++
      if (claim_cuti[nim]!=student_cuti[nim]) bad++
      if (student_status[nim]=="Lulus") {
        latest_e=0
        for (c=1;c<=course_count[p];c++) {
          mk=course_by_prodi[p SUBSEP c]
          if (!latest_seen[mk] || latest_grade[mk]=="E") latest_e=1
        }
        if (passed_total<144 || total_credit!=144 || latest_e || final_ipk<2.0) bad++
      }
      if (has_line && v[1]==nim) bad++
    }
    if (has_line) bad++
    close(nilai_file)
    if (bad==0) exit 0
    exit 1
  }
' "$DATA_DIR/matakuliah.txt" "$DATA_DIR/ips.txt" "$DATA_DIR/mahasiswa.txt"; then
  pass 'IPS, IPK kumulatif, SKS kumulatif, IPK akhir, SKS lulus, dan syarat mahasiswa Lulus cocok dengan nilai.txt'
else
  fail 'Perhitungan IPS/IPK/SKS tidak cocok dengan nilai.txt atau syarat mahasiswa Lulus tidak terpenuhi'
fi

if awk -F'|' '
  FILENAME==ARGV[1] {
    semester_status[$1 SUBSEP $2]=$4
    next
  }
  FILENAME==ARGV[2] {
    key=$1 SUBSEP $2
    if (semester_status[key]!="Aktif") bad++
    next
  }
  END {if (bad==0) exit 0; exit 1}
' "$DATA_DIR/ips.txt" "$DATA_DIR/nilai.txt"; then
  pass 'Tidak ada baris nilai pada semester Cuti atau Tidak Terdaftar'
else
  fail 'Ditemukan nilai pada semester yang bukan Aktif'
fi

if awk -F'|' '
  FILENAME==ARGV[1] {p[$1]=1; next}
  FILENAME==ARGV[2] {m[$5]=1; next}
  END {
    bad=0
    for (x in p) if (!(x in m)) bad++
    for (x in m) if (!(x in p)) bad++
    if (bad==0) exit 0
    exit 1
  }
' "$DATA_DIR/prodi.txt" "$DATA_DIR/matakuliah.txt"; then
  pass 'Kode prodi pada kurikulum memiliki pemetaan pada prodi.txt'
else
  fail 'Ada kode prodi kurikulum tanpa pemetaan atau pemetaan yang tidak digunakan'
fi

if [[ -n "$EXPECTED_STUDENTS" ]]; then
  actual_students=$(wc -l < "$DATA_DIR/mahasiswa.txt")
  if [[ "$actual_students" -eq "$EXPECTED_STUDENTS" ]]; then
    pass "Jumlah mahasiswa sesuai target: $actual_students"
  else
    fail "Jumlah mahasiswa $actual_students, target $EXPECTED_STUDENTS"
  fi
fi

if awk -F'|' '
  FILENAME==ARGV[1] {
    pcount++
    code[pcount]=$1
    weight[pcount]=$6+0
    total_weight+=$6
    next
  }
  {
    actual[$6]++
    students++
  }
  END {
    allocated=0
    for (p=1;p<=pcount;p++) {
      exact=students*weight[p]/total_weight
      expected[p]=int(exact)
      remainder[p]=exact-expected[p]
      allocated+=expected[p]
    }
    leftover=students-allocated
    for (j=1;j<=leftover;j++) {
      best=1
      for (p=2;p<=pcount;p++) if (remainder[p]>remainder[best]) best=p
      expected[best]++
      remainder[best]=-1
    }
    for (p=1;p<=pcount;p++) if ((actual[code[p]]+0)!=expected[p]) bad++
    for (c in actual) {
      found=0
      for (p=1;p<=pcount;p++) if (code[p]==c) found=1
      if (!found) bad++
    }
    if (students==0 || bad>0) exit 1
    exit 0
  }
' "$DATA_DIR/prodi.txt" "$DATA_DIR/mahasiswa.txt"; then
  pass 'Jumlah mahasiswa per prodi sama persis dengan bobot_penerimaan untuk 50.000 record (atau kuota proporsional sisa terbesar untuk target lain)'
else
  fail 'Jumlah mahasiswa per prodi tidak sama dengan kuota bobot_penerimaan'
fi

legacy_code='115''24'
if grep -R -I -n -- "$legacy_code" "$PROJECT_ROOT" >/dev/null 2>&1; then
  fail 'Kode prodi numerik lama masih ditemukan dalam aset teks folder proyek'
else
  pass 'Tidak ada kode numerik lama pada aset teks di seluruh folder proyek'
fi

legacy_active_pattern='50([.]000|000|,000)[[:space:]]+mahasiswa aktif|mahasiswa aktif[[:space:]:=|-]+50([.]000|000|,000)'
if grep -R -I -n -E -- "$legacy_active_pattern" "$DATABASE_DIR" >/dev/null 2>&1; then
  fail 'Ditemukan label 50.000 sebagai mahasiswa aktif pada database'
else
  pass 'Tidak ada frasa yang melabeli 50.000 sebagai mahasiswa aktif pada database'
fi

printf '\nRINGKASAN FILE\n'
for f in "${required[@]}"; do
  lines=$(wc -l < "$DATA_DIR/$f")
  size=$(du -h "$DATA_DIR/$f" | awk '{print $1}')
  printf '%-18s | %10s baris | %8s\n' "$f" "$lines" "$size"
  if [[ -s "$DATA_DIR/$f" && "$lines" -gt 0 ]]; then
    pass "Jumlah baris dan ukuran file $f tersedia: $lines baris, $size"
  else
    fail "File $f kosong atau tidak memiliki baris"
  fi
done

printf '\n'
if (( FAILED == 0 )); then
  printf 'HASIL AKHIR: SEMUA PEMERIKSAAN LULUS.\n'
  exit 0
else
  printf 'HASIL AKHIR: %d PEMERIKSAAN GAGAL.\n' "$FAILED"
  exit 1
fi
