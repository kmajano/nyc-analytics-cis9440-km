-- Clean and standardize 311 DOT service request data
-- One row per service request
 WITH source AS ( SELECT * FROM {{ source('raw', 'source_nyc_inspection_results') }}
), -- Easier to refer to the dbt reference to a long name table this way

cleaned AS (
    SELECT 
    -- Get all columns from source, except ones we're transforming below
    -- To do cleaning on them or explicitly cast them as types just in case
    * EXCEPT (
        camis,
        inspection_date,
        score,
        grade_date,
        record_date,
        boro,
        zipcode,
        latitude,
        longitude,
        building,
        street
        )
    ), 

-- Identifiers
CAST(camis AS STRING) AS inspection_id, 

-- Date/Time
CAST(inspection_date AS TIMESTAMP) AS insp_date, 
CAST(grade_date AS TIMESTAMP) AS gr_date,
CAST(record_date AS TIMESTAMP) AS rec_date, 

-- Location - clean zip code, handling several common zip code data problems
CASE 
    WHEN UPPER(TRIM(CAST(zipcode AS STRING))) IN ('N/A','NA') THEN NULL 
    WHEN UPPER(TRIM(CAST(zipcode AS STRING))) = 'ANONYMOUS' THEN 'Anonymous' 
    WHEN LENGTH(CAST(zipcode AS STRING)) = 5 THEN CAST(zipcode AS STRING) 
    WHEN LENGTH(CAST(zipcode AS STRING)) = 9 THEN CAST(zipcode AS STRING) 
    WHEN LENGTH(CAST(zipcode AS STRING)) = 10 
        AND REGEXP_CONTAINS(CAST(zipcode AS STRING), r'^\d{5}-\d{4}') 
    THEN CAST(zipcode AS STRING) 
    ELSE NULL 
END AS zip, 

-- Location - standardized borough, just in case
CASE 
    WHEN UPPER(TRIM(boro)) IN ('MANHATTAN', 'NEW YORK COUNTY') THEN 'Manhattan' 
    WHEN UPPER(TRIM(boro)) IN ('BRONX','THE BRONX') THEN 'Bronx' 
    WHEN UPPER(TRIM(boro)) IN ('BROOKLYN','KINGS COUNTY') THEN 'Brooklyn' 
    WHEN UPPER(TRIM(boro)) IN ('QUEENS','QUEEN','QUEENS COUNTY') THEN 'Queens' 
    WHEN UPPER(TRIM(boro)) IN ('STATEN ISLAND','RICHMOND COUNTY') THEN 'Staten Island' 
    ELSE 'UNKNOWN or CITYWIDE' 
END AS borough, 

CAST(building AS STRING) AS incident_address, 
CAST(street AS STRING) AS street_name, 
CAST(latitude AS DECIMAL) AS latitude, 
CAST(longitude AS DECIMAL) AS longitude, 


-- Metadata
CURRENT_TIMESTAMP() AS _stg_loaded_at 

FROM source 

-- Filters
WHERE insp_date IS NOT NULL
AND borough IS NOT NULL 

-- Deduplicate
QUALIFY ROW_NUMBER() OVER (PARTITION BY unique_key ORDER BY created_date DESC) = 1
)

SELECT * FROM cleaned 
-- All should be part of this table after running: stg_nyc_311_dot
