-- 02_dummy_data.sql
-- Sistem Manajemen Turnamen Esports VCT Pacific Stage 1 2026
-- Sumber : Liquipedia (VCT 2026 Pacific Stage 1), VLR.gg (Event 2775), PlayValorant
-- Catatan: Jalankan file ini SETELAH 01_ddl.sql dan SEBELUM 06_triggers.sql

USE vct_pacific_stage1_2026;

-- ============================================================================
-- 1. TABEL MASTER: tim (12 Tim Resmi VCT Pacific Stage 1 2026)
-- ============================================================================
INSERT INTO tim (id_tim, nama_tim, tag_tim, negara_asal, grup, status_tim) VALUES
-- Group Alpha
(1,  'Paper Rex',           'PRX',  'Singapura',     'Alpha', 'Aktif'),
(2,  'KIWOOM DRX',          'DRX',  'Korea Selatan', 'Alpha', 'Aktif'),
(3,  'Global Esports',      'GE',   'India',         'Alpha', 'Aktif'),
(4,  'Nongshim RedForce',   'NS',   'Korea Selatan', 'Alpha', 'Aktif'),
(5,  'Team Secret',         'TS',   'Filipina',      'Alpha', 'Aktif'),
(6,  'Gen.G Esports',       'GEN',  'Korea Selatan', 'Alpha', 'Aktif'),
-- Group Omega
(7,  'T1',                  'T1',   'Korea Selatan', 'Omega', 'Aktif'),
(8,  'Rex Regum Qeon',      'RRQ',  'Indonesia',     'Omega', 'Aktif'),
(9,  'FULL SENSE',          'FS',   'Thailand',      'Omega', 'Aktif'),
(10, 'DetonatioN FocusMe',  'DFM',  'Jepang',        'Omega', 'Aktif'),
(11, 'ZETA DIVISION',       'ZETA', 'Jepang',        'Omega', 'Aktif'),
(12, 'VARREL',              'VL',   'Jepang',        'Omega', 'Aktif');

-- ============================================================================
-- 2. TABEL MASTER: agent (29 Agent Resmi; Agent 'Hush' tidak dimasukkan)
-- ============================================================================
INSERT INTO agent (id_agent, nama_agent, role_agent) VALUES
-- Controller (7)
(1,  'Brimstone', 'Controller'),
(2,  'Viper',     'Controller'),
(3,  'Omen',      'Controller'),
(4,  'Astra',     'Controller'),
(5,  'Harbor',    'Controller'),
(6,  'Clove',     'Controller'),
(7,  'Miks',      'Controller'),
-- Duelist (8)
(8,  'Jett',      'Duelist'),
(9,  'Phoenix',   'Duelist'),
(10, 'Reyna',     'Duelist'),
(11, 'Raze',      'Duelist'),
(12, 'Yoru',      'Duelist'),
(13, 'Neon',      'Duelist'),
(14, 'Iso',       'Duelist'),
(15, 'Waylay',    'Duelist'),
-- Initiator (7)
(16, 'Sova',      'Initiator'),
(17, 'Breach',    'Initiator'),
(18, 'Skye',      'Initiator'),
(19, 'KAY/O',     'Initiator'),
(20, 'Fade',      'Initiator'),
(21, 'Gekko',     'Initiator'),
(22, 'Tejo',      'Initiator'),
-- Sentinel (7)
(23, 'Sage',      'Sentinel'),
(24, 'Cypher',    'Sentinel'),
(25, 'Killjoy',   'Sentinel'),
(26, 'Chamber',   'Sentinel'),
(27, 'Deadlock',  'Sentinel'),
(28, 'Vyse',      'Sentinel'),
(29, 'Veto',      'Sentinel');

