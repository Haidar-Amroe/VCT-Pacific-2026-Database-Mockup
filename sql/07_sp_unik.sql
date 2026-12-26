-- ============================================================================
-- Daftar Stored Procedure:
--   1. sp_finalisasi_match     : Validasi syarat menang, set pemenang, transisi status
--                                'Selesai', dan propagasi bracket Playoffs tanpa penimpaan slot.
--   2. sp_seeding_playoffs     : Penempatan otomatis tim peringkat 1-4 grup dari view
--                                klasemen ke bagan Double Elimination Playoffs (Match 13-18).
--   3. sp_diskualifikasi_tim   : Penegakan disiplin tim secara atomik tanpa nested SP,
--                                pemberian Walkover otomatis, dan eliminasi langsung dari Lower Bracket.
--   4. sp_rekap_statistik_tim  : Rekapitulasi performa kolektif tim tanpa perkalian silang (Cartesian).
-- ============================================================================

USE vct_pacific_stage1_2026;

DROP PROCEDURE IF EXISTS sp_finalisasi_match;
DROP PROCEDURE IF EXISTS sp_seeding_playoffs;
DROP PROCEDURE IF EXISTS sp_diskualifikasi_tim;
DROP PROCEDURE IF EXISTS sp_rekap_statistik_tim;

DELIMITER $$

