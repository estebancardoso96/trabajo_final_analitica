USE [base_esteban];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

/* CATEGORIES - SCD TYPE 2 */

IF OBJECT_ID(N'silver.categories', N'U') IS NULL
BEGIN
    CREATE TABLE silver.categories
    (
        category_version_id bigint IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_silver_categories PRIMARY KEY,
        olist_category varchar(100) NOT NULL,
        product_category_name_english varchar(100) NOT NULL,
        budget_category varchar(100) NULL,
        valid_from datetime2(7) NOT NULL,
        valid_to datetime2(7) NULL,
        is_current bit NOT NULL
    );
END

IF NOT EXISTS
(
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'silver.categories')
      AND name = N'UX_silver_categories_current'
)
    CREATE UNIQUE INDEX UX_silver_categories_current
        ON silver.categories (product_category_name_english)
        WHERE is_current = 1;
GO


DROP TABLE IF EXISTS #CategorySource;
GO

CREATE TABLE #CategorySource
(
    olist_category varchar(100),
    product_category_name_english varchar(100) NULL,
    budget_category varchar(100) NULL
);

INSERT INTO #CategorySource
(
    olist_category,
    product_category_name_english,
    budget_category
)
SELECT DISTINCT
    CASE
        WHEN LTRIM(RTRIM(c.olist_category)) = 'portateis_cozinha_e_preparadores_de_alimentos'
            THEN 'portateis_cozinha_e_preparadores_de_alimentos'
        WHEN LTRIM(RTRIM(c.olist_category)) = 'pc_gamer'
            THEN 'pc_gamer'
        ELSE NULLIF(LTRIM(RTRIM(t.product_category_name)), '')
    END,
    CASE
        WHEN LTRIM(RTRIM(c.olist_category)) = 'portateis_cozinha_e_preparadores_de_alimentos'
            THEN 'portable_kitchen_and_food_preparation_devices'
        ELSE NULLIF(LTRIM(RTRIM(c.olist_category)), '')
    END,
    NULLIF(LTRIM(RTRIM(c.budget_category)), '')
FROM bronze.categories AS c
LEFT JOIN bronze.product_category_name_translation AS t
    ON CASE
           WHEN LTRIM(RTRIM(c.olist_category)) = 'portateis_cozinha_e_preparadores_de_alimentos'
               THEN 'portable_kitchen_and_food_preparation_devices'
           ELSE LTRIM(RTRIM(c.olist_category))
       END = LTRIM(RTRIM(t.product_category_name_english))
WHERE NULLIF(LTRIM(RTRIM(c.olist_category)), '') IS NOT NULL;

INSERT INTO #CategorySource
(
    olist_category,
    product_category_name_english,
    budget_category
)
SELECT 'Others', 'Others', 'Others'
WHERE NOT EXISTS
(
    SELECT 1
    FROM #CategorySource
    WHERE product_category_name_english = 'Others'
);

IF EXISTS
(
    SELECT product_category_name_english
    FROM #CategorySource
    GROUP BY product_category_name_english
    HAVING COUNT(*) > 1
)
BEGIN
    ;THROW 50001, 'Duplicate olist_category values in the category source snapshot.', 1;
END;

DECLARE @CategoryLoadTime datetime2(7) = SYSUTCDATETIME();

BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE current_category
    SET valid_to = @CategoryLoadTime,
        is_current = 0
    FROM silver.categories AS current_category
    INNER JOIN #CategorySource AS source_category
        ON source_category.product_category_name_english = current_category.product_category_name_english
    WHERE current_category.is_current = 1
      AND EXISTS
      (
          SELECT current_category.olist_category,
                 current_category.budget_category
          EXCEPT
          SELECT source_category.olist_category,
                 source_category.budget_category
      );

    /* Bronze is a complete snapshot: close current categories no longer present. */
    UPDATE current_category
    SET valid_to = @CategoryLoadTime,
        is_current = 0
    FROM silver.categories AS current_category
    WHERE current_category.is_current = 1
      AND NOT EXISTS
      (
          SELECT 1
          FROM #CategorySource AS source_category
          WHERE source_category.product_category_name_english = current_category.product_category_name_english
      );

    INSERT INTO silver.categories
    (
        olist_category,
        product_category_name_english,
        budget_category,
        valid_from,
        valid_to,
        is_current
    )
    SELECT
        source_category.olist_category,
        source_category.product_category_name_english,
        source_category.budget_category,
        @CategoryLoadTime,
        NULL,
        1
    FROM #CategorySource AS source_category
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM silver.categories AS current_category
        WHERE current_category.product_category_name_english = source_category.product_category_name_english
          AND current_category.is_current = 1
    );

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

DROP TABLE #CategorySource;
GO
