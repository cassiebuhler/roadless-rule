-- Generated from structures.sql by dashboard/scripts/make_all_sql.py; edit that file, not this one.
-- Buildings and wildland-urban interface in roadless areas, against other Forest Service land.
--
-- Buildings: WRC 2nd edition Building Count (2022 footprints, every building use), summed over
-- res-10 cells. WUI: SILVIS 2020 blocks flagged intermix or interface (WUIFLAG2020 1 or 2); this is
-- not the HFRA WUI the DEIS used (9.8M acres, 24% of the PAE). Both cover CONUS only, so Alaska is
-- left out on both sides.
-- "Other Forest Service land": surface ownership outside every roadless area, in the Forest
-- Service regions of the roadless areas in view. Rates use H3 cell area on both sides, so the
-- two sides are measured the same way; they are rates, not acreages.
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
b AS (
    SELECT h0, h10, buildingcount
    FROM read_parquet('s3://public-fire/wrc-2-pa-buildingcount-conus/hex/h0=*/data_0.parquet')
),
wui AS (
    SELECT DISTINCT h0, h10 FROM read_parquet('s3://public-wui/wui-2020/hex/h0=*/data_0.parquet')
    WHERE WUIFLAG2020 IN (1, 2)
),
cell_m AS (
    SELECT h0, h10, h3_cell_area(h10, 'km^2') AS km2, COALESCE(b.buildingcount, 0) AS bldg, w.h10 IS NOT NULL AS in_wui
    FROM (SELECT DISTINCT h0, h10 FROM inside UNION SELECT h0, h10 FROM outside) c
    LEFT JOIN b USING (h0, h10) LEFT JOIN wui w USING (h0, h10)
),
in_m AS (
    SELECT i.id, SUM(m.km2) AS km2, SUM(m.bldg) AS bldg, SUM(m.km2) FILTER (WHERE m.in_wui) AS wui_km2
    FROM inside i JOIN cell_m m USING (h0, h10) GROUP BY i.id
),
out_r AS (
    SELECT o.REGION, SUM(m.km2) AS km2, SUM(m.bldg) AS bldg, SUM(m.km2) FILTER (WHERE m.in_wui) AS wui_km2
    FROM outside o JOIN cell_m m USING (h0, h10) GROUP BY o.REGION
),
out_m AS (
    SELECT r.id, SUM(o.km2) AS km2, SUM(o.bldg) AS bldg, SUM(o.wui_km2) AS wui_km2
    FROM regs r JOIN out_r o USING (REGION) GROUP BY r.id
),
sides AS (
    SELECT id, 'inside' AS side, 'Inventoried roadless areas' AS label, 1 AS ord, * EXCLUDE (id) FROM in_m
    UNION ALL
    SELECT id, 'outside', 'Other Forest Service land, same regions', 2, * EXCLUDE (id) FROM out_m
)
SELECT id, side, label, ord,
       bldg AS buildings,
       bldg / NULLIF(km2, 0) * 100 AS buildings_per_100km2,
       COALESCE(wui_km2, 0) / NULLIF(km2, 0) AS wui_share,
       100 * COALESCE(wui_km2, 0) / NULLIF(km2, 0) AS wui_pct
FROM sides
ORDER BY id, ord
