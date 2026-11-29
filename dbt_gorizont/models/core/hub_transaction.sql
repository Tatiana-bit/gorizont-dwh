{{ config(materialized='incremental', unique_key='hk_transaction_id') }}

SELECT DISTINCT
    hk_transaction_id,
    transaction_id,
    MIN(load_date) AS load_date,
    record_source
FROM {{ ref('stg_sales') }}
{% if is_incremental() %}
WHERE hk_transaction_id NOT IN (SELECT hk_transaction_id FROM {{ this }})
{% endif %}
GROUP BY hk_transaction_id, transaction_id, record_source
