USE [base_esteban];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

/* REGIONS */

IF OBJECT_ID(N'silver.regions', N'U') IS NULL
BEGIN
    CREATE TABLE [silver].[regions]
    (
        [region_version_id] bigint IDENTITY(1,1) NOT NULL
            CONSTRAINT [PK_silver_regions] PRIMARY KEY,
        [state] varchar(50) NOT NULL,
        [region] varchar(50) NULL,
        [valid_from] datetime2(7) NOT NULL,
        [valid_to] datetime2(7) NULL,
        [is_current] bit NOT NULL
    );
END

IF NOT EXISTS
(
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'silver.regions')
      AND name = N'UX_silver_regions_current'
)
    CREATE UNIQUE INDEX UX_silver_regions_current
        ON silver.regions ([state])
        WHERE is_current = 1 AND [state] IS NOT NULL;
GO

DROP TABLE IF EXISTS #RegionSource;

CREATE TABLE #RegionSource
(
    [state] varchar(50) NOT NULL,
    [region] varchar(50) NULL
);

IF EXISTS
(
    SELECT 1
    FROM bronze.regions
    WHERE NULLIF(LTRIM(RTRIM([state])), '') IS NULL
)
BEGIN
    ;THROW 50003, 'A region source row has no state business key.', 1;
END;

INSERT INTO #RegionSource ([state], [region])
SELECT DISTINCT
    NULLIF(LTRIM(RTRIM([state])), ''),
    NULLIF(LTRIM(RTRIM([region])), '')
FROM bronze.regions;

IF EXISTS
(
    SELECT [state]
    FROM #RegionSource
    GROUP BY [state]
    HAVING COUNT(*) > 1
)
BEGIN
    ;THROW 50002, 'A state has multiple region values in the region source snapshot.', 1;
END;

DECLARE @RegionLoadTime datetime2(7) = SYSUTCDATETIME();

BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE current_region
    SET valid_to = @RegionLoadTime,
        is_current = 0
    FROM silver.regions AS current_region
    INNER JOIN #RegionSource AS source_region
        ON source_region.[state] = current_region.[state]
    WHERE current_region.is_current = 1
      AND EXISTS
      (
          SELECT current_region.[region]
          EXCEPT
          SELECT source_region.[region]
      );

    /* Bronze is a complete snapshot: close current states no longer present. */
    UPDATE current_region
    SET valid_to = @RegionLoadTime,
        is_current = 0
    FROM silver.regions AS current_region
    WHERE current_region.is_current = 1
      AND NOT EXISTS
      (
          SELECT 1
          FROM #RegionSource AS source_region
          WHERE source_region.[state] = current_region.[state]
      );

    INSERT INTO silver.regions
    (
        [state],
        [region],
        [valid_from],
        [valid_to],
        [is_current]
    )
    SELECT
        source_region.[state],
        source_region.[region],
        @RegionLoadTime,
        NULL,
        1
    FROM #RegionSource AS source_region
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM silver.regions AS current_region
        WHERE current_region.[state] = source_region.[state]
          AND current_region.is_current = 1
    );

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

DROP TABLE #RegionSource;
GO
