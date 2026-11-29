-- ============================================================================
-- DATABASE: Sistem Pengelolaan Akademik (19 Tabel Inti + Otomatisasi + ML)
-- ============================================================================
IF DB_ID('DB_SistemAkademik_19') IS NOT NULL
BEGIN
    ALTER DATABASE DB_SistemAkademik_19 SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE DB_SistemAkademik_19;
END
GO

CREATE DATABASE DB_SistemAkademik_19;
GO
USE DB_SistemAkademik_19;
GO

-- ============================================================================
-- A. DATA MASTER (6 TABEL)
-- ============================================================================
CREATE TABLE ProgramStudi (
    IDProgramStudi      INT IDENTITY(1,1) PRIMARY KEY,
    KodeProgramStudi    VARCHAR(10) NOT NULL UNIQUE,
    NamaProgramStudi    VARCHAR(100) NOT NULL,
    Jenjang             VARCHAR(5) NOT NULL,
    Fakultas            VARCHAR(100) NOT NULL
);

CREATE TABLE Kurikulum (
    IDKurikulum         INT IDENTITY(1,1) PRIMARY KEY,
    IDProgramStudi      INT NOT NULL,
    NamaKurikulum       VARCHAR(100) NOT NULL,
    TahunBerlaku        INT NOT NULL,
    TotalSKSLulus       INT NOT NULL DEFAULT 144,
    MinIPKLulus         DECIMAL(3,2) NOT NULL DEFAULT 2.50,
    MasaStudiNormal     INT NOT NULL DEFAULT 8,
    MaksMasaStudi       INT NOT NULL DEFAULT 14,
    IsAktif             BIT NOT NULL DEFAULT 1,
    CONSTRAINT FK_Kurikulum_Prodi FOREIGN KEY (IDProgramStudi) REFERENCES ProgramStudi(IDProgramStudi)
        ON DELETE NO ACTION ON UPDATE NO ACTION
);

CREATE TABLE Dosen (
    IDDosen             INT IDENTITY(1,1) PRIMARY KEY,
    NIDN                VARCHAR(15) NOT NULL UNIQUE,
    NamaDosen           VARCHAR(100) NOT NULL,
    IDProgramStudi      INT NOT NULL,
    StatusDosen         VARCHAR(20) NOT NULL DEFAULT 'Aktif',
    CONSTRAINT FK_Dosen_Prodi FOREIGN KEY (IDProgramStudi) REFERENCES ProgramStudi(IDProgramStudi)
        ON DELETE NO ACTION ON UPDATE NO ACTION
);

CREATE TABLE Mahasiswa (
    NIM                 VARCHAR(15) PRIMARY KEY,
    NamaMahasiswa       VARCHAR(100) NOT NULL,
    IDProgramStudi      INT NOT NULL,
    IDKurikulum         INT NOT NULL,
    IDDosenWali         INT NULL,
    Angkatan            INT NOT NULL,
    JenisKelamin        CHAR(1) NOT NULL CHECK (JenisKelamin IN ('L', 'P')),
    TanggalLahir        DATE NOT NULL,
    JalurMasuk          VARCHAR(30) NOT NULL,
    NilaiSeleksiMasuk   DECIMAL(5,2) NULL,
    StatusAkademik      VARCHAR(20) NOT NULL DEFAULT 'Aktif'
        CHECK (StatusAkademik IN ('Aktif', 'Cuti', 'Lulus', 'DO', 'Mengundurkan Diri')),
    TanggalLulus        DATE NULL,
    CONSTRAINT FK_Mhs_Prodi FOREIGN KEY (IDProgramStudi) REFERENCES ProgramStudi(IDProgramStudi)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_Mhs_Kurikulum FOREIGN KEY (IDKurikulum) REFERENCES Kurikulum(IDKurikulum)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_Mhs_DosenWali FOREIGN KEY (IDDosenWali) REFERENCES Dosen(IDDosen)
        ON DELETE NO ACTION ON UPDATE NO ACTION
);

