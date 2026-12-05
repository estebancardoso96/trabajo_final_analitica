-- 1. Limpiar (si dim_products referencia a dim_categories, borrarla antes)
IF OBJECT_ID(N'gold.dim_products',   N'U') IS NOT NULL DROP TABLE gold.dim_products;
IF OBJECT_ID(N'gold.dim_categories', N'U') IS NOT NULL DROP TABLE gold.dim_categories;
 
-- 2. dim_categories
CREATE TABLE gold.dim_categories (
    id_olist_category   int identity(1,1) primary key,  -- surrogate (una por versión)
    olist_category      varchar(100) not null,          -- clave natural
    id_budget_category  int          not null,          -- id agrupador, se repite
    budget_category     varchar(100) not null,
    valid_from          date         not null,
    valid_to            date         null,
    is_current          bit          not null,
    constraint uq_olist_category_version unique (olist_category, valid_from)
);
 
-- fila desconocido
SET IDENTITY_INSERT gold.dim_categories ON;
INSERT INTO gold.dim_categories
    (id_olist_category, olist_category, id_budget_category, budget_category,
     valid_from, valid_to, is_current)
VALUES (-1, 'desconocido', -1, 'desconocido', '1900-01-01', NULL, 1);
SET IDENTITY_INSERT gold.dim_categories OFF;
 
-- carga
INSERT INTO gold.dim_categories
    (olist_category, id_budget_category, budget_category,
     valid_from, valid_to, is_current)
SELECT
    LTRIM(RTRIM(c.olist_category)),
    DENSE_RANK() OVER (ORDER BY LTRIM(RTRIM(c.budget_category))),
    LTRIM(RTRIM(c.budget_category)),
    c.valid_from,
    c.valid_to,
    c.is_current
FROM silver.categories c
WHERE c.olist_category IS NOT NULL
  AND c.budget_category IS NOT NULL;