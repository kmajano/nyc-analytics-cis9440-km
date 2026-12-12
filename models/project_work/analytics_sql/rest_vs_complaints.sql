-- following video tutorial

--start STE for agg counts restaurant by location key

WITH restaurant_info AS (
    SELECT
        app.location_key,
        COUNT(*) AS total_rests,
        COUNT(DISTINCT app.inspection_violation_key) as unique_inspec,
    FROM '{{ ref('fact_rest_inspections') }}' app
    GROUP BY app.location_key --to agg by location
),

complaint_counts AS (
    SELECT
        req.location_key,
        COUNT(*) AS total_complaints,
        AVG(req.days_to_close) AS avg_resolution_days
    FROM '{{ ref('fact_311_dot_request') }}' req
    GROUP BY req.location_key -- same as above
)

-- joining aggregates and add in location dim info
SELECT 
    loc.borough,
    loc.zip_code,
-- coalescing
    coalesce(r.total_rests,0) AS total_rests,
    coalesce(r.unique_inspec) AS unique_inspec,

-- every location in model
FROM '{{ ref('dim_location') }}'| loc
LEFT JOIN complaint_counts c ON loc.location_key = c.location_key
LEFT JOIN restaurant_info r ON loc.location_key = r.location_key

WHERE loc.borough IS NOT NULL