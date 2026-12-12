{{ config(materialized='table') }}


WITH restaurant_info AS (
    SELECT
        app.location_key,
        COUNT(*) AS total_rests,
        COUNT(DISTINCT app.inspection_violation_key) AS unique_inspec
    FROM {{ ref('fact_rest_inspections') }} app
    GROUP BY app.location_key
),

complaint_counts AS (
    SELECT
        req.location_key,
        COUNT(*) AS total_complaints,
        AVG(req.days_to_close) AS avg_resolution_days
    FROM {{ ref('fact_311_dot_request') }} req
    GROUP BY req.location_key
)

SELECT
    loc.location_key,
    loc.borough,
    loc.zip_code,
    COALESCE(r.total_rests, 0) AS total_rests,
    COALESCE(r.unique_inspec, 0) AS unique_inspec,
    COALESCE(c.total_complaints, 0) AS total_complaints,
    c.avg_resolution_days
FROM {{ ref('dim_location') }} loc
LEFT JOIN complaint_counts c ON loc.location_key = c.location_key
LEFT JOIN restaurant_info r ON loc.location_key = r.location_key
WHERE loc.borough IS NOT NULL