-- ============================================================================
-- 1. SP: sp_finalisasi_match
-- ============================================================================
CREATE PROCEDURE sp_finalisasi_match(
    IN p_id_pertandingan INT
)
BEGIN
    DECLARE v_id_tim_a         INT;
    DECLARE v_id_tim_b         INT;
    DECLARE v_skor_a           INT;
    DECLARE v_skor_b           INT;
    DECLARE v_format           VARCHAR(3);
    DECLARE v_status           VARCHAR(15);
    DECLARE v_tahap            VARCHAR(15);
    DECLARE v_win_match_id     INT;
    DECLARE v_lose_match_id    INT;
    DECLARE v_id_pemenang      INT;
    DECLARE v_id_kalah         INT;
    DECLARE v_target_win_a     INT;
    DECLARE v_target_win_b     INT;
    DECLARE v_target_lose_a    INT;
    DECLARE v_target_lose_b    INT;
    DECLARE v_hitung_a         INT;
    DECLARE v_hitung_b         INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT id_tim_a, id_tim_b, skor_map_a, skor_map_b, format_seri,
           status_match, tahap_turnamen, next_match_win_id, next_match_lose_id
      INTO v_id_tim_a, v_id_tim_b, v_skor_a, v_skor_b, v_format,
           v_status, v_tahap, v_win_match_id, v_lose_match_id
      FROM pertandingan
     WHERE id_pertandingan = p_id_pertandingan
       FOR UPDATE;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan dengan id tersebut tidak ditemukan';
    END IF;

    IF v_id_tim_a IS NULL OR v_id_tim_b IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan belum dapat difinalisasi karena slot tim masih TBD';
    END IF;

    IF v_status IN ('Selesai', 'Walkover') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pertandingan ini sudah berstatus Selesai atau Walkover';
    END IF;

    -- Validasi ulang skor dengan data riil detail_map jika ada
    SELECT COUNT(CASE WHEN id_pemenang_map = v_id_tim_a THEN 1 END),
           COUNT(CASE WHEN id_pemenang_map = v_id_tim_b THEN 1 END)
      INTO v_hitung_a, v_hitung_b
      FROM detail_map
     WHERE id_pertandingan = p_id_pertandingan;

    IF (v_hitung_a + v_hitung_b) > 0 THEN
        SET v_skor_a = v_hitung_a;
        SET v_skor_b = v_hitung_b;
    END IF;

    -- Penentuan pemenang berdasarkan format Bo3 atau Bo5
    IF v_format = 'Bo3' THEN
        IF v_skor_a = 2 AND v_skor_b < 2 THEN
            SET v_id_pemenang = v_id_tim_a;
            SET v_id_kalah    = v_id_tim_b;
        ELSEIF v_skor_b = 2 AND v_skor_a < 2 THEN
            SET v_id_pemenang = v_id_tim_b;
            SET v_id_kalah    = v_id_tim_a;
        ELSE
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Format Bo3 belum selesai (salah satu tim wajib memiliki tepat 2 kemenangan map)';
        END IF;
    ELSEIF v_format = 'Bo5' THEN
        IF v_skor_a = 3 AND v_skor_b < 3 THEN
            SET v_id_pemenang = v_id_tim_a;
            SET v_id_kalah    = v_id_tim_b;
        ELSEIF v_skor_b = 3 AND v_skor_a < 3 THEN
            SET v_id_pemenang = v_id_tim_b;
            SET v_id_kalah    = v_id_tim_a;
        ELSE
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Format Bo5 belum selesai (salah satu tim wajib memiliki tepat 3 kemenangan map)';
        END IF;
    END IF;

    -- Update pertandingan menjadi Selesai
    UPDATE pertandingan
       SET skor_map_a   = v_skor_a,
           skor_map_b   = v_skor_b,
           status_match = 'Selesai',
           id_pemenang  = v_id_pemenang
     WHERE id_pertandingan = p_id_pertandingan;

    -- Propagasi tim pemenang ke next_match_win_id (Pengecekan slot ketat anti-penimpaan)
    IF v_win_match_id IS NOT NULL THEN
        IF NOT EXISTS (SELECT 1 FROM pertandingan WHERE id_pertandingan = v_win_match_id) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Pertandingan lanjutan pemenang (next_match_win) tidak ditemukan dalam basis data';
        END IF;

        SELECT id_tim_a, id_tim_b 
          INTO v_target_win_a, v_target_win_b
          FROM pertandingan 
         WHERE id_pertandingan = v_win_match_id 
           FOR UPDATE;

        IF v_target_win_a IS NULL THEN
            UPDATE pertandingan SET id_tim_a = v_id_pemenang WHERE id_pertandingan = v_win_match_id;
        ELSEIF v_target_win_b IS NULL THEN
            IF v_target_win_a = v_id_pemenang THEN
                SIGNAL SQLSTATE '45000'
                    SET MESSAGE_TEXT = 'Anomali bracket: Tim pemenang sudah terdaftar pada Tim A pertandingan lanjutan';
            END IF;
            UPDATE pertandingan SET id_tim_b = v_id_pemenang WHERE id_pertandingan = v_win_match_id;
        ELSE
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Gagal memajukan pemenang: Slot kedua tim pada pertandingan lanjutan sudah penuh';
        END IF;
    END IF;

    -- Propagasi tim kalah ke next_match_lose_id (Lower Bracket)
    IF v_lose_match_id IS NOT NULL THEN
        IF NOT EXISTS (SELECT 1 FROM pertandingan WHERE id_pertandingan = v_lose_match_id) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Pertandingan lanjutan tim kalah (next_match_lose) tidak ditemukan dalam basis data';
        END IF;

        SELECT id_tim_a, id_tim_b 
          INTO v_target_lose_a, v_target_lose_b 
          FROM pertandingan 
         WHERE id_pertandingan = v_lose_match_id 
           FOR UPDATE;

        IF v_target_lose_a IS NULL THEN
            UPDATE pertandingan SET id_tim_a = v_id_kalah WHERE id_pertandingan = v_lose_match_id;
        ELSEIF v_target_lose_b IS NULL THEN
            IF v_target_lose_a = v_id_kalah THEN
                SIGNAL SQLSTATE '45000'
                    SET MESSAGE_TEXT = 'Anomali bracket: Tim yang kalah sudah terdaftar pada Tim A pertandingan Lower Bracket';
            END IF;
            UPDATE pertandingan SET id_tim_b = v_id_kalah WHERE id_pertandingan = v_lose_match_id;
        ELSE
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Gagal memindahkan tim kalah: Slot kedua tim pada Lower Bracket sudah penuh';
        END IF;
    END IF;

    COMMIT;
END $$


