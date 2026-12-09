# GattoCode — Meowford University

GattoCode adalah chatbot terminal berbasis Bash dengan mesin pencarian lokal. Proyek ini menggunakan basis data internal Meowford University (MU) sebagai sumber informasi bagi GattoCode.

## Struktur utama

- `gattocode.sh` — launcher utama.
- `bot_data/gattocode_core.sh` — konfigurasi path, pemeriksaan database, pencarian FAQ, dan alur percakapan.
- `bot_data/faq_engine.awk` — pencarian FAQ berbasis kata kunci.
- `bot_data/data_engine.awk` — pencarian data akademik terstruktur.
- `bot_data/kamus_sinonim.txt` — normalisasi/sinonim kata.
- `Meowford_University/DATABASE/` — FAQ dan data akademik MU.
- `meowford_generator/` — generator, pengayaan, rekap, dan validasi basis data.
- `history/` — riwayat percakapan lokal.

## Alur pencarian

1. `bot_data/gattocode_core.sh` menjalankan `data_engine.awk` untuk pertanyaan yang didukung data terstruktur.
2. Jika tidak ditemukan, `faq_engine.awk` membaca seluruh file `*.txt` di `Meowford_University/DATABASE/` serta `bot_data/percakapan.txt`.
3. Karena FAQ dibaca melalui glob `DATABASE/*.txt`, penambahan file FAQ `.txt` yang mengikuti format pipe-delimited dapat langsung masuk ke pencarian tanpa mengubah parser.
4. Pro Mode (jika dikonfigurasi) menyusun jawaban berdasarkan hasil pencarian database; sumber data tetap menjadi rujukan.

## Integrasi data UKM

`Meowford_University/DATABASE/UKM_MEOWFORD.txt` memuat 48 UKM yang **dinyatakan aktif berdasarkan koreksi pengguna/pengelola proyek**: 19 tingkat universitas dan 29 tingkat fakultas pada 12 fakultas.

Nama, tingkat, fakultas, kode fakultas, dan bidang mengikuti `daftar_ukm_meowford.xlsx` serta `daftar_ukm_meowford.csv`. Kesesuaian nama 12 fakultas diperiksa terhadap `DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv` di dalam proyek.

### Catatan sumber dan status

Ada perbedaan metadata yang perlu dicatat agar provenance data tidak menyesatkan:

- Workbook/CSV menyediakan daftar nama, tingkat, fakultas, kode fakultas, dan bidang; keduanya tidak memiliki kolom status aktif.
- `README.txt` yang menyertai paket sumber masih memberi judul/label `RANCANGAN` dan menyebut nama UKM sebagai usulan.
- Koreksi pengguna/pengelola proyek menyatakan bahwa UKM dalam daftar tersebut memang sudah aktif. Karena itu, database ini menggunakan status **Aktif (berdasarkan konfirmasi pengguna/pengelola proyek)**; status tersebut bukan hasil pembacaan kolom status di workbook/CSV atau verifikasi eksternal independen.

Informasi rinci berikut belum tersedia di sumber yang diberikan dan tidak boleh dikarang oleh chatbot:
- nama pengurus, sekretariat, kontak, dan media sosial;
- jadwal latihan/kegiatan dan lokasi;
- biaya atau iuran;
- syarat, jadwal, dan tautan pendaftaran.

Jika pengguna menanyakan status UKM, chatbot boleh menyebut UKM dalam daftar sebagai aktif. Untuk detail operasional yang belum ada, chatbot harus menyatakan bahwa informasi tersebut belum tersedia di database.

### Format database

File menggunakan lima kolom yang kompatibel dengan `faq_engine.awk`:

`kata_kunci_1,kata_kunci_2|jawaban|sumber|cakupan|catatan`

Setiap baris menjadi satu entri FAQ. Kumpulan entri mencakup ringkasan, daftar tingkat universitas, daftar per fakultas, dan detail per nama UKM.

## Rekomendasi integrasi codebase

Integrasi dasar UKM berjalan melalui pemuatan otomatis `DATABASE/*.txt`. Tidak diperlukan perubahan pada `faq_engine.awk` untuk membaca file ini.

Agar pemeriksaan database dan konteks model juga mengenali file UKM secara eksplisit, lakukan perubahan berikut di `bot_data/gattocode_core.sh`:

1. Tambahkan path file:

   `F_UKM="$DB_DIR/UKM_MEOWFORD.txt"`

2. Tambahkan `"$F_UKM"` ke array `DB_FILES`, agar `--cek-db` memeriksa keberadaannya.
3. Perbarui `GROQ_SYSTEM_PROMPT` agar menyebutkan bahwa database memuat 48 UKM aktif (19 universitas, 29 fakultas, 12 fakultas), berdasarkan konfirmasi pengelola proyek. Tegaskan agar model tidak mengarang pengurus, kontak, jadwal, lokasi, biaya, atau pendaftaran.

Tidak perlu mengubah `data_engine.awk` untuk pencarian FAQ UKM dasar. Ubah `data_engine.awk` hanya jika nantinya diperlukan filter terstruktur, misalnya berdasarkan bidang atau tingkat, yang harus menghasilkan daftar terkontrol.

## Menjalankan dan memeriksa

Dari direktori proyek:

```bash
chmod +x gattocode.sh
./gattocode.sh
```

Pemeriksaan database:

```bash
./gattocode.sh --cek-db
```

Contoh pertanyaan untuk uji integrasi:
- `Daftar UKM`
- `UKM tingkat universitas`
- `UKM Fakultas Teknik`
- `Komunitas Pemrograman`
- `UKM apa saja di Fakultas Pertanian?`
- `Apakah UKM Robotika aktif?`

## Prinsip pemeliharaan data

- Jangan mengubah data generator atau statistik mahasiswa hanya untuk menambahkan UKM.
- Pertahankan sumber, cakupan, dan dasar status setiap entri.
- Jika detail pengurus, kontak, jadwal, biaya, atau pendaftaran tersedia, tambahkan hanya berdasarkan data yang diberikan/terverifikasi.
- Bedakan fakta yang tersedia dari data yang belum ditemukan.