-- ============================================================================
-- 3. TABEL MASTER: map (8 Map Pool Turnamen + 3 Map Nonaktif)
--    Catatan: Group Stage memakai 7 map (tanpa Ascent); mulai Playoffs,
--    Ascent menggantikan Bind sehingga total 8 map dipakai sepanjang Stage 1.
-- ============================================================================
INSERT INTO map (id_map, nama_map, status_pool) VALUES
(1,  'Ascent',   'Aktif'),
(2,  'Bind',     'Aktif'),
(3,  'Breeze',   'Aktif'),
(4,  'Fracture', 'Aktif'),
(5,  'Haven',    'Aktif'),
(6,  'Lotus',    'Aktif'),
(7,  'Pearl',    'Aktif'),
(8,  'Split',    'Aktif'),
(9,  'Icebox',   'Nonaktif'),
(10, 'Sunset',   'Nonaktif'),
(11, 'Abyss',    'Nonaktif');

-- ============================================================================
-- 4. TABEL MASTER: pemain (64 Pemain: Tepat 5 Inti per Tim + 4 Cadangan)
-- ============================================================================
INSERT INTO pemain (id_pemain, id_tim, ign, nama_lengkap, role_utama, status_pemain) VALUES
-- Tim 1: Paper Rex
(1,  1,  'f0rsakeN',   'Jason Susanto',              'Flex',       'Inti'),
(2,  1,  'Jinggg',     'Wang Jing Jie',              'Duelist',    'Inti'),
(3,  1,  'd4v41',      'Khalish Rusyaidee',          'Sentinel',   'Inti'),
(4,  1,  'something',  'Ilia Petrov',                'Duelist',    'Inti'),
(5,  1,  'invy',       'Adrian Jiggs Reyes',         'Initiator',  'Inti'),

-- Tim 2: KIWOOM DRX
(6,  2,  'MaKo',       'Kim Myeong-kwan',            'Controller', 'Inti'),
(7,  2,  'free1ng',    'No Ha-jun',                  'Flex',       'Inti'),
(8,  2,  'HYUNMIN',    'Song Hyun-min',              'Duelist',    'Inti'),
(9,  2,  'BeYN',       'Kang Ha-bin',                'Initiator',  'Inti'),
(10, 2,  'yong',       NULL,                         'Sentinel',   'Inti'),
(11, 2,  'Hermes',     NULL,                         'Flex',       'Cadangan'),

-- Tim 3: Global Esports
(12, 3,  'Autumn',     NULL,                         'Controller', 'Inti'),
(13, 3,  'UdoTan',     'Go Kyung-won',               'Duelist',    'Inti'),
(14, 3,  'Kr1stal',    'Savva Fedorov',              'Sentinel',   'Inti'),
(15, 3,  'xavi8k',     NULL,                         'Initiator',  'Inti'),
(16, 3,  'PatMen',     'Patrick Mendoza',            'Flex',       'Inti'),

-- Tim 4: Nongshim RedForce
(17, 4,  'Rb',         'Goo Sang-min',               'Controller', 'Inti'),
(18, 4,  'Dambi',      'Lee Hyuk-kyu',               'Duelist',    'Inti'),
(19, 4,  'Francis',    'Kim Mu-bin',                 'Initiator',  'Inti'),
(20, 4,  'Ivy',        'Park Sung-hyeon',            'Sentinel',   'Inti'),
(21, 4,  'Xross',      NULL,                         'Flex',       'Inti'),

-- Tim 5: Team Secret
(22, 5,  'JessieVash', 'Jessie Cristy Cuyco',        'Initiator',  'Inti'),
(23, 5,  'Sylvan',     'Ko Young-sub',               'Controller', 'Inti'),
(24, 5,  'BerserX',    'Rizkie Adla Kusuma',         'Sentinel',   'Inti'),
(25, 5,  'kellyS',     'Kelly Sedillo',              'Flex',       'Inti'),
(26, 5,  'Rimuru',     NULL,                         'Duelist',    'Inti'),
(27, 5,  'Zeus',       NULL,                         'Duelist',    'Cadangan'),

