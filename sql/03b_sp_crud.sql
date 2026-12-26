-- ============================================================================
-- 03b_sp_crud.sql
-- Sistem Manajemen Turnamen Esports VCT Pacific Stage 1 2026
-- Isi : Stored Procedure dasar (Insert, Update, Delete) untuk 3 tabel transaksi
--       (pertandingan, detail_map, statistik_pemain)
-- ============================================================================

USE vct_pacific_stage1_2026;

/* ============================ TABLE PERTANDINGAN ============================ */

-- 1. SP INSERT PERTANDINGAN
DROP PROCEDURE IF EXISTS sp_insert_pertandingan;
DELIMITER $$
CREATE PROCEDURE sp_insert_pertandingan(
    IN p_id_tim_a           INT,
    IN p_id_tim_b           INT,
    IN p_jadwal_tanding     DATETIME,
    IN p_tahap_turnamen     VARCHAR(15),
    IN p_posisi_bracket     VARCHAR(40),
    IN p_format_seri        VARCHAR(3),
    IN p_skor_map_a         INT,
    IN p_skor_map_b         INT,
    IN p_id_pemenang        INT,
    IN p_next_match_win_id  INT,
    IN p_next_match_lose_id INT,
    IN p_status_match       VARCHAR(15)
)
BEGIN
    DECLARE v_skor_a INT DEFAULT COALESCE(p_skor_map_a, 0);
    DECLARE v_skor_b INT DEFAULT COALESCE(p_skor_map_b, 0);

    SET p_tahap_turnamen = TRIM(p_tahap_turnamen),
        p_posisi_bracket = NULLIF(TRIM(p_posisi_bracket), ''),
        p_format_seri    = TRIM(COALESCE(NULLIF(TRIM(p_format_seri), ''), 'Bo3')),
        p_status_match   = TRIM(COALESCE(NULLIF(TRIM(p_status_match), ''), 'Terjadwal'));

    -- Validasi jadwal tanding wajib diisi
    IF p_jadwal_tanding IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Jadwal tanding wajib diisi';
    END IF;

    -- Validasi tahap_turnamen (ck_match_tahap)
    IF p_tahap_turnamen IS NULL OR p_tahap_turnamen NOT IN ('Group Stage', 'Playoffs') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tahap turnamen hanya menerima Group Stage atau Playoffs';
    END IF;

    -- Validasi format_seri (ck_match_format)
    IF p_format_seri NOT IN ('Bo3', 'Bo5') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Format seri hanya menerima Bo3 atau Bo5';
    END IF;

    -- Validasi status_match (ck_match_status)
    IF p_status_match NOT IN ('Terjadwal', 'Berlangsung', 'Selesai', 'Walkover') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Status match harus Terjadwal, Berlangsung, Selesai, atau Walkover';
    END IF;

    -- Validasi aturan bracket Group Stage vs Playoffs (ck_match_bracket)
    IF p_tahap_turnamen = 'Group Stage' THEN
        IF p_posisi_bracket IS NOT NULL OR p_format_seri <> 'Bo3'
           OR p_id_tim_a IS NULL OR p_id_tim_b IS NULL THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Group Stage wajib tanpa posisi bracket, format Bo3, dan kedua tim terisi';
        END IF;
    ELSEIF p_tahap_turnamen = 'Playoffs' AND p_posisi_bracket IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan Playoffs wajib memiliki posisi bracket';
    END IF;

    -- Validasi tim A dan tim B tidak boleh sama (ck_match_tim)
    IF p_id_tim_a IS NOT NULL AND p_id_tim_b IS NOT NULL AND p_id_tim_a = p_id_tim_b THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim A dan Tim B tidak boleh tim yang sama';
    END IF;

    -- Pastikan keberadaan tim A dan tim B jika diisi
    IF p_id_tim_a IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tim WHERE id_tim = p_id_tim_a) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim A dengan id tersebut tidak ditemukan';
    END IF;

    IF p_id_tim_b IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tim WHERE id_tim = p_id_tim_b) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim B dengan id tersebut tidak ditemukan';
    END IF;

    -- Validasi skor map (ck_match_skor & ck_match_skor_bo)
    IF v_skor_a NOT BETWEEN 0 AND 3 OR v_skor_b NOT BETWEEN 0 AND 3 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Skor map harus berada pada rentang 0 sampai 3';
    END IF;

    IF p_format_seri = 'Bo3' AND (v_skor_a > 2 OR v_skor_b > 2) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Format Bo3 maksimal memiliki skor 2 map per tim';
    END IF;

    -- Validasi sinkronisasi status selesai dan pemenang (ck_match_selesai & ck_match_menang)
    IF p_status_match IN ('Selesai', 'Walkover') AND p_id_pemenang IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan berstatus Selesai atau Walkover wajib memiliki pemenang';
    END IF;

    IF p_status_match IN ('Terjadwal', 'Berlangsung') AND p_id_pemenang IS NOT NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan Terjadwal atau Berlangsung tidak boleh memiliki pemenang';
    END IF;

    IF p_id_pemenang IS NOT NULL AND (p_id_pemenang NOT IN (p_id_tim_a, p_id_tim_b)) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'ID pemenang harus salah satu dari Tim A atau Tim B';
    END IF;

    -- Validasi referensi bracket lanjutan jika diisi
    IF p_next_match_win_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM pertandingan WHERE id_pertandingan = p_next_match_win_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'ID next_match_win tidak ditemukan';
    END IF;

    IF p_next_match_lose_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM pertandingan WHERE id_pertandingan = p_next_match_lose_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'ID next_match_lose tidak ditemukan';
    END IF;

    INSERT INTO pertandingan (
        tahap_turnamen, posisi_bracket, format_seri, jadwal_tanding,
        id_tim_a, id_tim_b, skor_map_a, skor_map_b, id_pemenang,
        next_match_win_id, next_match_lose_id, status_match
    ) VALUES (
        p_tahap_turnamen, p_posisi_bracket, p_format_seri, p_jadwal_tanding,
        p_id_tim_a, p_id_tim_b, v_skor_a, v_skor_b, p_id_pemenang,
        p_next_match_win_id, p_next_match_lose_id, p_status_match
    );
