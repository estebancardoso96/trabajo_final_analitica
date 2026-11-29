CREATE TABLE [gold].[dim_category]
(
    [category_version_key] bigint NOT NULL CONSTRAINT [PK_gold_dim_category] PRIMARY KEY,
    [category_business_key] varchar(100) NOT NULL,
    [category_name_pt] varchar(100) NULL,
    [budget_category] varchar(100) NULL,
    [valid_from] datetime2(7) NULL,
    [valid_to] datetime2(7) NULL,
    [is_current] bit NOT NULL
);
GO
