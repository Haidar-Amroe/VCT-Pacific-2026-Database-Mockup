-- =====================================================================================
-- 08_demo_studi_kasus.sql
-- Sistem Manajemen Turnamen Esports VCT Pacific Stage 1 2026
-- =====================================================================================

-- STUDI KASUS
-- -----------
-- Panitia VCT Pacific Stage 1 2026 sedang mengelola Group Stage. Pertandingan Rex Regum Qeon (RRQ)
-- melawan VARREL (VL) di grup Omega sedang berlangsung (map 1 dimenangkan RRQ). Panitia harus:
--   (1) menjaga data roster tim tetap valid, (2) mencatat hasil map dan statistik pemain,
--   (3) menutup pertandingan, (4) membaca klasemen, peringkat pemain, dan rekap tim,
--   (5) menyelesaikan Group Stage lalu menempatkan 8 tim lolos ke bagan Playoffs secara otomatis,
--   (6) menangani diskualifikasi tim di tengah bagan Double Elimination.
-- =====================================================================================


-- =====================================================================================
-- BAGIAN 0 - ALAT BANTU DEMO (jalankan sekali; sorot seluruh bagian ini termasuk DELIMITER)
-- Bukan bagian dari sistem. Dibuat agar langkah yang sengaja ditolak tampil rapi tanpa
-- menghentikan skrip, dan agar sisa Group Stage dapat disimulasikan cepat.
-- =====================================================================================
USE vct_pacific_stage1_2026;

DROP PROCEDURE IF EXISTS sp_demo_coba;
DROP PROCEDURE IF EXISTS sp_demo_simulasi_group_stage;

DELIMITER $$

-- Menjalankan satu perintah SQL; bila ditolak, tampilkan kode dan pesan errornya.
CREATE PROCEDURE sp_demo_coba(IN p_sql TEXT)
BEGIN
    DECLARE v_kode  INT DEFAULT 0;
    DECLARE v_pesan TEXT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_kode = MYSQL_ERRNO, v_pesan = MESSAGE_TEXT;
        SELECT 'DITOLAK' AS hasil, v_kode AS kode_error, v_pesan AS pesan_sistem;
    END;

    SET @demo_sql = p_sql;
    PREPARE stmt_demo FROM @demo_sql;
    EXECUTE stmt_demo;
    DEALLOCATE PREPARE stmt_demo;

    SELECT 'BERHASIL' AS hasil, 0 AS kode_error, 'Perintah dijalankan tanpa error' AS pesan_sistem;
END $$

-- Simulasi cepat: menyelesaikan semua pertandingan Group Stage yang belum selesai.
-- Tim yang sudah unggul (atau Tim A bila seri) memenangkan map sampai skor 2-0 / 2-1,
-- lalu pertandingan ditutup memakai sp_finalisasi_match.
CREATE PROCEDURE sp_demo_simulasi_group_stage()
BEGIN
    DECLARE v_selesai INT DEFAULT 0;
    DECLARE v_id      INT;
    DECLARE v_a       INT;
    DECLARE v_b       INT;
    DECLARE v_urut    INT;
    DECLARE v_wa      INT;
    DECLARE v_wb      INT;
    DECLARE v_map     INT;

    DECLARE cur CURSOR FOR
        SELECT id_pertandingan, id_tim_a, id_tim_b
          FROM pertandingan
         WHERE tahap_turnamen = 'Group Stage'
           AND status_match NOT IN ('Selesai', 'Walkover')
         ORDER BY id_pertandingan;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_selesai = 1;

    OPEN cur;
    loop_match: LOOP
        FETCH cur INTO v_id, v_a, v_b;
        IF v_selesai = 1 THEN
            LEAVE loop_match;
        END IF;

        SELECT COUNT(*),
               COALESCE(SUM(id_pemenang_map = v_a), 0),
               COALESCE(SUM(id_pemenang_map = v_b), 0)
          INTO v_urut, v_wa, v_wb
          FROM detail_map
         WHERE id_pertandingan = v_id;

        WHILE v_wa < 2 AND v_wb < 2 DO
            SET v_urut = v_urut + 1;

            SELECT id_map INTO v_map
              FROM map
             WHERE status_pool = 'Aktif'
               AND id_map NOT IN (SELECT id_map FROM detail_map WHERE id_pertandingan = v_id)
             ORDER BY id_map
             LIMIT 1;

            IF v_wb > v_wa THEN
                INSERT INTO detail_map (id_pertandingan, id_map, urutan_map, skor_ronde_a, skor_ronde_b, id_pemenang_map)
                VALUES (v_id, v_map, v_urut, 6 + 2 * v_urut, 13, v_b);
                SET v_wb = v_wb + 1;
            ELSE
                INSERT INTO detail_map (id_pertandingan, id_map, urutan_map, skor_ronde_a, skor_ronde_b, id_pemenang_map)
                VALUES (v_id, v_map, v_urut, 13, 6 + 2 * v_urut, v_a);
                SET v_wa = v_wa + 1;
            END IF;
        END WHILE;

        CALL sp_finalisasi_match(v_id);
    END LOOP;
    CLOSE cur;
