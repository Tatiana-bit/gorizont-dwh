{{ config(materialized='incremental', unique_key='hk_client_id') }}

SELECT DISTINCT
    hk_client_id,
    client_id,
    MIN(load_date) AS load_date,
    record_source
FROM {{ ref('stg_loyalty_clients') }}
{% if is_incremental() %}
WHERE hk_client_id NOT IN (SELECT hk_client_id FROM {{ this }})
{% endif %}
GROUP BY hk_client_id, client_id, record_source
