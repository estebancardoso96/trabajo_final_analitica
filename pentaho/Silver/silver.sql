USE [base_esteban];
GO

/*
    Silver - categorías
    Recarga silver.categories desde Bronze. No modifica silver.customers
    ni pentaho/Silver/notas.sql.
*/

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

/* BUDGET 2018 */
DROP TABLE IF EXISTS silver.budget2018;
GO

CREATE TABLE [silver].[budget2018]
(
    [version]             varchar(50) NULL,
    [region]              varchar(50) NULL,
    [category]            varchar(200) NULL,
    [budget_date]         date NULL,
    [budget_brl]           decimal(18, 3) NULL,
    [month]               varchar(3) NULL,
    [year]                int NULL
);
GO

INSERT INTO [silver].[budget2018]
(
    [version],
    [region],
    [category],
    [budget_date],
    [budget_brl],
    [month],
    [year]
)
SELECT
    NULLIF(LTRIM(RTRIM([version])), ''),
    NULLIF(LTRIM(RTRIM([region])), ''),
    NULLIF(LTRIM(RTRIM([category])), ''),
    DATEFROMPARTS
    (
        2018,
        CASE LOWER([month_name])
            WHEN 'jan' THEN 1
            WHEN 'feb' THEN 2
            WHEN 'mar' THEN 3
            WHEN 'apr' THEN 4
            WHEN 'may' THEN 5
            WHEN 'jun' THEN 6
            WHEN 'jul' THEN 7
            WHEN 'aug' THEN 8
            WHEN 'sep' THEN 9
            WHEN 'oct' THEN 10
            WHEN 'nov' THEN 11
            WHEN 'dec' THEN 12
        END,
        1
    ),
    SUM([budget_value]),
    [month_name],
    2018
FROM
(
    SELECT
        [version],
        [region],
        [category],
        [month_name],
        [budget_value]
    FROM
    (
        SELECT DISTINCT
            [version], [region], [category],
            [jan], [feb], [mar], [apr], [may], [jun],
            [jul], [aug], [sep], [oct], [nov], [dec],
            [total_2018]
        FROM [bronze].[budget_2018]
    ) AS distinct_budget
    UNPIVOT
    (
        [budget_value] FOR [month_name] IN
        (
            [jan], [feb], [mar], [apr], [may], [jun],
            [jul], [aug], [sep], [oct], [nov], [dec]
        )
    ) AS unpivoted_budget
) AS monthly_budget
WHERE LTRIM(RTRIM([region])) IN
(
    'Center-West',
    'North',
    'Northeast',
    'South',
    'Southeast'
)
GROUP BY
    NULLIF(LTRIM(RTRIM([version])), ''),
    NULLIF(LTRIM(RTRIM([region])), ''),
    NULLIF(LTRIM(RTRIM([category])), ''),
    DATEFROMPARTS
    (
        2018,
        CASE LOWER([month_name])
            WHEN 'jan' THEN 1
            WHEN 'feb' THEN 2
            WHEN 'mar' THEN 3
            WHEN 'apr' THEN 4
            WHEN 'may' THEN 5
            WHEN 'jun' THEN 6
            WHEN 'jul' THEN 7
            WHEN 'aug' THEN 8
            WHEN 'sep' THEN 9
            WHEN 'oct' THEN 10
            WHEN 'nov' THEN 11
            WHEN 'dec' THEN 12
        END,
        1
    ),
    [month_name];
GO

/* CAMPAIGN CALENDAR */

IF OBJECT_ID(N'silver.campaign_calendar', N'U') IS NOT NULL
    DROP TABLE silver.campaign_calendar;
GO

CREATE TABLE [silver].[campaign_calendar]
(
    [campaign_date] date NOT NULL,
    [campaign_id]   varchar(20) NOT NULL,
    [campaign_name] varchar(100) NULL,
    [campaign_type] varchar(30) NULL,
    [start_date]    date NOT NULL,
    [end_date]      date NOT NULL,
    CONSTRAINT [PK_silver_campaign_calendar]
        PRIMARY KEY ([campaign_id], [campaign_date])
);
GO