CREATE TABLE MataKuliah (
    KodeMK              VARCHAR(10) PRIMARY KEY,
    NamaMK              VARCHAR(100) NOT NULL,
    SKS                 INT NOT NULL CHECK (SKS BETWEEN 1 AND 6),
    JenisMK             VARCHAR(20) NOT NULL
);

CREATE TABLE KurikulumDetail (
    IDKurikulumDetail   INT IDENTITY(1,1) PRIMARY KEY,
    IDKurikulum         INT NOT NULL,
    KodeMK              VARCHAR(10) NOT NULL,
    SemesterAnjuran     INT NOT NULL,
    SifatMK             VARCHAR(10) NOT NULL CHECK (SifatMK IN ('Wajib', 'Pilihan')),
    KodeMKPrasyarat     VARCHAR(10) NULL,
    CONSTRAINT UQ_KurikulumDetail UNIQUE (IDKurikulum, KodeMK),
    CONSTRAINT FK_KurDetail_Kurikulum FOREIGN KEY (IDKurikulum) REFERENCES Kurikulum(IDKurikulum)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_KurDetail_MK FOREIGN KEY (KodeMK) REFERENCES MataKuliah(KodeMK)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_KurDetail_Prasyarat FOREIGN KEY (KodeMKPrasyarat) REFERENCES MataKuliah(KodeMK)
        ON DELETE NO ACTION ON UPDATE NO ACTION
);

-- ============================================================================
-- B. AKTIVITAS AKADEMIK PER SEMESTER (5 TABEL)
-- ============================================================================
CREATE TABLE TahunAkademik (
    IDTahunAkademik     INT IDENTITY(1,1) PRIMARY KEY,
    TahunAjaran         VARCHAR(9) NOT NULL,
    Semester            VARCHAR(10) NOT NULL CHECK (Semester IN ('Ganjil', 'Genap', 'Pendek')),
    NomorUrut           INT NOT NULL UNIQUE,
    TanggalMulai        DATE NOT NULL,
    TanggalSelesai      DATE NOT NULL,
    IsAktif             BIT NOT NULL DEFAULT 0,
    CONSTRAINT UQ_TahunAkademik UNIQUE (TahunAjaran, Semester)
);

CREATE TABLE KelasKuliah (
    IDKelas             INT IDENTITY(1,1) PRIMARY KEY,
    KodeMK              VARCHAR(10) NOT NULL,
    IDTahunAkademik     INT NOT NULL,
    NamaKelas           VARCHAR(5) NOT NULL,
    Kuota               INT NOT NULL CHECK (Kuota > 0),
    CONSTRAINT UQ_KelasKuliah UNIQUE (KodeMK, IDTahunAkademik, NamaKelas),
    CONSTRAINT FK_Kelas_MK FOREIGN KEY (KodeMK) REFERENCES MataKuliah(KodeMK)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_Kelas_TA FOREIGN KEY (IDTahunAkademik) REFERENCES TahunAkademik(IDTahunAkademik)
        ON DELETE NO ACTION ON UPDATE NO ACTION
);

CREATE TABLE DosenPengampu (
    IDPengampu          INT IDENTITY(1,1) PRIMARY KEY,
    IDKelas             INT NOT NULL,
    IDDosen             INT NOT NULL,
    PeranDosen          VARCHAR(20) NOT NULL CHECK (PeranDosen IN ('Koordinator', 'Anggota')),
    CONSTRAINT UQ_DosenPengampu UNIQUE (IDKelas, IDDosen),
    CONSTRAINT FK_Pengampu_Kelas FOREIGN KEY (IDKelas) REFERENCES KelasKuliah(IDKelas)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_Pengampu_Dosen FOREIGN KEY (IDDosen) REFERENCES Dosen(IDDosen)
        ON DELETE NO ACTION ON UPDATE NO ACTION
);

