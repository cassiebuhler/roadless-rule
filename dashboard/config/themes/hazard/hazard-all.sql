-- Generated from hazard.sql by dashboard/scripts/make_all_sql.py; edit that file, not this one.
-- ">40% of inventoried roadless areas … have high or very high wildfire hazard potential."
--
-- Numerator: WHP 2023 classified, classes 4 (High) and 5 (Very High), CONUS. The DEIS counts the
-- same classes on total acres, non-burnable included (Table 22). WHP's Alaska classes use their
-- own breaks and cannot be pooled with CONUS; on Forest Service land in Alaska no acres are High
-- or Very High, so Alaska adds to denominators only.
--
-- The same numerator over six denominators: the DEIS's ">40%" is the PAE without Alaska.
-- Acres are published ACRES spread over each polygon's res-10 cells; each cell takes the class
-- of its res-9 parent (WHP's native hex resolution). PAE is rebuilt as in bases.sql.
WITH ira AS (
    SELECT _cng_fid, STATE, REGION, FOREST, h0, h8, h9, h10,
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
whp AS (
    SELECT h0, h9, whp_class FROM read_parquet('s3://public-fire/whp-2023-classified-conus/hex/h0=*/data_0.parquet')
),
f AS (
    SELECT c.id, c.w,
           c.STATE = 'AK' AS ak,
           c.STATE NOT IN ('ID', 'CO') AS rule,
           c.STATE NOT IN ('ID', 'CO') AND n.h10 IS NOT NULL AND d.h10 IS NULL AS pae,
           COALESCE(x.whp_class IN (4, 5), false) AS hv
    FROM cells c
    LEFT JOIN nfs n USING (h0, h10)
    LEFT JOIN des d USING (h0, h10)
    LEFT JOIN whp x USING (h0, h9)
)
SELECT id,
       COALESCE(SUM(w) FILTER (WHERE pae AND hv), 0) AS hv_pae_acres,
       COALESCE(SUM(w) FILTER (WHERE rule AND hv), 0) AS hv_rule_acres,
       COALESCE(SUM(w) FILTER (WHERE hv), 0) AS hv_all_acres,
       SUM(w) FILTER (WHERE pae AND hv) / NULLIF(SUM(w) FILTER (WHERE pae AND NOT ak), 0) AS share_pae_noak,
       SUM(w) FILTER (WHERE pae AND hv) / NULLIF(SUM(w) FILTER (WHERE pae), 0) AS share_pae_all,
       SUM(w) FILTER (WHERE rule AND hv) / NULLIF(SUM(w) FILTER (WHERE rule AND NOT ak), 0) AS share_rule_noak,
       SUM(w) FILTER (WHERE rule AND hv) / NULLIF(SUM(w) FILTER (WHERE rule), 0) AS share_rule_all,
       SUM(w) FILTER (WHERE hv) / NULLIF(SUM(w) FILTER (WHERE NOT ak), 0) AS share_all_noak,
       SUM(w) FILTER (WHERE hv) / SUM(w) AS share_all_all
FROM f
GROUP BY id