END $$

DELIMITER ;

SELECT 'Alat bantu demo siap dipakai' AS status;


-- =====================================================================================
-- BAGIAN 1 - GAMBARAN BASIS DATA DAN KONDISI AWAL TURNAMEN
-- =====================================================================================

-- [1.1] Ringkasan objek basis data
-- Basis data memiliki 7 tabel, 3 view, 4 function, 4 trigger, dan 25 stored procedure
--            (21 SP CRUD + 4 SP unik). Semua objek ini yang akan didemokan lewat studi kasus.
SELECT 'Tabel' AS jenis_objek, COUNT(*) AS jumlah
  FROM information_schema.tables
 WHERE table_schema = DATABASE() AND table_type = 'BASE TABLE'
UNION ALL
SELECT 'View', COUNT(*) FROM information_schema.views WHERE table_schema = DATABASE()
UNION ALL
SELECT 'Function', COUNT(*) FROM information_schema.routines
 WHERE routine_schema = DATABASE() AND routine_type = 'FUNCTION'
UNION ALL
SELECT 'Trigger', COUNT(*) FROM information_schema.triggers WHERE trigger_schema = DATABASE()
UNION ALL
SELECT 'Stored Procedure', COUNT(*) FROM information_schema.routines
 WHERE routine_schema = DATABASE() AND routine_type = 'PROCEDURE'
   AND routine_name NOT IN ('sp_demo_coba', 'sp_demo_simulasi_group_stage');

-- [1.2] Jumlah data pada setiap tabel
-- Data awal berupa 12 tim, 60+ pemain, 12 pertandingan Group Stage (6 sudah selesai),
--            12 pertandingan Playoffs yang slot timnya masih kosong (TBD).
SELECT 'tim' AS tabel, COUNT(*) AS jumlah_baris FROM tim
UNION ALL SELECT 'pemain', COUNT(*) FROM pemain
UNION ALL SELECT 'agent', COUNT(*) FROM agent
UNION ALL SELECT 'map', COUNT(*) FROM map
UNION ALL SELECT 'pertandingan', COUNT(*) FROM pertandingan
UNION ALL SELECT 'detail_map', COUNT(*) FROM detail_map
UNION ALL SELECT 'statistik_pemain', COUNT(*) FROM statistik_pemain;

-- [1.3] Klasemen sementara grup Omega (view vw_klasemen_grup)
--  Klasemen tidak disimpan di tabel; view menghitungnya langsung dari hasil match,
--  selisih map, dan selisih ronde, sehingga selalu mengikuti data terbaru.
--  6 tim grup Omega; RRQ dan VL masing-masing baru bermain 1 kali.
SELECT peringkat, tag_tim, jumlah_main, menang_match, kalah_match, selisih_map, selisih_ronde, status_kualifikasi
  FROM vw_klasemen_grup
 WHERE grup = 'Omega';

