CREATE TABLE [gold].[dim_budget_category]
(
    [id_budget_category] int IDENTITY(1,1) NOT NULL
        CONSTRAINT [PK_gold_dim_budget_category] PRIMARY KEY,
    [budget_category] varchar(200) NOT NULL
        CONSTRAINT [UQ_gold_dim_budget_category_name] UNIQUE
);
GO
