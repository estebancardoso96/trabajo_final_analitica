USE [base_esteban];
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'gold')
    EXEC(N'CREATE SCHEMA [gold]');
GO

/* Gold is fully rebuilt from Silver on each execution. */
DROP TABLE IF EXISTS [gold].[fact_sales];
DROP TABLE IF EXISTS [gold].[fact_orders];
DROP TABLE IF EXISTS [gold].[fact_budget];
DROP TABLE IF EXISTS [gold].[bridge_campaign_date];
DROP TABLE IF EXISTS [gold].[dim_campaign];
DROP TABLE IF EXISTS [gold].[dim_state_region];
DROP TABLE IF EXISTS [gold].[dim_category];
DROP TABLE IF EXISTS [gold].[dim_product];
DROP TABLE IF EXISTS [gold].[dim_customer];
DROP TABLE IF EXISTS [gold].[dim_budget_version];
DROP TABLE IF EXISTS [gold].[dim_budget_category];
DROP TABLE IF EXISTS [gold].[dim_macro_region];
DROP TABLE IF EXISTS [gold].[dim_date];
GO

/* DIMENSIONS */

CREATE TABLE [gold].[dim_date]
(
    [date_key] int NOT NULL CONSTRAINT [PK_gold_dim_date] PRIMARY KEY,
    [calendar_date] date NULL,
    [calendar_year] smallint NULL,
    [calendar_quarter] tinyint NULL,
    [calendar_month] tinyint NULL,
    [month_start_date] date NULL,
    [day_of_month] tinyint NULL,
    [weekday_iso] tinyint NULL,
    [is_weekend] bit NULL,
    CONSTRAINT [UQ_gold_dim_date_calendar_date] UNIQUE ([calendar_date])
);
GO

CREATE TABLE [gold].[dim_customer]
(
    [customer_id] varchar(200) NOT NULL CONSTRAINT [PK_gold_dim_customer] PRIMARY KEY,
    [customer_zip_code_prefix] varchar(200) NULL,
    [customer_city] varchar(200) NULL,
    [customer_state] varchar(200) NULL
);
GO

CREATE TABLE [gold].[dim_product]
(
    [product_id] varchar(100) NOT NULL CONSTRAINT [PK_gold_dim_product] PRIMARY KEY,
    [product_category_name] varchar(100) NULL,
    [product_name_length] int NULL,
    [product_description_length] int NULL,
    [product_photos_qty] int NULL,
    [product_weight_g] int NULL,
    [product_length_cm] int NULL,
    [product_height_cm] int NULL,
    [product_width_cm] int NULL
);
GO

CREATE TABLE [gold].[dim_category]
(
    [category_version_key] bigint NOT NULL CONSTRAINT [PK_gold_dim_category] PRIMARY KEY,
    [category_business_key] varchar(100) NOT NULL,
    [category_name_pt] varchar(100) NULL,
    [budget_category] varchar(100) NULL,
    [valid_from] datetime2(7) NULL,
    [valid_to] datetime2(7) NULL,
    [is_current] bit NOT NULL
);
GO

CREATE TABLE [gold].[dim_budget_category]
(
    [budget_category] varchar(100) NOT NULL CONSTRAINT [PK_gold_dim_budget_category] PRIMARY KEY
);
GO

CREATE TABLE [gold].[dim_budget_version]
(
    [version_name] varchar(50) NOT NULL CONSTRAINT [PK_gold_dim_budget_version] PRIMARY KEY
);
GO

CREATE TABLE [gold].[dim_macro_region]
(
    [region_name] varchar(50) NOT NULL CONSTRAINT [PK_gold_dim_macro_region] PRIMARY KEY
);
GO

CREATE TABLE [gold].[dim_state_region]
(
    [state_region_version_key] bigint NOT NULL CONSTRAINT [PK_gold_dim_state_region] PRIMARY KEY,
    [state] varchar(50) NULL,
    [region_name] varchar(50) NOT NULL,
    [valid_from] datetime2(7) NULL,
    [valid_to] datetime2(7) NULL,
    [is_current] bit NOT NULL,
    CONSTRAINT [FK_gold_dim_state_region_macro_region]
        FOREIGN KEY ([region_name]) REFERENCES [gold].[dim_macro_region] ([region_name])
);
GO

