{{ config(materialized='view') }}

SELECT
    md5(cast(card_id AS varchar)) AS hk_card_id,
    md5(cast(client_id AS varchar)) AS hk_client_id,
    md5(concat_ws('|', cast(card_id AS varchar), cast(client_id AS varchar))) AS hk_card_client_id,
    card_id,
    client_id,
    card_number,
    issue_date,
    status,
    load_date,
    'loyalty_db' AS record_source
FROM {{ source('stg_gorizont', 'loyalty_cards') }}
