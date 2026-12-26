-- 05_views.sql
-- Sistem Manajemen Turnamen Esports VCT Pacific Stage 1 2026
-- Isi    : 3 View unik (vw_klasemen_grup, vw_leaderboard_mvp, vw_statistik_meta_agent)
-- Catatan: Jalankan file ini SETELAH 01_ddl.sql dan 02_dummy_data.sql

USE vct_pacific_stage1_2026;

-- ============================================================================
-- 1. VIEW: vw_klasemen_grup
--    Menampilkan papan klasemen sementara maupun akhir Group Stage tiap grup
--    (Alpha & Omega) berdasarkan kemenangan match, selisih map, dan selisih ronde.
--    Match yang dihitung hanya tahap 'Group Stage' berstatus 'Selesai'/'Walkover'.
-- ============================================================================
CREATE OR REPLACE VIEW vw_klasemen_grup AS
WITH
rekap_match AS (
    SELECT
        id_tim,
        COUNT(*)                                         AS jumlah_main,
        SUM(is_menang)                                   AS menang_match,
        SUM(is_kalah)                                    AS kalah_match,
        SUM(map_menang)                                  AS map_menang,
        SUM(map_kalah)                                   AS map_kalah,
        SUM(map_menang) - SUM(map_kalah)                 AS selisih_map
    FROM (
        SELECT
            id_tim_a                                     AS id_tim,
            CASE WHEN id_pemenang = id_tim_a THEN 1 ELSE 0 END AS is_menang,
            CASE WHEN id_pemenang = id_tim_b THEN 1 ELSE 0 END AS is_kalah,
            skor_map_a                                   AS map_menang,
            skor_map_b                                   AS map_kalah
        FROM pertandingan
        WHERE tahap_turnamen = 'Group Stage'
          AND status_match IN ('Selesai', 'Walkover')

        UNION ALL

        SELECT
            id_tim_b                                     AS id_tim,
            CASE WHEN id_pemenang = id_tim_b THEN 1 ELSE 0 END AS is_menang,
            CASE WHEN id_pemenang = id_tim_a THEN 1 ELSE 0 END AS is_kalah,
            skor_map_b                                   AS map_menang,
            skor_map_a                                   AS map_kalah
        FROM pertandingan
        WHERE tahap_turnamen = 'Group Stage'
          AND status_match IN ('Selesai', 'Walkover')
    ) AS riwayat_match
    GROUP BY id_tim
),
rekap_ronde AS (
    SELECT
        id_tim,
        SUM(ronde_menang)                                AS ronde_menang,
        SUM(ronde_kalah)                                 AS ronde_kalah,
        SUM(ronde_menang) - SUM(ronde_kalah)             AS selisih_ronde
    FROM (
        SELECT
            p.id_tim_a                                   AS id_tim,
            dm.skor_ronde_a                              AS ronde_menang,
            dm.skor_ronde_b                              AS ronde_kalah
        FROM detail_map dm
        JOIN pertandingan p ON p.id_pertandingan = dm.id_pertandingan
        WHERE p.tahap_turnamen = 'Group Stage'
          AND p.status_match IN ('Selesai', 'Walkover')

        UNION ALL

        SELECT
            p.id_tim_b                                   AS id_tim,
            dm.skor_ronde_b                              AS ronde_menang,
            dm.skor_ronde_a                              AS ronde_kalah
        FROM detail_map dm
        JOIN pertandingan p ON p.id_pertandingan = dm.id_pertandingan
        WHERE p.tahap_turnamen = 'Group Stage'
          AND p.status_match IN ('Selesai', 'Walkover')
    ) AS riwayat_ronde
    GROUP BY id_tim
),
klasemen_dasar AS (
    SELECT
        t.grup,
        ROW_NUMBER() OVER (
            PARTITION BY t.grup
            ORDER BY
                (t.status_tim = 'Diskualifikasi') ASC,
                COALESCE(rm.menang_match, 0)      DESC,
                COALESCE(rm.selisih_map, 0)       DESC,
                COALESCE(rr.selisih_ronde, 0)     DESC,
                COALESCE(rr.ronde_menang, 0)      DESC,
                t.nama_tim                        ASC
        )                                                AS peringkat,
        t.id_tim,
        t.tag_tim,
        t.nama_tim,
        t.status_tim,
        COALESCE(rm.jumlah_main, 0)                      AS jumlah_main,
        COALESCE(rm.menang_match, 0)                     AS menang_match,
        COALESCE(rm.kalah_match, 0)                      AS kalah_match,
        COALESCE(rm.map_menang, 0)                       AS map_menang,
        COALESCE(rm.map_kalah, 0)                        AS map_kalah,
        COALESCE(rm.selisih_map, 0)                      AS selisih_map,
        COALESCE(rr.ronde_menang, 0)                     AS ronde_menang,
        COALESCE(rr.ronde_kalah, 0)                      AS ronde_kalah,
        COALESCE(rr.selisih_ronde, 0)                    AS selisih_ronde
    FROM tim t
    LEFT JOIN rekap_match rm ON rm.id_tim = t.id_tim
    LEFT JOIN rekap_ronde rr ON rr.id_tim = t.id_tim
)
SELECT
    grup,
    peringkat,
    id_tim,
    tag_tim,
    nama_tim,
    status_tim,
    jumlah_main,
    menang_match,
    kalah_match,
    map_menang,
    map_kalah,
    selisih_map,
    ronde_menang,
    ronde_kalah,
    selisih_ronde,
    CASE
        WHEN status_tim = 'Diskualifikasi' THEN 'Diskualifikasi'
        WHEN peringkat = 1                 THEN 'Playoffs - UB Semifinal'
        WHEN peringkat IN (2, 3)           THEN 'Playoffs - UB Quarterfinal'
        WHEN peringkat = 4                 THEN 'Playoffs - Lower Bracket'
        ELSE 'Tereliminasi'
    END                                                  AS status_kualifikasi