-- ============================================================================
-- 2. SP: sp_seeding_playoffs
-- ============================================================================
CREATE PROCEDURE sp_seeding_playoffs()
BEGIN
    DECLARE v_a1, v_a2, v_a3, v_a4 INT;
    DECLARE v_o1, v_o2, v_o3, v_o4 INT;
    DECLARE v_belum_selesai INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- 1. Pastikan seluruh pertandingan Group Stage telah selesai
    SELECT COUNT(*) INTO v_belum_selesai
      FROM pertandingan
     WHERE tahap_turnamen = 'Group Stage'
       AND status_match NOT IN ('Selesai', 'Walkover');

    IF v_belum_selesai > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Seeding gagal: Masih ada pertandingan Group Stage yang belum selesai';
    END IF;

    -- 2. Ambil 4 tim teratas Group Alpha dari view vw_klasemen_grup
    SELECT id_tim INTO v_a1 FROM vw_klasemen_grup WHERE grup = 'Alpha' AND peringkat = 1;
    SELECT id_tim INTO v_a2 FROM vw_klasemen_grup WHERE grup = 'Alpha' AND peringkat = 2;
    SELECT id_tim INTO v_a3 FROM vw_klasemen_grup WHERE grup = 'Alpha' AND peringkat = 3;
    SELECT id_tim INTO v_a4 FROM vw_klasemen_grup WHERE grup = 'Alpha' AND peringkat = 4;

    -- 3. Ambil 4 tim teratas Group Omega dari view vw_klasemen_grup
    SELECT id_tim INTO v_o1 FROM vw_klasemen_grup WHERE grup = 'Omega' AND peringkat = 1;
    SELECT id_tim INTO v_o2 FROM vw_klasemen_grup WHERE grup = 'Omega' AND peringkat = 2;
    SELECT id_tim INTO v_o3 FROM vw_klasemen_grup WHERE grup = 'Omega' AND peringkat = 3;
    SELECT id_tim INTO v_o4 FROM vw_klasemen_grup WHERE grup = 'Omega' AND peringkat = 4;

    IF v_a1 IS NULL OR v_a2 IS NULL OR v_a3 IS NULL OR v_a4 IS NULL OR
       v_o1 IS NULL OR v_o2 IS NULL OR v_o3 IS NULL OR v_o4 IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Seeding gagal: Data klasemen peringkat 1-4 grup belum lengkap';
    END IF;

    -- 4. Distribusikan ke bagan awal Playoffs (Match 13-18 sesuai skema 02_dummy_data.sql)
    -- Match 13: UB Quarterfinal 1 (Alpha 2 vs Omega 3)
    UPDATE pertandingan SET id_tim_a = v_a2, id_tim_b = v_o3 WHERE id_pertandingan = 13;

    -- Match 14: UB Quarterfinal 2 (Omega 2 vs Alpha 3)
    UPDATE pertandingan SET id_tim_a = v_o2, id_tim_b = v_a3 WHERE id_pertandingan = 14;

    -- Match 15: UB Semifinal 1 (Alpha 1 menunggu pemenang UBQF1)
    UPDATE pertandingan SET id_tim_a = v_a1 WHERE id_pertandingan = 15;

    -- Match 16: UB Semifinal 2 (Omega 1 menunggu pemenang UBQF2)
    UPDATE pertandingan SET id_tim_a = v_o1 WHERE id_pertandingan = 16;

    -- Match 17: LB Round 1 - Match 1 (Alpha 4 menunggu tim kalah UBQF1)
    UPDATE pertandingan SET id_tim_b = v_a4 WHERE id_pertandingan = 17;

    -- Match 18: LB Round 1 - Match 2 (Omega 4 menunggu tim kalah UBQF2)
    UPDATE pertandingan SET id_tim_b = v_o4 WHERE id_pertandingan = 18;

    COMMIT;
END $$