-- Tim 6: Gen.G Esports
(28, 6,  'Lakia',      'Kim Jong-min',               'Initiator',  'Inti'),
(29, 6,  't3xture',    'Kim Na-ra',                  'Duelist',    'Inti'),
(30, 6,  'Foxy9',      'Jung Jae-sung',              'Flex',       'Inti'),
(31, 6,  'Karon',      'Kim Won-tae',                'Controller', 'Inti'),
(32, 6,  'ZynX',       'Kim Dong-ha',                'Flex',       'Inti'),
(33, 6,  'Ash',        'Ha Hyun-cheol',              'Initiator',  'Cadangan'),
(34, 6,  'KiTae',      NULL,                         'Flex',       'Cadangan'),

-- Tim 7: T1
(35, 7,  'stax',       'Kim Gu-taek',                'Initiator',  'Inti'),
(36, 7,  'BuZz',       'Yu Byung-chul',              'Duelist',    'Inti'),
(37, 7,  'Munchkin',   'Byeon Sang-beom',            'Controller', 'Inti'),
(38, 7,  'Meteor',     'Kim Tae-oh',                 'Flex',       'Inti'),
(39, 7,  'iZu',        'Ham Woo-ju',                 'Sentinel',   'Inti'),

-- Tim 8: Rex Regum Qeon
(40, 8,  'crazyguy',   'Ngo Cong Anh',               'Initiator',  'Inti'),
(41, 8,  'Kushy',      'Bryan Carlos Setiawan',      'Initiator',  'Inti'),
(42, 8,  'xffero',     'David Monangin',             'Controller', 'Inti'),
(43, 8,  'Monyet',     'Cahya Nugraha',              'Flex',       'Inti'),
(44, 8,  'Jemkin',     'Maksim Batorov',             'Duelist',    'Inti'),

-- Tim 9: FULL SENSE
(45, 9,  'Crws',       'Thanamethk Mahatthananuyut', 'Controller', 'Inti'),
(46, 9,  'Killua',     NULL,                         'Initiator',  'Inti'),
(47, 9,  'JitBoyS',    'Jittana Nokngam',            'Duelist',    'Inti'),
(48, 9,  'primmie',    'Papaphat Sriprapha',         'Duelist',    'Inti'),
(49, 9,  'Leviathan',  NULL,                         'Sentinel',   'Inti'),

-- Tim 10: DetonatioN FocusMe
(50, 10, 'Meiy',       'Ibuki Seki',                 'Duelist',    'Inti'),
(51, 10, 'Akame',      'Yu Gwang-hui',               'Sentinel',   'Inti'),
(52, 10, 'SSeeS',      'Tomonori Okimura',           'Controller', 'Inti'),
(53, 10, 'Caedye',     NULL,                         'Initiator',  'Inti'),
(54, 10, 'yatsuka',    NULL,                         'Initiator',  'Inti'),

-- Tim 11: ZETA DIVISION
(55, 11, 'eKo',        'Yeom Wang-ryong',            'Flex',       'Inti'),
(56, 11, 'SugarZ3ro',  'Shota Watanabe',             'Controller', 'Inti'),
(57, 11, 'SyouTa',     'Shota Aoki',                 'Sentinel',   'Inti'),
(58, 11, 'Xdll',       'Yuto Mizomori',              'Initiator',  'Inti'),
(59, 11, 'Absol',      'Kazuki Fujinoki',            'Duelist',    'Inti'),

-- Tim 12: VARREL
(60, 12, 'C1ndeR',     NULL,                         'Controller', 'Inti'),
(61, 12, 'Klaus',      NULL,                         'Flex',       'Inti'),
(62, 12, 'oonzmlp',    NULL,                         'Sentinel',   'Inti'),
(63, 12, 'Zexy',       NULL,                         'Duelist',    'Inti'),
(64, 12, 'XuNa',       NULL,                         'Initiator',  'Inti');

