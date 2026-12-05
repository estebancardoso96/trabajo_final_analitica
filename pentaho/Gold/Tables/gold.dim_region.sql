CREATE TABLE [gold].[dim_region]
(
    [id_region] int IDENTITY(1,1) NOT NULL
        CONSTRAINT [PK_gold_dim_region] PRIMARY KEY,
    [region_name] varchar(50) NOT NULL
        CONSTRAINT [UQ_gold_dim_region_region_name] UNIQUE
);
GO