-- [1.4] Kasus yang sedang berlangsung: RRQ vs VL
-- Match ini berformat Bo3 dan map pertama sudah dimenangkan RRQ (skor map 1-0).
SET @rrq   = (SELECT id_tim FROM tim WHERE tag_tim = 'RRQ');
SET @vl    = (SELECT id_tim FROM tim WHERE tag_tim = 'VL');
SET @match = (SELECT id_pertandingan FROM pertandingan
               WHERE tahap_turnamen = 'Group Stage' AND id_tim_a = @rrq AND id_tim_b = @vl);

SELECT p.id_pertandingan, ta.nama_tim AS tim_a, tb.nama_tim AS tim_b, p.format_seri,
       p.skor_map_a, p.skor_map_b, p.status_match
  FROM pertandingan p
  JOIN tim ta ON ta.id_tim = p.id_tim_a
  JOIN tim tb ON tb.id_tim = p.id_tim_b
 WHERE p.id_pertandingan = @match;

SELECT dm.urutan_map, m.nama_map, dm.skor_ronde_a, dm.skor_ronde_b, t.tag_tim AS pemenang_map
  FROM detail_map dm
  JOIN map m ON m.id_map = dm.id_map
  JOIN tim t ON t.id_tim = dm.id_pemenang_map
 WHERE dm.id_pertandingan = @match
 ORDER BY dm.urutan_map;


-- =====================================================================================
-- BAGIAN 2 - PENDAFTARAN DAN ROSTER (SP CRUD + TRIGGER + CONSTRAINT)
-- =====================================================================================

-- [2.1] Panitia mendaftarkan pemain cadangan baru untuk RRQ  (sp_insert_pemain)
--  Insert dilakukan lewat stored procedure yang memvalidasi tim dan nama pemain.
--  Roster RRQ menjadi 6 pemain (5 Inti + 1 Cadangan bernama DemoSub).
CALL sp_insert_pemain(@RRQ, 'DemoSub', 'Pemain Demo', 'Sentinel', 'Cadangan');
SET @demo_sub = (SELECT id_pemain FROM pemain WHERE ign = 'DemoSub');

SELECT id_pemain, ign, role_utama, status_pemain
  FROM pemain
 WHERE id_tim = @rrq
 ORDER BY status_pemain, id_pemain;

-- [2.2] Mengubah data pemain  (sp_update_pemain)
-- SAMPAIKAN: Role pemain cadangan diubah dari Sentinel menjadi Flex.
CALL sp_update_pemain(@demo_sub, @rrq, 'DemoSub', 'Pemain Demo', 'Flex', 'Cadangan');
SELECT id_pemain, ign, role_utama, status_pemain FROM pemain WHERE id_pemain = @demo_sub;

-- [2.3] [DITOLAK] Mendaftarkan pemain Inti ke-6  (trigger trg_batas_roster_inti)
-- SAMPAIKAN: Aturan "maksimal 5 pemain Inti per tim" dijaga trigger BEFORE INSERT.
-- HASIL    : DITOLAK, pesan "Tim sudah memiliki 5 pemain inti."
CALL sp_demo_coba('CALL sp_insert_pemain(@rrq, ''DemoInti'', ''Uji Coba'', ''Duelist'', ''Inti'')');

-- [2.4] [DITOLAK] Menambah tim dengan grup yang tidak valid  (CHECK constraint ck_tim_grup)
-- SAMPAIKAN: Grup hanya boleh Alpha atau Omega; pelanggaran ditolak langsung oleh DBMS.
-- HASIL    : DITOLAK, kode 3819 (check constraint dilanggar).
CALL sp_demo_coba('INSERT INTO tim (nama_tim, tag_tim, negara_asal, grup) VALUES (''Tim Uji'', ''UJI'', ''Indonesia'', ''Beta'')');

-- [2.5] [DITOLAK] Menghapus tim yang masih punya pemain dan pertandingan  (sp_delete_tim)
-- SAMPAIKAN: Integritas referensial dijaga: data master yang sedang dipakai tidak boleh dihapus.
-- HASIL    : DITOLAK, pesan "Tim masih memiliki pemain, hapus atau pindahkan pemain dulu".
CALL sp_demo_coba('CALL sp_delete_tim(@rrq)');


-- =====================================================================================
-- BAGIAN 3 - PERTANDINGAN LIVE: RRQ vs VL
-- =====================================================================================