END $$
DELIMITER ;

-- 2. SP UPDATE PERTANDINGAN
DROP PROCEDURE IF EXISTS sp_update_pertandingan;
DELIMITER $$
CREATE PROCEDURE sp_update_pertandingan(
    IN p_id_pertandingan      INT,
    IN p_id_tim_a           INT,
    IN p_id_tim_b           INT,
    IN p_jadwal_tanding     DATETIME,
    IN p_tahap_turnamen     VARCHAR(15),
    IN p_posisi_bracket     VARCHAR(40),
    IN p_format_seri        VARCHAR(3),
    IN p_skor_map_a         INT,
    IN p_skor_map_b         INT,
    IN p_id_pemenang        INT,
    IN p_next_match_win_id  INT,
    IN p_next_match_lose_id INT,
    IN p_status_match       VARCHAR(15)
)
BEGIN
    DECLARE v_tahap   VARCHAR(15);
    DECLARE v_format  VARCHAR(3);
    DECLARE v_jadwal  DATETIME;
    DECLARE v_skor_a  INT;
    DECLARE v_skor_b  INT;
    DECLARE v_status  VARCHAR(15);

    -- Ambil nilai lama sebagai fallback jika parameter opsional bernilai NULL
    SELECT tahap_turnamen, format_seri, jadwal_tanding, skor_map_a, skor_map_b, status_match
      INTO v_tahap, v_format, v_jadwal, v_skor_a, v_skor_b, v_status
      FROM pertandingan
     WHERE id_pertandingan = p_id_pertandingan;

    IF v_tahap IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan dengan id tersebut tidak ditemukan';
    END IF;

    SET v_tahap          = COALESCE(NULLIF(TRIM(p_tahap_turnamen), ''), v_tahap),
        p_posisi_bracket = NULLIF(TRIM(p_posisi_bracket), ''),
        v_format         = COALESCE(NULLIF(TRIM(p_format_seri), ''), v_format),
        v_jadwal         = COALESCE(p_jadwal_tanding, v_jadwal),
        v_skor_a         = COALESCE(p_skor_map_a, v_skor_a),
        v_skor_b         = COALESCE(p_skor_map_b, v_skor_b),
        v_status         = COALESCE(NULLIF(TRIM(p_status_match), ''), v_status);

    IF v_tahap NOT IN ('Group Stage', 'Playoffs') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tahap turnamen hanya menerima Group Stage atau Playoffs';
    END IF;

    IF v_format NOT IN ('Bo3', 'Bo5') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Format seri hanya menerima Bo3 atau Bo5';
    END IF;

    IF v_status NOT IN ('Terjadwal', 'Berlangsung', 'Selesai', 'Walkover') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Status match harus Terjadwal, Berlangsung, Selesai, atau Walkover';
    END IF;

    IF v_tahap = 'Group Stage' THEN
        IF p_posisi_bracket IS NOT NULL OR v_format <> 'Bo3'
           OR p_id_tim_a IS NULL OR p_id_tim_b IS NULL THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Group Stage wajib tanpa posisi bracket, format Bo3, dan kedua tim terisi';
        END IF;
    ELSEIF v_tahap = 'Playoffs' AND p_posisi_bracket IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan Playoffs wajib memiliki posisi bracket';
    END IF;

    IF p_id_tim_a IS NOT NULL AND p_id_tim_b IS NOT NULL AND p_id_tim_a = p_id_tim_b THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim A dan Tim B tidak boleh tim yang sama';
    END IF;

    IF p_id_tim_a IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tim WHERE id_tim = p_id_tim_a) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim A dengan id tersebut tidak ditemukan';
    END IF;

    IF p_id_tim_b IS NOT NULL AND NOT EXISTS (SELECT 1 FROM tim WHERE id_tim = p_id_tim_b) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim B dengan id tersebut tidak ditemukan';
    END IF;

    IF v_skor_a NOT BETWEEN 0 AND 3 OR v_skor_b NOT BETWEEN 0 AND 3 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Skor map harus berada pada rentang 0 sampai 3';
    END IF;

    IF v_format = 'Bo3' AND (v_skor_a > 2 OR v_skor_b > 2) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Format Bo3 maksimal memiliki skor 2 map per tim';
    END IF;

    IF v_status IN ('Selesai', 'Walkover') AND p_id_pemenang IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan berstatus Selesai atau Walkover wajib memiliki pemenang';
    END IF;

    IF v_status IN ('Terjadwal', 'Berlangsung') AND p_id_pemenang IS NOT NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan Terjadwal atau Berlangsung tidak boleh memiliki pemenang';
    END IF;

    IF p_id_pemenang IS NOT NULL AND (p_id_pemenang NOT IN (p_id_tim_a, p_id_tim_b)) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'ID pemenang harus salah satu dari Tim A atau Tim B';
    END IF;

    IF p_next_match_win_id = p_id_pertandingan OR p_next_match_lose_id = p_id_pertandingan THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan tidak boleh merujuk ke dirinya sendiri';
    END IF;

    IF p_next_match_win_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM pertandingan WHERE id_pertandingan = p_next_match_win_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'ID next_match_win tidak ditemukan';
    END IF;

    IF p_next_match_lose_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM pertandingan WHERE id_pertandingan = p_next_match_lose_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'ID next_match_lose tidak ditemukan';
    END IF;

    UPDATE pertandingan
    SET id_tim_a           = p_id_tim_a,
        id_tim_b           = p_id_tim_b,
        jadwal_tanding     = v_jadwal,
        tahap_turnamen     = v_tahap,
        posisi_bracket     = p_posisi_bracket,
        format_seri        = v_format,
        skor_map_a         = v_skor_a,
        skor_map_b         = v_skor_b,
        id_pemenang        = p_id_pemenang,
        next_match_win_id  = p_next_match_win_id,
        next_match_lose_id = p_next_match_lose_id,
        status_match       = v_status
    WHERE id_pertandingan = p_id_pertandingan;
