/*
    Rebuild Gold product categories from Silver and connect them to the
    shared budget-category dimension. Run after 04_dim_products.sql and
    05_dim_budget_category.sql.
*/
BEGIN TRY
    BEGIN TRANSACTION;

    IF OBJECT_ID(N'gold.dim_products', N'U') IS NOT NULL
        EXEC(N'
            IF EXISTS
            (
                SELECT 1
                FROM sys.foreign_keys
                WHERE parent_object_id = OBJECT_ID(N''gold.dim_products'')
                  AND name = N''FK_gold_dim_products_category_version''
            )
                ALTER TABLE gold.dim_products
                    DROP CONSTRAINT FK_gold_dim_products_category_version;');

    IF OBJECT_ID(N'gold.dim_categories', N'U') IS NOT NULL
        DROP TABLE gold.dim_categories;

    CREATE TABLE gold.dim_categories
    (
        category_version_id bigint NOT NULL
            CONSTRAINT PK_gold_dim_categories PRIMARY KEY,
        olist_category varchar(100) NOT NULL,
        product_category_name_english varchar(100) NOT NULL,
        id_budget_category int NOT NULL,
        budget_category varchar(200) NOT NULL,
        valid_from datetime2(7) NOT NULL,
        valid_to datetime2(7) NULL,
        is_current bit NOT NULL,
        CONSTRAINT UQ_gold_dim_categories_category_version
            UNIQUE (olist_category, valid_from),
        CONSTRAINT FK_gold_dim_categories_budget_category
            FOREIGN KEY (id_budget_category)
            REFERENCES gold.dim_budget_category (id_budget_category)
    );

    IF EXISTS
    (
        SELECT 1
        FROM silver.categories AS category
        LEFT JOIN gold.dim_budget_category AS budget_category
            ON budget_category.budget_category = COALESCE(category.budget_category, 'Unmapped')
        WHERE budget_category.id_budget_category IS NULL
    )
    BEGIN
        ;THROW 50007, 'A Silver product category has no Gold budget-category mapping.', 1;
    END;

    INSERT INTO gold.dim_categories
    (
        category_version_id,
        olist_category,
        product_category_name_english,
        id_budget_category,
        budget_category,
        valid_from,
        valid_to,
        is_current
    )
    SELECT
        category.category_version_id,
        category.olist_category,
        category.product_category_name_english,
        budget_category.id_budget_category,
        COALESCE(category.budget_category, 'Unmapped'),
        category.valid_from,
        category.valid_to,
        category.is_current
    FROM silver.categories AS category
    LEFT JOIN gold.dim_budget_category AS budget_category
        ON budget_category.budget_category = COALESCE(category.budget_category, 'Unmapped');

    /* Resolve product categories here; Silver products stores only the natural category name. */
    IF OBJECT_ID(N'gold.dim_products', N'U') IS NOT NULL
    BEGIN
        EXEC(N'ALTER TABLE gold.dim_products
              ALTER COLUMN category_version_id bigint NULL;');

        IF EXISTS
        (
            SELECT 1
            FROM silver.products AS product
            LEFT JOIN gold.dim_categories AS category
                ON category.olist_category = product.product_category_name
               AND category.is_current = 1
            WHERE category.category_version_id IS NULL
        )
        BEGIN
            ;THROW 50006, 'A Silver product category has no current Gold category mapping.', 1;
        END;

        EXEC(N'
            UPDATE gold_product
            SET category_version_id = category.category_version_id
            FROM gold.dim_products AS gold_product
            INNER JOIN silver.products AS silver_product
                ON silver_product.product_id = gold_product.product_id
            INNER JOIN gold.dim_categories AS category
                ON category.olist_category = silver_product.product_category_name
               AND category.is_current = 1;');

        EXEC(N'
            IF EXISTS
            (
                SELECT 1
                FROM gold.dim_products AS product
                LEFT JOIN gold.dim_categories AS category
                    ON category.category_version_id = product.category_version_id
                WHERE product.category_version_id IS NOT NULL
                  AND category.category_version_id IS NULL
            )
            BEGIN
                ;THROW 50004, ''A Gold product references a category version absent from Gold categories.'', 1;
            END;

            ALTER TABLE gold.dim_products WITH CHECK
                ADD CONSTRAINT FK_gold_dim_products_category_version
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
