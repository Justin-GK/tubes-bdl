-- ============================================================================
-- 02_functions_views_triggers_procedures.sql
-- Function, View, Trigger, dan Stored Procedure untuk DB_SistemAkademik_19
-- ============================================================================
USE DB_SistemAkademik_19;
GO

-- ============================================================================
-- 1. SCALAR FUNCTIONS
-- ============================================================================
IF OBJECT_ID('dbo.fn_KonversiNilaiHuruf', 'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_KonversiNilaiHuruf;
GO

CREATE FUNCTION dbo.fn_KonversiNilaiHuruf
(
    @NilaiAkhir DECIMAL(5,2),
    @PersentaseKehadiran DECIMAL(5,2)
)
RETURNS VARCHAR(2)
AS
BEGIN
    DECLARE @Huruf VARCHAR(2);

    IF @PersentaseKehadiran < 75.00 OR @NilaiAkhir < 50.00
        SET @Huruf = 'E';
    ELSE IF @NilaiAkhir >= 80.00
        SET @Huruf = 'A';
    ELSE IF @NilaiAkhir >= 70.00
        SET @Huruf = 'B';
    ELSE IF @NilaiAkhir >= 60.00
        SET @Huruf = 'C';
    ELSE
        SET @Huruf = 'D';

    RETURN @Huruf;
END;
GO

IF OBJECT_ID('dbo.fn_BobotMutuHuruf', 'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_BobotMutuHuruf;
GO

CREATE FUNCTION dbo.fn_BobotMutuHuruf
(
    @NilaiHuruf VARCHAR(2)
)
RETURNS DECIMAL(3,2)
AS
BEGIN
    RETURN CASE @NilaiHuruf
        WHEN 'A' THEN 4.00
        WHEN 'B' THEN 3.00
        WHEN 'C' THEN 2.00
        WHEN 'D' THEN 1.00
        ELSE 0.00
    END;
END;
GO

IF OBJECT_ID('dbo.fn_TotalBobotKelas', 'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_TotalBobotKelas;
GO

CREATE FUNCTION dbo.fn_TotalBobotKelas
(
    @IDKelas INT
)
RETURNS DECIMAL(5,2)
AS
BEGIN
    DECLARE @TotalBobot DECIMAL(5,2);
    SELECT @TotalBobot = ISNULL(SUM(Bobot), 0.00)
    FROM KomponenKelas
    WHERE IDKelas = @IDKelas;

    RETURN @TotalBobot;
END;
GO

-- ============================================================================
-- 2. VIEWS
-- ============================================================================
IF OBJECT_ID('dbo.vw_RekapNilaiMahasiswa', 'V') IS NOT NULL
    DROP VIEW dbo.vw_RekapNilaiMahasiswa;
GO

CREATE VIEW dbo.vw_RekapNilaiMahasiswa
AS
SELECT
    m.NIM,
    m.NamaMahasiswa,
    ps.KodeProgramStudi,
    m.Angkatan,
    ta.TahunAjaran,
    ta.Semester,
    k.SemesterKe,
    mk.KodeMK,
    mk.NamaMK,
    mk.SKS,
    dk.StatusPengambilan,
    p.PersentaseKehadiran,
    p.NilaiAkhir,
    p.NilaiHuruf,
    p.BobotMutu,
    p.StatusKelulusan
FROM Penilaian p
JOIN DetailKRS dk ON p.IDDetailKRS = dk.IDDetailKRS
JOIN KRS k ON dk.IDKRS = k.IDKRS
JOIN Mahasiswa m ON k.NIM = m.NIM
JOIN ProgramStudi ps ON m.IDProgramStudi = ps.IDProgramStudi
JOIN TahunAkademik ta ON k.IDTahunAkademik = ta.IDTahunAkademik
JOIN KelasKuliah kk ON dk.IDKelas = kk.IDKelas
JOIN MataKuliah mk ON kk.KodeMK = mk.KodeMK;
GO

IF OBJECT_ID('dbo.vw_RekapEvaluasiSemester', 'V') IS NOT NULL
    DROP VIEW dbo.vw_RekapEvaluasiSemester;
GO

CREATE VIEW dbo.vw_RekapEvaluasiSemester
AS
SELECT
    es.IDEvaluasi,
    es.NIM,
    m.NamaMahasiswa,
    ps.KodeProgramStudi,
    m.Angkatan,
    m.StatusAkademik AS StatusAkademikTerkini,
    ta.TahunAjaran,
    ta.Semester,
    es.SemesterKe,
    es.SKSSemester,
    es.SKSKumulatif,
    es.IPS,
    es.IPK,
    es.JumlahMKTidakLulus,
    es.StatusEvaluasi,
    es.TanggalEvaluasi
FROM EvaluasiSemester es
JOIN Mahasiswa m ON es.NIM = m.NIM
JOIN ProgramStudi ps ON m.IDProgramStudi = ps.IDProgramStudi
JOIN TahunAkademik ta ON es.IDTahunAkademik = ta.IDTahunAkademik;
GO

IF OBJECT_ID('dbo.vw_MonitoringPrediksiDO', 'V') IS NOT NULL
    DROP VIEW dbo.vw_MonitoringPrediksiDO;
GO

CREATE VIEW dbo.vw_MonitoringPrediksiDO
AS
SELECT
    hp.IDPrediksi,
    hp.NIM,
    m.NamaMahasiswa,
    ps.KodeProgramStudi,
    m.Angkatan,
    d.NamaDosen AS DosenWali,
    ta.TahunAjaran,
    ta.Semester,
    mm.NamaModel,
    mm.Versi AS VersiModel,
    hp.ProbabilitasDO,
    hp.KategoriRisiko,
    hp.PrediksiIPS,
    hp.TanggalPrediksi
FROM HasilPrediksi hp
JOIN Mahasiswa m ON hp.NIM = m.NIM
JOIN ProgramStudi ps ON m.IDProgramStudi = ps.IDProgramStudi
LEFT JOIN Dosen d ON m.IDDosenWali = d.IDDosen
JOIN TahunAkademik ta ON hp.IDTahunAkademik = ta.IDTahunAkademik
JOIN ModelML mm ON hp.IDModel = mm.IDModel;
GO

-- ============================================================================
-- 3. TRIGGERS
-- ============================================================================
IF OBJECT_ID('dbo.trg_ValidasiBobotKomponenKelas', 'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_ValidasiBobotKomponenKelas;
GO

CREATE TRIGGER dbo.trg_ValidasiBobotKomponenKelas
ON KomponenKelas
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT kk.IDKelas
        FROM KomponenKelas kk
        WHERE kk.IDKelas IN (SELECT DISTINCT IDKelas FROM inserted)
        GROUP BY kk.IDKelas
        HAVING SUM(kk.Bobot) > 100.00
    )
    BEGIN
        RAISERROR('Total bobot komponen penilaian dalam satu kelas tidak boleh melebihi 100%%!', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO

IF OBJECT_ID('dbo.trg_CatatRiwayatStatusMahasiswa', 'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_CatatRiwayatStatusMahasiswa;
GO

CREATE TRIGGER dbo.trg_CatatRiwayatStatusMahasiswa
ON Mahasiswa
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT UPDATE(StatusAkademik)
        RETURN;

    DECLARE @IDTahunAktif INT = (
        SELECT TOP 1 IDTahunAkademik
        FROM TahunAkademik
        ORDER BY IsAktif DESC, NomorUrut DESC
    );

    IF @IDTahunAktif IS NOT NULL
    BEGIN
        INSERT INTO RiwayatStatusAkademik (NIM, IDTahunAkademik, StatusAkademik, TanggalPerubahan, Keterangan)
        SELECT
            i.NIM,
            @IDTahunAktif,
            i.StatusAkademik,
            CAST(GETDATE() AS DATE),
            'Perubahan otomatis status akademik dari ' + d.StatusAkademik + ' menjadi ' + i.StatusAkademik
        FROM inserted i
        JOIN deleted d ON i.NIM = d.NIM
        WHERE ISNULL(i.StatusAkademik, '') <> ISNULL(d.StatusAkademik, '');
    END
END;
GO

-- ============================================================================
-- 4. STORED PROCEDURES
-- ============================================================================
IF OBJECT_ID('dbo.sp_HitungNilaiAkhirKelas', 'SP') IS NOT NULL
    DROP PROCEDURE dbo.sp_HitungNilaiAkhirKelas;
GO

CREATE PROCEDURE dbo.sp_HitungNilaiAkhirKelas
    @IDKelas INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @TotalBobot DECIMAL(5,2) = dbo.fn_TotalBobotKelas(@IDKelas);
    IF @TotalBobot <> 100.00
    BEGIN
        RAISERROR('Total bobot komponen pada kelas tersebut harus tepat 100%% sebelum menghitung nilai akhir.', 16, 1);
        RETURN;
    END;

    WITH HitungKomponen AS (
        SELECT
            p.IDPenilaian,
            CAST(SUM((dp.Nilai * kk.Bobot) / 100.00) AS DECIMAL(5,2)) AS NilaiAkhirHitung,
            p.PersentaseKehadiran
        FROM Penilaian p
        JOIN DetailKRS dk ON p.IDDetailKRS = dk.IDDetailKRS
        JOIN DetailPenilaian dp ON dp.IDPenilaian = p.IDPenilaian
        JOIN KomponenKelas kk ON dp.IDKomponenKelas = kk.IDKomponenKelas
        WHERE dk.IDKelas = @IDKelas
        GROUP BY p.IDPenilaian, p.PersentaseKehadiran
    )
    UPDATE p
    SET
        p.NilaiAkhir = hk.NilaiAkhirHitung,
        p.NilaiHuruf = dbo.fn_KonversiNilaiHuruf(hk.NilaiAkhirHitung, hk.PersentaseKehadiran),
        p.BobotMutu = dbo.fn_BobotMutuHuruf(dbo.fn_KonversiNilaiHuruf(hk.NilaiAkhirHitung, hk.PersentaseKehadiran)),
        p.StatusKelulusan = CASE
            WHEN dbo.fn_KonversiNilaiHuruf(hk.NilaiAkhirHitung, hk.PersentaseKehadiran) IN ('A', 'B', 'C')
            THEN 'Lulus'
            ELSE 'Tidak Lulus'
        END
    FROM Penilaian p
    JOIN HitungKomponen hk ON p.IDPenilaian = hk.IDPenilaian;
END;
GO

IF OBJECT_ID('dbo.sp_EvaluasiSemesterMahasiswa', 'SP') IS NOT NULL
    DROP PROCEDURE dbo.sp_EvaluasiSemesterMahasiswa;
GO

CREATE PROCEDURE dbo.sp_EvaluasiSemesterMahasiswa
    @NIM VARCHAR(15),
    @IDTahunAkademik INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @SemesterKe INT;
    SELECT @SemesterKe = k.SemesterKe
    FROM KRS k
    WHERE k.NIM = @NIM AND k.IDTahunAkademik = @IDTahunAkademik;

    IF @SemesterKe IS NULL
        SET @SemesterKe = (SELECT ISNULL(NomorUrut, 1) FROM TahunAkademik WHERE IDTahunAkademik = @IDTahunAkademik);

    DECLARE @SKSSemester INT = 0;
    DECLARE @TotalMutuSKS FLOAT = 0;
    DECLARE @MKTidakLulus INT = 0;

    SELECT
        @SKSSemester = ISNULL(SUM(mk.SKS), 0),
        @TotalMutuSKS = ISNULL(SUM(ISNULL(p.BobotMutu, 0) * mk.SKS), 0),
        @MKTidakLulus = ISNULL(SUM(CASE WHEN ISNULL(p.StatusKelulusan, 'Tidak Lulus') <> 'Lulus' THEN 1 ELSE 0 END), 0)
    FROM KRS k
    JOIN DetailKRS dk ON k.IDKRS = dk.IDKRS
    JOIN KelasKuliah kk ON dk.IDKelas = kk.IDKelas
    JOIN MataKuliah mk ON kk.KodeMK = mk.KodeMK
    LEFT JOIN Penilaian p ON p.IDDetailKRS = dk.IDDetailKRS
    WHERE k.NIM = @NIM AND k.IDTahunAkademik = @IDTahunAkademik;

    DECLARE @IPS DECIMAL(3,2) = CASE
        WHEN @SKSSemester > 0 THEN CAST(@TotalMutuSKS / @SKSSemester AS DECIMAL(3,2))
        ELSE 0.00
    END;

    DECLARE @SKSKumulatif INT = 0;
    SELECT @SKSKumulatif = ISNULL(SUM(mk.SKS), 0)
    FROM Penilaian p
    JOIN DetailKRS dk ON p.IDDetailKRS = dk.IDDetailKRS
    JOIN KRS k ON dk.IDKRS = k.IDKRS
    JOIN KelasKuliah kk ON dk.IDKelas = kk.IDKelas
    JOIN MataKuliah mk ON kk.KodeMK = mk.KodeMK
    WHERE k.NIM = @NIM AND k.SemesterKe <= @SemesterKe AND p.StatusKelulusan = 'Lulus';

    DECLARE @TotalMutuKum FLOAT = 0;
    DECLARE @TotalSKSDiambilKum INT = 0;
    SELECT
        @TotalMutuKum = ISNULL(SUM(ISNULL(p.BobotMutu, 0) * mk.SKS), 0),
        @TotalSKSDiambilKum = ISNULL(SUM(mk.SKS), 0)
    FROM KRS k
    JOIN DetailKRS dk ON k.IDKRS = dk.IDKRS
    JOIN KelasKuliah kk ON dk.IDKelas = kk.IDKelas
    JOIN MataKuliah mk ON kk.KodeMK = mk.KodeMK
    LEFT JOIN Penilaian p ON p.IDDetailKRS = dk.IDDetailKRS
    WHERE k.NIM = @NIM AND k.SemesterKe <= @SemesterKe;

    DECLARE @IPK DECIMAL(3,2) = CASE
        WHEN @TotalSKSDiambilKum > 0 THEN CAST(@TotalMutuKum / @TotalSKSDiambilKum AS DECIMAL(3,2))
        ELSE 0.00
    END;

    DECLARE @StatusEval VARCHAR(30) = CASE
        WHEN @IPK < 2.00 THEN 'Terancam DO'
        WHEN @IPK < 2.50 OR @MKTidakLulus >= 2 THEN 'Peringatan'
        ELSE 'Normal'
    END;

    IF EXISTS (SELECT 1 FROM EvaluasiSemester WHERE NIM = @NIM AND IDTahunAkademik = @IDTahunAkademik)
    BEGIN
        UPDATE EvaluasiSemester
        SET
            SemesterKe = @SemesterKe,
            SKSSemester = @SKSSemester,
            SKSKumulatif = @SKSKumulatif,
            IPS = @IPS,
            IPK = @IPK,
            JumlahMKTidakLulus = @MKTidakLulus,
            StatusEvaluasi = @StatusEval,
            TanggalEvaluasi = CAST(GETDATE() AS DATE)
        WHERE NIM = @NIM AND IDTahunAkademik = @IDTahunAkademik;
    END
    ELSE
    BEGIN
        INSERT INTO EvaluasiSemester (
            NIM, IDTahunAkademik, SemesterKe, SKSSemester, SKSKumulatif,
            IPS, IPK, JumlahMKTidakLulus, StatusEvaluasi, TanggalEvaluasi
        )
        VALUES (
            @NIM, @IDTahunAkademik, @SemesterKe, @SKSSemester, @SKSKumulatif,
            @IPS, @IPK, @MKTidakLulus, @StatusEval, CAST(GETDATE() AS DATE)
        );
    END
END;
GO

IF OBJECT_ID('dbo.sp_AmbilDatasetML_19Tabel', 'SP') IS NOT NULL
    DROP PROCEDURE dbo.sp_AmbilDatasetML_19Tabel;
GO

CREATE PROCEDURE dbo.sp_AmbilDatasetML_19Tabel
    @BatasSemesterPrediksi INT = 4
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', m.NIM), 2) AS MahasiswaHashID,
        es.SemesterKe AS TitikEvaluasiSemester,
        ps.KodeProgramStudi AS F1_ProgramStudi,
        m.Angkatan AS F2_Angkatan,
        DATEDIFF(YEAR, m.TanggalLahir, DATEFROMPARTS(m.Angkatan, 9, 1)) AS F3_UsiaMasuk,
        m.JenisKelamin AS F4_JenisKelamin,
        m.JalurMasuk AS F5_JalurMasuk,
        ISNULL(m.NilaiSeleksiMasuk, 75.00) AS F6_NilaiSeleksiMasuk,
        es.IPS AS F7_IPS,
        es.IPK AS F8_IPK,
        es.SKSKumulatif AS F9_SKSKumulatif,
        (
            SELECT ISNULL(SUM(e2.JumlahMKTidakLulus), 0)
            FROM EvaluasiSemester e2
            WHERE e2.NIM = m.NIM AND e2.SemesterKe <= @BatasSemesterPrediksi
        ) AS F10_JumlahMKTidakLulus,
        (
            SELECT ISNULL(AVG(p.NilaiAkhir), 0)
            FROM Penilaian p
            JOIN DetailKRS dk ON p.IDDetailKRS = dk.IDDetailKRS
            JOIN KRS k ON dk.IDKRS = k.IDKRS
            WHERE k.NIM = m.NIM AND k.SemesterKe <= @BatasSemesterPrediksi
        ) AS F11_RataRataNilaiAkhir,
        es.SKSSemester AS F12_BebanSKSSemester,
        (
            SELECT COUNT(*)
            FROM DetailKRS dk
            JOIN KRS k ON dk.IDKRS = k.IDKRS
            WHERE k.NIM = m.NIM AND k.SemesterKe <= @BatasSemesterPrediksi AND dk.StatusPengambilan = 'Mengulang'
        ) AS F13_JumlahMKMengulang,
        (
            SELECT ISNULL(AVG(p.PersentaseKehadiran), 0)
            FROM Penilaian p
            JOIN DetailKRS dk ON p.IDDetailKRS = dk.IDDetailKRS
            JOIN KRS k ON dk.IDKRS = k.IDKRS
            WHERE k.NIM = m.NIM AND k.SemesterKe <= @BatasSemesterPrediksi
        ) AS F14_RataRataKehadiran,
        (
            SELECT COUNT(*)
            FROM RiwayatStatusAkademik r
            WHERE r.NIM = m.NIM AND r.StatusAkademik = 'Cuti'
        ) AS F15_JumlahSemesterCuti,
        kur.TotalSKSLulus AS F16_TargetSKSLulus,
        CAST(kur.TotalSKSLulus AS DECIMAL(5,2)) / kur.MasaStudiNormal AS F17_RasioSKSWajibPerSemester,
        CASE
            WHEN m.StatusAkademik IN ('DO', 'Mengundurkan Diri') THEN 'DO'
            WHEN m.StatusAkademik = 'Lulus' AND (
                SELECT MAX(SemesterKe) FROM EvaluasiSemester e3 WHERE e3.NIM = m.NIM
            ) <= kur.MasaStudiNormal THEN 'Lulus Tepat Waktu'
            ELSE 'Lulus Terlambat'
        END AS Target_StatusKelulusan
    FROM Mahasiswa m
    JOIN ProgramStudi ps ON m.IDProgramStudi = ps.IDProgramStudi
    JOIN Kurikulum kur ON m.IDKurikulum = kur.IDKurikulum
    JOIN EvaluasiSemester es ON m.NIM = es.NIM AND es.SemesterKe = @BatasSemesterPrediksi
    WHERE m.StatusAkademik IN ('Lulus', 'DO', 'Mengundurkan Diri');
END;
GO