-- [3.1] Panitia mencatat hasil map ke-2 (Haven): RRQ menang 13-9  (sp_insert_detail_map)
-- SAMPAIKAN: Panitia hanya memasukkan hasil map. Skor map pertandingan TIDAK diubah manual.
SET @haven = (SELECT id_map FROM map WHERE nama_map = 'Haven');
CALL sp_insert_detail_map(@match, @haven, 2, 13, 9, @rrq);

-- [3.2] Skor map pertandingan berubah otomatis  (trigger trg_update_skor_map_match)
-- SAMPAIKAN: Trigger AFTER INSERT pada detail_map menambah skor RRQ dari 1 menjadi 2.
-- HASIL    : skor_map_a = 2, skor_map_b = 0, status masih Berlangsung (belum ditutup).
SELECT id_pertandingan, skor_map_a, skor_map_b, status_match FROM pertandingan WHERE id_pertandingan = @match;

-- [3.3] Input statistik 10 pemain pada map ke-2  (sp_insert_statistik_pemain)
-- SAMPAIKAN: Statistik tiap pemain: agent, ACS, kills, deaths, assists. KDA tidak disimpan
--            karena dihitung oleh function. (Angka pada langkah ini adalah ilustrasi demo.)
SET @dm2 = (SELECT id_detail_map FROM detail_map WHERE id_pertandingan = @match AND urutan_map = 2);

-- Tim RRQ: empat pemain pertama
CALL sp_insert_statistik_pemain(@dm2, (SELECT id_pemain FROM pemain WHERE ign = 'crazyguy'), (SELECT id_agent FROM agent WHERE nama_agent = 'Jett'),     285, 21, 12, 4);
CALL sp_insert_statistik_pemain(@dm2, (SELECT id_pemain FROM pemain WHERE ign = 'Kushy'),    (SELECT id_agent FROM agent WHERE nama_agent = 'Omen'),     215, 15, 13, 9);
CALL sp_insert_statistik_pemain(@dm2, (SELECT id_pemain FROM pemain WHERE ign = 'xffero'),   (SELECT id_agent FROM agent WHERE nama_agent = 'Sova'),     240, 17, 14, 8);
CALL sp_insert_statistik_pemain(@dm2, (SELECT id_pemain FROM pemain WHERE ign = 'Monyet'),   (SELECT id_agent FROM agent WHERE nama_agent = 'Killjoy'),  195, 13, 14, 6);

-- [3.4] [DITOLAK] Agent kembar dalam satu tim pada satu map  (trigger trg_cek_duplikat_agent)
-- SAMPAIKAN: Jemkin mencoba memakai Jett yang sudah dipakai rekan satu timnya pada map yang sama.
-- HASIL    : DITOLAK, pesan "Agent sudah digunakan oleh rekan satu tim pada map ini."
CALL sp_demo_coba('CALL sp_insert_statistik_pemain(@dm2, (SELECT id_pemain FROM pemain WHERE ign = ''Jemkin''), (SELECT id_agent FROM agent WHERE nama_agent = ''Jett''), 200, 14, 13, 7)');

-- [3.5] Input yang benar untuk Jemkin (Skye), lalu lima pemain VL
-- SAMPAIKAN: Tim lawan boleh memakai agent yang sama (C1ndeR juga memakai Jett); aturan hanya
--            melarang kembar dalam SATU tim.
CALL sp_insert_statistik_pemain(@dm2, (SELECT id_pemain FROM pemain WHERE ign = 'Jemkin'),   (SELECT id_agent FROM agent WHERE nama_agent = 'Skye'),    205, 14, 13, 11);

