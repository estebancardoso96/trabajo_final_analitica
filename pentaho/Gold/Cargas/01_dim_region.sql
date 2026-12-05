/* Maintain the shared list of macro regions used by Geography and Budget. */
IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'gold')
    EXEC(N'CREATE SCHEMA [gold]');
GO

IF OBJECT_ID(N'gold.dim_region', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_region
    (
        id_region int IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_gold_dim_region PRIMARY KEY,
        region_name varchar(50) NOT NULL
            CONSTRAINT UQ_gold_dim_region_region_name UNIQUE
    );
END;
GO

IF NOT EXISTS (SELECT 1 FROM gold.dim_region WHERE id_region = -1)
BEGIN
    SET IDENTITY_INSERT gold.dim_region ON;
    INSERT INTO gold.dim_region (id_region, region_name)
    VALUES (-1, 'desconocido');
    SET IDENTITY_INSERT gold.dim_region OFF;
END;
GO

;WITH RegionSource AS
(
    SELECT region AS region_name
    FROM silver.regions
    WHERE region IS NOT NULL

    UNION

    SELECT region
    FROM silver.budget2018
    WHERE region IS NOT NULL
)
INSERT INTO gold.dim_region (region_name)
SELECT source.region_name
FROM RegionSource AS source
WHERE NOT EXISTS
(
    SELECT 1
    FROM gold.dim_region AS target
    WHERE target.region_name = source.region_name
);
GO