-- ============================================================================
-- 5. TABEL TRANSAKSI: pertandingan (12 Group Stage Nyata W1-W2 + 12 Playoffs)
--    Waktu dikonversi ke WIB (UTC+7) dari jadwal resmi Liquipedia / VLR.gg.
-- ============================================================================
INSERT INTO pertandingan (
    id_pertandingan, tahap_turnamen, posisi_bracket, format_seri, jadwal_tanding,
    id_tim_a, id_tim_b, skor_map_a, skor_map_b, id_pemenang,
    next_match_win_id, next_match_lose_id, status_match
) VALUES
-- Group Stage Week 1 (6 Match Selesai - 100% Sesuai Jadwal & Skor Resmi)
(1,  'Group Stage', NULL, 'Bo3', '2026-04-03 15:00:00', 6,  3,  0, 2, 3,    NULL, NULL, 'Selesai'),     -- GEN vs GE  (Alpha)
(2,  'Group Stage', NULL, 'Bo3', '2026-04-03 17:15:00', 7,  12, 2, 0, 7,    NULL, NULL, 'Selesai'),     -- T1  vs VL  (Omega)
(3,  'Group Stage', NULL, 'Bo3', '2026-04-04 15:00:00', 4,  1,  1, 2, 1,    NULL, NULL, 'Selesai'),     -- NS  vs PRX (Alpha)
(4,  'Group Stage', NULL, 'Bo3', '2026-04-04 18:10:00', 9,  10, 2, 0, 9,    NULL, NULL, 'Selesai'),     -- FS  vs DFM (Omega)
(5,  'Group Stage', NULL, 'Bo3', '2026-04-05 15:00:00', 5,  2,  0, 2, 2,    NULL, NULL, 'Selesai'),     -- TS  vs DRX (Alpha)
(6,  'Group Stage', NULL, 'Bo3', '2026-04-05 17:30:00', 8,  11, 2, 1, 8,    NULL, NULL, 'Selesai'),     -- RRQ vs ZETA (Omega)

-- Group Stage Week 2 (Jadwal Resmi untuk Demo Trigger, Finalisasi & Walkover)
(7,  'Group Stage', NULL, 'Bo3', '2026-04-10 15:00:00', 10, 7,  0, 0, NULL, NULL, NULL, 'Terjadwal'),   -- DFM vs T1  (Omega)
(8,  'Group Stage', NULL, 'Bo3', '2026-04-10 17:35:00', 4,  2,  0, 0, NULL, NULL, NULL, 'Terjadwal'),   -- NS  vs DRX (Alpha)
(9,  'Group Stage', NULL, 'Bo3', '2026-04-11 15:00:00', 5,  3,  0, 0, NULL, NULL, NULL, 'Terjadwal'),   -- TS  vs GE  (Alpha)
(10, 'Group Stage', NULL, 'Bo3', '2026-04-11 17:25:00', 8,  12, 1, 0, NULL, NULL, NULL, 'Berlangsung'), -- RRQ vs VL  (Omega - Map 1 Bind 13-11 sudah masuk)
(11, 'Group Stage', NULL, 'Bo3', '2026-04-12 15:00:00', 9,  11, 0, 0, NULL, NULL, NULL, 'Terjadwal'),   -- FS  vs ZETA (Omega)
(12, 'Group Stage', NULL, 'Bo3', '2026-04-12 16:50:00', 6,  1,  0, 0, NULL, NULL, NULL, 'Terjadwal'),   -- GEN vs PRX (Alpha)