CALL sp_insert_statistik_pemain(@dm2, (SELECT id_pemain FROM pemain WHERE ign = 'C1ndeR'),   (SELECT id_agent FROM agent WHERE nama_agent = 'Jett'),    230, 17, 15, 3);
CALL sp_insert_statistik_pemain(@dm2, (SELECT id_pemain FROM pemain WHERE ign = 'Klaus'),    (SELECT id_agent FROM agent WHERE nama_agent = 'Fade'),    190, 12, 15, 10);
CALL sp_insert_statistik_pemain(@dm2, (SELECT id_pemain FROM pemain WHERE ign = 'oonzmlp'),  (SELECT id_agent FROM agent WHERE nama_agent = 'Viper'),   175, 11, 16, 7);
CALL sp_insert_statistik_pemain(@dm2, (SELECT id_pemain FROM pemain WHERE ign = 'Zexy'),     (SELECT id_agent FROM agent WHERE nama_agent = 'Gekko'),   165, 10, 16, 8);
CALL sp_insert_statistik_pemain(@dm2, (SELECT id_pemain FROM pemain WHERE ign = 'XuNa'),     (SELECT id_agent FROM agent WHERE nama_agent = 'Yoru'),    160, 11, 17, 5);

-- [3.6] [DITOLAK] Pemain ke-6 dari satu tim pada satu map  (trigger trg_batas_pemain_map)
-- SAMPAIKAN: RRQ sudah memiliki 5 baris statistik pada map ini; pemain cadangan DemoSub ditolak.
-- HASIL    : DITOLAK, pesan "Maksimal 5 pemain dari satu tim dapat dicatat pada satu map."
CALL sp_demo_coba('CALL sp_insert_statistik_pemain(@dm2, @demo_sub, (SELECT id_agent FROM agent WHERE nama_agent = ''Cypher''), 100, 5, 5, 5)');

-- [3.7] [DITOLAK] Menutup pertandingan lain yang belum selesai  (sp_finalisasi_match)
-- SAMPAIKAN: SP finalisasi memvalidasi syarat menang Bo3 (harus ada tim dengan tepat 2 kemenangan map).
--            Contoh: pertandingan FULL SENSE vs ZETA DIVISION belum dimainkan sama sekali.
-- HASIL    : DITOLAK, pesan "Format Bo3 belum selesai ...".
CALL sp_demo_coba('CALL sp_finalisasi_match((SELECT id_pertandingan FROM pertandingan WHERE tahap_turnamen = ''Group Stage'' AND id_tim_a = (SELECT id_tim FROM tim WHERE tag_tim = ''FS'') AND id_tim_b = (SELECT id_tim FROM tim WHERE tag_tim = ''ZETA'')))');

-- [3.8] Menutup pertandingan RRQ vs VL  (SP unik 1: sp_finalisasi_match)
-- SAMPAIKAN: Dalam satu transaksi, SP memeriksa skor terhadap detail_map, menetapkan pemenang,
--            mengubah status menjadi Selesai, dan (untuk Playoffs) memajukan tim pada bagan.
-- HASIL    : status Selesai, pemenang RRQ, skor map 2-0.
CALL sp_finalisasi_match(@match);

SELECT p.id_pertandingan, ta.tag_tim AS tim_a, tb.tag_tim AS tim_b, p.skor_map_a, p.skor_map_b,
       tw.tag_tim AS pemenang, p.status_match
  FROM pertandingan p
  JOIN tim ta ON ta.id_tim = p.id_tim_a
  JOIN tim tb ON tb.id_tim = p.id_tim_b
  LEFT JOIN tim tw ON tw.id_tim = p.id_pemenang
 WHERE p.id_pertandingan = @match;

-- [3.9] [DITOLAK] Menutup pertandingan yang sama untuk kedua kali
-- HASIL    : DITOLAK, pesan "Pertandingan ini sudah berstatus Selesai atau Walkover".
CALL sp_demo_coba('CALL sp_finalisasi_match(@match)');

-- [3.10] Klasemen grup Omega berubah otomatis
-- SAMPAIKAN: Tanpa perintah tambahan, view langsung mencerminkan kemenangan RRQ atas VL.
SELECT peringkat, tag_tim, jumlah_main, menang_match, kalah_match, selisih_map, selisih_ronde, status_kualifikasi
  FROM vw_klasemen_grup
 WHERE grup = 'Omega';

-- [3.11] Menghapus pemain demo  (sp_delete_pemain)
-- SAMPAIKAN: Siklus CRUD lengkap pada tabel pemain: insert, update, delete.
CALL sp_delete_pemain(@demo_sub);
SELECT COUNT(*) AS jumlah_pemain_rrq_sekarang FROM pemain WHERE id_tim = @rrq;


