-- one big sql table to join both tables?
{{ config(materialized='table') }}

-- Column order must match ?

WITH complaints AS (
    SELECT
        DATE(req.created_date)                AS event_date,
        '311 Complaint'                       AS source,
        CAST(req.agency AS STRING)            AS agency,
        CAST(ct.complaint_category AS STRING) AS category,
        CAST(ct.complaint_type AS STRING)     AS event_type,
        CAST(ct.descriptor AS STRING)         AS detail,
        req.location_key,
        COUNT(*)                              AS event_count,
        CAST(NULL AS INT64)                   AS unique_inspec,
        CAST(NULL AS INT64)                   AS critical_count
    FROM {{ ref('fact_311_dot_request') }} req
    LEFT JOIN {{ ref('dim_complaint_type') }} ct
        ON req.complaint_type_key = ct.complaint_type_key
    GROUP BY event_date, agency, category, event_type, detail, req.location_key
),

inspections AS (
    SELECT
        DATE(app.inspection_date)                                  AS event_date,
        'Restaurant Inspection'                                    AS source,
        'DOHMH'                                                    AS agency,
        CAST(app.inspection_type AS STRING)                        AS category,
        COALESCE(v.violation_description, 'No violation recorded') AS event_type,
        COALESCE(CAST(app.grade AS STRING), 'Not Graded')          AS detail,
        app.location_key,
        COUNT(*)                                                   AS event_count,
        COUNT(DISTINCT app.inspection_violation_key)               AS unique_inspec,
        COUNTIF(app.is_critical)                                   AS critical_count
    FROM {{ ref('fact_rest_inspections') }} app
    LEFT JOIN {{ ref('dim_violation') }} v
        ON app.violation_key = v.violation_key
    GROUP BY event_date, agency, category, event_type, detail, app.location_key
),

unioned AS (
    SELECT * FROM complaints
    UNION ALL
    SELECT * FROM inspections
)

SELECT
    u.event_date,
    DATE_TRUNC(u.event_date, MONTH) AS month_start,
    d.year,
    d.quarter,
    d.month,
    d.is_weekend,
    u.source,
    u.agency,
    u.category,
    u.event_type,
    u.detail,
    loc.borough,
    loc.zip_code,
    u.event_count,
    u.unique_inspec,
    u.critical_count
FROM unioned u
LEFT JOIN {{ ref('dim_date') }} d
    ON u.event_date = d.full_date
LEFT JOIN {{ ref('dim_location') }} loc
    ON u.location_key = loc.location_key