/* Load the final budget version at date x region x budget category grain. */
DROP TABLE IF EXISTS #BudgetSource;

CREATE TABLE #BudgetSource
(
    budget_date date NULL,
    id_region int NOT NULL,
    id_budget_category int NOT NULL,
    budget_brl decimal(18, 3) NULL,
    month varchar(3) NULL,
    month_number tinyint NULL,
    year int NULL
);

IF EXISTS
(
    SELECT 1
    FROM silver.budget2018 AS budget
    LEFT JOIN gold.dim_region AS region
        ON region.region_name = budget.region
    WHERE budget.version = 'V2 Final'
      AND budget.region IS NOT NULL
      AND region.id_region IS NULL
)
BEGIN
    ;THROW 50010, 'A V2 Final budget region has no Gold region mapping.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM silver.budget2018 AS budget
    LEFT JOIN gold.dim_budget_category AS category
        ON category.budget_category = budget.category
    WHERE budget.version = 'V2 Final'
      AND budget.category IS NOT NULL
      AND category.id_budget_category IS NULL
)
BEGIN
    ;THROW 50011, 'A V2 Final budget category has no Gold budget-category mapping.', 1;
END;

INSERT INTO #BudgetSource
(
    budget_date,
    id_region,
    id_budget_category,
    budget_brl,
    month,
    month_number,
    year
)
SELECT
    budget.budget_date,
    COALESCE(region.id_region, -1),
    COALESCE(category.id_budget_category, -1),
    budget.budget_brl,
    CASE MONTH(budget.budget_date)
        WHEN 1 THEN 'Jan'
        WHEN 2 THEN 'Feb'
        WHEN 3 THEN 'Mar'
        WHEN 4 THEN 'Apr'
        WHEN 5 THEN 'May'
        WHEN 6 THEN 'Jun'
        WHEN 7 THEN 'Jul'
        WHEN 8 THEN 'Aug'
        WHEN 9 THEN 'Sep'
        WHEN 10 THEN 'Oct'
        WHEN 11 THEN 'Nov'
        WHEN 12 THEN 'Dec'
    END,
    MONTH(budget.budget_date),
    YEAR(budget.budget_date)
FROM silver.budget2018 AS budget
LEFT JOIN gold.dim_region AS region
    ON region.region_name = budget.region
LEFT JOIN gold.dim_budget_category AS category
    ON category.budget_category = COALESCE(budget.category, 'Unmapped')
WHERE budget.version = 'V2 Final';

IF EXISTS (SELECT 1 FROM #BudgetSource WHERE budget_date IS NULL)
BEGIN
    ;THROW 50008, 'A V2 Final budget row has no budget date.', 1;
END;

IF EXISTS
(
    SELECT budget_date, id_region, id_budget_category
    FROM #BudgetSource
    GROUP BY budget_date, id_region, id_budget_category
    HAVING COUNT(*) > 1
)
BEGIN
    ;THROW 50009, 'V2 Final budget contains duplicate rows at date, region, and category grain.', 1;
END;

BEGIN TRY
    BEGIN TRANSACTION;

    DROP TABLE IF EXISTS gold.fact_budget;

    CREATE TABLE gold.fact_budget
    (
        budget_date date NOT NULL,
        id_region int NOT NULL,
        id_budget_category int NOT NULL,
        budget_brl decimal(18, 3) NULL,
        month varchar(3) NOT NULL,
        month_number tinyint NOT NULL,
        year int NOT NULL,
        CONSTRAINT PK_gold_fact_budget
            PRIMARY KEY (budget_date, id_region, id_budget_category),
        CONSTRAINT FK_gold_fact_budget_region
            FOREIGN KEY (id_region) REFERENCES gold.dim_region (id_region),
        CONSTRAINT FK_gold_fact_budget_category
            FOREIGN KEY (id_budget_category)
            REFERENCES gold.dim_budget_category (id_budget_category)
    );

    INSERT INTO gold.fact_budget
    (
        budget_date,
        id_region,
        id_budget_category,
        budget_brl,
        month,
        month_number,
        year
    )
    SELECT
        budget_date,
        id_region,
        id_budget_category,
        budget_brl,
        month,
        month_number,
        year
    FROM #BudgetSource;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

DROP TABLE #BudgetSource;
GO
