-- Generated from treatments.sql by dashboard/scripts/make_all_sql.py; edit that file, not this one.
-- "Only 5% of those areas have received hazardous fuels reduction treatments since 2014."
--
-- DEIS Vol I p. 94: FACTS, completed, fiscal years 2014–2024, over the PAE. The DEIS publishes
-- neither the activity codes it counted nor whether overlapping records were dissolved to a
-- footprint or summed, so this shows four code sets both ways:
--   footprint  each acre once, however many times it was treated
--   summed     each record's acres, so ground treated twice counts twice
-- Code sets: FACTS FUELS_KEYPOINT_AREA 3 = primary fuels reduction, 6 = secondary (which takes in
-- commercial and precommercial thinning); FACTS codes 1117/1118 = wildfire recorded as an activity.
-- Acres are published roadless ACRES spread over each polygon's res-10 cells; PAE as in bases.sql.
WITH ira AS (
    SELECT _cng_fid, STATE, REGION, FOREST, h0, h8, h10,
           ACRES / COUNT(*) OVER (PARTITION BY _cng_fid) AS w
    FROM read_parquet('s3://public-usfs/roadless-areas-2001/hex/h0=*/data_0.parquet')
),
cells AS (SELECT CASE '{{KIND}}' WHEN 'usstate' THEN STATE WHEN 'forest' THEN replace(FOREST, '&', 'and') ELSE CAST(REGION AS VARCHAR) END AS id, i.* FROM ira i),
nfs AS (
    SELECT DISTINCT h0, h10 FROM read_parquet('s3://public-usfs/nfs-surface-ownership/hex/h0=*/data_0.parquet')
    WHERE OWNERCLASS = 'USDA FOREST SERVICE'
),
des AS (
    SELECT DISTINCT h0, h10 FROM read_parquet('s3://public-padus/padus-4-1/combined/hex/h0=*/data_0.parquet')
    WHERE Des_Tp IN ('WA', 'WSA', 'WSR')
),
pae AS (
    SELECT c.id, c.h0, c.h10, c.w
    FROM cells c SEMI JOIN nfs USING (h0, h10) ANTI JOIN des USING (h0, h10)
    WHERE c.STATE NOT IN ('ID', 'CO')
),
t AS (
    SELECT h0, h10, FUELS_KEYPOINT_AREA AS kp, ACTIVITY_CODE AS code
    FROM read_parquet('s3://public-facts/common-attributes-2026-06/hex/h0=*/data_0.parquet')
    WHERE FISCAL_YEAR_COMPLETED BETWEEN 2014 AND 2024 AND DATE_COMPLETED IS NOT NULL
),
tc AS (
    SELECT h0, h10,
           COUNT(*) FILTER (WHERE kp = '3') AS n_primary,
           COUNT(*) FILTER (WHERE kp IN ('3', '6')) AS n_fuels,
           COUNT(*) FILTER (WHERE kp IN ('3', '6') OR code IN ('1117', '1118')) AS n_fuels_wf,
           COUNT(*) AS n_all
    FROM t SEMI JOIN (SELECT DISTINCT h0, h10 FROM pae) USING (h0, h10)
    GROUP BY h0, h10
),
a AS (
    SELECT p.id, SUM(p.w) AS pae_acres,
           SUM(p.w) FILTER (WHERE n_primary > 0) AS fp_primary, SUM(p.w * n_primary) AS sum_primary,
           SUM(p.w) FILTER (WHERE n_fuels > 0) AS fp_fuels, SUM(p.w * n_fuels) AS sum_fuels,
           SUM(p.w) FILTER (WHERE n_fuels_wf > 0) AS fp_fuels_wf, SUM(p.w * n_fuels_wf) AS sum_fuels_wf,
           SUM(p.w) FILTER (WHERE n_all > 0) AS fp_all, SUM(p.w * n_all) AS sum_all
    FROM pae p LEFT JOIN tc USING (h0, h10)
    GROUP BY p.id
),
sets(code_set, label, ord) AS (VALUES
    ('primary', 'Primary fuels reduction only', 1),
    ('fuels', 'Primary and secondary fuels reduction', 2),
    ('fuels_wf', 'Fuels reduction plus wildfire recorded in FACTS', 3),
    ('all', 'Every completed FACTS activity', 4)
)
SELECT a.id, s.code_set, s.label, s.ord,
       COALESCE(CASE s.code_set WHEN 'primary' THEN fp_primary WHEN 'fuels' THEN fp_fuels
                                WHEN 'fuels_wf' THEN fp_fuels_wf ELSE fp_all END, 0) AS footprint_acres,
       COALESCE(CASE s.code_set WHEN 'primary' THEN sum_primary WHEN 'fuels' THEN sum_fuels
                                WHEN 'fuels_wf' THEN sum_fuels_wf ELSE sum_all END, 0) AS summed_acres,
       COALESCE(CASE s.code_set WHEN 'primary' THEN fp_primary WHEN 'fuels' THEN fp_fuels
                                WHEN 'fuels_wf' THEN fp_fuels_wf ELSE fp_all END, 0) / NULLIF(pae_acres, 0) AS footprint_share,
       COALESCE(CASE s.code_set WHEN 'primary' THEN sum_primary WHEN 'fuels' THEN sum_fuels
                                WHEN 'fuels_wf' THEN sum_fuels_wf ELSE sum_all END, 0) / NULLIF(pae_acres, 0) AS summed_share
FROM a CROSS JOIN sets s
ORDER BY a.id, s.ord
