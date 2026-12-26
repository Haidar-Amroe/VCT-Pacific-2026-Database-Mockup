-- 04_functions.sql
-- Isi    : 4 function unik
--            1. fn_hitung_kda        -> rasio (Kills + Assists) / Deaths pemain
--            2. fn_rata_rata_acs     -> rata-rata ACS pemain sepanjang turnamen
--            3. fn_winrate_tim       -> persentase kemenangan match atau map tim
--            4. fn_selisih_ronde_tim -> selisih ronde menang-kalah tim di Group Stage

USE vct_pacific_stage1_2026;

DROP FUNCTION IF EXISTS fn_hitung_kda;
DROP FUNCTION IF EXISTS fn_rata_rata_acs;
DROP FUNCTION IF EXISTS fn_winrate_tim;
DROP FUNCTION IF EXISTS fn_selisih_ronde_tim;

DELIMITER //

-- 1. fn_hitung_kda(p_id_pemain)
--    Mengalkulasi rasio (Kills + Assists) / Deaths seorang pemain dari
--    seluruh riwayat pertandingannya (semua baris statistik_pemain).
--    * Pemain belum punya statistik        -> NULL
--    * Total deaths = 0 (pembagi nol)      -> dikembalikan Kills + Assists
CREATE FUNCTION fn_hitung_kda(p_id_pemain INT)
RETURNS DECIMAL(6,2)
READS SQL DATA
BEGIN
    DECLARE v_kills   INT DEFAULT NULL;
    DECLARE v_deaths  INT DEFAULT NULL;
    DECLARE v_assists INT DEFAULT NULL;

    SELECT SUM(kills), SUM(deaths), SUM(assists)
      INTO v_kills, v_deaths, v_assists
      FROM statistik_pemain
     WHERE id_pemain = p_id_pemain;

    IF v_kills IS NULL THEN
        RETURN NULL;
    END IF;

    IF v_deaths = 0 THEN
        RETURN v_kills + v_assists;
    END IF;

    RETURN ROUND((v_kills + v_assists) / v_deaths, 2);
END //

-- 2. fn_rata_rata_acs(p_id_pemain)
--    Menghitung rata-rata Average Combat Score (ACS) seorang pemain
--    sepanjang turnamen (rata-rata ACS per map yang dimainkan).
--    * Pemain belum punya statistik -> NULL
CREATE FUNCTION fn_rata_rata_acs(p_id_pemain INT)
RETURNS DECIMAL(6,2)
READS SQL DATA
BEGIN
    DECLARE v_rata DECIMAL(6,2) DEFAULT NULL;

    SELECT ROUND(AVG(acs), 2)
      INTO v_rata
      FROM statistik_pemain
     WHERE id_pemain = p_id_pemain;

    RETURN v_rata;
END //

-- 3. fn_winrate_tim(p_id_tim, p_jenis)
--    Menghitung persentase kemenangan (0 - 100) dari sebuah tim.
--      p_jenis = 'MATCH' -> kemenangan pertandingan (seri Bo3/Bo5);
--                           match walkover yang dimenangkan ikut dihitung
--      p_jenis = 'MAP'   -> kemenangan map pada seluruh pertandingan tim
--    * Belum ada pertandingan/map yang selesai -> 0.00
--    * p_jenis selain MATCH / MAP              -> error (SQLSTATE 45000)
CREATE FUNCTION fn_winrate_tim(p_id_tim INT, p_jenis VARCHAR(20))
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_jenis  VARCHAR(5) DEFAULT UPPER(TRIM(p_jenis));
    DECLARE v_total  INT DEFAULT 0;
    DECLARE v_menang INT DEFAULT 0;

    IF v_jenis = 'MATCH' THEN
        SELECT COUNT(*), COALESCE(SUM(id_pemenang = p_id_tim), 0)
          INTO v_total, v_menang
          FROM pertandingan
         WHERE id_pemenang IS NOT NULL
           AND (id_tim_a = p_id_tim OR id_tim_b = p_id_tim);

    ELSEIF v_jenis = 'MAP' THEN
        SELECT COUNT(*), COALESCE(SUM(d.id_pemenang_map = p_id_tim), 0)
          INTO v_total, v_menang
          FROM detail_map d
          JOIN pertandingan p ON p.id_pertandingan = d.id_pertandingan
         WHERE p.id_tim_a = p_id_tim OR p.id_tim_b = p_id_tim;

    ELSE
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Parameter p_jenis harus MATCH atau MAP';
    END IF;

    IF v_total = 0 THEN
        RETURN 0.00;
    END IF;

    RETURN ROUND(v_menang * 100 / v_total, 2);
END //

-- 4. fn_selisih_ronde_tim(p_id_tim)
--    Menghitung total selisih ronde menang dan kalah milik suatu tim
--    pada fase Group Stage (round difference) untuk kebutuhan penentuan
--    peringkat klasemen. Nilai bisa negatif.
--    * Belum ada map Group Stage yang dimainkan -> 0
CREATE FUNCTION fn_selisih_ronde_tim(p_id_tim INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_selisih INT DEFAULT 0;

    SELECT COALESCE(SUM(
               CASE WHEN p.id_tim_a = p_id_tim
                    THEN d.skor_ronde_a - d.skor_ronde_b
                    ELSE d.skor_ronde_b - d.skor_ronde_a
               END), 0)
      INTO v_selisih
      FROM detail_map d
      JOIN pertandingan p ON p.id_pertandingan = d.id_pertandingan
     WHERE p.tahap_turnamen = 'Group Stage'
       AND (p.id_tim_a = p_id_tim OR p.id_tim_b = p_id_tim);

    RETURN v_selisih;
END //

DELIMITER ;

-- Contoh pemanggilan (jalankan setelah data dummy dimasukkan)
-- UJI COBA LENGKAP KEEMPAT FUNCTION (Jalankan setelah 02_dummy_data.sql)
-- =====================================================================

-- 1. Uji seluruh pemain (data normal + pemain cadangan bernilai NULL)
SELECT id_pemain, ign, status_pemain,
       fn_hitung_kda(id_pemain)    AS kda,
       fn_rata_rata_acs(id_pemain) AS rata_acs
  FROM pemain
 ORDER BY kda DESC;

-- 2. Uji spesifik pemain aktif (Jinggg) vs pemain cadangan (Hermes)
SELECT fn_hitung_kda(2)     AS kda_jinggg,
       fn_rata_rata_acs(2)  AS acs_jinggg,
       fn_hitung_kda(11)    AS kda_hermes_null,
       fn_rata_rata_acs(11) AS acs_hermes_null;

-- 3. Uji seluruh tim (winrate MATCH, winrate MAP, dan selisih ronde Group Stage)
SELECT id_tim, nama_tim, grup,
       fn_winrate_tim(id_tim, 'MATCH') AS winrate_match,
       fn_winrate_tim(id_tim, 'MAP')   AS winrate_map,
       fn_selisih_ronde_tim(id_tim)    AS selisih_ronde
  FROM tim
 ORDER BY grup ASC, selisih_ronde DESC;

-- 4. Uji toleransi huruf kecil pada fn_winrate_tim (harus tetap berhasil)
SELECT fn_winrate_tim(1, 'match') AS winrate_prx_lowercase;

-- 5. Uji validasi error pada fn_winrate_tim (hapus tanda '--' untuk menguji error SQLSTATE 45000)
-- SELECT fn_winrate_tim(1, 'ROUND') AS uji_error_jenis;