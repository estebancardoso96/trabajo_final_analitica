IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'errors')
    EXEC(N'CREATE SCHEMA [errors]');

CREATE TABLE [errors].[fact_sales]
(
    [rejection_id] bigint IDENTITY(1,1) NOT NULL
        CONSTRAINT [PK_errors_fact_sales] PRIMARY KEY,
    [rejected_at] datetime2(7) NOT NULL,
    [rejection_reason] varchar(60) NOT NULL,
    [order_id] varchar(32) NULL,
    [order_item_id] int NULL,
    [product_id] varchar(32) NULL,
    [customer_id] varchar(32) NULL,
    [price] decimal(15, 2) NULL,
    [freight_value] decimal(15, 2) NULL,
    [order_status] varchar(20) NULL,
    [bronze_order_purchase_timestamp] datetime2(0) NULL,
    [silver_order_purchase_timestamp] datetime2(0) NULL
);
