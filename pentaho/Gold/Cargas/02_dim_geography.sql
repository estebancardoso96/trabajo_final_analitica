/*
    Load gold.dim_geography as SCD2 after 01_dim_region.sql.
    Region versions and their validity timestamps come from silver.regions.
    Each version also references the shared gold.dim_region dimension.
*/
IF OBJECT_ID(N'gold.dim_geography', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_geography
    (
        id_geography int IDENTITY(1,1) NOT NULL CONSTRAINT PK_gold_dim_geography PRIMARY KEY,
        zip_code char(5) NOT NULL,
        city varchar(100) NOT NULL,
        state char(2) NOT NULL,
        id_region int NOT NULL,
        region varchar(50) NOT NULL,
        valid_from datetime2(7) NOT NULL,
        valid_to datetime2(7) NULL,
        is_current bit NOT NULL,
        CONSTRAINT UQ_gold_dim_geography_version UNIQUE (zip_code, city, state, valid_from),
        CONSTRAINT FK_gold_dim_geography_region
            FOREIGN KEY (id_region) REFERENCES gold.dim_region (id_region)
    );
END;

/* Upgrade the earlier Type 1 table while preserving its surrogate IDs. */
IF COL_LENGTH(N'gold.dim_geography', N'valid_from') IS NULL
    ALTER TABLE gold.dim_geography ADD valid_from datetime2(7) NULL;
IF COL_LENGTH(N'gold.dim_geography', N'valid_to') IS NULL
    ALTER TABLE gold.dim_geography ADD valid_to datetime2(7) NULL;
IF COL_LENGTH(N'gold.dim_geography', N'is_current') IS NULL
    ALTER TABLE gold.dim_geography ADD is_current bit NULL;
IF COL_LENGTH(N'gold.dim_geography', N'id_region') IS NULL
    ALTER TABLE gold.dim_geography ADD id_region int NULL;

DECLARE @LegacyConstraint sysname;
WHILE EXISTS
(
    SELECT 1
    FROM sys.key_constraints
    WHERE parent_object_id = OBJECT_ID(N'gold.dim_geography')
      AND name IN (N'uq_geography', N'UQ_gold_dim_geography_location')
)
BEGIN
    SELECT TOP (1) @LegacyConstraint = name
    FROM sys.key_constraints
    WHERE parent_object_id = OBJECT_ID(N'gold.dim_geography')
      AND name IN (N'uq_geography', N'UQ_gold_dim_geography_location');

    DECLARE @SQL NVARCHAR(MAX);

    SET @SQL = N'ALTER TABLE gold.dim_geography DROP CONSTRAINT '
             + QUOTENAME(@LegacyConstraint);

    EXEC sp_executesql @SQL;
END;

/* Backfill the region key when upgrading an existing Geography table. */
UPDATE geography
SET id_region = COALESCE(region_dimension.id_region, -1)
FROM gold.dim_geography AS geography
LEFT JOIN gold.dim_region AS region_dimension
    ON region_dimension.region_name = geography.region
WHERE geography.id_region IS NULL;

IF EXISTS
(
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID(N'gold.dim_geography')
      AND name = N'id_region'
      AND is_nullable = 1
)
    ALTER TABLE gold.dim_geography ALTER COLUMN id_region int NOT NULL;

IF NOT EXISTS
(
    SELECT 1
    FROM sys.foreign_keys
    WHERE parent_object_id = OBJECT_ID(N'gold.dim_geography')
      AND name = N'FK_gold_dim_geography_region'
)
    ALTER TABLE gold.dim_geography
        ADD CONSTRAINT FK_gold_dim_geography_region
        FOREIGN KEY (id_region) REFERENCES gold.dim_region (id_region);

/* Seed the unknown geography and initialize SCD2 metadata for existing rows. */
IF NOT EXISTS (SELECT 1 FROM gold.dim_geography WHERE id_geography = -1)
BEGIN
    SET IDENTITY_INSERT gold.dim_geography ON;
    INSERT INTO gold.dim_geography
        (id_geography, zip_code, city, state, id_region, region, valid_from, valid_to, is_current)
    VALUES
        (-1, '00000', 'desconhecido', '--', -1, 'desconhecido', '19000101', NULL, 1);
    SET IDENTITY_INSERT gold.dim_geography OFF;
END;

UPDATE geography
SET valid_from = CASE WHEN geography.id_geography = -1
                      THEN CONVERT(datetime2(7), '19000101', 112)
                      ELSE COALESCE(region_version.valid_from, CONVERT(datetime2(7), '19000101', 112))
                 END,
    valid_to = CASE WHEN geography.id_geography = -1 THEN NULL ELSE region_version.valid_to END,
    is_current = CASE WHEN geography.id_geography = -1 THEN 1 ELSE COALESCE(region_version.is_current, 1) END
FROM gold.dim_geography AS geography
OUTER APPLY
(
    SELECT TOP (1)
        region.valid_from,
        region.valid_to,
        region.is_current
    FROM silver.regions AS region
    WHERE region.state = geography.state
      AND region.region = geography.region
    ORDER BY CASE WHEN region.is_current = 1 THEN 0 ELSE 1 END,
             region.valid_from DESC
) AS region_version
WHERE geography.valid_from IS NULL
   OR geography.is_current IS NULL;

IF EXISTS
(
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID(N'gold.dim_geography')
      AND name = N'valid_from'
      AND is_nullable = 1
)
    ALTER TABLE gold.dim_geography ALTER COLUMN valid_from datetime2(7) NOT NULL;

IF EXISTS
(
    SELECT 1 FROM sys.columns
    WHERE object_id = OBJECT_ID(N'gold.dim_geography')
      AND name = N'is_current'
      AND is_nullable = 1
)
    ALTER TABLE gold.dim_geography ALTER COLUMN is_current bit NOT NULL;

IF NOT EXISTS
(
    SELECT 1 FROM sys.key_constraints
    WHERE parent_object_id = OBJECT_ID(N'gold.dim_geography')
      AND name = N'UQ_gold_dim_geography_version'
)
    ALTER TABLE gold.dim_geography
        ADD CONSTRAINT UQ_gold_dim_geography_version UNIQUE (zip_code, city, state, valid_from);

IF NOT EXISTS
(
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'gold.dim_geography')
      AND name = N'UX_gold_dim_geography_current'
)
    CREATE UNIQUE INDEX UX_gold_dim_geography_current
        ON gold.dim_geography (zip_code, city, state)
        WHERE is_current = 1;