-- ============================================================================
-- 3. SP: sp_diskualifikasi_tim
-- ============================================================================
CREATE PROCEDURE sp_diskualifikasi_tim(
    IN p_id_tim INT
)
BEGIN
    DECLARE v_id_match       INT;
    DECLARE v_id_tim_a       INT;
    DECLARE v_id_tim_b       INT;
    DECLARE v_format         VARCHAR(3);
    DECLARE v_status         VARCHAR(15);
    DECLARE v_win_match_id   INT;
    DECLARE v_target_win_a   INT;
    DECLARE v_target_win_b   INT;
    DECLARE v_lawan          INT;
    DECLARE v_skor_menang    INT;
    DECLARE v_selesai        INT DEFAULT 0;

    -- Kursor mengambil seluruh match aktif beserta target bagan kemenangannya
    DECLARE cur_match CURSOR FOR
        SELECT id_pertandingan, id_tim_a, id_tim_b, format_seri, status_match, next_match_win_id
          FROM pertandingan
         WHERE (id_tim_a = p_id_tim OR id_tim_b = p_id_tim)
           AND status_match IN ('Terjadwal', 'Berlangsung');

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_selesai = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM tim WHERE id_tim = p_id_tim) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim dengan id tersebut tidak ditemukan';
    END IF;

    -- 1. Ubah status tim menjadi Diskualifikasi
    UPDATE tim
       SET status_tim = 'Diskualifikasi'
     WHERE id_tim = p_id_tim;

    -- 2. Proses Walkover langsung di dalam transaksi ini tanpa memanggil sp_finalisasi_match
    OPEN cur_match;
    baca_loop: LOOP
        FETCH cur_match INTO v_id_match, v_id_tim_a, v_id_tim_b, v_format, v_status, v_win_match_id;
        IF v_selesai = 1 THEN
            LEAVE baca_loop;
        END IF;

        SET v_lawan = CASE WHEN v_id_tim_a = p_id_tim THEN v_id_tim_b ELSE v_id_tim_a END;
        SET v_skor_menang = CASE WHEN v_format = 'Bo5' THEN 3 ELSE 2 END;

        IF v_lawan IS NOT NULL THEN
            IF v_id_tim_a = p_id_tim THEN
                UPDATE pertandingan
                   SET skor_map_a   = 0,
                       skor_map_b   = v_skor_menang,
                       status_match = 'Walkover',
                       id_pemenang  = v_lawan
                 WHERE id_pertandingan = v_id_match;
            ELSE
                UPDATE pertandingan
                   SET skor_map_a   = v_skor_menang,
                       skor_map_b   = 0,
                       status_match = 'Walkover',
                       id_pemenang  = v_lawan
                 WHERE id_pertandingan = v_id_match;
            END IF;

            -- Propagasi HANYA lawan yang menang WO ke Upper/lanjutan bracket
            -- (Catatan: Tim diskualifikasi langsung gugur dan TIDAK dimasukkan ke Lower Bracket)
            IF v_win_match_id IS NOT NULL THEN
                SELECT id_tim_a, id_tim_b
                  INTO v_target_win_a, v_target_win_b
                  FROM pertandingan
                 WHERE id_pertandingan = v_win_match_id
                   FOR UPDATE;

                IF v_target_win_a IS NULL THEN
                    UPDATE pertandingan SET id_tim_a = v_lawan WHERE id_pertandingan = v_win_match_id;
                ELSEIF v_target_win_b IS NULL THEN
                    IF v_target_win_a = v_lawan THEN
                        SIGNAL SQLSTATE '45000'
                            SET MESSAGE_TEXT = 'Anomali bracket: Tim pemenang sudah terdaftar pada Tim A pertandingan lanjutan';
                    END IF;
                    UPDATE pertandingan SET id_tim_b = v_lawan WHERE id_pertandingan = v_win_match_id;
                ELSE
                    SIGNAL SQLSTATE '45000'
                        SET MESSAGE_TEXT = 'Gagal memajukan pemenang WO: Slot kedua tim pada pertandingan lanjutan sudah penuh';
                END IF;
            END IF;
        END IF;
    END LOOP;
    CLOSE cur_match;

    COMMIT;
END $$


