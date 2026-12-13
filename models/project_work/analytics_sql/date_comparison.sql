{{ config(materialized='table') }}


WITH restaurant_info AS (
    SELECT
        app.insp_date,
        COUNT(*) AS total_rests,
        COUNT(DISTINCT app.inspection_violation_key) AS unique_inspec
    FROM {{ ref('fact_rest_inspections') }} app
    GROUP BY app.insp_date
),

complaint_counts AS (
    SELECT
        req.created_date,
        COUNT(*) AS total_complaints,
    FROM {{ ref('fact_311_dot_request') }} req
    GROUP BY req.created_date
)

SELECT
    date_dim.full_date,
    date_dim.year,
    date_dim.quarter,
    date_dim.month,
    date_dim.is_weekend,
    COALESCE(r.total_rests, 0) AS total_rests,
    COALESCE(r.unique_inspec, 0) AS unique_inspec,
    COALESCE(c.total_complaints, 0) AS total_complaints,
FROM {{ ref('dim_date') }} date_dim
LEFT JOIN complaint_counts c ON dim_date.full_date = c.created_date
LEFT JOIN restaurant_info r ON dim_date.full_date= r.insp_date
WHERE loc.borough IS NOT NULL