DROP TABLE IF EXISTS #GeographyLocations;
DROP TABLE IF EXISTS #GeographySource;

CREATE TABLE #GeographyLocations
(
    zip_code char(5) NOT NULL,
    city varchar(100) NOT NULL,
    state char(2) NOT NULL,
    PRIMARY KEY (zip_code, city, state)
);

INSERT INTO #GeographyLocations (zip_code, city, state)
SELECT DISTINCT
    RIGHT('00000' + LTRIM(RTRIM(CAST(customer_zip_code_prefix AS varchar(10)))), 5),
    LOWER(LTRIM(RTRIM(customer_city))),
    UPPER(LTRIM(RTRIM(customer_state)))
FROM silver.customers
WHERE customer_zip_code_prefix IS NOT NULL
  AND customer_city IS NOT NULL
  AND customer_state IS NOT NULL;

INSERT INTO #GeographyLocations (zip_code, city, state)
SELECT geography.zip_code, geography.city, geography.state
FROM gold.dim_geography AS geography
WHERE geography.id_geography <> -1
  AND NOT EXISTS
  (
      SELECT 1
      FROM #GeographyLocations AS location
      WHERE location.zip_code = geography.zip_code
        AND location.city = geography.city
        AND location.state = geography.state
  );

CREATE TABLE #GeographySource
(
    zip_code char(5) NOT NULL,
    city varchar(100) NOT NULL,
    state char(2) NOT NULL,
    id_region int NOT NULL,
    region varchar(50) NOT NULL,
    valid_from datetime2(7) NOT NULL,
    valid_to datetime2(7) NULL,
    is_current bit NOT NULL,
    PRIMARY KEY (zip_code, city, state, valid_from)
);

INSERT INTO #GeographySource
    (zip_code, city, state, id_region, region, valid_from, valid_to, is_current)
SELECT
    location.zip_code,
    location.city,
    location.state,
    COALESCE(region_dimension.id_region, -1),
    COALESCE(region.region, 'desconocido'),
    region.valid_from,
    region.valid_to,
    region.is_current
FROM #GeographyLocations AS location
INNER JOIN silver.regions AS region
    ON region.state = location.state
LEFT JOIN gold.dim_region AS region_dimension
    ON region_dimension.region_name = COALESCE(region.region, 'desconocido');

/* Locations with no state-to-region history use an unknown current version. */
INSERT INTO #GeographySource
    (zip_code, city, state, id_region, region, valid_from, valid_to, is_current)
SELECT
    location.zip_code,
    location.city,
    location.state,
    -1,
    'desconocido',
    CONVERT(datetime2(7), '19000101', 112),
    NULL,
    1
FROM #GeographyLocations AS location
WHERE NOT EXISTS
(
    SELECT 1 FROM silver.regions AS region WHERE region.state = location.state
);

BEGIN TRY
    BEGIN TRANSACTION;

    /* Close legacy unknown rows if a state now has a known region history. */
    UPDATE geography
    SET valid_to = first_region_version.valid_from,
        is_current = 0
    FROM gold.dim_geography AS geography
    CROSS APPLY
    (
        SELECT MIN(region.valid_from) AS valid_from
        FROM silver.regions AS region
        WHERE region.state = geography.state
    ) AS first_region_version
    WHERE geography.id_geography <> -1
      AND geography.is_current = 1
      AND geography.region = 'desconocido'
      AND geography.valid_from = CONVERT(datetime2(7), '19000101', 112)
      AND first_region_version.valid_from IS NOT NULL;

    /* Keep existing surrogate IDs and synchronize the history from Silver. */
    UPDATE geography
    SET id_region = source.id_region,
        region = source.region,
        valid_to = source.valid_to,
        is_current = source.is_current
    FROM gold.dim_geography AS geography
    INNER JOIN #GeographySource AS source
        ON source.zip_code = geography.zip_code
       AND source.city = geography.city
       AND source.state = geography.state
       AND source.valid_from = geography.valid_from
    WHERE EXISTS
    (
        SELECT geography.id_region, geography.region, geography.valid_to, geography.is_current
        EXCEPT
        SELECT source.id_region, source.region, source.valid_to, source.is_current
    );

    INSERT INTO gold.dim_geography
        (zip_code, city, state, id_region, region, valid_from, valid_to, is_current)
    SELECT
        source.zip_code,
        source.city,
        source.state,
        source.id_region,
        source.region,
        source.valid_from,
        source.valid_to,
        source.is_current
    FROM #GeographySource AS source
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM gold.dim_geography AS geography
        WHERE geography.zip_code = source.zip_code
          AND geography.city = source.city
          AND geography.state = source.state
          AND geography.valid_from = source.valid_from
    );

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

DROP TABLE #GeographySource;
DROP TABLE #GeographyLocations;
