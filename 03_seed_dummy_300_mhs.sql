-- ============================================================================
-- 03_seed_dummy_300_mhs.sql
-- Generator data master + 300 mahasiswa realistis (3 kelas kelulusan)
-- ============================================================================
USE DB_SistemAkademik_19;
GO
SET NOCOUNT ON;

IF NOT EXISTS (SELECT 1 FROM ProgramStudi WHERE KodeProgramStudi = 'IF')
BEGIN
    INSERT INTO ProgramStudi (KodeProgramStudi, NamaProgramStudi, Jenjang, Fakultas)
    VALUES ('IF', 'Teknik Informatika', 'S1', 'Teknologi Informasi');
END

DECLARE @ProdiID INT = (SELECT TOP 1 IDProgramStudi FROM ProgramStudi WHERE KodeProgramStudi = 'IF');

IF NOT EXISTS (SELECT 1 FROM Kurikulum WHERE IDProgramStudi = @ProdiID)
BEGIN
    INSERT INTO Kurikulum (IDProgramStudi, NamaKurikulum, TahunBerlaku, TotalSKSLulus, MinIPKLulus, MasaStudiNormal, MaksMasaStudi, IsAktif)
    VALUES (@ProdiID, 'Kurikulum 2021 OBE', 2021, 144, 2.50, 8, 14, 1);
END

DECLARE @KurID INT = (SELECT TOP 1 IDKurikulum FROM Kurikulum WHERE IDProgramStudi = @ProdiID);

IF NOT EXISTS (SELECT 1 FROM Dosen WHERE NIDN = '0412088501')
BEGIN
    INSERT INTO Dosen (NIDN, NamaDosen, IDProgramStudi, StatusDosen)
    VALUES
    ('0412088501', 'Dr. Budi Santoso, M.Kom.', @ProdiID, 'Aktif'),
    ('0423098802', 'Siti Rahmawati, M.T.', @ProdiID, 'Aktif');
END

IF NOT EXISTS (SELECT 1 FROM MataKuliah WHERE KodeMK = 'IF101')
BEGIN
    INSERT INTO MataKuliah (KodeMK, NamaMK, SKS, JenisMK)
    VALUES
    ('IF101', 'Algoritma & Pemrograman', 4, 'Praktikum'),
    ('IF102', 'Basis Data Relasional', 4, 'Praktikum'),
    ('IF201', 'Struktur Data & Analisis Algoritma', 3, 'Teori');
END

IF NOT EXISTS (SELECT 1 FROM KurikulumDetail WHERE IDKurikulum = @KurID AND KodeMK = 'IF101')
BEGIN
    INSERT INTO KurikulumDetail (IDKurikulum, KodeMK, SemesterAnjuran, SifatMK, KodeMKPrasyarat)
    VALUES
    (@KurID, 'IF101', 1, 'Wajib', NULL),
    (@KurID, 'IF102', 2, 'Wajib', NULL),
    (@KurID, 'IF201', 3, 'Wajib', 'IF101');
END

IF NOT EXISTS (SELECT 1 FROM KomponenPenilaian WHERE NamaKomponen = 'Tugas')
BEGIN
    INSERT INTO KomponenPenilaian (NamaKomponen)
    VALUES ('Tugas'), ('UTS'), ('UAS');
END

DECLARE @Dosen1 INT = (SELECT TOP 1 IDDosen FROM Dosen WHERE NIDN = '0412088501');
DECLARE @Dosen2 INT = (SELECT TOP 1 IDDosen FROM Dosen WHERE NIDN = '0423098802');
DECLARE @Komp1 INT = (SELECT TOP 1 IDKomponen FROM KomponenPenilaian WHERE NamaKomponen = 'Tugas');
DECLARE @Komp2 INT = (SELECT TOP 1 IDKomponen FROM KomponenPenilaian WHERE NamaKomponen = 'UTS');
DECLARE @Komp3 INT = (SELECT TOP 1 IDKomponen FROM KomponenPenilaian WHERE NamaKomponen = 'UAS');