CREATE TABLE [gold].[dim_campaign]
(
    [campaign_id] varchar(20) NOT NULL CONSTRAINT [PK_gold_dim_campaign] PRIMARY KEY,
    [campaign_name] varchar(100) NULL,
    [campaign_type] varchar(30) NULL,
    [start_date] date NULL,
    [end_date] date NULL
);
GO

CREATE TABLE [gold].[bridge_campaign_date]
(
    [campaign_id] varchar(20) NOT NULL,
    [date_key] int NOT NULL,
    CONSTRAINT [PK_gold_bridge_campaign_date] PRIMARY KEY ([campaign_id], [date_key]),
    CONSTRAINT [FK_gold_bridge_campaign_date_campaign]
        FOREIGN KEY ([campaign_id]) REFERENCES [gold].[dim_campaign] ([campaign_id]),
    CONSTRAINT [FK_gold_bridge_campaign_date_date]
        FOREIGN KEY ([date_key]) REFERENCES [gold].[dim_date] ([date_key])
);
GO

/* FACTS */

CREATE TABLE [gold].[fact_sales]
(
    [sales_line_key] bigint IDENTITY(1,1) NOT NULL CONSTRAINT [PK_gold_fact_sales] PRIMARY KEY,
    [order_id] varchar(32) NULL,
    [order_item_id] int NULL,
    [order_status] varchar(20) NULL,
    [customer_id] varchar(200) NOT NULL,
    [product_id] varchar(100) NOT NULL,
    [seller_id] varchar(32) NULL,
    [purchase_date_key] int NOT NULL,
    [shipping_limit_date_key] int NOT NULL,
    [category_version_key] bigint NOT NULL,
    [budget_category] varchar(100) NOT NULL,
    [region_name] varchar(50) NOT NULL,
    [state_region_version_key] bigint NOT NULL,
    [order_purchase_timestamp] datetime2(0) NULL,
    [shipping_limit_date] datetime2(0) NULL,
    [price] decimal(15, 2) NULL,
    [freight_value] decimal(15, 2) NULL,
    CONSTRAINT [FK_gold_fact_sales_customer]
        FOREIGN KEY ([customer_id]) REFERENCES [gold].[dim_customer] ([customer_id]),
    CONSTRAINT [FK_gold_fact_sales_product]
        FOREIGN KEY ([product_id]) REFERENCES [gold].[dim_product] ([product_id]),
    CONSTRAINT [FK_gold_fact_sales_purchase_date]
        FOREIGN KEY ([purchase_date_key]) REFERENCES [gold].[dim_date] ([date_key]),
    CONSTRAINT [FK_gold_fact_sales_shipping_date]
        FOREIGN KEY ([shipping_limit_date_key]) REFERENCES [gold].[dim_date] ([date_key]),
    CONSTRAINT [FK_gold_fact_sales_category]
        FOREIGN KEY ([category_version_key]) REFERENCES [gold].[dim_category] ([category_version_key]),
    CONSTRAINT [FK_gold_fact_sales_budget_category]
        FOREIGN KEY ([budget_category]) REFERENCES [gold].[dim_budget_category] ([budget_category]),
    CONSTRAINT [FK_gold_fact_sales_macro_region]
        FOREIGN KEY ([region_name]) REFERENCES [gold].[dim_macro_region] ([region_name]),
    CONSTRAINT [FK_gold_fact_sales_state_region]
        FOREIGN KEY ([state_region_version_key]) REFERENCES [gold].[dim_state_region] ([state_region_version_key])
);
GO

CREATE UNIQUE INDEX [UX_gold_fact_sales_order_item]
    ON [gold].[fact_sales] ([order_id], [order_item_id])
    WHERE [order_id] IS NOT NULL AND [order_item_id] IS NOT NULL;
