CREATE TABLE [gold].[dim_categories]
(
    [category_version_id] bigint NOT NULL
        CONSTRAINT [PK_gold_dim_categories] PRIMARY KEY,
    [olist_category] varchar(100) NOT NULL,
    [product_category_name_english] varchar(100) NOT NULL,
    [id_budget_category] int NOT NULL,
    [budget_category] varchar(200) NOT NULL,
    [valid_from] datetime2(7) NOT NULL,
    [valid_to] datetime2(7) NULL,
    [is_current] bit NOT NULL,
    CONSTRAINT [UQ_gold_dim_categories_category_version]
        UNIQUE ([olist_category], [valid_from]),
    CONSTRAINT [FK_gold_dim_categories_budget_category]
        FOREIGN KEY ([id_budget_category])
        REFERENCES [gold].[dim_budget_category] ([id_budget_category])
);
GO
