# VCT Pacific 2026 Database Mockup

Proyek mata kuliah Basis Data yang memodelkan pengelolaan turnamen VALORANT VCT Pacific Stage 1 2026 di MySQL. Skema mencakup tim, pemain, agent, map, pertandingan, hasil per map, dan statistik pemain. Stored procedure dan trigger mendukung validasi roster, pencatatan hasil, finalisasi pertandingan, penempatan tim ke bagan playoff, serta diskualifikasi. View menyediakan klasemen grup, peringkat MVP, dan statistik penggunaan agent.

Data awal dan hasil simulasi disediakan untuk keperluan pembelajaran dan demonstrasi.

## Struktur folder

~~~text
.
├── laporan/
│   ├── Draf 2 laporan.docx
│   ├── Draf Laporan Basdat.docx
│   ├── Draf Sementara Kelompok 6.pdf
│   └── Draf1 Kelompok 6.pdf
├── README.md
└── sql/
    ├── 01_ddl.sql
    ├── 02_dummy_data.sql
    ├── 03a_sp_crud.sql
    ├── 03b_sp_crud.sql
    ├── 04_functions.sql
    ├── 05_views.sql
    ├── 06_triggers.sql
    ├── 07_sp_unik.sql
    └── 08_demo_studi_kasus.sql
~~~

## Menjalankan skrip SQL

Gunakan MySQL Server 8.0.16 atau lebih baru dan klien yang mendukung perintah `DELIMITER`, seperti MySQL Workbench atau klien `mysql`. Hubungkan ke server lokal atau lingkungan uji dengan akun yang dapat membuat database, tabel, view, stored routine, dan trigger.

> Jalankan pada lingkungan uji. Skrip `01_ddl.sql` membuat skema `vct_pacific_stage1_2026` dan menghapus tabel proyek yang sudah ada di skema tersebut sebelum membuatnya kembali.

Di MySQL Workbench, pilih **File → Run SQL Script**, lalu jalankan satu per satu sesuai urutan berikut.

| Urutan | Skrip | Fungsi |
| --- | --- | --- |
| 1 | [`01_ddl.sql`](sql/01_ddl.sql) | Membuat skema, tujuh tabel, relasi, constraint, dan indeks. |
| 2 | [`02_dummy_data.sql`](sql/02_dummy_data.sql) | Mengisi data master, pertandingan, hasil map, dan statistik awal. |
| 3 | [`03a_sp_crud.sql`](sql/03a_sp_crud.sql) | Membuat prosedur tambah, ubah, dan hapus untuk tim, pemain, agent, dan map. |
| 4 | [`03b_sp_crud.sql`](sql/03b_sp_crud.sql) | Membuat prosedur tambah, ubah, dan hapus untuk pertandingan, hasil map, dan statistik pemain. |
| 5 | [`04_functions.sql`](sql/04_functions.sql) | Membuat fungsi KDA, rata-rata ACS, persentase kemenangan, dan selisih ronde. |
| 6 | [`05_views.sql`](sql/05_views.sql) | Membuat view klasemen grup, peringkat MVP, dan statistik agent. |
| 7 | [`06_triggers.sql`](sql/06_triggers.sql) | Memasang validasi roster dan statistik per map, serta memperbarui skor seri. |
| 8 | [`07_sp_unik.sql`](sql/07_sp_unik.sql) | Membuat prosedur finalisasi pertandingan, seeding playoff, diskualifikasi, dan rekap statistik tim. |

Muat data awal pada langkah 2 sebelum memasang trigger pada langkah 7. Untuk memeriksa hasil instalasi, jalankan kueri berikut.

~~~sql
USE vct_pacific_stage1_2026;
SHOW TABLES;
SELECT * FROM vw_klasemen_grup;
~~~

## Menjalankan demo (opsional)

Setelah langkah 1–8 selesai, buka [`08_demo_studi_kasus.sql`](sql/08_demo_studi_kasus.sql). Demo mengikuti laga RRQ melawan VARREL dari pencatatan hasil map hingga simulasi playoff dan diskualifikasi.

Jalankan seluruh file sekaligus atau jalankan per bagian mulai dari **Bagian 0**. Jika dijalankan per bagian, gunakan sesi koneksi yang sama agar variabel seperti `@rrq`, `@vl`, dan `@match` tetap tersedia. Hasil bertanda `DITOLAK` memang diharapkan pada langkah yang menguji validasi.

Demo mengubah data. Untuk mengulang dari awal, hapus skema `vct_pacific_stage1_2026` di lingkungan uji setelah memastikan datanya boleh dibuang, lalu ulangi langkah 1–8 sebelum membuka demo lagi.
