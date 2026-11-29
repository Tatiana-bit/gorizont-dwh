{{ config(materialized='incremental', unique_key='hk_product_id') }}

SELECT DISTINCT
    hk_product_id,
    product_id,
    MIN(load_date) AS load_date,
    record_source
FROM {{ ref('stg_sales') }}
{% if is_incremental() %}
WHERE hk_product_id NOT IN (SELECT hk_product_id FROM {{ this }})
{% endif %}
GROUP BY hk_product_id, product_id, record_source
