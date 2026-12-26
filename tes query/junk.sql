-- [1.4] Kasus yang sedang berlangsung: RRQ vs VL
--  Match ini berformat Bo3 dan map pertama sudah dimenangkan RRQ (skor map 1-0).
SET @rrq   = (SELECT id_tim FROM tim WHERE tag_tim = 'RRQ');
SET @vl    = (SELECT id_tim FROM tim WHERE tag_tim = 'VL');
SET @match = (SELECT id_pertandingan FROM pertandingan
               WHERE tahap_turnamen = 'Group Stage'
                 AND ((id_tim_a = @rrq AND id_tim_b = @vl) OR (id_tim_a = @vl AND id_tim_b = @rrq))
               LIMIT 1);

SELECT @rrq AS id_rrq, @vl AS id_vl, @match AS id_match_rrq_vs_vl;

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




-- [2.4] [DITOLAK] Menambah tim dengan grup yang tidak valid  (CHECK constraint ck_tim_grup)
-- Grup hanya boleh Alpha atau Omega; pelanggaran ditolak langsung oleh DBMS.
-- DITOLAK, kode 3819 (check constraint dilanggar).
CALL sp_demo_coba('INSERT INTO tim (nama_tim, tag_tim, negara_asal, grup) VALUES (''Tim Uji'', ''UJI'', ''Indonesia'', ''Beta'')');

-- [2.5] [DITOLAK] Menghapus tim yang masih punya pemain dan pertandingan  (sp_delete_tim)
-- Integritas referensial dijaga: data master yang sedang dipakai tidak boleh dihapus.
-- DITOLAK, pesan "Tim masih memiliki pemain, hapus atau pindahkan pemain dulu".
CALL sp_demo_coba('CALL sp_delete_tim(@rrq)');



-- [3.2] Skor map pertandingan berubah otomatis  (trigger trg_update_skor_map_match)
-- Trigger AFTER INSERT pada detail_map menambah skor RRQ dari 1 menjadi 2.
-- Skor_map_a = 2, skor_map_b = 0, status masih Berlangsung (belum ditutup).
SELECT id_pertandingan, skor_map_a, skor_map_b, status_match FROM pertandingan WHERE id_pertandingan = @match;



-- [3.9] [DITOLAK] Menutup pertandingan yang sama untuk kedua kali
-- DITOLAK, pesan "Pertandingan ini sudah berstatus Selesai atau Walkover".
CALL sp_demo_coba('CALL sp_finalisasi_match(@match)');

-- [5.2] [DITOLAK] Seeding Playoffs sebelum Group Stage selesai  (SP unik 2: sp_seeding_playoffs)
-- Seeding hanya boleh dilakukan setelah seluruh Group Stage selesai.
-- DITOLAK, pesan "Seeding gagal: Masih ada pertandingan Group Stage yang belum selesai".
CALL sp_demo_coba('CALL sp_seeding_playoffs()');