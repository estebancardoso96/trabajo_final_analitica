CREATE TABLE [gold].[dim_customers]
(
    [id_customer] int IDENTITY(1,1) NOT NULL CONSTRAINT [PK_gold_dim_customers] PRIMARY KEY,
    [customer_id] varchar(100) NOT NULL,
    [id_geography] int NOT NULL,
    CONSTRAINT [UQ_gold_dim_customers_customer_id] UNIQUE ([customer_id]),
    CONSTRAINT [FK_gold_dim_customers_geography]
        FOREIGN KEY ([id_geography]) REFERENCES [gold].[dim_geography] ([id_geography])
);
GO
