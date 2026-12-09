PENGAYAAN DATABASE MEOWFORD UNIVERSITY - VERSI 3.1

TUJUAN
Mengembangkan database chatbot dari cakupan yang sebelumnya dominan Teknik Informatika/Fakultas Teknik menjadi layanan informasi akademik tingkat universitas untuk seluruh fakultas, program studi, dan jenjang.

PRINSIP PENGEDITAN
1. Seluruh file yang sudah ada di database_meowford_v2.zip dipertahankan tanpa perubahan isi dan tanpa penghapusan.
2. Pengayaan dilakukan dengan menambahkan file baru.
3. Data yang dibuat untuk melengkapi bagian yang belum tersedia diberi label INTERNAL MU.
4. Tidak ada data pribadi mahasiswa, dosen, atau staf sungguhan yang dibuat. Kontak yang ditambahkan merupakan alamat unit layanan pada domain Meowford.
5. Informasi spesifik Fakultas Teknik/Teknik Informatika dalam file lama tidak otomatis dianggap berlaku untuk fakultas atau jenjang lain.

MASTER STATISTIK INTERNAL MU
- 12 fakultas.
- 73 program studi aktif: 2 D3, 2 D4, 50 S1, 3 Profesi, 13 S2, dan 3 S3.
- 50.000 mahasiswa tercatat (seluruh status) pada snapshot 30 September 2026; jumlah mahasiswa berstatus Aktif dihitung terpisah dari mahasiswa.txt.
- Jumlah mahasiswa per fakultas dan per program studi tersedia dalam STATISTIK_MAHASISWA_DAN_PRODI.csv dan DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv.

FILE BARU
- MEOWFORD_MASTER_PROFIL_UNIVERSITAS.txt: profil, jumlah fakultas/prodi/mahasiswa, dan batasan penggunaan.
- DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv: direktori 73 prodi beserta fakultas, jenjang, jumlah mahasiswa tercatat, dan jumlah mahasiswa aktif berdasarkan mahasiswa.txt.
- STATISTIK_MAHASISWA_DAN_PRODI.csv: rekap jumlah fakultas, prodi, jenjang, universitas, dan status mahasiswa.
- TARIF_SPP_SEMUA_PROGRAM_STUDI.csv: skema biaya per prodi. Nilai Teknik Informatika dipertahankan konsisten dengan database v2; tarif prodi lain adalah data internal MU.
- KONTAK_UNIT_AKADEMIK.csv: alamat unit universitas dan fakultas pada domain Meowford.
- FAQ_LAYANAN_AKADEMIK_UNIVERSITAS_ALL_PRODI.txt: entri FAQ tambahan dengan format pipe-delimited yang mengikuti pola FAQ lama.
- MATRIKS_CAKUPAN_LAYANAN_PER_JENJANG.csv: panduan cakupan dan batas generalisasi FAQ.

PENTING UNTUK IMPLEMENTASI CHATBOT
- Untuk jumlah fakultas, prodi, dan mahasiswa, prioritaskan master data versi 3.1.
- Untuk tarif, cari berdasarkan kode/nama prodi di file tarif; jangan menjawab tarif semua prodi dengan angka Teknik Informatika.
- Untuk detail aturan akademik, gunakan entri dengan lingkup paling spesifik (universitas -> fakultas -> prodi -> jenjang). Jangan menggeneralisasi ketentuan yang sumbernya hanya Pedoman Fakultas Teknik.
- FAQ lama tetap disimpan sebagai arsip dan basis informasi yang sudah ada. Bila ada perbedaan konteks atau cakupan, tampilkan batasan sumber dan arahkan mahasiswa ke unit akademik terkait.
- Data kalender lama secara eksplisit menyebut Program Sarjana dan Diploma. Jangan menganggap tanggal tersebut otomatis berlaku untuk S2, S3, atau Profesi.

CATATAN VALIDASI
Rekap data telah dihitung ulang: jumlah program studi = 73; jumlah mahasiswa tercatat sama dengan jumlah baris mahasiswa.txt; jumlah mahasiswa aktif dihitung dari status akhir Aktif; statistik fakultas, prodi, jenjang, dan status direkap oleh skrip.

