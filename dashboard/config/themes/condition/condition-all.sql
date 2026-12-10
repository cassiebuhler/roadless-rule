-- Generated from condition.sql by dashboard/scripts/make_all_sql.py; edit that file, not this one.
-- Departure of vegetation from its historical range, in roadless areas and on other Forest
-- Service land.
--
-- LANDFIRE 2024 Vegetation Condition Class (VCC), 30 m, hexed to res 10. Classes 1–2 = low
-- departure (VCC I), 3–4 = moderate (II), 5–6 = high (III). Unrated codes (111, 112, 120, 132,
-- 180: water, snow, barren, developed, agriculture) leave the denominator, so shares are of rated
-- land. LANDFIRE covers CONUS only, so Alaska is left out on both sides.
-- "Other Forest Service land": surface ownership outside every roadless area, in the Forest
-- Service regions of the roadless areas in view. Shares are of rated cells.
WITH ira AS (
    SELECT _cng_fid, STATE, REGION, FOREST, h0, h8, h10
    FROM read_parquet('s3://public-usfs/roadless-areas-2001/hex/h0=*/data_0.parquet')
),
cells AS (SELECT CASE '{{KIND}}' WHEN 'usstate' THEN STATE WHEN 'forest' THEN replace(FOREST, '&', 'and') ELSE CAST(REGION AS VARCHAR) END AS id, i.* FROM ira i),
inside AS (SELECT DISTINCT id, h0, h10 FROM cells WHERE STATE <> 'AK'),
regs AS (SELECT DISTINCT id, REGION FROM cells WHERE REGION <> 10),
outside AS (
    SELECT DISTINCT h0, h10, CAST(REGION AS INTEGER) AS REGION
    FROM read_parquet('s3://public-usfs/nfs-surface-ownership/hex/h0=*/data_0.parquet')
    ANTI JOIN (SELECT DISTINCT h0, h10 FROM ira) USING (h0, h10)
    WHERE OWNERCLASS = 'USDA FOREST SERVICE' AND CAST(REGION AS INTEGER) IN (SELECT REGION FROM regs)
),
v AS (
    SELECT h0, h10, vcc
    FROM read_parquet('s3://public-landfire/landfire-2024-vcc/hex/h0=*/data_0.parquet')
    WHERE vcc BETWEEN 1 AND 6
),
in_m AS (
    SELECT i.id, COUNT(*) AS n, COUNT(*) FILTER (WHERE vcc <= 2) AS low,
           COUNT(*) FILTER (WHERE vcc IN (3, 4)) AS moderate, COUNT(*) FILTER (WHERE vcc >= 5) AS high
    FROM inside i JOIN v USING (h0, h10) GROUP BY i.id
),
out_r AS (
    SELECT o.REGION, COUNT(*) AS n, COUNT(*) FILTER (WHERE vcc <= 2) AS low,
           COUNT(*) FILTER (WHERE vcc IN (3, 4)) AS moderate, COUNT(*) FILTER (WHERE vcc >= 5) AS high
    FROM outside o JOIN v USING (h0, h10) GROUP BY o.REGION
),
out_m AS (
    SELECT r.id, SUM(n) AS n, SUM(low) AS low, SUM(moderate) AS moderate, SUM(high) AS high
    FROM regs r JOIN out_r o USING (REGION) GROUP BY r.id
),
sides AS (
    SELECT id, 'inside' AS side, 'Inventoried roadless areas' AS label, 1 AS ord, * EXCLUDE (id) FROM in_m
    UNION ALL
    SELECT id, 'outside', 'Other Forest Service land, same regions', 2, * EXCLUDE (id) FROM out_m
)
SELECT id, side, label, ord,
       low / NULLIF(n, 0) AS low_share,
       moderate / NULLIF(n, 0) AS moderate_share,
       high / NULLIF(n, 0) AS high_share
FROM sides
ORDER BY id, ord
