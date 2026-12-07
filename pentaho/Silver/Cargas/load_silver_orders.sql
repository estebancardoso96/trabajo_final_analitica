USE [base_esteban];
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
/* ORDERS */

IF OBJECT_ID(N'silver.orders', N'U') IS NOT NULL
    DROP TABLE silver.orders;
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
    [order_purchase_timestamp],
    [order_approved_at],
    [order_delivered_carrier_date],
    [order_delivered_customer_date],
    [order_estimated_delivery_date]
FROM [bronze].[orders];
