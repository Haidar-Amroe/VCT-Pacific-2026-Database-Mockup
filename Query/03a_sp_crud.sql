-- 03a_sp_crud.sql
-- Sistem Manajemen Turnamen Esports VCT Pacific Stage 1 2026
-- Isi : Stored procedure dasar (Insert, Update, Delete) untuk 4 tabel pertama (tim, pemain, agent, map)


/* ==================== TABLE TIM ==================== */

USE vct_pacific_stage1_2026;

-- SP INSERT
DROP PROCEDURE IF EXISTS sp_insert_tim;
DELIMITER $$
CREATE PROCEDURE sp_insert_tim(
    IN p_nama_tim     VARCHAR(100),
    IN p_tag_tim      VARCHAR(10),
    IN p_negara_asal  VARCHAR(50),
    IN p_grup         VARCHAR(10),
    IN p_status_tim   VARCHAR(20)
)
BEGIN
    SET p_nama_tim    = TRIM(p_nama_tim),
        p_tag_tim     = TRIM(p_tag_tim),
        p_negara_asal = TRIM(p_negara_asal),
        p_grup        = TRIM(p_grup),
        p_status_tim  = NULLIF(TRIM(p_status_tim), '');
	
    -- memastikan kolom wajib tidak kosong
    IF p_nama_tim IS NULL OR p_nama_tim = ''
       OR p_tag_tim IS NULL OR p_tag_tim = ''
       OR p_negara_asal IS NULL OR p_negara_asal = ''
       OR p_grup IS NULL OR p_grup = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Nama tim, tag, negara asal, dan grup wajib diisi';
    END IF;
    
    INSERT INTO tim (nama_tim, tag_tim, negara_asal, grup, status_tim)
    VALUES (
        p_nama_tim,
        p_tag_tim,
        p_negara_asal,
        p_grup,
        COALESCE(p_status_tim, 'Aktif')
    );
END $$
DELIMITER ;

-- SP UPDATE
DROP PROCEDURE IF EXISTS sp_update_tim;
DELIMITER $$
CREATE PROCEDURE sp_update_tim(
    IN p_id_tim       INT,
    IN p_nama_tim     VARCHAR(100),
    IN p_tag_tim      VARCHAR(10),
    IN p_negara_asal  VARCHAR(50),
    IN p_grup         VARCHAR(10),
    IN p_status_tim   VARCHAR(20)
)
BEGIN
    SET p_nama_tim    = TRIM(p_nama_tim),
        p_tag_tim     = TRIM(p_tag_tim),
        p_negara_asal = TRIM(p_negara_asal),
        p_grup        = TRIM(p_grup),
        p_status_tim  = NULLIF(TRIM(p_status_tim), '');
    
    -- memastikan tim yang mau diubah ada
    IF NOT EXISTS (SELECT 1 FROM tim WHERE id_tim = p_id_tim) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim dengan id tersebut tidak ditemukan';
    END IF;
    
    -- memastikan kolom wajib tidak kosong
	IF p_nama_tim IS NULL OR p_nama_tim = ''
	   OR p_tag_tim IS NULL OR p_tag_tim = ''
	   OR p_negara_asal IS NULL OR p_negara_asal = ''
	   OR p_grup IS NULL OR p_grup = '' THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'Nama tim, tag, negara asal, dan grup wajib diisi';
	END IF;
   
   UPDATE tim
    SET nama_tim    = p_nama_tim,
        tag_tim     = p_tag_tim,
        negara_asal = p_negara_asal,
        grup        = p_grup,
        status_tim  = COALESCE(p_status_tim, status_tim)
    WHERE id_tim = p_id_tim;
END $$
DELIMITER ;

