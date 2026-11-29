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

IF OBJECT_ID(N'silver.categories', N'U') IS NOT NULL
    DROP TABLE silver.categories;
GO

CREATE TABLE silver.categories
(
    olist_category                 varchar(100) NULL,
    product_category_name_english varchar(100) NULL,
    budget_category               varchar(100) NULL
);
GO

INSERT INTO silver.categories
(
    olist_category,
    product_category_name_english,
    budget_category
)
SELECT
    NULLIF(LTRIM(RTRIM(t.product_category_name)), ''),
    NULLIF(LTRIM(RTRIM(c.olist_category)), ''),
    NULLIF(LTRIM(RTRIM(c.budget_category)), '')
FROM bronze.categories AS c
    LEFT JOIN bronze.product_category_name_translation AS t
        ON LTRIM(RTRIM(c.olist_category)) = LTRIM(RTRIM(t.product_category_name_english))
WHERE NULLIF(LTRIM(RTRIM(c.olist_category)), '') IS NOT NULL;
GO

/* Completa las traducciones disponibles en Bronze. */
UPDATE sc
SET sc.product_category_name_english =
    NULLIF(LTRIM(RTRIM(t.product_category_name_english)), '')
FROM silver.categories AS sc
INNER JOIN bronze.product_category_name_translation AS t
    ON LTRIM(RTRIM(t.product_category_name_english)) = LTRIM(RTRIM(sc.olist_category));
GO

UPDATE silver.categories
SET olist_category = product_category_name_english
WHERE olist_category IS NULL;

UPDATE silver.categories
SET product_category_name_english = 'portable_kitchen_and_food_preparation_devices'
WHERE olist_category = 'portateis_cozinha_e_preparadores_de_alimentos';

INSERT INTO silver.categories([olist_category], [product_category_name_english], [budget_category])
VALUES ('Others','Others','Others')

GO

/* PRODUCTS */

IF OBJECT_ID(N'silver.products', N'U') IS NOT NULL
    DROP TABLE silver.products;
GO

CREATE TABLE silver.products
(
    product_id                       varchar(100) NULL,
    product_category_name            varchar(100) NULL,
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

/* BUDGET 2018 */

IF OBJECT_ID(N'silver.budget2018', N'U') IS NOT NULL
    DROP TABLE silver.budget2018;
GO

CREATE TABLE [silver].[budget2018]
(
    [version]             varchar(50) NULL,
    [region]              varchar(50) NULL,
    [category]            varchar(200) NULL,
    [budget_date]         date NULL,
    [budget_thousand_brl] decimal(18, 2) NULL,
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
    [budget_thousand_brl],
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
    [budget_value],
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
    FROM [bronze].[budget_2018]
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
);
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
      AND [end_date] > [start_date]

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

IF OBJECT_ID(N'silver.regions', N'U') IS NOT NULL
    DROP TABLE silver.regions;
GO

CREATE TABLE [silver].[regions]
(
    [state]  varchar(50) NULL,
    [region] varchar(50) NULL
);
GO

INSERT INTO [silver].[regions]
(
    [state],
    [region]
)
SELECT
    NULLIF(LTRIM(RTRIM([state])), ''),
    NULLIF(LTRIM(RTRIM([region])), '')
FROM [bronze].[regions];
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