CREATE TABLE KRS (
    IDKRS               INT IDENTITY(1,1) PRIMARY KEY,
    NIM                 VARCHAR(15) NOT NULL,
    IDTahunAkademik     INT NOT NULL,
    SemesterKe          INT NOT NULL,
    TanggalPengisian    DATE NOT NULL,
    StatusKRS           VARCHAR(20) NOT NULL DEFAULT 'Diajukan'
        CHECK (StatusKRS IN ('Diajukan', 'Disetujui', 'Ditolak')),
    CONSTRAINT UQ_KRS UNIQUE (NIM, IDTahunAkademik),
    CONSTRAINT FK_KRS_Mhs FOREIGN KEY (NIM) REFERENCES Mahasiswa(NIM)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_KRS_TA FOREIGN KEY (IDTahunAkademik) REFERENCES TahunAkademik(IDTahunAkademik)
        ON DELETE NO ACTION ON UPDATE NO ACTION
);

CREATE TABLE DetailKRS (
    IDDetailKRS         INT IDENTITY(1,1) PRIMARY KEY,
    IDKRS               INT NOT NULL,
    IDKelas             INT NOT NULL,
    StatusPengambilan   VARCHAR(15) NOT NULL DEFAULT 'Baru'
        CHECK (StatusPengambilan IN ('Baru', 'Mengulang', 'Perbaikan')),
    CONSTRAINT UQ_DetailKRS UNIQUE (IDKRS, IDKelas),
    CONSTRAINT FK_DetailKRS_KRS FOREIGN KEY (IDKRS) REFERENCES KRS(IDKRS)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_DetailKRS_Kelas FOREIGN KEY (IDKelas) REFERENCES KelasKuliah(IDKelas)
        ON DELETE NO ACTION ON UPDATE NO ACTION
);

-- ============================================================================
-- C. PENILAIAN (4 TABEL)
-- ============================================================================
CREATE TABLE Penilaian (
    IDPenilaian         INT IDENTITY(1,1) PRIMARY KEY,
    IDDetailKRS         INT NOT NULL UNIQUE,
    NilaiAkhir          DECIMAL(5,2) NULL,
    NilaiHuruf          VARCHAR(2) NULL,
    BobotMutu           DECIMAL(3,2) NULL,
    PersentaseKehadiran DECIMAL(5,2) NOT NULL DEFAULT 100.00 CHECK (PersentaseKehadiran BETWEEN 0 AND 100),
    StatusKelulusan     VARCHAR(15) NULL CHECK (StatusKelulusan IN ('Lulus', 'Tidak Lulus')),
    CONSTRAINT FK_Penilaian_DetailKRS FOREIGN KEY (IDDetailKRS) REFERENCES DetailKRS(IDDetailKRS)
        ON DELETE NO ACTION ON UPDATE NO ACTION
);