;WITH CampaignDates AS
(
    SELECT
        [campaign_id],
        [campaign_name],
        [campaign_type],
        [start_date],
        [end_date],
        [start_date] AS [campaign_date]
    FROM [bronze].[campaign_calendar]
    WHERE [start_date] IS NOT NULL
      AND [end_date] IS NOT NULL
      AND [end_date] >= [start_date]

    UNION ALL

    SELECT
        [campaign_id],
        [campaign_name],
        [campaign_type],
        [start_date],
        [end_date],
        DATEADD(DAY, 1, [campaign_date])
    FROM CampaignDates
    WHERE DATEADD(DAY, 1, [campaign_date]) <= [end_date]
)
INSERT INTO [silver].[campaign_calendar]
(
    [campaign_date],
    [campaign_id],
    [campaign_name],
    [campaign_type],
    [start_date],
    [end_date]
)
SELECT
    [campaign_date],
    LTRIM(RTRIM([campaign_id])),
    NULLIF(LTRIM(RTRIM([campaign_name])), ''),
    NULLIF(LTRIM(RTRIM([campaign_type])), ''),
    [start_date],
    [end_date]
FROM CampaignDates
WHERE NULLIF(LTRIM(RTRIM([campaign_id])), '') IS NOT NULL
OPTION (MAXRECURSION 0);
GO

/* REGIONS */

IF OBJECT_ID(N'silver.regions', N'U') IS NULL
BEGIN
    CREATE TABLE [silver].[regions]
    (
        [region_version_id] bigint IDENTITY(1,1) NOT NULL
            CONSTRAINT [PK_silver_regions] PRIMARY KEY,
        [state] varchar(50) NOT NULL,
        [region] varchar(50) NULL,
        [valid_from] datetime2(7) NOT NULL,
        [valid_to] datetime2(7) NULL,
        [is_current] bit NOT NULL
    );
END

IF NOT EXISTS
(
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'silver.regions')
      AND name = N'UX_silver_regions_current'
)
    CREATE UNIQUE INDEX UX_silver_regions_current
        ON silver.regions ([state])
        WHERE is_current = 1 AND [state] IS NOT NULL;
GO

DROP TABLE IF EXISTS #RegionSource;

CREATE TABLE #RegionSource
(
    [state] varchar(50) NOT NULL,
    [region] varchar(50) NULL
);

IF EXISTS
(
    SELECT 1
    FROM bronze.regions
    WHERE NULLIF(LTRIM(RTRIM([state])), '') IS NULL
)
BEGIN
    ;THROW 50003, 'A region source row has no state business key.', 1;
END;

INSERT INTO #RegionSource ([state], [region])
SELECT DISTINCT
    NULLIF(LTRIM(RTRIM([state])), ''),
    NULLIF(LTRIM(RTRIM([region])), '')
FROM bronze.regions;

IF EXISTS
(
    SELECT [state]
    FROM #RegionSource
    GROUP BY [state]
    HAVING COUNT(*) > 1
)
BEGIN
    ;THROW 50002, 'A state has multiple region values in the region source snapshot.', 1;
END;

DECLARE @RegionLoadTime datetime2(7) = SYSUTCDATETIME();

BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE current_region
    SET valid_to = @RegionLoadTime,
        is_current = 0
    FROM silver.regions AS current_region
    INNER JOIN #RegionSource AS source_region
        ON source_region.[state] = current_region.[state]
    WHERE current_region.is_current = 1
      AND EXISTS
      (
          SELECT current_region.[region]
          EXCEPT
          SELECT source_region.[region]
      );

    /* Bronze is a complete snapshot: close current states no longer present. */
    UPDATE current_region
    SET valid_to = @RegionLoadTime,
        is_current = 0
    FROM silver.regions AS current_region
    WHERE current_region.is_current = 1
      AND NOT EXISTS
      (
          SELECT 1
          FROM #RegionSource AS source_region
          WHERE source_region.[state] = current_region.[state]
      );

    INSERT INTO silver.regions
    (
        [state],
        [region],
        [valid_from],
        [valid_to],
        [is_current]
    )
    SELECT
        source_region.[state],
        source_region.[region],
        @RegionLoadTime,
        NULL,
        1
    FROM #RegionSource AS source_region
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM silver.regions AS current_region
        WHERE current_region.[state] = source_region.[state]
          AND current_region.is_current = 1
    );

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

DROP TABLE #RegionSource;
GO