GO

CREATE TABLE [gold].[fact_orders]
(
    [order_fact_key] bigint IDENTITY(1,1) NOT NULL CONSTRAINT [PK_gold_fact_orders] PRIMARY KEY,
    [order_id] varchar(32) NULL,
    [order_status] varchar(20) NULL,
    [customer_id] varchar(200) NOT NULL,
    [purchase_date_key] int NOT NULL,
    [approved_date_key] int NOT NULL,
    [delivered_carrier_date_key] int NOT NULL,
    [delivered_customer_date_key] int NOT NULL,
    [estimated_delivery_date_key] int NOT NULL,
    [region_name] varchar(50) NOT NULL,
    [state_region_version_key] bigint NOT NULL,
    [order_purchase_timestamp] datetime2(0) NULL,
    [order_approved_at] datetime2(0) NULL,
    [order_delivered_carrier_date] datetime2(0) NULL,
    [order_delivered_customer_date] datetime2(0) NULL,
    [order_estimated_delivery_date] datetime2(0) NULL,
    [order_count] tinyint NOT NULL,
    CONSTRAINT [FK_gold_fact_orders_customer]
        FOREIGN KEY ([customer_id]) REFERENCES [gold].[dim_customer] ([customer_id]),
    CONSTRAINT [FK_gold_fact_orders_purchase_date]
        FOREIGN KEY ([purchase_date_key]) REFERENCES [gold].[dim_date] ([date_key]),
    CONSTRAINT [FK_gold_fact_orders_approved_date]
        FOREIGN KEY ([approved_date_key]) REFERENCES [gold].[dim_date] ([date_key]),
    CONSTRAINT [FK_gold_fact_orders_carrier_date]
        FOREIGN KEY ([delivered_carrier_date_key]) REFERENCES [gold].[dim_date] ([date_key]),
    CONSTRAINT [FK_gold_fact_orders_delivered_date]
        FOREIGN KEY ([delivered_customer_date_key]) REFERENCES [gold].[dim_date] ([date_key]),
    CONSTRAINT [FK_gold_fact_orders_estimated_date]
        FOREIGN KEY ([estimated_delivery_date_key]) REFERENCES [gold].[dim_date] ([date_key]),
    CONSTRAINT [FK_gold_fact_orders_macro_region]
        FOREIGN KEY ([region_name]) REFERENCES [gold].[dim_macro_region] ([region_name]),
    CONSTRAINT [FK_gold_fact_orders_state_region]
        FOREIGN KEY ([state_region_version_key]) REFERENCES [gold].[dim_state_region] ([state_region_version_key])
);
GO

CREATE UNIQUE INDEX [UX_gold_fact_orders_order_id]
    ON [gold].[fact_orders] ([order_id])
    WHERE [order_id] IS NOT NULL;
GO

CREATE TABLE [gold].[fact_budget]
(
    [budget_fact_key] bigint IDENTITY(1,1) NOT NULL CONSTRAINT [PK_gold_fact_budget] PRIMARY KEY,
    [budget_date_key] int NOT NULL,
    [version_name] varchar(50) NOT NULL,
    [region_name] varchar(50) NOT NULL,
    [budget_category] varchar(100) NOT NULL,
    [budget_thousand_brl] decimal(18, 3) NULL,
    CONSTRAINT [FK_gold_fact_budget_date]
        FOREIGN KEY ([budget_date_key]) REFERENCES [gold].[dim_date] ([date_key]),
    CONSTRAINT [FK_gold_fact_budget_version]
        FOREIGN KEY ([version_name]) REFERENCES [gold].[dim_budget_version] ([version_name]),
    CONSTRAINT [FK_gold_fact_budget_region]
        FOREIGN KEY ([region_name]) REFERENCES [gold].[dim_macro_region] ([region_name]),
    CONSTRAINT [FK_gold_fact_budget_category]
        FOREIGN KEY ([budget_category]) REFERENCES [gold].[dim_budget_category] ([budget_category])
);
GO