-- SP DELETE
DROP PROCEDURE IF EXISTS sp_delete_tim;
DELIMITER $$
CREATE PROCEDURE sp_delete_tim(
    IN p_id_tim INT
)
BEGIN
    -- cek apakah tim masih memiliki pemain
    IF EXISTS (SELECT 1 FROM pemain WHERE id_tim = p_id_tim) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim masih memiliki pemain, hapus atau pindahkan pemain dulu';
    END IF;

    -- cek apakah tim masih digunakan dalam pertandingan
    IF EXISTS (
        SELECT 1 FROM pertandingan
        WHERE id_tim_a = p_id_tim
           OR id_tim_b = p_id_tim
           OR id_pemenang = p_id_tim
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim masih terdaftar dalam pertandingan';
    END IF;

    -- cek apakah tim masih tercatat sebagai pemenang map
    IF EXISTS (
        SELECT 1 FROM detail_map
        WHERE id_pemenang_map = p_id_tim
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim masih tercatat sebagai pemenang map';
    END IF;

    DELETE FROM tim
    WHERE id_tim = p_id_tim;

    -- cek apakah ada baris yang terhapus
    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim dengan id tersebut tidak ditemukan';
    END IF;
END$$
DELIMITER ;

/* =================== TABLE PEMAIN =================== */

-- SP INSERT
DROP PROCEDURE IF EXISTS sp_insert_pemain;
DELIMITER $$
CREATE PROCEDURE sp_insert_pemain(
    IN p_id_tim         INT,
    IN p_ign            VARCHAR(50),
    IN p_nama_lengkap   VARCHAR(100),
    IN p_role_utama     VARCHAR(15),
    IN p_status_pemain  VARCHAR(10)
)
BEGIN
    SET p_ign           = TRIM(p_ign),
        p_nama_lengkap  = NULLIF(TRIM(p_nama_lengkap), ''),
        p_role_utama    = TRIM(p_role_utama),
        p_status_pemain = NULLIF(TRIM(p_status_pemain), '');

    -- memastikan IGN tidak kosong
    IF p_ign IS NULL OR p_ign = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'IGN pemain tidak boleh kosong';
    END IF;
    
    -- memastikan tim tujuan ada
    IF NOT EXISTS (SELECT 1 FROM tim WHERE id_tim = p_id_tim) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim dengan id tersebut tidak ditemukan';
    END IF;

    INSERT INTO pemain (id_tim, ign, nama_lengkap, role_utama, status_pemain)
    VALUES (
        p_id_tim,
        p_ign,
        p_nama_lengkap,
        p_role_utama,
        COALESCE(p_status_pemain, 'Cadangan')
    );
END $$
DELIMITER ;

-- SP UPDATE
DROP PROCEDURE IF EXISTS sp_update_pemain;
DELIMITER $$
CREATE PROCEDURE sp_update_pemain(
    IN p_id_pemain      INT,
    IN p_id_tim         INT,
    IN p_ign            VARCHAR(50),
    IN p_nama_lengkap   VARCHAR(100),
    IN p_role_utama     VARCHAR(15),
    IN p_status_pemain  VARCHAR(10)
)
BEGIN
    SET p_ign           = TRIM(p_ign),
        p_nama_lengkap  = NULLIF(TRIM(p_nama_lengkap), ''),
        p_role_utama    = TRIM(p_role_utama),
        p_status_pemain = NULLIF(TRIM(p_status_pemain), '');

    -- cek apakah pemain ada
    IF NOT EXISTS (SELECT 1 FROM pemain WHERE id_pemain = p_id_pemain) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pemain dengan id tersebut tidak ditemukan';
    END IF;

    -- memastikan IGN tidak kosong
    IF p_ign IS NULL OR p_ign = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'IGN pemain tidak boleh kosong';
    END IF;

    -- cek apakah tim tujuan ada
    IF NOT EXISTS (SELECT 1 FROM tim WHERE id_tim = p_id_tim) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tim dengan id tersebut tidak ditemukan';
    END IF;

    UPDATE pemain
    SET id_tim        = p_id_tim,
        ign           = p_ign,
        nama_lengkap  = p_nama_lengkap,
        role_utama    = p_role_utama,
        status_pemain = COALESCE(p_status_pemain, status_pemain)
    WHERE id_pemain = p_id_pemain;
END $$
DELIMITER ;

-- SP DELETE
DROP PROCEDURE IF EXISTS sp_delete_pemain;
DELIMITER $$
CREATE PROCEDURE sp_delete_pemain(
    IN p_id_pemain INT
)
BEGIN
    -- cek apakah pemain masih memiliki statistik
    IF EXISTS (
        SELECT 1 FROM statistik_pemain
        WHERE id_pemain = p_id_pemain
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pemain masih memiliki data statistik';
    END IF;

    DELETE FROM pemain
    WHERE id_pemain = p_id_pemain;

    -- cek apakah ada baris yang terhapus
    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Pemain dengan id tersebut tidak ditemukan';
    END IF;
END$$
DELIMITER ;

/* =================== TABLE AGENT =================== */

-- SP INSERT
DROP PROCEDURE IF EXISTS sp_insert_agent;
DELIMITER $$
CREATE PROCEDURE sp_insert_agent(
    IN p_nama_agent  VARCHAR(30),
    IN p_role_agent  VARCHAR(15)
)
BEGIN
    SET p_nama_agent = TRIM(p_nama_agent),
        p_role_agent = TRIM(p_role_agent);
	
    -- memastikan nama agent tidak kosong
	IF p_nama_agent IS NULL OR p_nama_agent = '' THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'Nama agent tidak boleh kosong';
	END IF;
    
    INSERT INTO agent (nama_agent, role_agent)
    VALUES (p_nama_agent, p_role_agent);
END $$
DELIMITER ;

-- SP UPDATE
DROP PROCEDURE IF EXISTS sp_update_agent;
DELIMITER $$
CREATE PROCEDURE sp_update_agent(
    IN p_id_agent    INT,
    IN p_nama_agent  VARCHAR(30),
    IN p_role_agent  VARCHAR(15)
)
BEGIN
    SET p_nama_agent = TRIM(p_nama_agent),
        p_role_agent = TRIM(p_role_agent);
   
   -- cek apakah agentnya ada
   IF NOT EXISTS (SELECT 1 FROM agent WHERE id_agent = p_id_agent) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Agent dengan id tersebut tidak ditemukan';
    END IF;
    
    -- memastikan nama agent tidak kosong
	IF p_nama_agent IS NULL OR p_nama_agent = '' THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'Nama agent tidak boleh kosong';
	END IF;
    
    UPDATE agent
    SET nama_agent = p_nama_agent,
        role_agent = p_role_agent
    WHERE id_agent = p_id_agent;
END $$
DELIMITER ;

-- SP DELETE
DROP PROCEDURE IF EXISTS sp_delete_agent;
DELIMITER $$
CREATE PROCEDURE sp_delete_agent(
    IN p_id_agent INT
)
BEGIN
    -- cek apakah agent masih digunakan dalam statistik
    IF EXISTS (
        SELECT 1 FROM statistik_pemain
        WHERE id_agent = p_id_agent
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Agent masih digunakan dalam data statistik pemain';
    END IF;

    DELETE FROM agent
    WHERE id_agent = p_id_agent;

    -- cek apakah ada baris yang terhapus
    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Agent dengan id tersebut tidak ditemukan';
    END IF;
END$$
DELIMITER ;

/* ==================== TABLE MAP ==================== */

-- SP INSERT
DROP PROCEDURE IF EXISTS sp_insert_map;
DELIMITER $$
CREATE PROCEDURE sp_insert_map(
    IN p_nama_map     VARCHAR(30),
    IN p_status_pool  VARCHAR(10)
)
BEGIN
    SET p_nama_map    = TRIM(p_nama_map),
		p_status_pool = NULLIF(TRIM(p_status_pool), '');

	-- memastikan nama map tidak kosong
	IF p_nama_map IS NULL OR p_nama_map = '' THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'Nama map tidak boleh kosong';
	END IF;
    
    INSERT INTO map (nama_map, status_pool)
    VALUES (p_nama_map, COALESCE(p_status_pool, 'Aktif'));
END $$
DELIMITER ;

-- SP UPDATE
DROP PROCEDURE IF EXISTS sp_update_map;
DELIMITER $$
CREATE PROCEDURE sp_update_map(
    IN p_id_map       INT,
    IN p_nama_map     VARCHAR(30),
    IN p_status_pool  VARCHAR(10)
)
BEGIN
    SET p_nama_map    = TRIM(p_nama_map),
		p_status_pool = NULLIF(TRIM(p_status_pool), '');
    
    -- cek apakah mapnya ada
    IF NOT EXISTS (SELECT 1 FROM map WHERE id_map = p_id_map) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Map dengan id tersebut tidak ditemukan';
    END IF;
    
    -- memastikan nama map tidak kosong
	IF p_nama_map IS NULL OR p_nama_map = '' THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'Nama map tidak boleh kosong';
	END IF;
    
    UPDATE map
    SET nama_map    = p_nama_map,
        status_pool = COALESCE(p_status_pool, status_pool)
    WHERE id_map = p_id_map;
END $$
DELIMITER ;

-- SP DELETE
DROP PROCEDURE IF EXISTS sp_delete_map;
DELIMITER $$
CREATE PROCEDURE sp_delete_map(
    IN p_id_map INT
)
BEGIN
    -- cek apakah map masih digunakan dalam pertandingan
    IF EXISTS (
        SELECT 1 FROM detail_map
        WHERE id_map = p_id_map
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Map masih digunakan dalam detail pertandingan';
    END IF;

    DELETE FROM map
    WHERE id_map = p_id_map;

    -- cek apakah ada baris yang terhapus
    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Map dengan id tersebut tidak ditemukan';
    END IF;
END$$
DELIMITER ;