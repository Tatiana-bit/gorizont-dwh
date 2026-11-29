{{ config(materialized='view') }}

SELECT
    md5(cast(client_id AS varchar)) AS hk_client_id,
    client_id,
    full_name,
    birth_date,
    phone,
    email,
    registration_date,
    load_date,
    'loyalty_db' AS record_source
FROM {{ source('stg_gorizont', 'loyalty_clients') }}