CREATE UNIQUE INDEX [UX_gold_fact_budget_grain]
    ON [gold].[fact_budget] ([budget_date_key], [version_name], [region_name], [budget_category]);
GO

/* Seed members for missing relationships. */
INSERT INTO [gold].[dim_date]
    ([date_key], [calendar_date], [calendar_year], [calendar_quarter], [calendar_month], [month_start_date], [day_of_month], [weekday_iso], [is_weekend])
VALUES (0, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL);

INSERT INTO [gold].[dim_customer] ([customer_id]) VALUES ('Unknown');
INSERT INTO [gold].[dim_product] ([product_id]) VALUES ('Unknown');
INSERT INTO [gold].[dim_category] ([category_version_key], [category_business_key], [budget_category], [is_current])
VALUES (0, 'Unknown', 'Unmapped', 1);
INSERT INTO [gold].[dim_budget_category] ([budget_category]) VALUES ('Unmapped');
INSERT INTO [gold].[dim_budget_version] ([version_name]) VALUES ('Unknown');
INSERT INTO [gold].[dim_macro_region] ([region_name]) VALUES ('Unknown');
INSERT INTO [gold].[dim_state_region] ([state_region_version_key], [region_name], [is_current])
VALUES (0, 'Unknown', 1);
GO

/* Date dimension: cover all dates used by the facts and campaign bridge. */
DECLARE @DateStart date;
DECLARE @DateEnd date;

SELECT
    @DateStart = MIN([source_date]),
    @DateEnd = MAX([source_date])
FROM
(
    SELECT CONVERT(date, [order_purchase_timestamp]) AS [source_date] FROM [silver].[orders]
    UNION ALL SELECT CONVERT(date, [order_approved_at]) FROM [silver].[orders]
    UNION ALL SELECT CONVERT(date, [order_delivered_carrier_date]) FROM [silver].[orders]
    UNION ALL SELECT CONVERT(date, [order_delivered_customer_date]) FROM [silver].[orders]
    UNION ALL SELECT CONVERT(date, [order_estimated_delivery_date]) FROM [silver].[orders]
    UNION ALL SELECT CONVERT(date, [shipping_limit_date]) FROM [silver].[order_items]
    UNION ALL SELECT [budget_date] FROM [silver].[budget2018]
    UNION ALL SELECT [campaign_date] FROM [silver].[campaign_calendar]
) AS [date_sources]
WHERE [source_date] IS NOT NULL;

SET @DateStart = COALESCE(@DateStart, CONVERT(date, '20160101', 112));
SET @DateEnd = COALESCE(@DateEnd, @DateStart);

;WITH [CalendarDates] AS
(
    SELECT @DateStart AS [calendar_date]
    UNION ALL
    SELECT DATEADD(day, 1, [calendar_date])
    FROM [CalendarDates]
    WHERE [calendar_date] < @DateEnd
)
INSERT INTO [gold].[dim_date]
(
    [date_key], [calendar_date], [calendar_year], [calendar_quarter],
    [calendar_month], [month_start_date], [day_of_month], [weekday_iso], [is_weekend]
)
SELECT
    CONVERT(int, CONVERT(char(8), [calendar_date], 112)),
    [calendar_date],
    DATEPART(year, [calendar_date]),
    DATEPART(quarter, [calendar_date]),
    DATEPART(month, [calendar_date]),
    DATEFROMPARTS(DATEPART(year, [calendar_date]), DATEPART(month, [calendar_date]), 1),
    DATEPART(day, [calendar_date]),
    ((DATEDIFF(day, CONVERT(date, '19000101', 112), [calendar_date]) % 7) + 1),
    CASE WHEN ((DATEDIFF(day, CONVERT(date, '19000101', 112), [calendar_date]) % 7) + 1) > 5 THEN 1 ELSE 0 END
FROM [CalendarDates]
OPTION (MAXRECURSION 0);
GO

