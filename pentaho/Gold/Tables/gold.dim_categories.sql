CREATE TABLE [gold].[dim_categories]
(
    [category_version_id] bigint NOT NULL
        CONSTRAINT [PK_gold_dim_categories] PRIMARY KEY,
    [olist_category] varchar(100) NOT NULL,
    [product_category_name_english] varchar(100) NOT NULL,
    [budget_category] varchar(100) NULL,
    [valid_from] datetime2(7) NOT NULL,
    [valid_to] datetime2(7) NULL,
    [is_current] bit NOT NULL,
    CONSTRAINT [UQ_gold_dim_categories_category_version]
        UNIQUE ([olist_category], [valid_from])
);
GO
