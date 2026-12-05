/* Maintain the shared budget-category vocabulary for categories and budget. */
IF OBJECT_ID(N'gold.dim_budget_category', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_budget_category
    (
        id_budget_category int IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_gold_dim_budget_category PRIMARY KEY,
        budget_category varchar(200) NOT NULL
            CONSTRAINT UQ_gold_dim_budget_category_name UNIQUE
    );
END;
GO

IF NOT EXISTS
(
    SELECT 1 FROM gold.dim_budget_category WHERE id_budget_category = -1
)
BEGIN
    SET IDENTITY_INSERT gold.dim_budget_category ON;
    INSERT INTO gold.dim_budget_category (id_budget_category, budget_category)
    VALUES (-1, 'Unmapped');
    SET IDENTITY_INSERT gold.dim_budget_category OFF;
END;
GO

;WITH BudgetCategorySource AS
(
    SELECT budget_category
    FROM silver.categories
    WHERE budget_category IS NOT NULL

    UNION

    SELECT category
    FROM silver.budget2018
    WHERE category IS NOT NULL
)
INSERT INTO gold.dim_budget_category (budget_category)
SELECT source.budget_category
FROM BudgetCategorySource AS source
WHERE source.budget_category <> 'Unmapped'
  AND NOT EXISTS
  (
      SELECT 1
      FROM gold.dim_budget_category AS target
      WHERE target.budget_category = source.budget_category
  );
GO
