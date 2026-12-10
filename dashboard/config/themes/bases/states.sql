-- Roadless acres by state, split into the rule-affected areas and Idaho and Colorado, which
-- have their own state rules and are outside the proposal. Acres are published ACRES spread
-- evenly over each polygon's res-10 cells (see bases.sql).
WITH ira AS (
    SELECT _cng_fid, STATE, REGION, FOREST, h0, h8, h10,
           ACRES / COUNT(*) OVER (PARTITION BY _cng_fid) AS w
    FROM read_parquet('s3://public-usfs/roadless-areas-2001/hex/h0=*/data_0.parquet')
),
cells AS (SELECT 'area' AS id, i.* FROM ira i SEMI JOIN ({{AOI10}}) a USING (h0, h8, h10)) -- @cells
SELECT id, STATE AS state,
       CASE WHEN STATE IN ('ID', 'CO') THEN 0 ELSE SUM(w) END AS rule_acres,
       CASE WHEN STATE IN ('ID', 'CO') THEN SUM(w) ELSE 0 END AS idco_acres
FROM cells
GROUP BY id, STATE
ORDER BY id, SUM(w) DESC
