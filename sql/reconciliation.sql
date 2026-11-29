-- Сверка контрольной суммы продаж (Reconciliation) между stg и витриной marts за вчерашний день
WITH stg_check AS (
    SELECT COALESCE(SUM(amount), 0) AS stg_total_sales
    FROM stg.sales
    WHERE DATE(datetime) = CURRENT_DATE - INTERVAL '1 day'
),
mart_check AS (
    SELECT COALESCE(SUM(f.sum_sales), 0) AS mart_total_sales
    FROM marts.fct_sales_daily f
    JOIN marts.dim_calendar c ON f.date_key = c.date_key
    WHERE c.full_date = CURRENT_DATE - INTERVAL '1 day'
),
hub_duplicates AS (
    SELECT COUNT(*) AS dup_count
    FROM (
        SELECT hk_transaction_id FROM core.hub_transaction GROUP BY hk_transaction_id HAVING COUNT(*) > 1
        UNION ALL
        SELECT hk_product_id FROM core.hub_product GROUP BY hk_product_id HAVING COUNT(*) > 1
        UNION ALL
        SELECT hk_store_id FROM core.hub_store GROUP BY hk_store_id HAVING COUNT(*) > 1
    ) d
)
SELECT 
    s.stg_total_sales,
    m.mart_total_sales,
    (s.stg_total_sales - m.mart_total_sales) AS discrepancy,
    h.dup_count AS hub_duplicates_count,
    CASE 
        WHEN (s.stg_total_sales - m.mart_total_sales) = 0 AND h.dup_count = 0 THEN 'OK'
        ELSE 'ERROR'
    END AS status
FROM stg_check s
CROSS JOIN mart_check m
CROSS JOIN hub_duplicates h;
