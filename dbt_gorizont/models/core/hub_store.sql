{{ config(materialized='incremental', unique_key='hk_store_id') }}

SELECT DISTINCT
    hk_store_id,
    store_id,
    MIN(load_date) AS load_date,
    record_source
FROM {{ ref('stg_sales') }}
{% if is_incremental() %}
WHERE hk_store_id NOT IN (SELECT hk_store_id FROM {{ this }})
{% endif %}
GROUP BY hk_store_id, store_id, record_source