-- Kerangka Playoffs Double Elimination Resmi (7-17 Mei 2026 - Slot TBD untuk sp_seeding_playoffs)
(13, 'Playoffs', 'UB Quarterfinal 1',    'Bo3', '2026-05-07 15:00:00', NULL, NULL, 0, 0, NULL, NULL, NULL, 'Terjadwal'),
(14, 'Playoffs', 'UB Quarterfinal 2',    'Bo3', '2026-05-07 17:35:00', NULL, NULL, 0, 0, NULL, NULL, NULL, 'Terjadwal'),
(15, 'Playoffs', 'UB Semifinal 1',       'Bo3', '2026-05-08 15:00:00', NULL, NULL, 0, 0, NULL, NULL, NULL, 'Terjadwal'),
(16, 'Playoffs', 'UB Semifinal 2',       'Bo3', '2026-05-08 18:15:00', NULL, NULL, 0, 0, NULL, NULL, NULL, 'Terjadwal'),
(17, 'Playoffs', 'LB Round 1 - Match 1', 'Bo3', '2026-05-09 15:00:00', NULL, NULL, 0, 0, NULL, NULL, NULL, 'Terjadwal'),
(18, 'Playoffs', 'LB Round 1 - Match 2', 'Bo3', '2026-05-09 18:30:00', NULL, NULL, 0, 0, NULL, NULL, NULL, 'Terjadwal'),
(19, 'Playoffs', 'LB Quarterfinal 1',    'Bo3', '2026-05-10 15:00:00', NULL, NULL, 0, 0, NULL, NULL, NULL, 'Terjadwal'),
(20, 'Playoffs', 'LB Quarterfinal 2',    'Bo3', '2026-05-10 18:30:00', NULL, NULL, 0, 0, NULL, NULL, NULL, 'Terjadwal'),
(21, 'Playoffs', 'UB Final',             'Bo3', '2026-05-15 17:00:00', NULL, NULL, 0, 0, NULL, NULL, NULL, 'Terjadwal'),
(22, 'Playoffs', 'LB Semifinal',         'Bo3', '2026-05-15 19:20:00', NULL, NULL, 0, 0, NULL, NULL, NULL, 'Terjadwal'),
(23, 'Playoffs', 'LB Final',             'Bo5', '2026-05-16 17:00:00', NULL, NULL, 0, 0, NULL, NULL, NULL, 'Terjadwal'),
(24, 'Playoffs', 'Grand Final',          'Bo5', '2026-05-17 17:00:00', NULL, NULL, 0, 0, NULL, NULL, NULL, 'Terjadwal');

-- Menghubungkan alur bagan Double Elimination Playoffs (self-referencing FK)
UPDATE pertandingan SET next_match_win_id = 15, next_match_lose_id = 17 WHERE id_pertandingan = 13; -- UBQF1  -> UBSF1 / LBR1-1
UPDATE pertandingan SET next_match_win_id = 16, next_match_lose_id = 18 WHERE id_pertandingan = 14; -- UBQF2  -> UBSF2 / LBR1-2
UPDATE pertandingan SET next_match_win_id = 21, next_match_lose_id = 20 WHERE id_pertandingan = 15; -- UBSF1  -> UBF   / LBQF2
UPDATE pertandingan SET next_match_win_id = 21, next_match_lose_id = 19 WHERE id_pertandingan = 16; -- UBSF2  -> UBF   / LBQF1
UPDATE pertandingan SET next_match_win_id = 19, next_match_lose_id = NULL WHERE id_pertandingan = 17; -- LBR1-1 -> LBQF1
UPDATE pertandingan SET next_match_win_id = 20, next_match_lose_id = NULL WHERE id_pertandingan = 18; -- LBR1-2 -> LBQF2
UPDATE pertandingan SET next_match_win_id = 22, next_match_lose_id = NULL WHERE id_pertandingan = 19; -- LBQF1  -> LBSF
UPDATE pertandingan SET next_match_win_id = 22, next_match_lose_id = NULL WHERE id_pertandingan = 20; -- LBQF2  -> LBSF
UPDATE pertandingan SET next_match_win_id = 24, next_match_lose_id = 23 WHERE id_pertandingan = 21; -- UBF    -> GF    / LBF
UPDATE pertandingan SET next_match_win_id = 23, next_match_lose_id = NULL WHERE id_pertandingan = 22; -- LBSF   -> LBF
UPDATE pertandingan SET next_match_win_id = 24, next_match_lose_id = NULL WHERE id_pertandingan = 23; -- LBF    -> GF

-- ============================================================================
-- 6. TABEL TRANSAKSI: detail_map (15 Map Nyata: 14 Map Week 1 + 1 Map Week 2)
-- ============================================================================
INSERT INTO detail_map (id_detail_map, id_pertandingan, id_map, urutan_map, skor_ronde_a, skor_ronde_b, id_pemenang_map) VALUES
-- Match 1: Gen.G (6) vs Global Esports (3) -> 0-2
(1,  1,  2, 1, 8,  13, 3),  -- Bind   (8-13)
(2,  1,  8, 2, 4,  13, 3),  -- Split  (4-13)