/* ORDERS */

IF OBJECT_ID(N'silver.orders', N'U') IS NOT NULL
    DROP TABLE silver.orders;
GO

CREATE TABLE [silver].[orders]
(
    [order_id]                     varchar(32) NULL,
    [customer_id]                  varchar(32) NULL,
    [order_status]                 varchar(20) NULL,
    [order_purchase_timestamp]     datetime2(0) NULL,
    [order_approved_at]            datetime2(0) NULL,
    [order_delivered_carrier_date] datetime2(0) NULL,
    [order_delivered_customer_date] datetime2(0) NULL,
    [order_estimated_delivery_date] datetime2(0) NULL
);
GO

INSERT INTO [silver].[orders]
(
    [order_id],
    [customer_id],
    [order_status],
    [order_purchase_timestamp],
    [order_approved_at],
    [order_delivered_carrier_date],
    [order_delivered_customer_date],
    [order_estimated_delivery_date]
)
SELECT
    NULLIF(LTRIM(RTRIM([order_id])), ''),
    NULLIF(LTRIM(RTRIM([customer_id])), ''),
    CASE
        WHEN NULLIF(LTRIM(RTRIM([order_status])), '') IS NULL THEN NULL
        WHEN LOWER(LTRIM(RTRIM([order_status]))) IN ('canceled', 'cancelled') THEN 'canceled'
        ELSE LOWER(LTRIM(RTRIM([order_status])))
    END,
    CASE
        WHEN [order_purchase_timestamp] = '19000101' THEN NULL
        WHEN YEAR([order_purchase_timestamp]) = 2081 THEN DATEADD(YEAR, -63, [order_purchase_timestamp])
        ELSE [order_purchase_timestamp]
    END,
    CASE
        WHEN [order_approved_at] = '19000101' THEN NULL
        WHEN YEAR([order_approved_at]) = 2081 THEN DATEADD(YEAR, -63, [order_approved_at])
        ELSE [order_approved_at]
    END,
    CASE
        WHEN [order_delivered_carrier_date] = '19000101' THEN NULL
        WHEN YEAR([order_delivered_carrier_date]) = 2081 THEN DATEADD(YEAR, -63, [order_delivered_carrier_date])
        ELSE [order_delivered_carrier_date]
    END,
    CASE
        WHEN [order_delivered_customer_date] = '19000101' THEN NULL
        WHEN YEAR([order_delivered_customer_date]) = 2081 THEN DATEADD(YEAR, -63, [order_delivered_customer_date])
        ELSE [order_delivered_customer_date]
    END,
    CASE
        WHEN [order_estimated_delivery_date] = '19000101' THEN NULL
        WHEN YEAR([order_estimated_delivery_date]) = 2081 THEN DATEADD(YEAR, -63, [order_estimated_delivery_date])
        ELSE [order_estimated_delivery_date]
    END
FROM [bronze].[orders];
GO

/* ORDER ITEMS */

IF OBJECT_ID(N'silver.order_items', N'U') IS NOT NULL
    DROP TABLE silver.order_items;
GO

CREATE TABLE [silver].[order_items]
(
    [order_id]            varchar(32) NULL,
    [order_item_id]       int NULL,
    [product_id]          varchar(32) NULL,
    [seller_id]           varchar(32) NULL,
    [shipping_limit_date] datetime2(0) NULL,
    [price]               decimal(15, 2) NULL,
    [freight_value]       decimal(15, 2) NULL
);
GO

INSERT INTO [silver].[order_items]
(
    [order_id],
    [order_item_id],
    [product_id],
    [seller_id],
    [shipping_limit_date],
    [price],
    [freight_value]
)
SELECT
    NULLIF(LTRIM(RTRIM([order_id])), ''),
    [order_item_id],
    NULLIF(LTRIM(RTRIM([product_id])), ''),
    NULLIF(LTRIM(RTRIM([seller_id])), ''),
    CASE
        WHEN [shipping_limit_date] = '19000101' THEN NULL
        WHEN YEAR([shipping_limit_date]) = 2081 THEN DATEADD(YEAR, -63, [shipping_limit_date])
        ELSE [shipping_limit_date]
    END,
    [price],
    [freight_value]
FROM [bronze].[order_items];
GO
