/*
    Rebuild gold.dim_categories from Silver, preserving Silver's SCD2 key.
    Run after 03_dim_products.sql when that load is available.
*/

BEGIN TRY
    BEGIN TRANSACTION;

    IF OBJECT_ID(N'gold.dim_product', N'U') IS NOT NULL
        EXEC(N'
            IF EXISTS
            (
                SELECT 1
                FROM sys.foreign_keys
                WHERE parent_object_id = OBJECT_ID(N''gold.dim_product'')
                  AND name = N''FK_gold_dim_product_category_version''
            )
                ALTER TABLE gold.dim_product
                    DROP CONSTRAINT FK_gold_dim_product_category_version;');

    IF OBJECT_ID(N'gold.dim_categories', N'U') IS NOT NULL
        DROP TABLE gold.dim_categories;

    CREATE TABLE gold.dim_categories
    (
        category_version_id bigint NOT NULL
            CONSTRAINT PK_gold_dim_categories PRIMARY KEY,
        olist_category varchar(100) NOT NULL,
        product_category_name_english varchar(100) NOT NULL,
        budget_category varchar(100) NULL,
        valid_from datetime2(7) NOT NULL,
        valid_to datetime2(7) NULL,
        is_current bit NOT NULL,
        CONSTRAINT UQ_gold_dim_categories_category_version
            UNIQUE (olist_category, valid_from)
    );

    INSERT INTO gold.dim_categories
    (
        category_version_id,
        olist_category,
        product_category_name_english,
        budget_category,
        valid_from,
        valid_to,
        is_current
    )
    SELECT
        category_version_id,
        olist_category,
        product_category_name_english,
        budget_category,
        valid_from,
        valid_to,
        is_current
    FROM silver.categories;

    /* Gold products carry the same category version key as Silver. */
    IF OBJECT_ID(N'gold.dim_product', N'U') IS NOT NULL
    BEGIN
        EXEC(N'ALTER TABLE gold.dim_product
              ALTER COLUMN category_version_id bigint NOT NULL;');

        EXEC(N'
            UPDATE gold_product
            SET category_version_id = silver_product.category_version_id
            FROM gold.dim_product AS gold_product
            INNER JOIN silver.products AS silver_product
                ON silver_product.product_id = gold_product.product_id;');

        EXEC(N'
            IF EXISTS
            (
                SELECT 1
                FROM gold.dim_product AS product
                LEFT JOIN gold.dim_categories AS category
                    ON category.category_version_id = product.category_version_id
                WHERE category.category_version_id IS NULL
            )
            BEGIN
                ;THROW 50004, ''A Gold product references a category version absent from Gold categories.'', 1;
            END;

            ALTER TABLE gold.dim_product WITH CHECK
                ADD CONSTRAINT FK_gold_dim_product_category_version
                FOREIGN KEY (category_version_id)
                REFERENCES gold.dim_categories (category_version_id);');
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
