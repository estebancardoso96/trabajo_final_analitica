CREATE TABLE [gold].[fact_sales]
(
    [id_order_item] int IDENTITY(1,1) NOT NULL
        CONSTRAINT [PK_gold_fact_sales] PRIMARY KEY,
    [order_item_id] int NOT NULL,
    [id_order] int NOT NULL,
    [id_product] int NOT NULL,
    [id_customer] int NOT NULL,
    [price] decimal(15, 2) NULL,
    [freight_value] decimal(15, 2) NULL,
    [order_status] varchar(20) NULL,
    [order_purchase_timestamp] datetime2(0) NULL,
    CONSTRAINT [UQ_gold_fact_sales_order_item]
        UNIQUE ([id_order], [order_item_id]),
    CONSTRAINT [FK_gold_fact_sales_product]
        FOREIGN KEY ([id_product]) REFERENCES [gold].[dim_products] ([id_product]),
    CONSTRAINT [FK_gold_fact_sales_customer]
        FOREIGN KEY ([id_customer]) REFERENCES [gold].[dim_customers] ([id_customer])
);
GO
