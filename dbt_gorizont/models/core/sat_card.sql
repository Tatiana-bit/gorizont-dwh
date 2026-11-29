{{ config(materialized='incremental', unique_key=['hk_card_id', 'load_date']) }}

SELECT
    hk_card_id,
    card_number,
    issue_date,
    status,
    load_date,
    record_source
FROM {{ ref('stg_loyalty_cards') }}
{% if is_incremental() %}
WHERE load_date >= (SELECT COALESCE(MAX(load_date), '1900-01-01') FROM {{ this }})
{% endif %}
