USE [base_esteban];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

/* PRODUCTS */

IF OBJECT_ID(N'silver.products', N'U') IS NOT NULL
    DROP TABLE silver.products;
GO

CREATE TABLE silver.products
(
    product_id                       varchar(100) NULL,
    product_category_name            varchar(100) NULL,
    category_version_id              bigint NULL,
    product_name_length              int NULL,
    product_description_length       int NULL,
    product_photos_qty               int NULL,
    product_weight_g                 int NULL,
    product_length_cm                int NULL,
    product_height_cm                int NULL,
    product_width_cm                 int NULL
);

INSERT INTO silver.products
(
    product_id,
    product_category_name,
    product_name_length,
    product_description_length,
    product_photos_qty,
    product_weight_g,
    product_length_cm,
    product_height_cm,
    product_width_cm
)
SELECT
    NULLIF(LTRIM(RTRIM(p.product_id)), ''),
    NULLIF(LTRIM(RTRIM(p.product_category_name)), ''),
    p.product_name_lenght,
    p.product_description_lenght,
    p.product_photos_qty,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm
FROM bronze.products AS p
GO

UPDATE silver.products
SET product_category_name = 'Others'
WHERE product_category_name IS NULL;
GO

UPDATE p
SET category_version_id = c.category_version_id
FROM silver.products AS p
INNER JOIN silver.categories AS c
    ON c.olist_category = p.product_category_name
   AND c.is_current = 1;
GO

IF EXISTS
(
    SELECT 1
    FROM silver.products
    WHERE category_version_id IS NULL
)
BEGIN
    ;THROW 50004, 'Some products do not map to a current Silver category.', 1;
END;
GO

ALTER TABLE silver.products
    ALTER COLUMN category_version_id bigint NOT NULL;
GO

ALTER TABLE silver.products
    ADD CONSTRAINT FK_silver_products_categories
    FOREIGN KEY (category_version_id)
    REFERENCES silver.categories (category_version_id);
GO