DECLARE @s INT = 1;
WHILE @s <= 10
BEGIN
    DECLARE @TA VARCHAR(9) = CAST(2019 + ((@s - 1) / 2) AS VARCHAR(4)) + '/' + CAST(2020 + ((@s - 1) / 2) AS VARCHAR(4));
    DECLARE @SemLabel VARCHAR(10) = CASE WHEN @s % 2 = 1 THEN 'Ganjil' ELSE 'Genap' END;
    DECLARE @IDTA INT = (SELECT IDTahunAkademik FROM TahunAkademik WHERE TahunAjaran = @TA AND Semester = @SemLabel);

    IF @IDTA IS NULL
    BEGIN
        INSERT INTO TahunAkademik (TahunAjaran, Semester, NomorUrut, TanggalMulai, TanggalSelesai, IsAktif)
        VALUES (
            @TA,
            @SemLabel,
            @s,
            DATEADD(MONTH, (@s - 1) * 6, '2019-09-01'),
            DATEADD(MONTH, (@s * 6) - 1, '2019-09-01'),
            CASE WHEN @s = 10 THEN 1 ELSE 0 END
        );
        SET @IDTA = SCOPE_IDENTITY();
    END

    DECLARE @KodeMKLoop VARCHAR(10) = CASE (@s % 3) WHEN 1 THEN 'IF101' WHEN 2 THEN 'IF102' ELSE 'IF201' END;
    DECLARE @IDKelas INT = (SELECT IDKelas FROM KelasKuliah WHERE KodeMK = @KodeMKLoop AND IDTahunAkademik = @IDTA AND NamaKelas = 'A');

    IF @IDKelas IS NULL
    BEGIN
        INSERT INTO KelasKuliah (KodeMK, IDTahunAkademik, NamaKelas, Kuota)
        VALUES (@KodeMKLoop, @IDTA, 'A', 500);
        SET @IDKelas = SCOPE_IDENTITY();
    END

    DECLARE @DosenLoop INT = CASE WHEN (@s % 2) = 1 THEN @Dosen1 ELSE @Dosen2 END;
    IF NOT EXISTS (SELECT 1 FROM DosenPengampu WHERE IDKelas = @IDKelas AND IDDosen = @DosenLoop)
    BEGIN
        INSERT INTO DosenPengampu (IDKelas, IDDosen, PeranDosen)
        VALUES (@IDKelas, @DosenLoop, 'Koordinator');
    END

    IF NOT EXISTS (SELECT 1 FROM KomponenKelas WHERE IDKelas = @IDKelas AND IDKomponen = @Komp1)
    BEGIN
        INSERT INTO KomponenKelas (IDKelas, IDKomponen, Bobot)
        VALUES (@IDKelas, @Komp1, 30.00), (@IDKelas, @Komp2, 30.00), (@IDKelas, @Komp3, 40.00);
    END

    SET @s = @s + 1;
END
GO