-- =====================================================================================
-- BAGIAN 4 - ANALITIK: VIEW, FUNCTION, DAN REKAP TIM
-- =====================================================================================

-- [4.1] Peringkat pemain terbaik / kandidat MVP  (view vw_leaderboard_mvp)
-- SAMPAIKAN: Diurutkan berdasarkan rata-rata ACS, lalu rasio KDA.
SELECT peringkat_mvp, ign, tag_tim, role_utama, jumlah_map, rata_rata_acs, rasio_kda
  FROM vw_leaderboard_mvp
 LIMIT 5;

-- [4.2] Function pada pemain: KDA dan rata-rata ACS  (fn_hitung_kda, fn_rata_rata_acs)
-- SAMPAIKAN: Function dipanggil langsung di SELECT. Nilai tidak disimpan, selalu dihitung dari
--            data statistik terbaru. Pemain tanpa statistik menghasilkan NULL.
SELECT p.ign, t.tag_tim,
       fn_hitung_kda(p.id_pemain)    AS kda,
       fn_rata_rata_acs(p.id_pemain) AS rata_rata_acs
  FROM pemain p
  JOIN tim t ON t.id_tim = p.id_tim
 WHERE t.tag_tim IN ('RRQ', 'VL')
 ORDER BY kda DESC;

-- [4.3] Function pada tim: win rate dan selisih ronde  (fn_winrate_tim, fn_selisih_ronde_tim)
-- SAMPAIKAN: Satu function win rate melayani dua sudut pandang: kemenangan match dan kemenangan map.
SELECT t.tag_tim,
       fn_winrate_tim(t.id_tim, 'MATCH') AS winrate_match_persen,
       fn_winrate_tim(t.id_tim, 'MAP')   AS winrate_map_persen,
       fn_selisih_ronde_tim(t.id_tim)    AS selisih_ronde_group_stage
  FROM tim t
 WHERE t.grup = 'Omega'
 ORDER BY winrate_match_persen DESC, selisih_ronde_group_stage DESC;

-- [4.3b] [DITOLAK] Parameter function tidak valid
-- HASIL    : DITOLAK, pesan "Parameter p_jenis harus MATCH atau MAP".
CALL sp_demo_coba('SELECT fn_winrate_tim(1, ''ROUND'')');

-- [4.4] Rekap lengkap satu tim  (SP unik 4: sp_rekap_statistik_tim)
-- SAMPAIKAN: Satu panggilan menghasilkan ringkasan tim: rekor, win rate (memakai function),
--            KDA kolektif, map terbaik, dan pemain MVP tim.
CALL sp_rekap_statistik_tim(@rrq);

-- [4.5] Meta agent pada map Haven  (view vw_statistik_meta_agent)
-- SAMPAIKAN: Pick rate dan win rate setiap agent pada satu map (untuk analisis meta).
SELECT nama_map, nama_agent, role_agent, jumlah_pick, pick_rate_persen, win_rate_persen
  FROM vw_statistik_meta_agent
 WHERE nama_map = 'Haven'
 ORDER BY pick_rate_persen DESC, nama_agent;


-- =====================================================================================
-- BAGIAN 5 - MENYELESAIKAN GROUP STAGE DAN SEEDING PLAYOFFS
-- =====================================================================================

-- [5.1] Jumlah pertandingan Group Stage yang belum selesai
-- HASIL    : 5 pertandingan belum selesai.
SELECT COUNT(*) AS group_stage_belum_selesai
  FROM pertandingan
 WHERE tahap_turnamen = 'Group Stage' AND status_match NOT IN ('Selesai', 'Walkover');

-- [5.2] [DITOLAK] Seeding Playoffs sebelum Group Stage selesai  (SP unik 2: sp_seeding_playoffs)
-- SAMPAIKAN: Seeding hanya boleh dilakukan setelah seluruh Group Stage selesai.
-- HASIL    : DITOLAK, pesan "Seeding gagal: Masih ada pertandingan Group Stage yang belum selesai".
CALL sp_demo_coba('CALL sp_seeding_playoffs()');

