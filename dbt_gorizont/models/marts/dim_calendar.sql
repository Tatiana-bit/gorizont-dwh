{{ config(materialized='table') }}

WITH date_spine AS (
    SELECT generate_series('2025-01-01'::date, '2027-12-31'::date, '1 day'::interval)::date AS full_date
)
SELECT
    TO_CHAR(full_date, 'YYYYMMDD')::integer AS date_key,
    full_date,
    EXTRACT(ISODOW FROM full_date)::smallint AS day_of_week,
    TO_CHAR(full_date, 'TMDay') AS day_name,
    EXTRACT(MONTH FROM full_date)::smallint AS month,
    TO_CHAR(full_date, 'TMMonth') AS month_name,
    EXTRACT(QUARTER FROM full_date)::smallint AS quarter,
    EXTRACT(YEAR FROM full_date)::smallint AS year,
    CASE 
        WHEN TO_CHAR(full_date, 'MM-DD') IN ('01-01','01-02','01-03','01-04','01-05','01-06','01-07','01-08','02-23','03-08','05-01','05-09','06-12','11-04') 
        THEN TRUE ELSE FALSE 
    END AS is_holiday
FROM date_spine
