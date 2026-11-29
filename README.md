# Sistem Pengelolaan Akademik & Prediksi Kelulusan Mahasiswa

Repositori ini memuat rancangan basis data relasional **19 tabel inti** (`DB_SistemAkademik_19`) pada Microsoft SQL Server, skrip otomatisasi basis data (*Function*, *View*, *Trigger*, dan *Stored Procedure*), data uji sintetis, serta alur integrasi Machine Learning dan prototipe dashboard monitoring akademik.

## Anggota Kelompok
- **2572002** — Theodore Edbert Suryo
- **2572004** — Deven Gerrard Kartamihardja
- **2572011** — Justin Gabriel Kristianto

---

## Latar Belakang & Ide Sistem
Pengelolaan administrasi akademik di perguruan tinggi melibatkan data master, kurikulum per angkatan, kelas kuliah, pengisian KRS, rincian penilaian, hingga evaluasi semester yang saling berkaitan. Apabila data tersebut tidak terstruktur dengan baik, rekapitulasi nilai dan pemantauan progres studi menjadi kurang efisien, sementara potensi keterlambatan kelulusan atau *Drop Out* (DO) sering baru terdeteksi saat mahasiswa berada pada kondisi kritis.

Sistem ini dirancang untuk:
1. Menyimpan data akademik secara terorganisasi dan ternormalisasi dalam **19 tabel inti** di SQL Server.
2. Mengotomatisasi perhitungan nilai akhir, konversi huruf/mutu, rekapitulasi evaluasi per semester (`IPS`, `IPK`, `SKSKumulatif`), serta pencatatan riwayat status mahasiswa.
3. Menyediakan dataset terstruktur tanpa *data leakage* untuk melatih model klasifikasi kelulusan/DO (seperti *Random Forest*), menyimpan hasil prediksi ke database, dan menampilkannya pada dashboard.

---

## Arsitektur Basis Data (19 Tabel Inti)
Rancangan database terbagi menjadi **5 kelompok utama** (A–E):

### A. Data Master (6 Tabel)
- `ProgramStudi` — Identitas program studi, jenjang, dan fakultas.
- `Mahasiswa` — Data mahasiswa, kurikulum, dosen wali, angkatan, jalur/nilai seleksi masuk, serta status akademik terkini.
- `Dosen` — Data dosen, NIDN, program studi homebase, dan status keaktifan.
- `MataKuliah` — Data mata kuliah, jumlah SKS, dan jenis mata kuliah.
- `Kurikulum` — Versi kurikulum per program studi beserta ketentuan kelulusan (`TotalSKSLulus`, `MinIPKLulus`, `MasaStudiNormal`, `MaksMasaStudi`).
- `KurikulumDetail` — Daftar mata kuliah per kurikulum, semester anjuran, sifat mata kuliah, dan mata kuliah prasyarat (`KodeMKPrasyarat`).

### B. Aktivitas Akademik per Semester (5 Tabel)
- `TahunAkademik` — Periode semester akademik (`Ganjil`, `Genap`, `Pendek`) dan urutan kronologis (`NomorUrut`).
- `KelasKuliah` — Kelas mata kuliah yang dibuka pada tiap tahun akademik beserta kuotanya.
- `DosenPengampu` — Penugasan dosen pada kelas kuliah beserta perannya (`Koordinator` atau `Anggota`).
- `KRS` — Pengisian KRS mahasiswa pada satu tahun akademik dan semester ke-$n$.
- `DetailKRS` — Rincian kelas yang diambil mahasiswa beserta status pengambilan (`Baru`, `Mengulang`, `Perbaikan`).

### C. Penilaian (4 Tabel)
- `Penilaian` — Hasil penilaian akhir per mata kuliah (`NilaiAkhir`, `NilaiHuruf`, `BobotMutu`, `PersentaseKehadiran`, `StatusKelulusan`) berelasi `1:1` dengan `DetailKRS`.
- `KomponenPenilaian` — Jenis komponen penilaian (misalnya `Tugas`, `UTS`, `UAS`).
- `KomponenKelas` — Bobot persentase komponen penilaian pada tiap kelas kuliah.
- `DetailPenilaian` — Nilai mahasiswa pada setiap komponen penilaian per kelas.

