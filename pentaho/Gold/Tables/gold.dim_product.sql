CREATE TABLE [gold].[dim_product]
(
    [product_id] varchar(100) NOT NULL CONSTRAINT [PK_gold_dim_product] PRIMARY KEY,
    [product_category_name] varchar(100) NULL,
    [category_version_id] bigint NOT NULL,
    CONSTRAINT [FK_gold_dim_product_category_version]
        FOREIGN KEY ([category_version_id]) REFERENCES [gold].[dim_categories] ([category_version_id])
);
GO