/* Load descriptive dimensions. */
INSERT INTO [gold].[dim_customer]
    ([customer_id], [customer_zip_code_prefix], [customer_city], [customer_state])
SELECT DISTINCT
    NULLIF(LTRIM(RTRIM([customer_id])), ''),
    NULLIF(LTRIM(RTRIM([customer_zip_code_prefix])), ''),
    NULLIF(LTRIM(RTRIM([customer_city])), ''),
    NULLIF(LTRIM(RTRIM([customer_state])), '')
FROM [silver].[customers]
WHERE NULLIF(LTRIM(RTRIM([customer_id])), '') IS NOT NULL
  AND LTRIM(RTRIM([customer_id])) <> 'Unknown';
GO

INSERT INTO [gold].[dim_product]
(
    [product_id], [product_category_name], [product_name_length],
    [product_description_length], [product_photos_qty], [product_weight_g],
    [product_length_cm], [product_height_cm], [product_width_cm]
)
SELECT DISTINCT
    NULLIF(LTRIM(RTRIM([product_id])), ''),
    NULLIF(LTRIM(RTRIM([product_category_name])), ''),
    [product_name_length],
    [product_description_length],
    [product_photos_qty],
    [product_weight_g],
    [product_length_cm],
    [product_height_cm],
    [product_width_cm]
FROM [silver].[products]
WHERE NULLIF(LTRIM(RTRIM([product_id])), '') IS NOT NULL
  AND LTRIM(RTRIM([product_id])) <> 'Unknown';
GO

INSERT INTO [gold].[dim_category]
(
    [category_version_key], [category_business_key], [category_name_pt],
    [budget_category], [valid_from], [valid_to], [is_current]
)
SELECT
    [category_version_id],
    [product_category_name_english],
    [olist_category],
    [budget_category],
    [valid_from],
    [valid_to],
    [is_current]
FROM [silver].[categories];
GO

INSERT INTO [gold].[dim_budget_category] ([budget_category])
SELECT DISTINCT NULLIF(LTRIM(RTRIM([budget_category])), '')
FROM [silver].[categories]
WHERE NULLIF(LTRIM(RTRIM([budget_category])), '') IS NOT NULL
  AND NULLIF(LTRIM(RTRIM([budget_category])), '') <> 'Unmapped'
UNION
SELECT DISTINCT NULLIF(LTRIM(RTRIM([category])), '')
FROM [silver].[budget2018]
WHERE NULLIF(LTRIM(RTRIM([category])), '') IS NOT NULL
  AND NULLIF(LTRIM(RTRIM([category])), '') <> 'Unmapped';
GO

INSERT INTO [gold].[dim_budget_version] ([version_name])
SELECT DISTINCT NULLIF(LTRIM(RTRIM([version])), '')
FROM [silver].[budget2018]
WHERE NULLIF(LTRIM(RTRIM([version])), '') IS NOT NULL
  AND NULLIF(LTRIM(RTRIM([version])), '') <> 'Unknown';
GO

INSERT INTO [gold].[dim_macro_region] ([region_name])
SELECT DISTINCT NULLIF(LTRIM(RTRIM([region])), '')
FROM [silver].[regions]
WHERE NULLIF(LTRIM(RTRIM([region])), '') IS NOT NULL
  AND NULLIF(LTRIM(RTRIM([region])), '') <> 'Unknown'
UNION
SELECT DISTINCT NULLIF(LTRIM(RTRIM([region])), '')
FROM [silver].[budget2018]
WHERE NULLIF(LTRIM(RTRIM([region])), '') IS NOT NULL
  AND NULLIF(LTRIM(RTRIM([region])), '') <> 'Unknown';
GO

INSERT INTO [gold].[dim_state_region]
(
    [state_region_version_key], [state], [region_name], [valid_from], [valid_to], [is_current]
)
SELECT
    [region_version_id],
    [state],
    COALESCE(NULLIF(LTRIM(RTRIM([region])), ''), 'Unknown'),
    [valid_from],
    [valid_to],
    [is_current]
FROM [silver].[regions];
GO

