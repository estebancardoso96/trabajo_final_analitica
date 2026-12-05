USE [base_esteban];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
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
