-- 01_ddl.sql
-- Sistem Manajemen Turnamen Esports VCT Pacific Stage 1 2026
-- Isi    : CREATE DATABASE + 7 tabel (4 master, 3 transaksi)

CREATE DATABASE IF NOT EXISTS vct_pacific_stage1_2026;
USE vct_pacific_stage1_2026;

-- Reset (hapus semua tabel)
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS statistik_pemain;
DROP TABLE IF EXISTS detail_map;
DROP TABLE IF EXISTS pertandingan;
DROP TABLE IF EXISTS pemain;
DROP TABLE IF EXISTS map;
DROP TABLE IF EXISTS agent;
DROP TABLE IF EXISTS tim;
SET FOREIGN_KEY_CHECKS = 1;

-- 1. TABEL MASTER

-- tim : 12 tim peserta VCT Pacific Stage 1 (grup Alpha / Omega)
CREATE TABLE tim (
    id_tim       INT          NOT NULL AUTO_INCREMENT,
    nama_tim     VARCHAR(100) NOT NULL,
    tag_tim      VARCHAR(10)  NOT NULL,
    negara_asal  VARCHAR(50)  NOT NULL,
    grup         VARCHAR(10)  NOT NULL,
    status_tim   VARCHAR(20)  NOT NULL DEFAULT 'Aktif',

    CONSTRAINT pk_tim          PRIMARY KEY (id_tim),
    CONSTRAINT uq_tim_nama     UNIQUE (nama_tim),
    CONSTRAINT uq_tim_tag      UNIQUE (tag_tim),
    CONSTRAINT ck_tim_grup     CHECK (grup IN ('Alpha', 'Omega')),
    CONSTRAINT ck_tim_status   CHECK (status_tim IN ('Aktif', 'Tereliminasi', 'Diskualifikasi'))
);

-- agent : daftar Agent Valorant yang tersedia saat VCT Pacific Stage 1
CREATE TABLE agent (
    id_agent     INT          NOT NULL AUTO_INCREMENT,
    nama_agent   VARCHAR(30)  NOT NULL,
    role_agent   VARCHAR(15)  NOT NULL,

    CONSTRAINT pk_agent        PRIMARY KEY (id_agent),
    CONSTRAINT uq_agent_nama   UNIQUE (nama_agent),
    CONSTRAINT ck_agent_role   CHECK (role_agent IN ('Duelist', 'Initiator', 'Controller', 'Sentinel'))
);

-- map : map yang dipakai (map pool) pada turnamen
CREATE TABLE map (
    id_map       INT          NOT NULL AUTO_INCREMENT,
    nama_map     VARCHAR(30)  NOT NULL,
    status_pool  VARCHAR(10)  NOT NULL DEFAULT 'Aktif',

    CONSTRAINT pk_map          PRIMARY KEY (id_map),
    CONSTRAINT uq_map_nama     UNIQUE (nama_map),
    CONSTRAINT ck_map_pool     CHECK (status_pool IN ('Aktif', 'Nonaktif'))
);

-- pemain : pemain yang terdaftar pada roster sebuah tim
CREATE TABLE pemain (
    id_pemain      INT          NOT NULL AUTO_INCREMENT,
    id_tim         INT          NOT NULL,
    ign            VARCHAR(50)  NOT NULL,
    nama_lengkap   VARCHAR(100) NULL,
    role_utama     VARCHAR(15)  NOT NULL,
    status_pemain  VARCHAR(10)  NOT NULL DEFAULT 'Cadangan',

    CONSTRAINT pk_pemain         PRIMARY KEY (id_pemain),
    CONSTRAINT uq_pemain_ign     UNIQUE (ign),
    CONSTRAINT fk_pemain_tim     FOREIGN KEY (id_tim) REFERENCES tim (id_tim)
                                 ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_pemain_role    CHECK (role_utama IN ('Duelist', 'Initiator', 'Controller', 'Sentinel', 'Flex')),
    CONSTRAINT ck_pemain_status  CHECK (status_pemain IN ('Inti', 'Cadangan', 'Nonaktif'))
);