DECLARE @i INT = 1;
WHILE @i <= 300
BEGIN
    DECLARE @NIM VARCHAR(15) = '2572' + RIGHT('000' + CAST(@i AS VARCHAR(3)), 3);
    DECLARE @Rand INT = ABS(CHECKSUM(NEWID())) % 100;
    DECLARE @Noise1 FLOAT = ((ABS(CHECKSUM(NEWID())) % 200) - 100) / 10.0;
    DECLARE @Noise2 FLOAT = ((ABS(CHECKSUM(NEWID())) % 160) - 80) / 10.0;

    DECLARE @Profil INT;
    DECLARE @MaxSem INT;
    DECLARE @StatusAkhir VARCHAR(20);
    DECLARE @TglLulus DATE;
    DECLARE @BaseNilai DECIMAL(5,2);
    DECLARE @BaseHadir DECIMAL(5,2);

    IF @Rand < 35
    BEGIN
        SET @Profil = 1; SET @MaxSem = 8; SET @StatusAkhir = 'Lulus'; SET @TglLulus = '2023-07-20';
        SET @BaseNilai = 84.0 + @Noise1; SET @BaseHadir = 91.0 + @Noise2;
    END
    ELSE IF @Rand < 78
    BEGIN
        SET @Profil = 2; SET @MaxSem = 9 + (ABS(CHECKSUM(NEWID())) % 2); SET @StatusAkhir = 'Lulus'; SET @TglLulus = '2024-07-20';
        SET @BaseNilai = 68.0 + @Noise1; SET @BaseHadir = 79.0 + @Noise2;
    END
    ELSE
    BEGIN
        SET @Profil = 3; SET @MaxSem = 4 + (ABS(CHECKSUM(NEWID())) % 3); SET @StatusAkhir = 'DO'; SET @TglLulus = NULL;
        SET @BaseNilai = 46.0 + @Noise1; SET @BaseHadir = 63.0 + @Noise2;
    END

    SET @BaseNilai = CASE WHEN @BaseNilai > 98 THEN 98 WHEN @BaseNilai < 25 THEN 25 ELSE @BaseNilai END;
    SET @BaseHadir = CASE WHEN @BaseHadir > 100 THEN 100 WHEN @BaseHadir < 45 THEN 45 ELSE @BaseHadir END;

    DECLARE @ProdiIdMhs INT = (SELECT TOP 1 IDProgramStudi FROM ProgramStudi WHERE KodeProgramStudi = 'IF');
    DECLARE @KurIdMhs INT = (SELECT TOP 1 IDKurikulum FROM Kurikulum WHERE IDProgramStudi = @ProdiIdMhs);
    DECLARE @DosenWaliMhs INT = CASE WHEN (@i % 2) = 0
        THEN (SELECT TOP 1 IDDosen FROM Dosen WHERE NIDN = '0423098802')
        ELSE (SELECT TOP 1 IDDosen FROM Dosen WHERE NIDN = '0412088501')
    END;

    IF NOT EXISTS (SELECT 1 FROM Mahasiswa WHERE NIM = @NIM)
    BEGIN
        INSERT INTO Mahasiswa (
            NIM, NamaMahasiswa, IDProgramStudi, IDKurikulum, IDDosenWali, Angkatan,
            JenisKelamin, TanggalLahir, JalurMasuk, NilaiSeleksiMasuk, StatusAkademik, TanggalLulus
        )
        VALUES (
            @NIM, 'Mahasiswa ' + CAST(@i AS VARCHAR(3)), @ProdiIdMhs, @KurIdMhs, @DosenWaliMhs, 2019,
            CASE WHEN @i % 2 = 0 THEN 'P' ELSE 'L' END,
            DATEADD(DAY, -(ABS(CHECKSUM(NEWID())) % 1200), '2001-12-31'),
            CASE (ABS(CHECKSUM(NEWID())) % 4) WHEN 0 THEN 'Prestasi' WHEN 1 THEN 'Reguler' WHEN 2 THEN 'Beasiswa' ELSE 'Transfer' END,
            CAST(60.0 + (ABS(CHECKSUM(NEWID())) % 38) AS DECIMAL(5,2)),
            @StatusAkhir, @TglLulus
        );

        DECLARE @TA1 INT = (SELECT TOP 1 IDTahunAkademik FROM TahunAkademik WHERE NomorUrut = 1);
        INSERT INTO RiwayatStatusAkademik (NIM, IDTahunAkademik, StatusAkademik, TanggalPerubahan, Keterangan)
        VALUES (@NIM, @TA1, 'Aktif', '2019-09-01', 'Registrasi mahasiswa baru');

        IF @StatusAkhir IN ('Lulus', 'DO')
        BEGIN
            DECLARE @TAMax INT = (SELECT TOP 1 IDTahunAkademik FROM TahunAkademik WHERE NomorUrut = @MaxSem);
            INSERT INTO RiwayatStatusAkademik (NIM, IDTahunAkademik, StatusAkademik, TanggalPerubahan, Keterangan)
            VALUES (
                @NIM, @TAMax, @StatusAkhir,
                CASE WHEN @StatusAkhir = 'Lulus' THEN @TglLulus ELSE DATEADD(MONTH, @MaxSem * 6, '2019-09-01') END,
                CASE WHEN @StatusAkhir = 'Lulus' THEN 'Yudisium kelulusan program sarjana' ELSE 'Evaluasi batas studi & IPK tidak memenuhi syarat' END
            );
        END

        DECLARE @Sem INT = 1;
        DECLARE @CumSKS INT = 0;
        DECLARE @CumMutu FLOAT = 0;

        WHILE @Sem <= @MaxSem
        BEGIN
            DECLARE @TASem INT = (SELECT TOP 1 IDTahunAkademik FROM TahunAkademik WHERE NomorUrut = @Sem);
            DECLARE @KodeMKSim VARCHAR(10) = CASE (@Sem % 3) WHEN 1 THEN 'IF101' WHEN 2 THEN 'IF102' ELSE 'IF201' END;
            DECLARE @KelasSim INT = (SELECT TOP 1 IDKelas FROM KelasKuliah WHERE KodeMK = @KodeMKSim AND IDTahunAkademik = @TASem AND NamaKelas = 'A');

            INSERT INTO KRS (NIM, IDTahunAkademik, SemesterKe, TanggalPengisian, StatusKRS)
            VALUES (@NIM, @TASem, @Sem, DATEADD(MONTH, (@Sem - 1) * 6, '2019-08-25'), 'Disetujui');
            DECLARE @IDKRS INT = SCOPE_IDENTITY();

            INSERT INTO DetailKRS (IDKRS, IDKelas, StatusPengambilan)
            VALUES (
                @IDKRS, @KelasSim,
                CASE WHEN @Profil IN (2, 3) AND @Sem >= 3 AND (ABS(CHECKSUM(NEWID())) % 3 = 0) THEN 'Mengulang' ELSE 'Baru' END
            );
            DECLARE @IDDetailKRS INT = SCOPE_IDENTITY();

            DECLARE @SemHadir DECIMAL(5,2) = @BaseHadir + (((ABS(CHECKSUM(NEWID())) % 100) - 50) / 10.0);
            SET @SemHadir = CASE WHEN @SemHadir > 100 THEN 100 WHEN @SemHadir < 40 THEN 40 ELSE @SemHadir END;

            DECLARE @NA DECIMAL(5,2) = @BaseNilai + (((ABS(CHECKSUM(NEWID())) % 140) - 70) / 10.0);
            SET @NA = CASE WHEN @NA > 100 THEN 100 WHEN @NA < 20 THEN 20 ELSE @NA END;

            DECLARE @Huruf VARCHAR(2) = CASE
                WHEN @SemHadir < 75 OR @NA < 50 THEN 'E'
                WHEN @NA >= 80 THEN 'A'
                WHEN @NA >= 70 THEN 'B'
                WHEN @NA >= 60 THEN 'C'
                ELSE 'D'
            END;
            DECLARE @Mutu DECIMAL(3,2) = CASE @Huruf WHEN 'A' THEN 4.00 WHEN 'B' THEN 3.00 WHEN 'C' THEN 2.00 WHEN 'D' THEN 1.00 ELSE 0.00 END;
            DECLARE @LulusMK VARCHAR(15) = CASE WHEN @Huruf IN ('A', 'B', 'C') THEN 'Lulus' ELSE 'Tidak Lulus' END;

            INSERT INTO Penilaian (IDDetailKRS, NilaiAkhir, NilaiHuruf, BobotMutu, PersentaseKehadiran, StatusKelulusan)
            VALUES (@IDDetailKRS, @NA, @Huruf, @Mutu, @SemHadir, @LulusMK);
            DECLARE @IDPenilaian INT = SCOPE_IDENTITY();

            INSERT INTO DetailPenilaian (IDPenilaian, IDKomponenKelas, Nilai)
            SELECT @IDPenilaian, IDKomponenKelas, @NA
            FROM KomponenKelas WHERE IDKelas = @KelasSim;

            DECLARE @SKSSem INT = 20;
            DECLARE @SKSLulusSem INT = CASE WHEN @LulusMK = 'Lulus' THEN 20 ELSE 12 END;
            SET @CumSKS = @CumSKS + @SKSLulusSem;
            SET @CumMutu = @CumMutu + (@Mutu * @SKSSem);
            DECLARE @IPK_Now DECIMAL(3,2) = CAST(@CumMutu / (@Sem * @SKSSem) AS DECIMAL(3,2));

            INSERT INTO EvaluasiSemester (
                NIM, IDTahunAkademik, SemesterKe, SKSSemester, SKSKumulatif,
                IPS, IPK, JumlahMKTidakLulus, StatusEvaluasi, TanggalEvaluasi
            )
            VALUES (
                @NIM, @TASem, @Sem, @SKSSem, @CumSKS, @Mutu, @IPK_Now,
                CASE WHEN @LulusMK = 'Tidak Lulus' THEN 1 ELSE 0 END,
                CASE WHEN @IPK_Now < 2.00 THEN 'Terancam DO' WHEN @IPK_Now < 2.50 THEN 'Peringatan' ELSE 'Normal' END,
                DATEADD(MONTH, @Sem * 6, '2019-09-01')
            );

            SET @Sem = @Sem + 1;
        END
    END

    SET @i = @i + 1;
END
GO
