/*
    Full refresh of gold.dim_products from Silver.
    06_dim_categories.sql adds the category FK after loading its target.
*/
IF EXISTS
(
    SELECT product_id
    FROM silver.products
    GROUP BY product_id
    HAVING product_id IS NULL OR COUNT(*) > 1
)
BEGIN
    ;THROW 50005, 'Silver products contains a NULL or duplicate product_id.', 1;
END;

IF EXISTS
(
    SELECT 1 FROM silver.products WHERE product_id = 'desconocido'
)
BEGIN
    ;THROW 50012, 'The reserved product_id desconocido already exists in Silver.', 1;
END;

BEGIN TRY
    BEGIN TRANSACTION;

    IF OBJECT_ID(N'gold.fact_sales', N'U') IS NOT NULL
        DROP TABLE gold.fact_sales;

    IF OBJECT_ID(N'gold.dim_products', N'U') IS NOT NULL
        DROP TABLE gold.dim_products;

    CREATE TABLE gold.dim_products
    (
        id_product int IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_gold_dim_products PRIMARY KEY,
        product_id varchar(100) NOT NULL
            CONSTRAINT UQ_gold_dim_products_product_id UNIQUE,
        product_category_name varchar(100) NULL,
        category_version_id bigint NULL
    );

    SET IDENTITY_INSERT gold.dim_products ON;
    INSERT INTO gold.dim_products
        (id_product, product_id, product_category_name, category_version_id)
    VALUES
        (-1, 'desconocido', 'desconocido', NULL);
    SET IDENTITY_INSERT gold.dim_products OFF;

    INSERT INTO gold.dim_products
    (
        product_id,
        product_category_name
    )
    SELECT
        product_id,
        product_category_name
    FROM silver.products;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