INSERT INTO [gold].[dim_campaign]
    ([campaign_id], [campaign_name], [campaign_type], [start_date], [end_date])
SELECT
    [campaign_id],
    MAX([campaign_name]),
    MAX([campaign_type]),
    MIN([start_date]),
    MAX([end_date])
FROM [silver].[campaign_calendar]
GROUP BY [campaign_id];
GO

INSERT INTO [gold].[bridge_campaign_date] ([campaign_id], [date_key])
SELECT DISTINCT
    [campaign_id],
    CONVERT(int, CONVERT(char(8), [campaign_date], 112))
FROM [silver].[campaign_calendar];
GO

/* FACT: one row per order item. Keep items even when their order or dimensions are missing. */
IF EXISTS
(
    SELECT LTRIM(RTRIM([olist_category]))
    FROM [silver].[categories]
    WHERE [is_current] = 1
      AND NULLIF(LTRIM(RTRIM([olist_category])), '') IS NOT NULL
    GROUP BY LTRIM(RTRIM([olist_category]))
    HAVING COUNT(*) > 1
)
BEGIN
    ;THROW 51001, 'Several current Olist categories share the same Portuguese name; sales would duplicate.', 1;
END;

INSERT INTO [gold].[fact_sales]
(
    [order_id], [order_item_id], [order_status], [customer_id], [product_id], [seller_id],
    [purchase_date_key], [shipping_limit_date_key], [category_version_key],
    [budget_category], [region_name], [state_region_version_key],
    [order_purchase_timestamp], [shipping_limit_date], [price], [freight_value]
)
SELECT
    oi.[order_id],
    oi.[order_item_id],
    o.[order_status],
    CASE WHEN dc.[customer_id] IS NULL THEN 'Unknown' ELSE dc.[customer_id] END,
    CASE WHEN dp.[product_id] IS NULL THEN 'Unknown' ELSE dp.[product_id] END,
    NULLIF(LTRIM(RTRIM(oi.[seller_id])), ''),
    COALESCE(dpurchase.[date_key], 0),
    COALESCE(dshipping.[date_key], 0),
    COALESCE(category_match.[category_version_id], category_others.[category_version_id], 0),
    COALESCE(NULLIF(LTRIM(RTRIM(category_match.[budget_category])), ''),
             NULLIF(LTRIM(RTRIM(category_others.[budget_category])), ''), 'Unmapped'),
    COALESCE(NULLIF(LTRIM(RTRIM(state_region.[region])), ''), 'Unknown'),
    COALESCE(state_region.[region_version_id], 0),
    o.[order_purchase_timestamp],
    oi.[shipping_limit_date],
    oi.[price],
    oi.[freight_value]
FROM [silver].[order_items] AS oi
LEFT JOIN [silver].[orders] AS o
    ON o.[order_id] = oi.[order_id]
LEFT JOIN [gold].[dim_customer] AS dc
    ON dc.[customer_id] = NULLIF(LTRIM(RTRIM(o.[customer_id])), '')
LEFT JOIN [gold].[dim_product] AS dp
    ON dp.[product_id] = NULLIF(LTRIM(RTRIM(oi.[product_id])), '')
LEFT JOIN [silver].[products] AS p
    ON p.[product_id] = NULLIF(LTRIM(RTRIM(oi.[product_id])), '')
LEFT JOIN [silver].[categories] AS category_match
    ON category_match.[olist_category] = p.[product_category_name]
   AND category_match.[is_current] = 1
LEFT JOIN [silver].[categories] AS category_others
    ON category_others.[product_category_name_english] = 'Others'
   AND category_others.[is_current] = 1
LEFT JOIN [gold].[dim_date] AS dpurchase
    ON dpurchase.[calendar_date] = CONVERT(date, o.[order_purchase_timestamp])
LEFT JOIN [gold].[dim_date] AS dshipping
    ON dshipping.[calendar_date] = CONVERT(date, oi.[shipping_limit_date])
