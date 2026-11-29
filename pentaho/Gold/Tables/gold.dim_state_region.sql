CREATE TABLE [gold].[dim_state_region]
(
    [state_region_version_key] bigint NOT NULL CONSTRAINT [PK_gold_dim_state_region] PRIMARY KEY,
    [state] varchar(50) NULL,
    [region_name] varchar(50) NOT NULL,
    [valid_from] datetime2(7) NULL,
    [valid_to] datetime2(7) NULL,
    [is_current] bit NOT NULL,
    CONSTRAINT [FK_gold_dim_state_region_macro_region]
        FOREIGN KEY ([region_name]) REFERENCES [gold].[dim_macro_region] ([region_name])
);
GO