### D. Evaluasi Akademik (2 Tabel)
- `RiwayatStatusAkademik` — Histori perubahan status akademik mahasiswa (`Aktif`, `Cuti`, `Non-Aktif`, `Lulus`, `DO`, `Mengundurkan Diri`).
- `EvaluasiSemester` — *Snapshot* performa akademik mahasiswa tiap akhir semester (`SKSSemester`, `SKSKumulatif`, `IPS`, `IPK`, `JumlahMKTidakLulus`, `StatusEvaluasi`).

### E. Hasil Prediksi Machine Learning (2 Tabel)
- `ModelML` — Metadata model Machine Learning (`NamaModel`, `Target`, `Versi`, `Akurasi`, `TanggalLatih`).
- `HasilPrediksi` — Keluaran prediksi per mahasiswa per semester (`ProbabilitasDO`, `KategoriRisiko`, `PrediksiIPS`, `TanggalPrediksi`).

---

## Struktur Repositori
```text
sistem-pengelolaan-akademik/
├── README.md
├── sql/
│   ├── 01_ddl_19_tables.sql                      # DDL 19 tabel, PK, FK, UQ, dan CHECK constraint
│   ├── 02_functions_views_triggers_procedures.sql # Function, View, Trigger, dan Stored Procedure
│   └── 03_seed_dummy_300_mhs.sql                 # Data master & generator 300 mahasiswa sintetis
└── dashboard/
    └── siakad_predictor_prototype.html           # Prototipe dashboard web & summary report
```

---

## Objek Otomatisasi SQL Server (`02_functions_views_triggers_procedures.sql`)
- **Functions:** `fn_KonversiNilaiHuruf`, `fn_BobotMutuHuruf`, dan `fn_TotalBobotKelas`.
- **Views:** `vw_RekapNilaiMahasiswa`, `vw_RekapEvaluasiSemester`, dan `vw_MonitoringPrediksiDO`.
- **Triggers:**
  - `trg_ValidasiBobotKomponenKelas` — Mencegah total bobot komponen pada satu kelas melebihi `100%` saat `INSERT` atau `UPDATE`.
  - `trg_CatatRiwayatStatusMahasiswa` — Mencatat otomatis perubahan `StatusAkademik` mahasiswa ke `RiwayatStatusAkademik`.
- **Stored Procedures:**
  - `sp_HitungNilaiAkhirKelas` — Memvalidasi total bobot tepat `100%` lalu menghitung nilai akhir, huruf, bobot mutu, dan status kelulusan per kelas.
  - `sp_EvaluasiSemesterMahasiswa` — Menghitung dan menyimpan `IPS`, `IPK`, `SKSKumulatif`, `JumlahMKTidakLulus`, dan `StatusEvaluasi` ke `EvaluasiSemester`.
  - `sp_AmbilDatasetML_19Tabel` — Menyiapkan fitur (`F1`–`F17`) dan label kelulusan hingga batas semester evaluasi tertentu (dengan *hashing* `SHA2_256` pada `NIM`) untuk diambil langsung oleh Python.

---

## Urutan Menjalankan Skrip
1. Buat dan jalankan skrip DDL 19 tabel di SQL Server (`01_ddl_19_tables.sql`).
2. Jalankan `02_functions_views_triggers_procedures.sql` pada database `DB_SistemAkademik_19`.
3. Jalankan `03_seed_dummy_300_mhs.sql` untuk mengisi data master dan data uji sintetis.
4. Hubungkan lingkungan Python (seperti Google Colab) secara langsung ke SQL Server untuk mengambil dataset melalui `sp_AmbilDatasetML_19Tabel`, melatih model, dan menyimpan hasilnya ke tabel `ModelML` serta `HasilPrediksi`.
5. Buka `dashboard/siakad_predictor_prototype.html` di *browser* untuk melihat prototipe tampilan dashboard dan *personalized summary report*.

---

## Tautan ERD
- Board Miro: https://miro.com/app/board/uXjVENcUaFk=/?share_link_id=697524965122