-- ============================================================================
-- 4. SP: sp_rekap_statistik_tim
-- ============================================================================
CREATE PROCEDURE sp_rekap_statistik_tim(
    IN p_id_tim INT
)
BEGIN
    DECLARE v_nama_tim        VARCHAR(100);
    DECLARE v_tag_tim         VARCHAR(10);
    DECLARE v_grup            VARCHAR(10);
    DECLARE v_status_tim      VARCHAR(20);
    DECLARE v_total_match     INT DEFAULT 0;
    DECLARE v_match_menang    INT DEFAULT 0;
    DECLARE v_match_kalah     INT DEFAULT 0;
    DECLARE v_total_kills     INT DEFAULT 0;
    DECLARE v_total_deaths    INT DEFAULT 0;
    DECLARE v_total_assists   INT DEFAULT 0;
    DECLARE v_kd_ratio        DECIMAL(6,2);
    DECLARE v_winrate_match   DECIMAL(5,2);
    DECLARE v_winrate_map     DECIMAL(5,2);
    DECLARE v_map_top         VARCHAR(30);
    DECLARE v_mvp_ign         VARCHAR(50);
    DECLARE v_mvp_acs         DECIMAL(6,2);

    IF NOT EXISTS (SELECT 1 FROM tim WHERE id_tim = p_id_tim) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim dengan id tersebut tidak ditemukan';
    END IF;

    SELECT nama_tim, tag_tim, grup, status_tim 
      INTO v_nama_tim, v_tag_tim, v_grup, v_status_tim 
      FROM tim 
     WHERE id_tim = p_id_tim;

    -- 1. Rekapitulasi Match (Terisolasi dari baris statistik pemain agar bebas perkalian silang)
    SELECT 
        COUNT(*),
        COALESCE(SUM(CASE WHEN id_pemenang = p_id_tim THEN 1 ELSE 0 END), 0),
        COALESCE(SUM(CASE WHEN id_pemenang IS NOT NULL AND id_pemenang <> p_id_tim THEN 1 ELSE 0 END), 0)
    INTO v_total_match, v_match_menang, v_match_kalah
    FROM pertandingan
    WHERE (id_tim_a = p_id_tim OR id_tim_b = p_id_tim)
      AND status_match IN ('Selesai', 'Walkover');

    -- 2. Rekapitulasi KDA Pemain Tim (Terisolasi langsung dari tabel pemain & statistik_pemain)
    SELECT 
        COALESCE(SUM(sp.kills), 0),
        COALESCE(SUM(sp.deaths), 0),
        COALESCE(SUM(sp.assists), 0)
    INTO v_total_kills, v_total_deaths, v_total_assists
    FROM pemain pm
    JOIN statistik_pemain sp ON sp.id_pemain = pm.id_pemain
    WHERE pm.id_tim = p_id_tim;

    -- 3. Hitung K/D Ratio Tim
    IF v_total_deaths = 0 THEN
        SET v_kd_ratio = v_total_kills;
    ELSE
        SET v_kd_ratio = ROUND(v_total_kills / v_total_deaths, 2);
    END IF;

    -- 4. Panggil Function Resmi Winrate
    SET v_winrate_match = fn_winrate_tim(p_id_tim, 'MATCH');
    SET v_winrate_map   = fn_winrate_tim(p_id_tim, 'MAP');

    -- 5. Map terbaik tim (paling banyak dimenangkan)
    SELECT m.nama_map INTO v_map_top
      FROM detail_map dm
      JOIN map m ON m.id_map = dm.id_map
     WHERE dm.id_pemenang_map = p_id_tim
     GROUP BY m.id_map, m.nama_map
     ORDER BY COUNT(*) DESC
     LIMIT 1;

    -- 6. Pemain terbaik (MVP) berdasarkan rata-rata ACS tertinggi
    SELECT pm.ign, ROUND(AVG(sp.acs), 2)
      INTO v_mvp_ign, v_mvp_acs
      FROM statistik_pemain sp
      JOIN pemain pm ON pm.id_pemain = sp.id_pemain
     WHERE pm.id_tim = p_id_tim
     GROUP BY pm.id_pemain, pm.ign
     ORDER BY AVG(sp.acs) DESC
     LIMIT 1;

    -- 7. Output ringkasan dalam satu baris akurat
    SELECT
        p_id_tim                                AS id_tim,
        v_nama_tim                              AS nama_tim,
        v_tag_tim                               AS tag_tim,
        v_grup                                  AS grup,
        v_status_tim                            AS status_tim,
        v_total_match                           AS total_pertandingan,
        v_match_menang                          AS match_menang,
        v_match_kalah                           AS match_kalah,
        v_winrate_match                         AS winrate_match_persen,
        v_winrate_map                           AS winrate_map_persen,
        v_total_kills                           AS total_kills_tim,
        v_total_deaths                          AS total_deaths_tim,
        v_total_assists                         AS total_assists_tim,
        v_kd_ratio                              AS kd_ratio_tim,
        COALESCE(v_map_top, 'Belum Ada')        AS map_terbaik,
        COALESCE(v_mvp_ign, 'Belum Ada')        AS pemain_mvp,
        v_mvp_acs                               AS acs_tertinggi_pemain;
END $$

DELIMITER ;
