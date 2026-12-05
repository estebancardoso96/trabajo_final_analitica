USE [base_esteban];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

/* CAMPAIGN CALENDAR */

IF OBJECT_ID(N'silver.campaign_calendar', N'U') IS NOT NULL
    DROP TABLE silver.campaign_calendar;
GO

CREATE TABLE [silver].[campaign_calendar]
(
    [campaign_date] date NOT NULL,
    [campaign_id]   varchar(20) NOT NULL,
    [campaign_name] varchar(100) NULL,
    [campaign_type] varchar(30) NULL,
    [start_date]    date NOT NULL,
    [end_date]      date NOT NULL,
    CONSTRAINT [PK_silver_campaign_calendar]
        PRIMARY KEY ([campaign_id], [campaign_date])
);
GO

;WITH CampaignDates AS
(
    SELECT
        [campaign_id],
        [campaign_name],
        [campaign_type],
        [start_date],
        [end_date],
        [start_date] AS [campaign_date]
    FROM [bronze].[campaign_calendar]
    WHERE [start_date] IS NOT NULL
      AND [end_date] IS NOT NULL
      AND [end_date] >= [start_date]

    UNION ALL

    SELECT
        [campaign_id],
        [campaign_name],
        [campaign_type],
        [start_date],
        [end_date],
        DATEADD(DAY, 1, [campaign_date])
    FROM CampaignDates
    WHERE DATEADD(DAY, 1, [campaign_date]) <= [end_date]
)
INSERT INTO [silver].[campaign_calendar]
(
    [campaign_date],
    [campaign_id],
    [campaign_name],
    [campaign_type],
    [start_date],
    [end_date]
)
SELECT
    [campaign_date],
    LTRIM(RTRIM([campaign_id])),
    NULLIF(LTRIM(RTRIM([campaign_name])), ''),
    NULLIF(LTRIM(RTRIM([campaign_type])), ''),
    [start_date],
    [end_date]
FROM CampaignDates
WHERE NULLIF(LTRIM(RTRIM([campaign_id])), '') IS NOT NULL
OPTION (MAXRECURSION 0);
GO
