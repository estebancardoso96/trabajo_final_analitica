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
