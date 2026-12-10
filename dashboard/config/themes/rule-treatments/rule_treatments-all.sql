-- Generated from rule_treatments.sql by dashboard/scripts/make_all_sql.py; edit that file, not this one.
-- Fuels treatments completed inside roadless areas under the 2001 rule, against other Forest
-- Service land. The 2001 rule permits cutting of generally small-diameter timber to reduce the
-- risk of uncharacteristic wildfire (36 CFR 294.13(b)(1)(ii)) and does not restrict prescribed fire.
--
-- FACTS, completed, fiscal years 2014–2024, as in the treatments claim: share of land with at
-- least one record (footprint). FUELS_KEYPOINT_AREA 3 = primary fuels reduction, 6 = secondary.
-- "Other Forest Service land": surface ownership outside every roadless area, in the Forest
-- Service regions of the roadless areas in view. Shares use H3 cell area on both sides.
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
t AS (
    SELECT h0, h10, bool_or(FUELS_KEYPOINT_AREA = '3') AS primary_fuels, bool_or(FUELS_KEYPOINT_AREA IN ('3', '6')) AS any_fuels
    FROM read_parquet('s3://public-facts/common-attributes-2026-06/hex/h0=*/data_0.parquet')
    WHERE FISCAL_YEAR_COMPLETED BETWEEN 2014 AND 2024 AND DATE_COMPLETED IS NOT NULL
    GROUP BY h0, h10
),
cell_m AS (
    SELECT h0, h10, h3_cell_area(h10, 'km^2') AS km2,
           COALESCE(t.primary_fuels, false) AS primary_fuels, COALESCE(t.any_fuels, false) AS any_fuels
    FROM (SELECT DISTINCT h0, h10 FROM inside UNION SELECT h0, h10 FROM outside) c
    LEFT JOIN t USING (h0, h10)
),
in_m AS (
    SELECT i.id, SUM(m.km2) AS km2, SUM(m.km2) FILTER (WHERE m.primary_fuels) AS p_km2, SUM(m.km2) FILTER (WHERE m.any_fuels) AS f_km2
    FROM inside i JOIN cell_m m USING (h0, h10) GROUP BY i.id
),
out_r AS (
    SELECT o.REGION, SUM(m.km2) AS km2, SUM(m.km2) FILTER (WHERE m.primary_fuels) AS p_km2, SUM(m.km2) FILTER (WHERE m.any_fuels) AS f_km2
    FROM outside o JOIN cell_m m USING (h0, h10) GROUP BY o.REGION
),
out_m AS (
    SELECT r.id, SUM(o.km2) AS km2, SUM(o.p_km2) AS p_km2, SUM(o.f_km2) AS f_km2
    FROM regs r JOIN out_r o USING (REGION) GROUP BY r.id
),
sides AS (
    SELECT id, 'inside' AS side, 'Inventoried roadless areas' AS label, 1 AS ord, * EXCLUDE (id) FROM in_m
    UNION ALL
    SELECT id, 'outside', 'Other Forest Service land, same regions', 2, * EXCLUDE (id) FROM out_m
)
SELECT id, side, label, ord,
       COALESCE(p_km2, 0) / NULLIF(km2, 0) AS primary_share,
       COALESCE(f_km2, 0) / NULLIF(km2, 0) AS fuels_share
FROM sides
ORDER BY id, ord