FROM klasemen_dasar
ORDER BY grup ASC, peringkat ASC;


-- ============================================================================
-- 2. VIEW: vw_leaderboard_mvp
--    Menampilkan peringkat pemain terbaik turnamen yang diurutkan berdasarkan
--    rata-rata ACS tertinggi, lalu rasio KDA tertinggi.
--    Rumus KDA: (Kills + Assists) / Deaths (aman terhadap pembagian nol).
-- ============================================================================
CREATE OR REPLACE VIEW vw_leaderboard_mvp AS
WITH rekap_pemain AS (
    SELECT
        pm.id_pemain,
        pm.ign,
        t.tag_tim,
        t.nama_tim,
        pm.role_utama,
        COUNT(sp.id_detail_map)                          AS jumlah_map,
        SUM(sp.kills)                                    AS total_kills,
        SUM(sp.deaths)                                   AS total_deaths,
        SUM(sp.assists)                                  AS total_assists,
        ROUND(AVG(sp.acs), 2)                            AS rata_rata_acs,
        ROUND(
            CASE
                WHEN SUM(sp.deaths) = 0 THEN (SUM(sp.kills) + SUM(sp.assists))
                ELSE (SUM(sp.kills) + SUM(sp.assists)) / SUM(sp.deaths)
            END,
            2
        )                                                AS rasio_kda
    FROM statistik_pemain sp
    JOIN pemain pm ON pm.id_pemain = sp.id_pemain
    JOIN tim t     ON t.id_tim     = pm.id_tim
    GROUP BY pm.id_pemain, pm.ign, t.tag_tim, t.nama_tim, pm.role_utama
)
SELECT
    ROW_NUMBER() OVER (
        ORDER BY rata_rata_acs DESC, rasio_kda DESC, total_kills DESC, ign ASC
    )                                                    AS peringkat_mvp,
    id_pemain,
    ign,
    tag_tim,
    nama_tim,
    role_utama,
    jumlah_map,
    total_kills,
    total_deaths,
    total_assists,
    rata_rata_acs,
    rasio_kda
FROM rekap_pemain
ORDER BY peringkat_mvp ASC;


-- ============================================================================
-- 3. VIEW: vw_statistik_meta_agent
--    Menampilkan pick rate (%) dan win rate (%) setiap Agent per map.
--    Rumus Pick Rate : (jumlah_pick / (total_map_dimainkan * 2)) * 100
--                      (dikali 2 karena 2 tim bertanding di setiap map).
--    Rumus Win Rate  : (jumlah_menang / jumlah_pick) * 100.
-- ============================================================================
CREATE OR REPLACE VIEW vw_statistik_meta_agent AS
WITH
total_per_map AS (
    SELECT
        id_map,
        COUNT(id_detail_map)                             AS total_map_dimainkan
    FROM detail_map
    GROUP BY id_map
),
pick_agent_map AS (
    SELECT
        dm.id_map,
        sp.id_agent,
        COUNT(sp.id_statistik)                           AS jumlah_pick,
        SUM(
            CASE WHEN pm.id_tim = dm.id_pemenang_map THEN 1 ELSE 0 END
        )                                                AS jumlah_menang
    FROM statistik_pemain sp
    JOIN detail_map dm ON dm.id_detail_map = sp.id_detail_map
    JOIN pemain pm     ON pm.id_pemain     = sp.id_pemain
    GROUP BY dm.id_map, sp.id_agent
)
SELECT
    m.id_map,
    m.nama_map,
    a.id_agent,
    a.nama_agent,
    a.role_agent,
    pam.jumlah_pick,
    tpm.total_map_dimainkan,
    ROUND((pam.jumlah_pick * 100.0) / (tpm.total_map_dimainkan * 2), 2) AS pick_rate_persen,
    pam.jumlah_menang,
    ROUND((pam.jumlah_menang * 100.0) / pam.jumlah_pick, 2)             AS win_rate_persen
FROM pick_agent_map pam
JOIN total_per_map tpm ON tpm.id_map   = pam.id_map
JOIN map m             ON m.id_map     = pam.id_map
JOIN agent a           ON a.id_agent   = pam.id_agent
ORDER BY m.nama_map ASC, pick_rate_persen DESC, win_rate_persen DESC, a.nama_agent ASC;


-- ============================================================================
-- VERIFIKASI HASIL VIEW
-- ============================================================================
-- 1. Papan Klasemen Lengkap (Alpha & Omega)
SELECT * FROM vw_klasemen_grup;

-- 2. Hanya Tim Lolos Playoffs (Peringkat 1-4 tiap grup)
SELECT grup, peringkat, tag_tim, nama_tim, menang_match, selisih_map, selisih_ronde, status_kualifikasi
FROM vw_klasemen_grup
WHERE peringkat <= 4;

-- 3. Top 10 Kandidat MVP Turnamen
SELECT * FROM vw_leaderboard_mvp LIMIT 10;

-- 4. Meta Agent pada Map Fracture (contoh analisis meta per map)
SELECT nama_map, nama_agent, role_agent, jumlah_pick, pick_rate_persen, win_rate_persen
FROM vw_statistik_meta_agent
WHERE nama_map = 'Fracture';