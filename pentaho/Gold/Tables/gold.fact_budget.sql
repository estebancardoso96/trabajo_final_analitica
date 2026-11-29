CREATE TABLE [gold].[fact_budget]
(
    [budget_fact_key] bigint IDENTITY(1,1) NOT NULL CONSTRAINT [PK_gold_fact_budget] PRIMARY KEY,
    [budget_date_key] int NOT NULL,
    [version_name] varchar(50) NOT NULL,
    [region_name] varchar(50) NOT NULL,
    [budget_category] varchar(100) NOT NULL,
    [budget_thousand_brl] decimal(18, 3) NULL,
    CONSTRAINT [FK_gold_fact_budget_date]
        FOREIGN KEY ([budget_date_key]) REFERENCES [gold].[dim_date] ([date_key]),
    CONSTRAINT [FK_gold_fact_budget_version]
        FOREIGN KEY ([version_name]) REFERENCES [gold].[dim_budget_version] ([version_name]),
    CONSTRAINT [FK_gold_fact_budget_region]
        FOREIGN KEY ([region_name]) REFERENCES [gold].[dim_macro_region] ([region_name]),
    CONSTRAINT [FK_gold_fact_budget_category]
        FOREIGN KEY ([budget_category]) REFERENCES [gold].[dim_budget_category] ([budget_category])
);
GO

CREATE UNIQUE INDEX [UX_gold_fact_budget_grain]
    ON [gold].[fact_budget] ([budget_date_key], [version_name], [region_name], [budget_category]);
GO
