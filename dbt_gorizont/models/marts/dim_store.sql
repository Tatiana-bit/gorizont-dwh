{{ config(materialized='table') }}

SELECT
    ROW_NUMBER() OVER (ORDER BY store_id) AS store_key,
    store_id,
    'Адрес магазина ' || store_id AS address,
    'Регион 1' AS region,
    load_date AS valid_from,
    '2099-12-31'::date AS valid_to,
    TRUE AS is_current
FROM {{ ref('hub_store') }}