-- [5.3] Simulasi cepat sisa Group Stage (alat bantu demo)
-- SAMPAIKAN: Agar demo ringkas, sisa 5 pertandingan disimulasikan dengan hasil ilustrasi, lalu tiap
--            pertandingan ditutup dengan sp_finalisasi_match yang sama.
CALL sp_demo_simulasi_group_stage();

SELECT COUNT(*) AS group_stage_belum_selesai
  FROM pertandingan
 WHERE tahap_turnamen = 'Group Stage' AND status_match NOT IN ('Selesai', 'Walkover');

-- [5.4] Klasemen akhir kedua grup
-- SAMPAIKAN: Peringkat 1-4 tiap grup lolos ke Playoffs; label kualifikasi dihitung oleh view.
SELECT grup, peringkat, tag_tim, jumlah_main, menang_match, kalah_match, selisih_map, selisih_ronde, status_kualifikasi
  FROM vw_klasemen_grup
 ORDER BY grup, peringkat;


-- =====================================================================================
-- BAGIAN 6 - PLAYOFFS (DOUBLE ELIMINATION) DAN DISKUALIFIKASI
-- =====================================================================================

-- [6.1] Bagan Playoffs SEBELUM seeding
-- SAMPAIKAN: Slot tim bernilai NULL (TBD). Kolom menang_ke dan kalah_ke menunjukkan alur bagan
--            (relasi pertandingan ke dirinya sendiri).
-- HASIL    : 12 pertandingan Playoffs dengan tim_a dan tim_b kosong.
SELECT p.id_pertandingan AS id, p.posisi_bracket, ta.tag_tim AS tim_a, tb.tag_tim AS tim_b,
       p.next_match_win_id AS menang_ke, p.next_match_lose_id AS kalah_ke, p.status_match
  FROM pertandingan p
  LEFT JOIN tim ta ON ta.id_tim = p.id_tim_a
  LEFT JOIN tim tb ON tb.id_tim = p.id_tim_b
 WHERE p.tahap_turnamen = 'Playoffs'
 ORDER BY p.id_pertandingan;

-- [6.2] Seeding otomatis 8 tim ke bagan  (SP unik 2: sp_seeding_playoffs)
-- SAMPAIKAN: SP membaca peringkat 1-4 tiap grup dari view klasemen lalu menempatkannya ke
--            pertandingan awal bagan dalam satu transaksi.
CALL sp_seeding_playoffs();

SELECT p.id_pertandingan AS id, p.posisi_bracket, ta.tag_tim AS tim_a, tb.tag_tim AS tim_b,
       p.next_match_win_id AS menang_ke, p.next_match_lose_id AS kalah_ke
  FROM pertandingan p
  LEFT JOIN tim ta ON ta.id_tim = p.id_tim_a
  LEFT JOIN tim tb ON tb.id_tim = p.id_tim_b
 WHERE p.tahap_turnamen = 'Playoffs'
 ORDER BY p.id_pertandingan;

-- [6.3] Upper Bracket Quarterfinal 1 dimainkan; pemenang dan yang kalah maju otomatis
-- SAMPAIKAN: Setelah dua map dicatat dan sp_finalisasi_match dijalankan, pemenang maju ke Upper
--            Semifinal (match 15), sedangkan yang kalah turun ke Lower Bracket (match 17).
--            Slot yang terisi tidak pernah ditimpa; bila bentrok, SP menolak (proteksi anti-penimpaan).
SET @qf1   = (SELECT id_pertandingan FROM pertandingan WHERE posisi_bracket LIKE '%Quarterfinal%' ORDER BY id_pertandingan LIMIT 1);
SET @qf1_a = (SELECT id_tim_a FROM pertandingan WHERE id_pertandingan = @qf1);

CALL sp_insert_detail_map(@qf1, (SELECT id_map FROM map WHERE nama_map = 'Ascent'), 1, 13, 9,  @qf1_a);
CALL sp_insert_detail_map(@qf1, (SELECT id_map FROM map WHERE nama_map = 'Lotus'),  2, 13, 7,  @qf1_a);
CALL sp_finalisasi_match(@qf1);

