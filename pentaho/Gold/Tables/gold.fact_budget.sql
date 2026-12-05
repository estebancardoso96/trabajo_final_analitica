CREATE TABLE [gold].[fact_budget]
(
    [budget_date] date NOT NULL,
    [id_region] int NOT NULL,
    [id_budget_category] int NOT NULL,
    [budget_brl] decimal(18, 3) NULL,
    [month] varchar(3) NOT NULL,
    [month_number] tinyint NOT NULL,
    [year] int NOT NULL,
    CONSTRAINT [PK_gold_fact_budget]
        PRIMARY KEY ([budget_date], [id_region], [id_budget_category]),
    CONSTRAINT [FK_gold_fact_budget_region]
        FOREIGN KEY ([id_region]) REFERENCES [gold].[dim_region] ([id_region]),
    CONSTRAINT [FK_gold_fact_budget_category]
        FOREIGN KEY ([id_budget_category])
        REFERENCES [gold].[dim_budget_category] ([id_budget_category])
);
GO
