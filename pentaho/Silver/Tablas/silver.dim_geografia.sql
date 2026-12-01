IF OBJECT_ID(N'silver.dim_geografia', N'U') IS NOT NULL
    DROP TABLE silver.dim_geografia;


create table silver.dim_geografia (
    id_geo     int identity(1,1) primary key,
    city      varchar(100) not null,
    state      char(2)      not null,
    region      varchar(50)  not null,
    constraint uq_geo unique (city, state)
);


SET IDENTITY_INSERT silver.dim_geografia ON;
INSERT INTO silver.dim_geografia (id_geo, city, state, region)
VALUES (-1, 'desconocido', '--', 'desconocido');
SET IDENTITY_INSERT silver.dim_geografia OFF;


INSERT INTO silver.dim_geografia (city, state, region)
SELECT DISTINCT
       LOWER(LTRIM(RTRIM(g.city))),
       UPPER(LTRIM(RTRIM(g.state))),
       COALESCE(r.region, 'desconocido')
FROM (
    SELECT customer_city AS city, customer_state AS state
    FROM silver.customers
) g
LEFT JOIN silver.regions r ON g.state = r.state
WHERE g.city IS NOT NULL
  AND g.state IS NOT NULL;
