-- Generated from ignitions.sql by dashboard/scripts/make_all_sql.py; edit that file, not this one.
-- Wildfire ignitions in roadless areas, against other Forest Service land, by cause.
--
-- FPA-FOD 7th edition, 1992–2024 (33 years): every reported ignition, located to about 1 km, so
-- a point near a roadless boundary can fall on the wrong side. Rates are ignitions per
-- 1,000 km² per year, using H3 cell area on both sides. Cause is NWCG_CAUSE_CLASSIFICATION;
-- "Undetermined" holds missing and unspecified causes.
-- "Other Forest Service land": surface ownership outside every roadless area, in the Forest
-- Service regions of the roadless areas in view. It is mostly roaded land, so the comparison
-- bears on what roads bring, but it is not a controlled comparison: the two differ in terrain,
-- elevation and vegetation as well as roads.
WITH ira AS (
    SELECT _cng_fid, STATE, REGION, FOREST, h0, h8, h10
    FROM read_parquet('s3://public-usfs/roadless-areas-2001/hex/h0=*/data_0.parquet')
),
cells AS (SELECT CASE '{{KIND}}' WHEN 'usstate' THEN STATE WHEN 'forest' THEN replace(FOREST, '&', 'and') ELSE CAST(REGION AS VARCHAR) END AS id, i.* FROM ira i),
inside AS (SELECT DISTINCT id, h0, h10 FROM cells),
regs AS (SELECT DISTINCT id, REGION FROM cells),
outside AS (
    SELECT DISTINCT h0, h10, CAST(REGION AS INTEGER) AS REGION
    FROM read_parquet('s3://public-usfs/nfs-surface-ownership/hex/h0=*/data_0.parquet')
    ANTI JOIN (SELECT DISTINCT h0, h10 FROM ira) USING (h0, h10)
    WHERE OWNERCLASS = 'USDA FOREST SERVICE' AND CAST(REGION AS INTEGER) IN (SELECT REGION FROM regs)
),
fires AS (
    SELECT h0, h10,
           COUNT(DISTINCT _cng_fid) FILTER (WHERE NWCG_CAUSE_CLASSIFICATION = 'Human') AS human,
           COUNT(DISTINCT _cng_fid) FILTER (WHERE NWCG_CAUSE_CLASSIFICATION = 'Natural') AS nat,
           COUNT(DISTINCT _cng_fid) FILTER (WHERE NWCG_CAUSE_CLASSIFICATION NOT IN ('Human', 'Natural')) AS other
    FROM read_parquet('s3://public-fire/fpa-fod-1992-2024/hex/h0=*/data_0.parquet')
    GROUP BY h0, h10
),
cell_m AS (
    SELECT h0, h10, h3_cell_area(h10, 'km^2') AS km2,
           COALESCE(f.human, 0) AS human, COALESCE(f.nat, 0) AS nat, COALESCE(f.other, 0) AS other
    FROM (SELECT DISTINCT h0, h10 FROM inside UNION SELECT h0, h10 FROM outside) c
    LEFT JOIN fires f USING (h0, h10)
),
in_m AS (
    SELECT i.id, SUM(km2) AS km2, SUM(human) AS human, SUM(nat) AS nat, SUM(other) AS other
    FROM inside i JOIN cell_m m USING (h0, h10) GROUP BY i.id
),
out_r AS (
    SELECT o.REGION, SUM(km2) AS km2, SUM(human) AS human, SUM(nat) AS nat, SUM(other) AS other
    FROM outside o JOIN cell_m m USING (h0, h10) GROUP BY o.REGION
),
out_m AS (
    SELECT r.id, SUM(km2) AS km2, SUM(human) AS human, SUM(nat) AS nat, SUM(other) AS other
    FROM regs r JOIN out_r o USING (REGION) GROUP BY r.id
),
sides AS (
    SELECT id, 'inside' AS side, 'Inventoried roadless areas' AS label, 1 AS ord, * EXCLUDE (id) FROM in_m
    UNION ALL
    SELECT id, 'outside', 'Other Forest Service land, same regions', 2, * EXCLUDE (id) FROM out_m
)
SELECT id, side, label, ord,
       human + nat + other AS ignitions,
       human / NULLIF(km2, 0) * 1000 / 33 AS human_rate,
       nat / NULLIF(km2, 0) * 1000 / 33 AS natural_rate,
       other / NULLIF(km2, 0) * 1000 / 33 AS other_rate,
       human / NULLIF(human + nat + other, 0) AS human_share
FROM sides
ORDER BY id, ord
