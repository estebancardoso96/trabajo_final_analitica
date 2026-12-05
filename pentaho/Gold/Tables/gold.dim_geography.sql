CREATE TABLE [gold].[dim_geography]
(
    [id_geography] int IDENTITY(1,1) NOT NULL CONSTRAINT [PK_gold_dim_geography] PRIMARY KEY,
    [zip_code] char(5) NOT NULL,
    [city] varchar(100) NOT NULL,
    [state] char(2) NOT NULL,
    [region] varchar(50) NOT NULL,
    [valid_from] datetime2(7) NOT NULL,
    [valid_to] datetime2(7) NULL,
    [is_current] bit NOT NULL,
    CONSTRAINT [UQ_gold_dim_geography_version]
        UNIQUE ([zip_code], [city], [state], [valid_from])
);
GO

CREATE UNIQUE INDEX [UX_gold_dim_geography_current]
    ON [gold].[dim_geography] ([zip_code], [city], [state])
    WHERE [is_current] = 1;
GO