-- 2. TABEL TRANSAKSI

-- pertandingan : satu seri (match) antara dua tim, Group Stage maupun Playoffs
--   * id_tim_a / id_tim_b boleh NULL: slot Playoffs baru terisi setelah
--     pertandingan sebelumnya selesai (TBD).
--   * next_match_win_id / next_match_lose_id : self-reference untuk alur
--     bagan Double Elimination (NULL = tidak ada pertandingan lanjutan).
CREATE TABLE pertandingan (
    id_pertandingan     INT          NOT NULL AUTO_INCREMENT,
    tahap_turnamen      VARCHAR(15)  NOT NULL,
    posisi_bracket      VARCHAR(40)  NULL,
    format_seri         VARCHAR(3)   NOT NULL,
    jadwal_tanding      DATETIME     NOT NULL,
    id_tim_a            INT      	 NULL,
    id_tim_b            INT          NULL,
    skor_map_a          INT          NOT NULL DEFAULT 0,
    skor_map_b          INT          NOT NULL DEFAULT 0,
    id_pemenang         INT          NULL,
    next_match_win_id   INT          NULL,
    next_match_lose_id  INT          NULL,
    status_match        VARCHAR(15)  NOT NULL DEFAULT 'Terjadwal',

    CONSTRAINT pk_pertandingan        PRIMARY KEY (id_pertandingan),

    CONSTRAINT fk_pertandingan_tim_a  FOREIGN KEY (id_tim_a) REFERENCES tim (id_tim)
                                      ON DELETE RESTRICT,
    CONSTRAINT fk_pertandingan_tim_b  FOREIGN KEY (id_tim_b) REFERENCES tim (id_tim)
                                      ON DELETE RESTRICT,
    CONSTRAINT fk_pertandingan_menang FOREIGN KEY (id_pemenang) REFERENCES tim (id_tim)
                                      ON DELETE RESTRICT,
    CONSTRAINT fk_pertandingan_next_w FOREIGN KEY (next_match_win_id) REFERENCES pertandingan (id_pertandingan)
                                      ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT fk_pertandingan_next_l FOREIGN KEY (next_match_lose_id) REFERENCES pertandingan (id_pertandingan)
                                      ON UPDATE CASCADE ON DELETE SET NULL,

    CONSTRAINT ck_match_tahap   CHECK (tahap_turnamen IN ('Group Stage', 'Playoffs')),
    CONSTRAINT ck_match_format  CHECK (format_seri IN ('Bo3', 'Bo5')),
    CONSTRAINT ck_match_status  CHECK (status_match IN ('Terjadwal', 'Berlangsung', 'Selesai', 'Walkover')),
    CONSTRAINT ck_match_skor    CHECK (skor_map_a BETWEEN 0 AND 3 AND skor_map_b BETWEEN 0 AND 3),
    -- Bo3 maksimal 2 map menang per tim; Bo5 maksimal 3
    CONSTRAINT ck_match_skor_bo CHECK (format_seri = 'Bo5' OR (skor_map_a <= 2 AND skor_map_b <= 2)),
    -- Dua tim dalam satu match harus berbeda (NULL/TBD dianggap lolos)
    CONSTRAINT ck_match_tim     CHECK (id_tim_a <> id_tim_b),
    -- Pemenang harus salah satu dari dua tim yang bertanding
    CONSTRAINT ck_match_menang  CHECK (id_pemenang IN (id_tim_a, id_tim_b)),
    -- Group Stage: tanpa posisi bracket, selalu Bo3, kedua tim sudah pasti.
    -- Playoffs  : wajib punya posisi bracket.
    CONSTRAINT ck_match_bracket CHECK (
        (tahap_turnamen = 'Group Stage' AND posisi_bracket IS NULL
            AND format_seri = 'Bo3' AND id_tim_a IS NOT NULL AND id_tim_b IS NOT NULL)
        OR
        (tahap_turnamen = 'Playoffs' AND posisi_bracket IS NOT NULL)
    ),
    -- Pemenang terisi <=> match berstatus Selesai / Walkover
    CONSTRAINT ck_match_selesai CHECK (
        (status_match IN ('Selesai', 'Walkover')) = (id_pemenang IS NOT NULL)
    ),

    INDEX idx_pertandingan_tahap_jadwal (tahap_turnamen, jadwal_tanding)
);