VERSI 3.1
Tanggal pembaruan: 23 November 2026

Perubahan dan perbaikan:
1. Konsistensi kode Teknik Informatika diperbaiki: kode numerik lima digit adalah 00007. Kode numerik lama telah diganti pada seluruh aset teks dalam folder proyek; format NIM, email, dan contoh nomor pembayaran disesuaikan.
2. Angka 50.000 kini diberi label mahasiswa tercatat, yaitu seluruh record mahasiswa dari semua status. Jumlah mahasiswa aktif tidak disamakan dengan jumlah tercatat.
3. Definisi mahasiswa Aktif mengikuti FAQ CUTI AKADEMIK, PINDAH, DAN STATUS MAHASISWA: telah menyelesaikan registrasi administrasi dan registrasi akademik. Status Terdaftar tetap dihitung sebagai kategori tersendiri, bukan Aktif.
4. Skrip meowford_generator/rekap_statistik.sh menghitung jumlah per fakultas, prodi, jenjang, dan status langsung dari mahasiswa.txt serta prodi.txt. Skrip memperbarui direktori CSV, statistik CSV, dan master profil tanpa angka statistik yang ditulis manual.
5. Generator menggunakan MINSTD deterministik (state = 48271 x state mod 2147483647), sehingga tidak bergantung pada implementasi rand()/srand() milik AWK. Untuk jumlah 50.000, kuota tiap prodi sama persis dengan bobot_penerimaan pada prodi.txt; sebaran angkatan tetap acak dan deterministik.
6. Skrip meowford_generator/test_reproducibility.sh membandingkan md5sum seluruh file hasil pada dua eksekusi. Jika mawk dan gawk tersedia, skrip juga membandingkan keluaran lintas keduanya.
7. Empat topik FAQ tumpang tindih (Kartu Rencana Studi, Portal Akademik, SPP semua prodi, dan SPP Teknik Informatika) diperiksa serta diselaraskan. Tarif Teknik Informatika mengikuti spp.txt; tarif prodi lain pada CSV tetap diberi label INTERNAL MU.

Cara memperbarui statistik setelah menghasilkan data:
- Jalankan meowford_generator/rekap_statistik.sh ./data.
- Jangan mengubah angka statistik di CSV atau master profil secara manual; jalankan skrip rekap setelah dataset berubah.

Semua data identitas, NIM, email, nilai, status, jumlah mahasiswa, dan tarif dalam paket ini tetap merupakan data internal proyek chatbot Meowford University.

PEMBARUAN TAHAP 2 (1 DESEMBER 2026)
Sembilan CSV ditambahkan (dibangun oleh meowford_generator/enrich_database.sh) dan tarif per kelompok diperbarui:
BIAYA_LAIN_PER_PRODI, KURIKULUM_MATA_KULIAH_PER_PRODI, REKAP_MAHASISWA_PRODI_ANGKATAN_STATUS, KRITERIA_STATUS_MAHASISWA, PROFIL_PRODI,
JALUR_MASUK_DAN_KUOTA, FASILITAS_LABORATORIUM_PRODI, KALENDER_PER_JENJANG, KONTAK_PROGRAM_STUDI. Label sumber: "INTERNAL MU - <nama dataset>".

PEMBARUAN PROFIL AKADEMIK SELURUH PRODI
File PROFIL_AKADEMIK_LENGKAP_PER_PRODI.csv ditambahkan untuk seluruh 73 program studi. Kolomnya mencakup ketua program studi, visi, misi, fungsi laboratorium/studio, jadwal kuliah harian, persyaratan penerimaan, dan peminatan. Data dosen tidak dimasukkan.
File ini terhubung ke bot melalui F_AKADEMIK pada bot_data/gattocode_core.sh dan pemrosesan terstruktur di bot_data/data_engine.awk. Perubahan nama ketua atau isi profil dapat dilakukan langsung pada baris kode prodi yang sesuai.