END $$
DELIMITER ;

-- 3. SP DELETE PERTANDINGAN
DROP PROCEDURE IF EXISTS sp_delete_pertandingan;
DELIMITER $$
CREATE PROCEDURE sp_delete_pertandingan(
    IN p_id_pertandingan INT
)
BEGIN
    IF EXISTS (SELECT 1 FROM detail_map WHERE id_pertandingan = p_id_pertandingan) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan masih memiliki data detail map, hapus detail map terlebih dahulu';
    END IF;

    IF EXISTS (
        SELECT 1 FROM pertandingan
        WHERE next_match_win_id = p_id_pertandingan
           OR next_match_lose_id = p_id_pertandingan
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan ini masih dirujuk oleh pertandingan lain dalam bagan bracket';
    END IF;

    DELETE FROM pertandingan
    WHERE id_pertandingan = p_id_pertandingan;

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan dengan id tersebut tidak ditemukan';
    END IF;
END $$
DELIMITER ;


/* ============================= TABLE DETAIL_MAP ============================= */

-- 4. SP INSERT DETAIL_MAP
DROP PROCEDURE IF EXISTS sp_insert_detail_map;
DELIMITER $$
CREATE PROCEDURE sp_insert_detail_map(
    IN p_id_pertandingan INT,
    IN p_id_map          INT,
    IN p_urutan_map      INT,
    IN p_skor_ronde_a    INT,
    IN p_skor_ronde_b    INT,
    IN p_id_pemenang_map INT
)
BEGIN
    DECLARE v_id_tim_a     INT;
    DECLARE v_id_tim_b     INT;
    DECLARE v_skor_map_a   INT;
    DECLARE v_skor_map_b   INT;
    DECLARE v_status_match VARCHAR(15);
    DECLARE v_format_seri  VARCHAR(3);
    DECLARE v_status_pool  VARCHAR(10);
    DECLARE v_max_map      INT;
    DECLARE v_batas_menang INT;

    -- Ambil data pertandingan induk
    SELECT id_tim_a, id_tim_b, skor_map_a, skor_map_b, status_match, format_seri
      INTO v_id_tim_a, v_id_tim_b, v_skor_map_a, v_skor_map_b, v_status_match, v_format_seri
      FROM pertandingan
     WHERE id_pertandingan = p_id_pertandingan;

    IF v_status_match IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan dengan id tersebut tidak ditemukan';
    END IF;

    -- Tolak jika slot tim masih TBD (NULL)
    IF v_id_tim_a IS NULL OR v_id_tim_b IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tidak dapat menambah detail map karena slot tim pertandingan masih kosong (TBD)';
    END IF;

    -- Tolak jika pertandingan sudah Selesai atau Walkover
    IF v_status_match IN ('Selesai', 'Walkover') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tidak dapat menambah detail map karena pertandingan sudah Selesai atau Walkover';
    END IF;

    -- Tolak jika seri sudah memiliki pemenang secara skor map (2 di Bo3, 3 di Bo5)
    SET v_batas_menang = CASE WHEN v_format_seri = 'Bo5' THEN 3 ELSE 2 END;
    IF v_skor_map_a >= v_batas_menang OR v_skor_map_b >= v_batas_menang THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Seri pertandingan sudah mencapai batas kemenangan map';
    END IF;

    -- Validasi urutan_map sesuai format seri (uq_detail_urutan & ck_detail_urutan)
    SET v_max_map = CASE WHEN v_format_seri = 'Bo5' THEN 5 ELSE 3 END;
    IF p_urutan_map IS NULL OR p_urutan_map < 1 OR p_urutan_map > v_max_map THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Urutan map tidak valid untuk format seri pertandingan ini';
    END IF;

    IF EXISTS (
        SELECT 1 FROM detail_map
        WHERE id_pertandingan = p_id_pertandingan AND urutan_map = p_urutan_map
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Urutan map tersebut sudah tercatat pada pertandingan ini';
    END IF;

    -- Validasi keberadaan map, status pool, dan duplikasi map (uq_detail_map)
    SELECT status_pool INTO v_status_pool
      FROM map
     WHERE id_map = p_id_map;

    IF v_status_pool IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Map dengan id tersebut tidak ditemukan';
    END IF;

    IF v_status_pool <> 'Aktif' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Map berstatus Nonaktif dan tidak termasuk dalam map pool turnamen';
    END IF;

    IF EXISTS (
        SELECT 1 FROM detail_map
        WHERE id_pertandingan = p_id_pertandingan AND id_map = p_id_map
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Map yang sama tidak boleh dimainkan dua kali dalam satu seri';
    END IF;

    -- Validasi skor ronde tidak negatif dan tidak seri (ck_detail_ronde & ck_detail_tidak_seri)
    IF p_skor_ronde_a IS NULL OR p_skor_ronde_b IS NULL
       OR p_skor_ronde_a < 0 OR p_skor_ronde_b < 0
       OR p_skor_ronde_a = p_skor_ronde_b THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Skor ronde wajib diisi, tidak negatif, dan tidak boleh seri';
    END IF;

    -- Validasi pemenang map harus cocok dengan tim berskor ronde lebih tinggi
    IF p_id_pemenang_map IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'ID pemenang map wajib diisi';
    END IF;

    IF p_skor_ronde_a > p_skor_ronde_b AND p_id_pemenang_map <> v_id_tim_a THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Skor Ronde A lebih tinggi sehingga pemenang map harus Tim A';
    ELSEIF p_skor_ronde_b > p_skor_ronde_a AND p_id_pemenang_map <> v_id_tim_b THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Skor Ronde B lebih tinggi sehingga pemenang map harus Tim B';
    END IF;

    INSERT INTO detail_map (
        id_pertandingan, id_map, urutan_map,
        skor_ronde_a, skor_ronde_b, id_pemenang_map
    ) VALUES (
        p_id_pertandingan, p_id_map, p_urutan_map,
        p_skor_ronde_a, p_skor_ronde_b, p_id_pemenang_map
    );
END $$
DELIMITER ;

-- 5. SP UPDATE DETAIL_MAP
DROP PROCEDURE IF EXISTS sp_update_detail_map;
DELIMITER $$
CREATE PROCEDURE sp_update_detail_map(
    IN p_id_detail_map   INT,
    IN p_id_map          INT,
    IN p_urutan_map      INT,
    IN p_skor_ronde_a    INT,
    IN p_skor_ronde_b    INT,
    IN p_id_pemenang_map INT
)
BEGIN
    DECLARE v_id_pertandingan INT;
    DECLARE v_id_tim_a        INT;
    DECLARE v_id_tim_b        INT;
    DECLARE v_format_seri     VARCHAR(3);
    DECLARE v_id_map          INT;
    DECLARE v_urutan          INT;
    DECLARE v_ronde_a         INT;
    DECLARE v_ronde_b         INT;
    DECLARE v_pemenang_map    INT;
    DECLARE v_max_map         INT;

    -- Ambil data lama beserta info pertandingan
    SELECT dm.id_pertandingan, dm.id_map, dm.urutan_map,
           dm.skor_ronde_a, dm.skor_ronde_b, dm.id_pemenang_map,
           p.id_tim_a, p.id_tim_b, p.format_seri
      INTO v_id_pertandingan, v_id_map, v_urutan,
           v_ronde_a, v_ronde_b, v_pemenang_map,
           v_id_tim_a, v_id_tim_b, v_format_seri
      FROM detail_map dm
      JOIN pertandingan p ON dm.id_pertandingan = p.id_pertandingan
     WHERE dm.id_detail_map = p_id_detail_map;

    IF v_id_pertandingan IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Detail map dengan id tersebut tidak ditemukan';
    END IF;

    SET v_id_map       = COALESCE(p_id_map, v_id_map),
        v_urutan       = COALESCE(p_urutan_map, v_urutan),
        v_ronde_a      = COALESCE(p_skor_ronde_a, v_ronde_a),
        v_ronde_b      = COALESCE(p_skor_ronde_b, v_ronde_b),
        v_pemenang_map = COALESCE(p_id_pemenang_map, v_pemenang_map);

    IF NOT EXISTS (SELECT 1 FROM map WHERE id_map = v_id_map) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Map dengan id tersebut tidak ditemukan';
    END IF;

    IF EXISTS (
        SELECT 1 FROM detail_map
        WHERE id_pertandingan = v_id_pertandingan
          AND id_map = v_id_map
          AND id_detail_map <> p_id_detail_map
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Map tersebut sudah digunakan pada urutan lain dalam seri ini';
    END IF;

    SET v_max_map = CASE WHEN v_format_seri = 'Bo5' THEN 5 ELSE 3 END;
    IF v_urutan < 1 OR v_urutan > v_max_map THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Urutan map tidak valid sesuai format seri pertandingan';
    END IF;

    IF EXISTS (
        SELECT 1 FROM detail_map
        WHERE id_pertandingan = v_id_pertandingan
          AND urutan_map = v_urutan
          AND id_detail_map <> p_id_detail_map
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Urutan map tersebut sudah digunakan dalam seri ini';
    END IF;

    IF v_ronde_a < 0 OR v_ronde_b < 0 OR v_ronde_a = v_ronde_b THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Skor ronde tidak boleh negatif dan tidak boleh seri';
    END IF;

    IF v_ronde_a > v_ronde_b AND v_pemenang_map <> v_id_tim_a THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Skor Ronde A lebih tinggi sehingga pemenang map harus Tim A';
    ELSEIF v_ronde_b > v_ronde_a AND v_pemenang_map <> v_id_tim_b THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Skor Ronde B lebih tinggi sehingga pemenang map harus Tim B';
    END IF;

    UPDATE detail_map
    SET id_map          = v_id_map,
        urutan_map      = v_urutan,
        skor_ronde_a    = v_ronde_a,
        skor_ronde_b    = v_ronde_b,
        id_pemenang_map = v_pemenang_map
    WHERE id_detail_map = p_id_detail_map;
END $$
DELIMITER ;

-- 6. SP DELETE DETAIL_MAP
DROP PROCEDURE IF EXISTS sp_delete_detail_map;
DELIMITER $$
CREATE PROCEDURE sp_delete_detail_map(
    IN p_id_detail_map INT
)
BEGIN
    IF EXISTS (SELECT 1 FROM statistik_pemain WHERE id_detail_map = p_id_detail_map) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Detail map masih memiliki data statistik pemain, hapus data statistik terlebih dahulu';
    END IF;

    DELETE FROM detail_map
    WHERE id_detail_map = p_id_detail_map;

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Detail map dengan id tersebut tidak ditemukan';
    END IF;
END $$
DELIMITER ;


/* ========================== TABLE STATISTIK_PEMAIN ========================== */

-- 7. SP INSERT STATISTIK_PEMAIN
DROP PROCEDURE IF EXISTS sp_insert_statistik_pemain;
DELIMITER $$
CREATE PROCEDURE sp_insert_statistik_pemain(
    IN p_id_detail_map INT,
    IN p_id_pemain     INT,
    IN p_id_agent      INT,
    IN p_acs           INT,
    IN p_kills         INT,
    IN p_deaths        INT,
    IN p_assists       INT
)
BEGIN
    DECLARE v_kills   INT DEFAULT COALESCE(p_kills, 0);
    DECLARE v_deaths  INT DEFAULT COALESCE(p_deaths, 0);
    DECLARE v_assists INT DEFAULT COALESCE(p_assists, 0);

    IF NOT EXISTS (SELECT 1 FROM detail_map WHERE id_detail_map = p_id_detail_map) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Detail map dengan id tersebut tidak ditemukan';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pemain WHERE id_pemain = p_id_pemain) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pemain dengan id tersebut tidak ditemukan';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM agent WHERE id_agent = p_id_agent) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Agent dengan id tersebut tidak ditemukan';
    END IF;

    -- Pastikan pemain berasal dari salah satu tim yang bertanding pada map ini
    IF NOT EXISTS (
        SELECT 1
          FROM pemain pm
          JOIN detail_map dm ON dm.id_detail_map = p_id_detail_map
          JOIN pertandingan pt ON dm.id_pertandingan = pt.id_pertandingan
         WHERE pm.id_pemain = p_id_pemain
           AND (pm.id_tim = pt.id_tim_a OR pm.id_tim = pt.id_tim_b)
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pemain bukan anggota tim yang bertanding pada pertandingan ini';
    END IF;

    -- Validasi batas ACS (ck_statistik_acs) dan KDA (ck_statistik_kda)
    IF p_acs IS NULL OR p_acs NOT BETWEEN 0 AND 1000 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Nilai ACS wajib diisi dalam rentang 0 sampai 1000';
    END IF;

    IF v_kills < 0 OR v_deaths < 0 OR v_assists < 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Nilai Kills, Deaths, dan Assists tidak boleh negatif';
    END IF;

    INSERT INTO statistik_pemain (
        id_detail_map, id_pemain, id_agent,
        acs, kills, deaths, assists
    ) VALUES (
        p_id_detail_map, p_id_pemain, p_id_agent,
        p_acs, v_kills, v_deaths, v_assists
    );
END $$
DELIMITER ;

-- 8. SP UPDATE STATISTIK_PEMAIN
DROP PROCEDURE IF EXISTS sp_update_statistik_pemain;
DELIMITER $$
CREATE PROCEDURE sp_update_statistik_pemain(
    IN p_id_detail_map INT,
    IN p_id_pemain     INT,
    IN p_id_agent      INT,
    IN p_acs           INT,
    IN p_kills         INT,
    IN p_deaths        INT,
    IN p_assists       INT
)
BEGIN
    DECLARE v_id_agent INT;
    DECLARE v_acs      INT;
    DECLARE v_kills    INT;
    DECLARE v_deaths   INT;
    DECLARE v_assists  INT;

    SELECT id_agent, acs, kills, deaths, assists
      INTO v_id_agent, v_acs, v_kills, v_deaths, v_assists
      FROM statistik_pemain
     WHERE id_detail_map = p_id_detail_map AND id_pemain = p_id_pemain;

    IF v_id_agent IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Data statistik pemain pada map tersebut tidak ditemukan';
    END IF;

    SET v_id_agent = COALESCE(p_id_agent, v_id_agent),
        v_acs      = COALESCE(p_acs, v_acs),
        v_kills    = COALESCE(p_kills, v_kills),
        v_deaths   = COALESCE(p_deaths, v_deaths),
        v_assists  = COALESCE(p_assists, v_assists);

    IF NOT EXISTS (SELECT 1 FROM agent WHERE id_agent = v_id_agent) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Agent dengan id tersebut tidak ditemukan';
    END IF;

    IF v_acs NOT BETWEEN 0 AND 1000 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Nilai ACS harus berada pada rentang 0 sampai 1000';
    END IF;

    IF v_kills < 0 OR v_deaths < 0 OR v_assists < 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Nilai Kills, Deaths, dan Assists tidak boleh negatif';
    END IF;

    UPDATE statistik_pemain
    SET id_agent = v_id_agent,
        acs      = v_acs,
        kills    = v_kills,
        deaths   = v_deaths,
        assists  = v_assists
    WHERE id_detail_map = p_id_detail_map AND id_pemain = p_id_pemain;
END $$
DELIMITER ;

-- 9. SP DELETE STATISTIK_PEMAIN
DROP PROCEDURE IF EXISTS sp_delete_statistik_pemain;
DELIMITER $$
CREATE PROCEDURE sp_delete_statistik_pemain(
    IN p_id_detail_map INT,
    IN p_id_pemain     INT
)
BEGIN
    DELETE FROM statistik_pemain
    WHERE id_detail_map = p_id_detail_map AND id_pemain = p_id_pemain;

    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Data statistik pemain pada map tersebut tidak ditemukan';
    END IF;
END $$
DELIMITER ;