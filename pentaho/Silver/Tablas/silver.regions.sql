USE [base_esteban];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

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
GO

CREATE UNIQUE INDEX [UX_silver_regions_current]
    ON [silver].[regions] ([state])
    WHERE [is_current] = 1 AND [state] IS NOT NULL;
GO
