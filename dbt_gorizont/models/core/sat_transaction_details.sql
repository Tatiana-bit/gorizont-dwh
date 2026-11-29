{{ config(materialized='incremental', unique_key=['hk_transaction_id', 'load_date']) }}

-- Вычисляем общую сумму чека как сумму amount по всем позициям
SELECT
    hk_transaction_id,
    MIN(datetime) AS transaction_datetime,
    SUM(amount) AS total_amount,
    MAX(load_date) AS load_date,
    record_source
FROM {{ ref('stg_sales') }}
{% if is_incremental() %}
WHERE load_date >= (SELECT COALESCE(MAX(load_date), '1900-01-01') FROM {{ this }})
{% endif %}
GROUP BY hk_transaction_id, record_source
