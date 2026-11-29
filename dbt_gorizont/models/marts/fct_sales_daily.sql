{{ config(
    materialized='incremental',
    unique_key=['date_key', 'store_key', 'product_key']
) }}

-- 1. Собираем позиции чеков из Data Vault (Хабы + Линки + Сателлиты)
WITH dv_sales AS (
    SELECT
        TO_CHAR(st.transaction_datetime, 'YYYYMMDD')::integer AS date_key,
        hs.store_id,
        hp.product_id,
        ht.transaction_id,
        ss.amount AS item_amount,
        st.total_amount AS receipt_total_amount
    FROM {{ ref('link_sale') }} ls
    JOIN {{ ref('hub_transaction') }} ht ON ls.hk_transaction_id = ht.hk_transaction_id
    JOIN {{ ref('hub_product') }} hp ON ls.hk_product_id = hp.hk_product_id
    JOIN {{ ref('link_transaction_store') }} lts ON ht.hk_transaction_id = lts.hk_transaction_id
    JOIN {{ ref('hub_store') }} hs ON lts.hk_store_id = hs.hk_store_id
    JOIN {{ ref('sat_sale') }} ss ON ls.hk_sale_id = ss.hk_sale_id
    JOIN {{ ref('sat_transaction_details') }} st ON ht.hk_transaction_id = st.hk_transaction_id
    {% if is_incremental() %}
    WHERE TO_CHAR(st.transaction_datetime, 'YYYYMMDD')::integer >= (
        SELECT COALESCE(MAX(date_key), 19000101) FROM {{ this }}
    )
    {% endif %}
),

-- 2. Агрегация до уровня (День, Магазин, Товар)
aggregated AS (
    SELECT
        date_key,
        store_id,
        product_id,
        SUM(item_amount)::numeric(12,2) AS sum_sales,
        COUNT(DISTINCT transaction_id)::integer AS num_transactions,
        (SUM(receipt_total_amount) / NULLIF(COUNT(DISTINCT transaction_id), 0))::numeric(10,2) AS avg_transaction_amount
    FROM dv_sales
    GROUP BY date_key, store_id, product_id
)

-- 3. Подтягиваем суррогатные ключи измерений (Star Schema)
SELECT
    a.date_key,
    ds.store_key,
    dp.product_key,
    a.sum_sales,
    a.num_transactions,
    a.avg_transaction_amount
FROM aggregated a
JOIN {{ ref('dim_store') }} ds ON a.store_id = ds.store_id AND ds.is_current = TRUE
JOIN {{ ref('dim_product') }} dp ON a.product_id = dp.product_id AND dp.is_current = TRUE
