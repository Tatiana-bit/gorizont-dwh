{{ config(materialized='table') }}

SELECT
    ROW_NUMBER() OVER (ORDER BY product_id) AS product_key,
    product_id,
    'Товар ' || product_id AS product_name,
    'Основная категория' AS category,
    'Бренд Горизонт' AS brand,
    load_date AS valid_from,
    '2099-12-31'::date AS valid_to,
    TRUE AS is_current
FROM {{ ref('hub_product') }}