-- Match 2: T1 (7) vs VARREL (12) -> 2-0
(3,  2,  5, 1, 13, 11, 7),  -- Haven  (13-11)
(4,  2,  7, 2, 13, 4,  7),  -- Pearl  (13-4)

-- Match 3: Nongshim RedForce (4) vs Paper Rex (1) -> 1-2
(5,  3,  4, 1, 15, 13, 4),  -- Fracture (15-13 OT)
(6,  3,  8, 2, 10, 13, 1),  -- Split    (10-13)
(7,  3,  6, 3, 6,  13, 1),  -- Lotus    (6-13)

-- Match 4: FULL SENSE (9) vs DetonatioN FocusMe (10) -> 2-0
(8,  4,  7, 1, 13, 6,  9),  -- Pearl  (13-6)
(9,  4,  2, 2, 13, 8,  9),  -- Bind   (13-8)

-- Match 5: Team Secret (5) vs KIWOOM DRX (2) -> 0-2
(10, 5,  7, 1, 5,  13, 2),  -- Pearl    (5-13)
(11, 5,  4, 2, 13, 15, 2),  -- Fracture (13-15 OT)

-- Match 6: Rex Regum Qeon (8) vs ZETA DIVISION (11) -> 2-1
(12, 6,  8, 1, 7,  13, 11), -- Split    (7-13)
(13, 6,  4, 2, 13, 6,  8),  -- Fracture (13-6)
(14, 6,  5, 3, 13, 11, 8),  -- Haven    (13-11)

-- Match 10 (Berlangsung): Rex Regum Qeon (8) vs VARREL (12) -> 1-0 sementara
(15, 10, 2, 1, 13, 11, 8);  -- Bind     (13-11)

-- ============================================================================
-- 7. TABEL TRANSAKSI: statistik_pemain (150 Baris = 15 Map x 10 Pemain)
--    ACS & KDA mengikuti data asli VLR.gg (Event 2775).
-- ============================================================================
INSERT INTO statistik_pemain (id_detail_map, id_pemain, id_agent, acs, kills, deaths, assists) VALUES
-- Detail Map 1 (M1: GEN vs GE | Bind 8-13)
(1, 28, 20, 234, 17, 16, 9),  (1, 29, 13, 218, 16, 15, 5),  (1, 30, 1,  145, 10, 13, 9),  (1, 31, 2,  169, 12, 16, 7),  (1, 32, 12, 189, 13, 18, 3),
(1, 16, 21, 258, 20, 15, 2),  (1, 12, 1,  227, 17, 12, 7),  (1, 15, 19, 209, 17, 13, 6),  (1, 14, 27, 168, 13, 13, 3),  (1, 13, 13, 163, 11, 15, 4),

-- Detail Map 2 (M1: GEN vs GE | Split 4-13)
(2, 29, 11, 251, 13, 16, 5),  (2, 28, 20, 213, 13, 14, 5),  (2, 30, 3,  135, 9,  14, 4),  (2, 32, 24, 110, 6,  14, 3),  (2, 31, 2,  84,  5,  16, 4),
(2, 13, 12, 287, 20, 8,  3),  (2, 16, 11, 298, 18, 10, 9),  (2, 12, 3,  220, 14, 8,  5),  (2, 14, 28, 235, 13, 11, 7),  (2, 15, 17, 133, 9,  9,  6),

-- Detail Map 3 (M2: T1 vs VL | Haven 13-11)
(3, 38, 9,  239, 19, 14, 7),  (3, 39, 26, 226, 19, 14, 3),  (3, 36, 13, 266, 21, 19, 9),  (3, 37, 4,  142, 14, 14, 8),  (3, 35, 18, 150, 11, 14, 12),
(3, 60, 3,  256, 24, 16, 6),  (3, 64, 16, 227, 19, 15, 7),  (3, 62, 24, 195, 15, 16, 7),  (3, 63, 8,  121, 8,  18, 6),  (3, 61, 13, 113, 9,  19, 4),

