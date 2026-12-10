-- Generated from bases.sql by dashboard/scripts/make_all_sql.py; edit that file, not this one.
-- The acreage bases behind the proposal's percentages, for the roadless areas in view.
--
-- Each roadless polygon's published ACRES is spread evenly over its own H3 res-10 cells (w), so
-- any set of cells adds up to published acres: over every polygon this is 58,419,694 exactly.
-- Never total h3_cell_area() for acres; it overstates by about 28%.
--
-- PAE (the DEIS "potentially affected environment", Table 12) is rebuilt as rule-affected
-- cells (outside Idaho and Colorado) on Forest Service surface ownership, less PAD-US 4.1
-- wilderness (WA), wilderness study areas (WSA) and wild and scenic rivers (WSR).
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
f AS (
    SELECT c.id, c.w, c.STATE,
           c.STATE NOT IN ('ID', 'CO') AS rule,
           c.STATE NOT IN ('ID', 'CO') AND n.h10 IS NOT NULL AS on_nfs,
           c.STATE NOT IN ('ID', 'CO') AND n.h10 IS NOT NULL AND d.h10 IS NULL AS pae,
           c.STATE IN ('AK', 'AZ', 'CA', 'MT', 'NV', 'NM', 'OR', 'UT', 'WA', 'WY') AS west10
    FROM cells c
    LEFT JOIN nfs n USING (h0, h10)
    LEFT JOIN des d USING (h0, h10)
)
SELECT id,
       SUM(w) AS all_acres,
       COALESCE(SUM(w) FILTER (WHERE NOT rule), 0) AS idco_acres,
       COALESCE(SUM(w) FILTER (WHERE rule), 0) AS rule_acres,
       COALESCE(SUM(w) FILTER (WHERE on_nfs), 0) AS nfs_acres,
       COALESCE(SUM(w) FILTER (WHERE pae), 0) AS pae_acres,
       -- "More than 95% … in 10 Western states": the share depends on the base
       SUM(w) FILTER (WHERE rule AND west10) / NULLIF(SUM(w) FILTER (WHERE rule), 0) AS west10_share_rule,
       SUM(w) FILTER (WHERE west10) / SUM(w) AS west10_share_all,
       SUM(w) FILTER (WHERE rule AND STATE = 'AK') / NULLIF(SUM(w) FILTER (WHERE rule), 0) AS ak_share_rule
FROM f
GROUP BY id
