-- 06_triggers.sql
-- Sistem Manajemen Turnamen Esports VCT Pacific Stage 1 2026
-- Isi:
/* 	1. trg_cek_duplikat_agent:
	   Mencegah penggunaan Agent yang sama oleh rekan satu tim pada map yang sama.
	2. trg_batas_pemain_map: 
	   Membatasi maksimal 5 pemain dari satu tim yang dapat memiliki catatan statistik pada satu map.
	3. trg_batas_roster_inti: 
       Membatasi jumlah pemain berstatus Inti maksimal 5 orang dalam satu tim.
	4. trg_update_skor_map_match:
       Memperbarui skor kemenangan map pada pertandingan secara otomatis berdasarkan tim pemenang.
*/

USE vct_pacific_stage1_2026;

DROP TRIGGER IF EXISTS trg_cek_duplikat_agent;
DROP TRIGGER IF EXISTS trg_batas_pemain_map;
DROP TRIGGER IF EXISTS trg_batas_roster_inti;
DROP TRIGGER IF EXISTS trg_update_skor_map_match;

DELIMITER $$

-- 1. TRIGGER CEK DUPLIKAT AGENT
CREATE TRIGGER trg_cek_duplikat_agent
BEFORE INSERT ON statistik_pemain
FOR EACH ROW
BEGIN
    DECLARE v_jumlah INT DEFAULT 0;

    SELECT COUNT(*)
    INTO v_jumlah
    FROM statistik_pemain AS sp
    JOIN pemain AS pemain_lama
        ON sp.id_pemain = pemain_lama.id_pemain
    JOIN pemain AS pemain_baru
        ON pemain_baru.id_pemain = NEW.id_pemain
    WHERE sp.id_detail_map = NEW.id_detail_map
      AND sp.id_agent = NEW.id_agent
      AND pemain_lama.id_tim = pemain_baru.id_tim
      AND sp.id_pemain <> NEW.id_pemain;

    IF v_jumlah > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Agent sudah digunakan oleh rekan satu tim pada map ini.';
    END IF;
END$$

-- 2. TRIGGER BATAS PEMAIN PER MAP
CREATE TRIGGER trg_batas_pemain_map
BEFORE INSERT ON statistik_pemain
FOR EACH ROW
BEGIN
    DECLARE v_jumlah INT DEFAULT 0;

    SELECT COUNT(DISTINCT sp.id_pemain)
    INTO v_jumlah
    FROM statistik_pemain AS sp
    JOIN pemain AS pemain_lama
        ON sp.id_pemain = pemain_lama.id_pemain
    JOIN pemain AS pemain_baru
        ON pemain_baru.id_pemain = NEW.id_pemain
    WHERE sp.id_detail_map = NEW.id_detail_map
      AND pemain_lama.id_tim = pemain_baru.id_tim;

    IF v_jumlah >= 5 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Maksimal 5 pemain dari satu tim dapat dicatat pada satu map.';
    END IF;
END$$

-- 3. TRIGGER BATAS ROSTER INTI
CREATE TRIGGER trg_batas_roster_inti
BEFORE INSERT ON pemain
FOR EACH ROW
BEGIN
    DECLARE v_jumlah INT DEFAULT 0;

    IF NEW.status_pemain = 'Inti' THEN
        SELECT COUNT(*)
        INTO v_jumlah
        FROM pemain
        WHERE id_tim = NEW.id_tim
          AND status_pemain = 'Inti';

        IF v_jumlah >= 5 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Tim sudah memiliki 5 pemain inti.';
        END IF;
    END IF;
END$$

-- 4. TRIGGER UPDATE SKOR MAP PERTANDINGAN
CREATE TRIGGER trg_update_skor_map_match
AFTER INSERT ON detail_map
FOR EACH ROW
BEGIN
    DECLARE v_id_tim_a INT DEFAULT NULL;
    DECLARE v_id_tim_b INT DEFAULT NULL;

    SELECT id_tim_a, id_tim_b
    INTO v_id_tim_a, v_id_tim_b
    FROM pertandingan
    WHERE id_pertandingan = NEW.id_pertandingan;

    IF NEW.id_pemenang_map = v_id_tim_a THEN
        UPDATE pertandingan
        SET skor_map_a = skor_map_a + 1
        WHERE id_pertandingan = NEW.id_pertandingan;

    ELSEIF NEW.id_pemenang_map = v_id_tim_b THEN
        UPDATE pertandingan
        SET skor_map_b = skor_map_b + 1
        WHERE id_pertandingan = NEW.id_pertandingan;

    ELSE
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Pemenang map harus merupakan salah satu tim yang bertanding.';
    END IF;
END$$

DELIMITER ;