-- Detail Map 4 (M2: T1 vs VL | Pearl 13-4)
(4, 36, 13, 325, 20, 11, 5),  (4, 39, 12, 250, 16, 7,  2),  (4, 38, 25, 285, 19, 11, 0),  (4, 37, 4,  132, 9,  5,  7),  (4, 35, 20, 194, 13, 10, 7),
(4, 64, 20, 207, 12, 15, 1),  (4, 60, 4,  186, 10, 14, 5),  (4, 62, 19, 146, 8,  17, 8),  (4, 61, 25, 123, 7,  15, 1),  (4, 63, 15, 134, 7,  16, 2),

-- Detail Map 5 (M3: NS vs PRX | Fracture 15-13)
(5, 20, 24, 205, 20, 19, 6),  (5, 19, 17, 199, 20, 22, 10), (5, 18, 13, 206, 21, 20, 5),  (5, 21, 22, 210, 22, 22, 5),  (5, 17, 1,  167, 13, 25, 20),
(5, 2,  11, 364, 36, 19, 7),  (5, 4,  13, 214, 21, 19, 6),  (5, 1,  1,  153, 15, 17, 16), (5, 5,  17, 190, 19, 20, 10), (5, 3,  25, 180, 17, 21, 6),

-- Detail Map 6 (M3: NS vs PRX | Split 10-13)
(6, 20, 28, 216, 18, 17, 6),  (6, 17, 3,  220, 18, 18, 7),  (6, 21, 22, 175, 15, 15, 4),  (6, 18, 13, 177, 13, 19, 7),  (6, 19, 17, 158, 12, 18, 3),
(6, 1,  3,  257, 20, 16, 8),  (6, 5,  18, 160, 14, 13, 19), (6, 3,  2,  216, 17, 15, 6),  (6, 2,  11, 244, 18, 16, 6),  (6, 4,  8,  195, 18, 16, 2),

-- Detail Map 7 (M3: NS vs PRX | Lotus 6-13)
(7, 20, 25, 254, 15, 17, 4),  (7, 21, 20, 146, 11, 14, 3),  (7, 19, 17, 204, 13, 17, 5),  (7, 18, 13, 134, 8,  17, 3),  (7, 17, 3,  110, 7,  16, 2),
(7, 2,  11, 307, 22, 12, 4),  (7, 5,  20, 256, 18, 11, 6),  (7, 4,  13, 211, 17, 9,  5),  (7, 1,  3,  200, 13, 13, 13), (7, 3,  28, 170, 11, 9,  8),

-- Detail Map 8 (M4: FS vs DFM | Pearl 13-6)
(8, 48, 9,  308, 22, 11, 5),  (8, 46, 20, 264, 21, 13, 3),  (8, 45, 4,  178, 12, 11, 11), (8, 47, 13, 230, 14, 17, 5),  (8, 49, 24, 105, 7,  13, 2),
(8, 51, 25, 253, 18, 14, 3),  (8, 50, 15, 248, 18, 16, 3),  (8, 52, 4,  201, 12, 17, 6),  (8, 53, 22, 169, 10, 15, 4),  (8, 54, 16, 116, 7,  14, 5),

-- Detail Map 9 (M4: FS vs DFM | Bind 13-8)
(9, 48, 15, 260, 19, 13, 10), (9, 46, 18, 228, 18, 15, 12), (9, 45, 1,  159, 11, 16, 11), (9, 47, 13, 230, 18, 16, 7),  (9, 49, 2,  227, 19, 10, 8),
(9, 50, 11, 225, 18, 15, 2),  (9, 54, 20, 174, 14, 15, 7),  (9, 53, 22, 224, 16, 17, 3),  (9, 52, 1,  175, 10, 19, 18), (9, 51, 2,  201, 12, 19, 8),

-- Detail Map 10 (M5: TS vs DRX | Pearl 5-13)
(10, 25, 26, 261, 15, 10, 5), (10, 23, 4,  186, 12, 13, 8), (10, 22, 18, 145, 8,  15, 8), (10, 24, 25, 118, 8,  10, 1), (10, 26, 13, 159, 9,  17, 3),
(10, 8,  9,  266, 18, 10, 6), (10, 7,  13, 283, 17, 11, 3), (10, 6,  4,  180, 13, 9,  4), (10, 9,  20, 150, 9,  10, 3), (10, 10, 26, 131, 8,  12, 5),