CREATE TABLE KomponenPenilaian (
    IDKomponen          INT IDENTITY(1,1) PRIMARY KEY,
    NamaKomponen        VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE KomponenKelas (
    IDKomponenKelas     INT IDENTITY(1,1) PRIMARY KEY,
    IDKelas             INT NOT NULL,
    IDKomponen          INT NOT NULL,
    Bobot               DECIMAL(5,2) NOT NULL CHECK (Bobot > 0 AND Bobot <= 100),
    CONSTRAINT UQ_KomponenKelas UNIQUE (IDKelas, IDKomponen),
    CONSTRAINT FK_KompKelas_Kelas FOREIGN KEY (IDKelas) REFERENCES KelasKuliah(IDKelas)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_KompKelas_Komp FOREIGN KEY (IDKomponen) REFERENCES KomponenPenilaian(IDKomponen)
        ON DELETE NO ACTION ON UPDATE NO ACTION
);

CREATE TABLE DetailPenilaian (
    IDDetailPenilaian   INT IDENTITY(1,1) PRIMARY KEY,
    IDPenilaian         INT NOT NULL,
    IDKomponenKelas     INT NOT NULL,
    Nilai               DECIMAL(5,2) NOT NULL CHECK (Nilai BETWEEN 0 AND 100),
    CONSTRAINT UQ_DetailPenilaian UNIQUE (IDPenilaian, IDKomponenKelas),
    CONSTRAINT FK_DetNilai_Penilaian FOREIGN KEY (IDPenilaian) REFERENCES Penilaian(IDPenilaian)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_DetNilai_KompKelas FOREIGN KEY (IDKomponenKelas) REFERENCES KomponenKelas(IDKomponenKelas)
        ON DELETE NO ACTION ON UPDATE NO ACTION
);

-- ============================================================================
-- D. EVALUASI AKADEMIK (2 TABEL)
-- ============================================================================
CREATE TABLE RiwayatStatusAkademik (
    IDRiwayat           INT IDENTITY(1,1) PRIMARY KEY,
    NIM                 VARCHAR(15) NOT NULL,
    IDTahunAkademik     INT NOT NULL,
    StatusAkademik      VARCHAR(20) NOT NULL,
    TanggalPerubahan    DATE NOT NULL,
    Keterangan          VARCHAR(500) NULL,
    CONSTRAINT FK_Riwayat_Mhs FOREIGN KEY (NIM) REFERENCES Mahasiswa(NIM)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_Riwayat_TA FOREIGN KEY (IDTahunAkademik) REFERENCES TahunAkademik(IDTahunAkademik)
        ON DELETE NO ACTION ON UPDATE NO ACTION
);

CREATE TABLE EvaluasiSemester (
    IDEvaluasi          INT IDENTITY(1,1) PRIMARY KEY,
    NIM                 VARCHAR(15) NOT NULL,
    IDTahunAkademik     INT NOT NULL,
    SemesterKe          INT NOT NULL,
    SKSSemester         INT NOT NULL,
    SKSKumulatif        INT NOT NULL,
    IPS                 DECIMAL(3,2) NOT NULL,
    IPK                 DECIMAL(3,2) NOT NULL,
    JumlahMKTidakLulus  INT NOT NULL,
    StatusEvaluasi      VARCHAR(30) NOT NULL,
    TanggalEvaluasi     DATE NOT NULL,
    CONSTRAINT UQ_EvaluasiSemester UNIQUE (NIM, IDTahunAkademik),
    CONSTRAINT FK_Eval_Mhs FOREIGN KEY (NIM) REFERENCES Mahasiswa(NIM)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_Eval_TA FOREIGN KEY (IDTahunAkademik) REFERENCES TahunAkademik(IDTahunAkademik)
        ON DELETE NO ACTION ON UPDATE NO ACTION
);

-- ============================================================================
-- E. HASIL PREDIKSI MACHINE LEARNING (2 TABEL)
-- ============================================================================
CREATE TABLE ModelML (
    IDModel             INT IDENTITY(1,1) PRIMARY KEY,
    NamaModel           VARCHAR(100) NOT NULL,
    Target              VARCHAR(30) NOT NULL,
    Versi               VARCHAR(20) NOT NULL,
    Akurasi             DECIMAL(5,2) NOT NULL,
    TanggalLatih        DATE NOT NULL,
    CONSTRAINT UQ_ModelML UNIQUE (NamaModel, Versi)
);

CREATE TABLE HasilPrediksi (
    IDPrediksi          INT IDENTITY(1,1) PRIMARY KEY,
    NIM                 VARCHAR(15) NOT NULL,
    IDTahunAkademik     INT NOT NULL,
    IDModel             INT NOT NULL,
    ProbabilitasDO      DECIMAL(5,4) NOT NULL CHECK (ProbabilitasDO BETWEEN 0 AND 1),
    KategoriRisiko      VARCHAR(20) NOT NULL CHECK (KategoriRisiko IN ('Rendah', 'Sedang', 'Tinggi')),
    PrediksiIPS         DECIMAL(3,2) NULL,
    TanggalPrediksi     DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT UQ_HasilPrediksi UNIQUE (NIM, IDTahunAkademik, IDModel),
    CONSTRAINT FK_Pred_Mhs FOREIGN KEY (NIM) REFERENCES Mahasiswa(NIM)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_Pred_TA FOREIGN KEY (IDTahunAkademik) REFERENCES TahunAkademik(IDTahunAkademik)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_Pred_Model FOREIGN KEY (IDModel) REFERENCES ModelML(IDModel)
        ON DELETE NO ACTION ON UPDATE NO ACTION
);
GO
-- Ekspor dataset langsung!
EXEC sp_ExportDatasetML_19Tabel @BatasSemesterPrediksi = 4;