-- detail_map : hasil tiap map di dalam sebuah pertandingan
--   Dihapus otomatis bila pertandingan induknya dihapus (CASCADE).
CREATE TABLE detail_map (
    id_detail_map    INT  NOT NULL AUTO_INCREMENT,
    id_pertandingan  INT  NOT NULL,
    id_map           INT  NOT NULL,
    urutan_map       INT  NOT NULL,
    skor_ronde_a     INT  NOT NULL,
    skor_ronde_b     INT  NOT NULL,
    id_pemenang_map  INT  NOT NULL,

    CONSTRAINT pk_detail_map         PRIMARY KEY (id_detail_map),
    -- Satu urutan map hanya boleh muncul sekali per pertandingan
    CONSTRAINT uq_detail_urutan      UNIQUE (id_pertandingan, urutan_map),
    -- Satu map tidak dimainkan dua kali dalam satu seri
    CONSTRAINT uq_detail_map         UNIQUE (id_pertandingan, id_map),

    CONSTRAINT fk_detail_pertandingan FOREIGN KEY (id_pertandingan) REFERENCES pertandingan (id_pertandingan)
                                      ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_detail_map         FOREIGN KEY (id_map) REFERENCES map (id_map)
                                      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_detail_pemenang    FOREIGN KEY (id_pemenang_map) REFERENCES tim (id_tim)
                                      ON UPDATE CASCADE ON DELETE RESTRICT,

    CONSTRAINT ck_detail_urutan      CHECK (urutan_map BETWEEN 1 AND 5),
    CONSTRAINT ck_detail_ronde       CHECK (skor_ronde_a >= 0 AND skor_ronde_b >= 0),
    -- Valorant tidak mengenal hasil seri pada satu map
    CONSTRAINT ck_detail_tidak_seri  CHECK (skor_ronde_a <> skor_ronde_b)
);

-- statistik_pemain : performa satu pemain pada satu map
--   KDA tidak disimpan; dihitung dari kills, deaths, assists (fn_hitung_kda).
CREATE TABLE statistik_pemain (
    id_statistik   INT  NOT NULL AUTO_INCREMENT,
    id_detail_map  INT  NOT NULL,
    id_pemain      INT  NOT NULL,
    id_agent       INT  NOT NULL,
    acs            INT  NOT NULL,
    kills          INT  NOT NULL DEFAULT 0,
    deaths         INT  NOT NULL DEFAULT 0,
    assists        INT  NOT NULL DEFAULT 0,

    CONSTRAINT pk_statistik          PRIMARY KEY (id_statistik),
    -- Satu pemain hanya punya satu baris statistik per map
    CONSTRAINT uq_statistik_pemain   UNIQUE (id_detail_map, id_pemain),

    CONSTRAINT fk_statistik_detail   FOREIGN KEY (id_detail_map) REFERENCES detail_map (id_detail_map)
                                     ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_statistik_pemain   FOREIGN KEY (id_pemain) REFERENCES pemain (id_pemain)
                                     ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_statistik_agent    FOREIGN KEY (id_agent) REFERENCES agent (id_agent)
                                     ON UPDATE CASCADE ON DELETE RESTRICT,

    CONSTRAINT ck_statistik_acs      CHECK (acs BETWEEN 0 AND 1000),
    CONSTRAINT ck_statistik_kda      CHECK (kills >= 0 AND deaths >= 0 AND assists >= 0)
);

-- Verifikasi cepat
USE vct_pacific_stage1_2026;
SHOW TABLES;


