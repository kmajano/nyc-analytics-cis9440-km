-- dimension table for restaurant details
-- grain should be by cami ? - from dim_violation table

with stg_insps as (
    select 
        cast(camis as string) as camis,
        cast(dba as string) as restaurant_name, -- should id business
        cast(cuisine_description as string) as cuisine_description,
        cast(phone as string) as phone,
        incident_address,
        street_name,
        insp_date,
        rec_date
    from {{ref ('stg_rest_insps')}}
    where camis is not null -- shouldnt be null, anyways
),

dim_restaurant as (
    select 
        {{dbt.utils.dbt_utils.generate_surrogate_key(['camis'])}} as restaurant_key,
        camis,
        restaurant_name,
        cuisine_description,
        phone,
        incident_address,
        street_name
    from stg_insps
    qualify row_number() over (
        partition by camis
        order by insp_date desc, rec_date desc
    ) = 1 -- borrowed from other code.. not sure if it helps
),
-- Placeholder for rows with no restaurant ID like in vio dim
null_placeholder as (
    select
        '-1'                  as restaurant_key,
        cast(null as string)  as camis,
        'Unknown'             as restaurant_name,
        cast(null as string)  as cuisine_description,
        cast(null as string)  as phone,
        cast(null as string)  as incident_address,
        cast(null as string)  as street_name
)

select * from dim_restaurant
union all
select * from null_placeholder