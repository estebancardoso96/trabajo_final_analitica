-- 1. Limpiar (hijas antes que padres)
IF OBJECT_ID(N'silver.dim_customers', N'U') IS NOT NULL DROP TABLE silver.dim_customers;
IF OBJECT_ID(N'silver.dim_geography', N'U') IS NOT NULL DROP TABLE silver.dim_geography;

-- 2. dim_geography
CREATE TABLE silver.dim_geography (
    id_geo  int identity(1,1) primary key,
    city    varchar(100) not null,
    state   char(2)      not null,
    region  varchar(50)  not null,
    constraint uq_geo unique (city, state)
);

SET IDENTITY_INSERT silver.dim_geography ON;
INSERT INTO silver.dim_geography (id_geo, city, state, region)
VALUES (-1, 'desconocido', '--', 'desconocido');
SET IDENTITY_INSERT silver.dim_geography OFF;

INSERT INTO silver.dim_geography (city, state, region)
SELECT DISTINCT
       LOWER(LTRIM(RTRIM(c.customer_city))),
       UPPER(LTRIM(RTRIM(c.customer_state))),
       COALESCE(r.region, 'desconocido')
FROM silver.customers c
LEFT JOIN silver.regions r ON UPPER(LTRIM(RTRIM(c.customer_state))) = r.state
WHERE c.customer_city IS NOT NULL
  AND c.customer_state IS NOT NULL;

-- 3. dim_customers
CREATE TABLE silver.dim_customers (
    customer_id   varchar(100) not null primary key,
    zip_prefix    char(5)      null,
    id_geo        int          not null
        references silver.dim_geography(id_geo)
);


INSERT INTO silver.dim_customers (customer_id, zip_prefix, id_geo)
SELECT
    c.customer_id,
    RIGHT('00000' + LTRIM(RTRIM(CAST(c.customer_zip_code_prefix AS varchar(10)))), 5),
    COALESCE(d.id_geo, -1)
FROM silver.customers c
LEFT JOIN silver.dim_geography d
       ON d.city  = LOWER(LTRIM(RTRIM(c.customer_city)))
      AND d.state = UPPER(LTRIM(RTRIM(c.customer_state)))
WHERE c.customer_id IS NOT NULL;