SELECT p.id_pertandingan AS id, p.posisi_bracket, ta.tag_tim AS tim_a, tb.tag_tim AS tim_b,
       tw.tag_tim AS pemenang, p.status_match
  FROM pertandingan p
  LEFT JOIN tim ta ON ta.id_tim = p.id_tim_a
  LEFT JOIN tim tb ON tb.id_tim = p.id_tim_b
  LEFT JOIN tim tw ON tw.id_tim = p.id_pemenang
 WHERE p.id_pertandingan IN (@qf1,
        (SELECT next_match_win_id  FROM pertandingan WHERE id_pertandingan = @qf1),
        (SELECT next_match_lose_id FROM pertandingan WHERE id_pertandingan = @qf1))
 ORDER BY p.id_pertandingan;

-- [6.4] Diskualifikasi sebuah tim di tengah Playoffs  (SP unik 3: sp_diskualifikasi_tim)
-- SAMPAIKAN: Tim B pada Upper Bracket Quarterfinal 2 (lawan RRQ) didiskualifikasi. Dalam satu transaksi
--            SP mengubah status tim, memberi Walkover pada semua pertandingan aktifnya, dan memajukan
--            lawannya (RRQ) ke Upper Semifinal. Tim yang didiskualifikasi langsung gugur dan TIDAK
--            masuk Lower Bracket (slot Lower Bracket match 18 tetap kosong).
SET @qf2    = (SELECT id_pertandingan FROM pertandingan WHERE posisi_bracket LIKE '%Quarterfinal%' ORDER BY id_pertandingan LIMIT 1 OFFSET 1);
SET @tim_dq = (SELECT id_tim_b FROM pertandingan WHERE id_pertandingan = @qf2);

SELECT tag_tim AS tim_yang_akan_didiskualifikasi, status_tim FROM tim WHERE id_tim = @tim_dq;

CALL sp_diskualifikasi_tim(@tim_dq);

SELECT p.id_pertandingan AS id, p.posisi_bracket, ta.tag_tim AS tim_a, tb.tag_tim AS tim_b,
       tw.tag_tim AS pemenang, p.skor_map_a, p.skor_map_b, p.status_match
  FROM pertandingan p
  LEFT JOIN tim ta ON ta.id_tim = p.id_tim_a
  LEFT JOIN tim tb ON tb.id_tim = p.id_tim_b
  LEFT JOIN tim tw ON tw.id_tim = p.id_pemenang
 WHERE p.id_pertandingan IN (@qf2,
        (SELECT next_match_win_id  FROM pertandingan WHERE id_pertandingan = @qf2),
        (SELECT next_match_lose_id FROM pertandingan WHERE id_pertandingan = @qf2))
 ORDER BY p.id_pertandingan;

SELECT tag_tim, status_tim FROM tim WHERE id_tim = @tim_dq;

-- [6.5] Kondisi bagan Playoffs saat ini
SELECT p.id_pertandingan AS id, p.posisi_bracket, ta.tag_tim AS tim_a, tb.tag_tim AS tim_b,
       tw.tag_tim AS pemenang, p.status_match
  FROM pertandingan p
  LEFT JOIN tim ta ON ta.id_tim = p.id_tim_a
  LEFT JOIN tim tb ON tb.id_tim = p.id_tim_b
  LEFT JOIN tim tw ON tw.id_tim = p.id_pemenang
 WHERE p.tahap_turnamen = 'Playoffs'
 ORDER BY p.id_pertandingan;


-- =====================================================================================
-- BAGIAN 7 - PENUTUP
-- SAMPAIKAN: Studi kasus menunjukkan seluruh komponen bekerja bersama: constraint dan trigger menjaga
--            validitas data, stored procedure menjalankan proses bisnis secara atomik, function
--            dan view menyajikan informasi turunan tanpa menyimpan data ganda.
-- Untuk mengulang demo dari awal: DROP DATABASE IF EXISTS vct_pacific_stage1_2026; lalu jalankan ulang
-- 01_ddl.sql sampai 07_sp_unik.sql, lalu BAGIAN 0.
-- =====================================================================================
SELECT 'Demo selesai' AS status;
