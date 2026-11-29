{{ config(materialized='incremental', unique_key=['hk_sale_id', 'load_date']) }}

SELECT
    hk_sale_id,
    SUM(amount) AS amount,
    SUM(quantity) AS quantity,
    MAX(load_date) AS load_date,
    record_source
FROM {{ ref('stg_sales') }}
{% if is_incremental() %}
WHERE load_date >= (SELECT COALESCE(MAX(load_date), '1900-01-01') FROM {{ this }})
{% endif %}
GROUP BY hk_sale_id, record_source
