-- Generated from roads.sql by dashboard/scripts/make_all_sql.py; edit that file, not this one.
-- "More than a quarter of these lands — 11.3 million acres — are already near existing roads."
--
-- Numerators come from ira-road-proximity: true-geometry acres of each roadless polygon within
-- a buffer of a road set, on two bases (the whole polygon, and its PAE part). Roads are unioned
-- before buffering. The DEIS buffered 0.5 mile of "NFS roads and other authorized public roads"
-- against the PAE (11.3M, 28.3%); the Economic Analysis gives 13.3M (30.8%) against the
-- rule-affected base, and 22.3M within 1 mile. No layer includes temporary roads.
--
-- A polygon counts in proportion to its cells in the area (1 for a whole forest or state).
-- Denominators: PAE and rule-affected acres from the cells, as in bases.sql.
WITH ira AS (
    SELECT _cng_fid, STATE, REGION, FOREST, h0, h8, h10,
           ACRES / COUNT(*) OVER (PARTITION BY _cng_fid) AS w,
           COUNT(*) OVER (PARTITION BY _cng_fid) AS n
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
    SELECT c.id, c.w,
           c.STATE NOT IN ('ID', 'CO') AS rule,
           c.STATE NOT IN ('ID', 'CO') AND n.h10 IS NOT NULL AND d.h10 IS NULL AS pae
    FROM cells c
    LEFT JOIN nfs n USING (h0, h10)
    LEFT JOIN des d USING (h0, h10)
),
den AS (
    SELECT id, SUM(w) FILTER (WHERE pae) AS pae_acres, SUM(w) FILTER (WHERE rule) AS rule_acres
    FROM f GROUP BY id
),
poly AS (SELECT id, _cng_fid, COUNT(*) / ANY_VALUE(n) AS frac FROM cells GROUP BY id, _cng_fid),
prox AS (
    SELECT road_stratum, d_m, _cng_fid, acres_within, pae_acres_within
    FROM read_parquet('s3://public-usfs/ira-road-proximity.parquet')
    WHERE rule_affected AND d_m IN (804.672, 1609.344)
),
num AS (
    SELECT p.id, x.road_stratum,
           SUM(p.frac * x.pae_acres_within) FILTER (WHERE x.d_m = 804.672) AS pae_half,
           SUM(p.frac * x.acres_within) FILTER (WHERE x.d_m = 804.672) AS rule_half,
           SUM(p.frac * x.pae_acres_within) FILTER (WHERE x.d_m = 1609.344) AS pae_mile,
           SUM(p.frac * x.acres_within) FILTER (WHERE x.d_m = 1609.344) AS rule_mile
    FROM poly p JOIN prox x USING (_cng_fid)
    GROUP BY p.id, x.road_stratum
),
strata(road_stratum, label, ord) AS (VALUES
    ('union-deis', 'Forest Service + Census roads (closest to the DEIS road set)', 1),
    ('tiger-drivable', 'Census TIGER roads, drivable classes', 2),
    ('roadcore-all', 'Forest Service roads, all maintenance levels', 3),
    ('roadcore-ml2to5', 'Forest Service roads, closed level-1 roads left out', 4)
)
SELECT d.id, s.road_stratum AS stratum, s.label, s.ord,
       COALESCE(m.pae_half, 0) AS pae_half_acres,
       COALESCE(m.pae_half, 0) / NULLIF(d.pae_acres, 0) AS pae_half_share,
       COALESCE(m.rule_half, 0) AS rule_half_acres,
       COALESCE(m.rule_half, 0) / NULLIF(d.rule_acres, 0) AS rule_half_share,
       COALESCE(m.pae_mile, 0) / NULLIF(d.pae_acres, 0) AS pae_mile_share,
       COALESCE(m.rule_mile, 0) AS rule_mile_acres,
       COALESCE(m.rule_mile, 0) / NULLIF(d.rule_acres, 0) AS rule_mile_share
FROM den d
CROSS JOIN strata s
LEFT JOIN num m ON m.id = d.id AND m.road_stratum = s.road_stratum
ORDER BY d.id, s.ord
