-- Generated from classes.sql by dashboard/scripts/make_all_sql.py; edit that file, not this one.
-- Every WHP 2023 class over the PAE outside Alaska: the DEIS's denominator for ">40%".
-- Non-burnable and water stay in the denominator, as in the DEIS. Shares are of the PAE
-- outside Alaska; acres are published ACRES spread over each polygon's res-10 cells.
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
    SELECT c.id, c.w, COALESCE(x.whp_class, 0) AS cls
    FROM cells c
    SEMI JOIN nfs USING (h0, h10)
    ANTI JOIN des USING (h0, h10)
    LEFT JOIN whp x USING (h0, h9)
    WHERE c.STATE NOT IN ('ID', 'CO', 'AK')
),
classes(cls, label, ord) AS (VALUES
    (5, 'Very high', 1), (4, 'High', 2), (3, 'Moderate', 3), (2, 'Low', 4), (1, 'Very low', 5),
    (6, 'Non-burnable', 6), (7, 'Water', 7), (0, 'No WHP data', 8)
),
t AS (SELECT id, cls, SUM(w) AS acres FROM f GROUP BY id, cls)
SELECT t.id, k.label, k.ord, t.acres, t.acres / SUM(t.acres) OVER (PARTITION BY t.id) AS share
FROM t JOIN classes k USING (cls)
ORDER BY t.id, k.ord
