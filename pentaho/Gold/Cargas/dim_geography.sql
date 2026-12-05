-- 1. Limpiar (hijas antes que padres)
IF OBJECT_ID(N'gold.dim_customers', N'U') IS NOT NULL DROP TABLE gold.dim_customers;
IF OBJECT_ID(N'gold.dim_geography', N'U') IS NOT NULL DROP TABLE gold.dim_geography;
 
-- 2. dim_geography
CREATE TABLE gold.dim_geography (
    id_geography  int identity(1,1) primary key,
    zip_code      char(5)      not null,
    city          varchar(100) not null,
    state         char(2)      not null,
    region        varchar(50)  not null,
    constraint uq_geography unique (zip_code, city, state)
);
 
SET IDENTITY_INSERT gold.dim_geography ON;
INSERT INTO gold.dim_geography (id_geography, zip_code, city, state, region)
VALUES (-1, '00000', 'desconocido', '--', 'desconocido');
SET IDENTITY_INSERT gold.dim_geography OFF;
 
INSERT INTO gold.dim_geography (zip_code, city, state, region)
SELECT DISTINCT
       g.zip_code, g.city, g.state,
       COALESCE(r.region, 'desconocido')
FROM (
    SELECT
        RIGHT('00000' + LTRIM(RTRIM(CAST(customer_zip_code_prefix AS varchar(10)))), 5) AS zip_code,
        LOWER(LTRIM(RTRIM(customer_city)))  AS city,
        UPPER(LTRIM(RTRIM(customer_state))) AS state
    FROM silver.customers
    WHERE customer_zip_code_prefix IS NOT NULL
      AND customer_city  IS NOT NULL
      AND customer_state IS NOT NULL
) g
LEFT JOIN silver.regions r ON g.state = r.state;
 
-- 3. dim_customers
CREATE TABLE gold.dim_customers (
    id_customer   int identity(1,1) primary key,   -- surrogate (FK de la fact)
    customer_id   varchar(100) not null,           -- clave natural
    id_geography  int          not null
        references gold.dim_geography(id_geography),
    constraint uq_customer unique (customer_id)
);
 
INSERT INTO gold.dim_customers (customer_id, id_geography)
SELECT
    c.customer_id,
    COALESCE(d.id_geography, -1)
FROM silver.customers c
LEFT JOIN gold.dim_geography d
       ON d.zip_code = RIGHT('00000' + LTRIM(RTRIM(CAST(c.customer_zip_code_prefix AS varchar(10)))), 5)
      AND d.city     = LOWER(LTRIM(RTRIM(c.customer_city)))
      AND d.state    = UPPER(LTRIM(RTRIM(c.customer_state)))
WHERE c.customer_id IS NOT NULL;