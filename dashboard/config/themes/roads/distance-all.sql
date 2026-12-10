-- Generated from distance.sql by dashboard/scripts/make_all_sql.py; edit that file, not this one.
-- Share of the PAE within each buffer distance of a road, for two road sets: the closest
-- reproduction of the DEIS road set, and Forest Service roads without the closed level-1
-- network. The DEIS's "near" is 0.5 mile; the Economic Analysis also reports 1 mile.
-- Numerators: ira-road-proximity (true geometry, PAE part of each polygon); denominator: PAE
-- acres from the cells, as in bases.sql. Distances under 200 m read about 1% low (simplified
-- road lines; see the collection's notes).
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
den AS (
    SELECT c.id, SUM(c.w) AS pae_acres
    FROM cells c SEMI JOIN nfs USING (h0, h10) ANTI JOIN des USING (h0, h10)
    WHERE c.STATE NOT IN ('ID', 'CO')
    GROUP BY c.id
),
poly AS (SELECT id, _cng_fid, COUNT(*) / ANY_VALUE(n) AS frac FROM cells GROUP BY id, _cng_fid),
num AS (
    SELECT p.id, x.d_m,
           SUM(p.frac * x.pae_acres_within) FILTER (WHERE x.road_stratum = 'union-deis') AS deis,
           SUM(p.frac * x.pae_acres_within) FILTER (WHERE x.road_stratum = 'roadcore-ml2to5') AS open_fs
    FROM poly p
    JOIN read_parquet('s3://public-usfs/ira-road-proximity.parquet') x USING (_cng_fid)
    WHERE x.rule_affected AND x.road_stratum IN ('union-deis', 'roadcore-ml2to5')
    GROUP BY p.id, x.d_m
),
-- The Census and combined road sets were buffered from 100 m to 1 mile only.
dist(d_m, label) AS (VALUES
    (100.0, '100 m'), (200.0, '200 m'), (400.0, '400 m'), (804.672, '0.5 mile'),
    (1000.0, '1 km'), (1609.344, '1 mile')
)
SELECT d.id, k.label, k.d_m,
       COALESCE(m.deis, 0) / NULLIF(d.pae_acres, 0) AS deis_share,
       COALESCE(m.open_fs, 0) / NULLIF(d.pae_acres, 0) AS open_fs_share
FROM den d
CROSS JOIN dist k
LEFT JOIN num m ON m.id = d.id AND abs(m.d_m - k.d_m) < 0.01
ORDER BY d.id, k.d_m
