{{ config(materialized='incremental', unique_key='hk_txn_store_id') }}

SELECT DISTINCT
    hk_txn_store_id,
    hk_transaction_id,
    hk_store_id,
    MIN(load_date) AS load_date,
    record_source
FROM {{ ref('stg_sales') }}
{% if is_incremental() %}
WHERE hk_txn_store_id NOT IN (SELECT hk_txn_store_id FROM {{ this }})
{% endif %}
GROUP BY hk_txn_store_id, hk_transaction_id, hk_store_id, record_source
