CREATE TABLE [gold].[fact_sales]
(
    [product_id] varchar(32) NOT NULL,
    [order_id] varchar(32) NOT NULL,
    [order_item_id] int NOT NULL,
    [customer_id] varchar(32) NULL,
    [price] decimal(15, 2) NULL,
    [freight_value] decimal(15, 2) NULL,
    [order_status] varchar(20) NULL,
    [order_purchase_timestamp] datetime2(0) NULL,
    CONSTRAINT [PK_gold_fact_sales]
        PRIMARY KEY ([product_id], [order_id], [order_item_id])
);
GO
