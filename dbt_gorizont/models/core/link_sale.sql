{{ config(materialized='incremental', unique_key='hk_sale_id') }}

SELECT DISTINCT
    hk_sale_id,
    hk_transaction_id,
    hk_product_id,
    MIN(load_date) AS load_date,
    record_source
FROM {{ ref('stg_sales') }}
{% if is_incremental() %}
WHERE hk_sale_id NOT IN (SELECT hk_sale_id FROM {{ this }})
{% endif %}
GROUP BY hk_sale_id, hk_transaction_id, hk_product_id, record_source
