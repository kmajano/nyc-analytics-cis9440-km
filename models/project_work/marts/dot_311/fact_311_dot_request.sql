-- Following example given in walkthrough

-- named dimensions CTEs, what context describes each row
-- then ONLY the surrogate key and join fields from each dimension

dim_date AS (
    SELECT date_key, full_date FROM {{ref('dim_date')}}
),

dim_locations AS (
    SELECT location_key, borough, zip_code FROM {{ref('dim_locaiton')}}
),

dim_complaint AS (
    SELECT 
        complaint_type_key,
        complaint_type,
        descriptor
    FROM {{ref('dim_complaint_type')}}
)

-- structure final CTE to put in the resulting table

final AS (
    -- write this 5th( fill in select, first sk, then other)
    SELECT
        -- surrogate key, generated from unique id in data
        {{ dbt_utils.generate_surrogate_key(['r.request_id'])}} AS request_key,

        -- natural key, from staging data
        r.request_id,

        -- timestampls, from staging data
        r.created_date AS request_created_at,
        r.closed_date AS request_closed at,

        -- forieng keys , can write as ??
        d_created.date_key AS created_date_key,
        d.closed.date_key AS closed_date_key,
        l.location_key,
        c.complaint_type_key,

        -- request location details,
        r.incident_address,
        r.address_type,
        r.cross_street_1,
        r.cross_street_2,
        r.latitude,
        r.longitude,

        -- Measures : aka small calculations in fact tbale
        CASE
            WHEN r.closed_date IS NOT null
            THEN DATE_DIFF(CAST(r.closed_date AS DATE), CAST(r.created_date AS DATE), DAY)
            ELSE NULL
        END AS days_to_close,

        -- flags, support easy fact queries
        CASE WHEN UPPER(r.status) = 'CLOSED' THEN TRUE ELSE FALSE END AS is_closed,

        --additional attributes
        r.status,
        r.open_data_channel_type AS channel_type,
        r.resolution_description
    -- Do joins here? JOIN FOR EACH CTE!!!!
    FROM requests r -- all staging data

    LEFT JOIN dim_date d_created --date dim to get created date
        ON CAST(r.created_date AS DATE) = d_created.full_date -- CAST TO MATCH FORMAT

    LEFT JOIN dim_date d_closed
        ON CAST (r.closed_date AS DATE) = d_closed.full_date -- cast to match

    LEFT JOIN dim_location l
        ON r.borough = l.borough
        AND r.zip_code = l.zip_code
    
    LEFT JOIN dim_complaint c
        ON r.complaint_type = c.complaint_type
        AND COALESCE(r.descriptor,'') = coalesce(c.descriptor,'') -- COALESCE get the first non null
        -- COALESCE ensures that fact table works ?
        -- GOOD WHEN SOMETIMES NULL SOMETIMES NOT!!
    

)
SELECT * FROM final