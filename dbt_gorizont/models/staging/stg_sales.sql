{{ config(materialized='view') }}

SELECT
    md5(transaction_id) AS hk_transaction_id,
    md5(product_id) AS hk_product_id,
    md5(store_id) AS hk_store_id,
    md5(concat_ws('|', transaction_id, product_id)) AS hk_sale_id,
    md5(concat_ws('|', transaction_id, store_id)) AS hk_txn_store_id,
    transaction_id,
    product_id,
    store_id,
    amount,
    quantity,
    datetime,
    load_date,
    'csv_pos' AS record_source
FROM {{ source('stg_gorizont', 'sales') }}