LEFT JOIN [silver].[customers] AS customer_source
    ON NULLIF(LTRIM(RTRIM(customer_source.[customer_id])), '') = NULLIF(LTRIM(RTRIM(o.[customer_id])), '')
LEFT JOIN [silver].[regions] AS state_region
    ON LTRIM(RTRIM(state_region.[state])) = LTRIM(RTRIM(customer_source.[customer_state]))
   AND state_region.[is_current] = 1;
GO

/* FACT: one row per order, including orders without order items. */
INSERT INTO [gold].[fact_orders]
(
    [order_id], [order_status], [customer_id], [purchase_date_key], [approved_date_key],
    [delivered_carrier_date_key], [delivered_customer_date_key], [estimated_delivery_date_key],
    [region_name], [state_region_version_key], [order_purchase_timestamp], [order_approved_at],
    [order_delivered_carrier_date], [order_delivered_customer_date], [order_estimated_delivery_date],
    [order_count]
)
SELECT
    o.[order_id],
    o.[order_status],
    CASE WHEN dc.[customer_id] IS NULL THEN 'Unknown' ELSE dc.[customer_id] END,
    COALESCE(dpurchase.[date_key], 0),
    COALESCE(dapproved.[date_key], 0),
    COALESCE(dcarrier.[date_key], 0),
    COALESCE(ddelivered.[date_key], 0),
    COALESCE(destimated.[date_key], 0),
    COALESCE(NULLIF(LTRIM(RTRIM(state_region.[region])), ''), 'Unknown'),
    COALESCE(state_region.[region_version_id], 0),
    o.[order_purchase_timestamp],
    o.[order_approved_at],
    o.[order_delivered_carrier_date],
    o.[order_delivered_customer_date],
    o.[order_estimated_delivery_date],
    1
FROM [silver].[orders] AS o
LEFT JOIN [gold].[dim_customer] AS dc
    ON dc.[customer_id] = NULLIF(LTRIM(RTRIM(o.[customer_id])), '')
LEFT JOIN [silver].[customers] AS customer_source
    ON NULLIF(LTRIM(RTRIM(customer_source.[customer_id])), '') = NULLIF(LTRIM(RTRIM(o.[customer_id])), '')
LEFT JOIN [silver].[regions] AS state_region
    ON LTRIM(RTRIM(state_region.[state])) = LTRIM(RTRIM(customer_source.[customer_state]))
   AND state_region.[is_current] = 1
LEFT JOIN [gold].[dim_date] AS dpurchase
    ON dpurchase.[calendar_date] = CONVERT(date, o.[order_purchase_timestamp])
LEFT JOIN [gold].[dim_date] AS dapproved
    ON dapproved.[calendar_date] = CONVERT(date, o.[order_approved_at])
LEFT JOIN [gold].[dim_date] AS dcarrier
    ON dcarrier.[calendar_date] = CONVERT(date, o.[order_delivered_carrier_date])
LEFT JOIN [gold].[dim_date] AS ddelivered
    ON ddelivered.[calendar_date] = CONVERT(date, o.[order_delivered_customer_date])
LEFT JOIN [gold].[dim_date] AS destimated
    ON destimated.[calendar_date] = CONVERT(date, o.[order_estimated_delivery_date]);
GO

/* FACT: one row per monthly budget version, region and budget category. */
INSERT INTO [gold].[fact_budget]
(
    [budget_date_key], [version_name], [region_name], [budget_category], [budget_thousand_brl]
)
SELECT
    COALESCE(dd.[date_key], 0),
    COALESCE(NULLIF(LTRIM(RTRIM(b.[version])), ''), 'Unknown'),
    COALESCE(NULLIF(LTRIM(RTRIM(b.[region])), ''), 'Unknown'),
    COALESCE(NULLIF(LTRIM(RTRIM(b.[category])), ''), 'Unmapped'),
    b.[budget_thousand_brl]
FROM [silver].[budget2018] AS b
LEFT JOIN [gold].[dim_date] AS dd
    ON dd.[calendar_date] = b.[budget_date];
GO
