CREATE TABLE [gold].[dim_geography]
(
    [id_geography] int IDENTITY(1,1) NOT NULL CONSTRAINT [PK_gold_dim_geography] PRIMARY KEY,
    [zip_code] char(5) NOT NULL,
    [city] varchar(100) NOT NULL,
    [state] char(2) NOT NULL,
    [id_region] int NOT NULL,
    [region] varchar(50) NOT NULL,
    [valid_from] datetime2(7) NOT NULL,
    [valid_to] datetime2(7) NULL,
    [is_current] bit NOT NULL,
    CONSTRAINT [UQ_gold_dim_geography_version]
        UNIQUE ([zip_code], [city], [state], [valid_from]),
    CONSTRAINT [FK_gold_dim_geography_region]
        FOREIGN KEY ([id_region]) REFERENCES [gold].[dim_region] ([id_region])
);
GO

CREATE UNIQUE INDEX [UX_gold_dim_geography_current]
    ON [gold].[dim_geography] ([zip_code], [city], [state])
    WHERE [is_current] = 1;
GO
