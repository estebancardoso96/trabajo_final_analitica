USE [base_esteban];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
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
