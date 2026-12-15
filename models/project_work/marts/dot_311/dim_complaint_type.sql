-- Complaint type dimension for 311 service requests (DOT + DOHMH).
-- Grain: one row per distinct (complaint_type, descriptor) combination.
WITH stg_311 AS (
    SELECT *
    FROM {{ ref('stg_nyc_311_dot') }}
),

distinct_complaint_types AS (
    SELECT DISTINCT
        CAST(complaint_type AS string) AS complaint_type,
        CAST(descriptor AS string) AS descriptor
    FROM stg_311
    WHERE complaint_type IS NOT NULL
),

enriched AS (
    SELECT
        complaint_type,
        descriptor,
        -- Derived category. Order matters: the first matching WHEN wins.
        CASE
            -- only care about food related stuff 
            WHEN LOWER(complaint_type) IN (
                'food establishment', 'food poisoning', 'mobile food vendor',
                'calorie labeling', 'trans fat'
            ) THEN 'Food Safety'

            WHEN LOWER(complaint_type) IN (
                'drinking water', 'bottled water', 'building drinking water tank'
            ) THEN 'Water Quality'

            WHEN LOWER(complaint_type) IN (
                'rodent', 'mosquitoes', 'standing water', 'harboring bees/wasps',
                'trapping pigeon', 'unsanitary pigeon condition', 'poison ivy'
            ) THEN 'Pests & Vectors'
            ELSE 'Other'
        END AS complaint_category
    FROM distinct_complaint_types
),

dim_complaint_type AS (
    SELECT
        {{ dbt_utils.generate_surrogate_key(['complaint_type', 'descriptor']) }} AS complaint_type_key,
        descriptor,
        complaint_type,
        complaint_category
    FROM enriched
)

SELECT *
FROM dim_complaint_type