-- Detail Map 11 (M5: TS vs DRX | Fracture 13-15)
(11, 25, 24, 233, 24, 19, 10),(11, 23, 1,  227, 22, 22, 18),(11, 24, 22, 202, 20, 21, 5), (11, 22, 17, 168, 16, 20, 5), (11, 26, 13, 161, 15, 23, 8),
(11, 9,  17, 249, 24, 17, 13),(11, 8,  15, 214, 23, 18, 3), (11, 7,  22, 206, 20, 19, 5), (11, 6,  1,  213, 18, 22, 16),(11, 10, 24, 209, 19, 21, 13),

-- Detail Map 12 (M6: RRQ vs ZETA | Split 7-13)
(12, 44, 11, 236, 18, 13, 4), (12, 40, 20, 177, 13, 14, 5), (12, 43, 3,  210, 14, 17, 2), (12, 41, 22, 105, 6,  14, 8), (12, 42, 2,  114, 6,  17, 8),
(12, 59, 11, 354, 26, 11, 2), (12, 56, 3,  176, 12, 12, 8), (12, 55, 2,  204, 14, 14, 6), (12, 57, 24, 148, 11, 9,  2), (12, 58, 20, 156, 12, 11, 6),

-- Detail Map 13 (M6: RRQ vs ZETA | Fracture 13-6)
(13, 40, 17, 255, 19, 9,  14),(13, 44, 13, 260, 18, 10, 5), (13, 42, 1,  259, 17, 10, 3), (13, 41, 22, 162, 11, 9,  6), (13, 43, 24, 199, 14, 14, 2),
(13, 56, 1,  251, 15, 16, 7), (13, 59, 13, 180, 13, 16, 2), (13, 55, 17, 167, 10, 18, 2), (13, 57, 24, 145, 10, 15, 1), (13, 58, 22, 64,  4,  14, 6),

-- Detail Map 14 (M6: RRQ vs ZETA | Haven 13-11)
(14, 44, 13, 256, 22, 13, 5), (14, 40, 16, 152, 12, 14, 8), (14, 42, 3,  293, 23, 13, 12),(14, 41, 17, 141, 12, 14, 8), (14, 43, 24, 148, 14, 17, 7),
(14, 59, 13, 148, 12, 19, 6), (14, 56, 3,  164, 13, 16, 11),(14, 57, 24, 187, 18, 14, 2), (14, 55, 15, 207, 16, 19, 5), (14, 58, 16, 150, 12, 15, 3),

-- Detail Map 15 (M10 Berlangsung: RRQ vs VL | Bind 13-11)
(15, 44, 11, 274, 24, 14, 5), (15, 42, 2,  265, 23, 12, 2), (15, 40, 20, 140, 11, 17, 9), (15, 41, 22, 126, 11, 18, 8), (15, 43, 1,  152, 11, 20, 5),
(15, 62, 2,  339, 29, 14, 3), (15, 60, 1,  210, 17, 15, 10),(15, 63, 11, 179, 14, 20, 2), (15, 61, 24, 117, 11, 15, 1), (15, 64, 18, 122, 10, 16, 5);

-- ============================================================================
-- VERIFIKASI JUMLAH DATA
-- ============================================================================
SELECT 'tim'              AS tabel, COUNT(*) AS jumlah_baris FROM tim
UNION ALL
SELECT 'agent',                     COUNT(*)                 FROM agent
UNION ALL
SELECT 'map',                       COUNT(*)                 FROM map
UNION ALL
SELECT 'pemain',                    COUNT(*)                 FROM pemain
UNION ALL
SELECT 'pertandingan',              COUNT(*)                 FROM pertandingan
UNION ALL
SELECT 'detail_map',                COUNT(*)                 FROM detail_map
UNION ALL
SELECT 'statistik_pemain',          COUNT(*)                 FROM statistik_pemain;