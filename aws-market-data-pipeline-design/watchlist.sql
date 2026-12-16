-- Magnificent Seven market data pipeline design | Kadin Kolstad
-- Proposed Amazon Athena queries from section 7 of the design document.
-- These examples were written for the design and have not been run on AWS.
-- The proposed mag7_data table contains one row per symbol and 30-minute window.
-- local_time is the Eastern timestamp and dt is the date partition (YYYY-MM-DD).

-- 1. Rank the latest moves by size, retaining the direction.
SELECT symbol,
       local_time,
       ROUND(total_price_change, 4) AS change_pct,
       CASE
           WHEN total_price_change > 0 THEN 'Up'
           WHEN total_price_change < 0 THEN 'Down'
           ELSE 'Unchanged'
       END AS direction
FROM mag7_data
WHERE local_time = (SELECT MAX(local_time) FROM mag7_data)
ORDER BY ABS(total_price_change) DESC, symbol;

-- 2. Compare volume for the same half hour across 20 earlier trading dates.
-- Skip the latest date and require a match on all 20 previous dates.
SELECT a.symbol,
       a.total_volume,
       ROUND(AVG(b.total_volume), 2) AS average_volume,
       ROUND(a.total_volume / AVG(b.total_volume), 2)
           AS relative_volume
FROM mag7_data a
JOIN mag7_data b
  ON a.symbol = b.symbol
 AND CAST(a.local_time AS TIME) = CAST(b.local_time AS TIME)
WHERE a.local_time = (SELECT MAX(local_time) FROM mag7_data)
  AND b.dt IN (
      SELECT DISTINCT dt
      FROM mag7_data
      ORDER BY dt DESC
      OFFSET 1
      LIMIT 20
  )
GROUP BY a.symbol, a.total_volume
HAVING COUNT(DISTINCT b.dt) = 20
ORDER BY relative_volume DESC;
