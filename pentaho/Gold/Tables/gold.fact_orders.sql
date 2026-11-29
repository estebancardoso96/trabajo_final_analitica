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
