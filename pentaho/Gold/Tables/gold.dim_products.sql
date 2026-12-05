CREATE TABLE [gold].[dim_products]
(
    [id_product] int IDENTITY(1,1) NOT NULL
        CONSTRAINT [PK_gold_dim_products] PRIMARY KEY,
    [product_id] varchar(100) NOT NULL
        CONSTRAINT [UQ_gold_dim_products_product_id] UNIQUE,
    [product_category_name] varchar(100) NULL,
    [category_version_id] bigint NULL,
    CONSTRAINT [FK_gold_dim_products_category_version]
        FOREIGN KEY ([category_version_id])
        REFERENCES [gold].[dim_categories] ([category_version_id])
);
GO
