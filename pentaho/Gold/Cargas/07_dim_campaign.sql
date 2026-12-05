/* One Gold row per campaign_id, with campaign dates kept in the bridge. */
DROP TABLE IF EXISTS #CampaignSource;

IF EXISTS
(
    SELECT campaign_id
    FROM silver.campaign_calendar
    GROUP BY campaign_id
    HAVING MIN(start_date) <> MAX(start_date)
        OR MIN(end_date) <> MAX(end_date)
        OR COUNT(DISTINCT campaign_name) > 1
        OR (COUNT(campaign_name) > 0 AND COUNT(campaign_name) < COUNT(*))
        OR COUNT(DISTINCT campaign_type) > 1
        OR (COUNT(campaign_type) > 0 AND COUNT(campaign_type) < COUNT(*))
)
BEGIN
    ;THROW 50013, 'Silver campaign_calendar has inconsistent attributes for a campaign_id.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM silver.campaign_calendar
    WHERE end_date < start_date
)
BEGIN
    ;THROW 50014, 'Silver campaign_calendar contains an invalid campaign date range.', 1;
END;

CREATE TABLE #CampaignSource
(
    campaign_id varchar(20) NOT NULL PRIMARY KEY,
    campaign_name varchar(100) NULL,
    campaign_type varchar(30) NULL,
    start_date date NOT NULL,
    end_date date NOT NULL
);

INSERT INTO #CampaignSource
(
    campaign_id,
    campaign_name,
    campaign_type,
    start_date,
    end_date
)
SELECT
    campaign_id,
    MIN(campaign_name),
    MIN(campaign_type),
    MIN(start_date),
    MIN(end_date)
FROM silver.campaign_calendar
GROUP BY campaign_id;

IF OBJECT_ID(N'gold.dim_campaign', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_campaign
    (
        campaign_id varchar(20) NOT NULL
            CONSTRAINT PK_gold_dim_campaign PRIMARY KEY,
        campaign_name varchar(100) NULL,
        campaign_type varchar(30) NULL,
        start_date date NOT NULL,
        end_date date NOT NULL
    );
END;

BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE target
    SET campaign_name = source.campaign_name,
        campaign_type = source.campaign_type,
        start_date = source.start_date,
        end_date = source.end_date
    FROM gold.dim_campaign AS target
    INNER JOIN #CampaignSource AS source
        ON source.campaign_id = target.campaign_id
    WHERE EXISTS
    (
        SELECT target.campaign_name, target.campaign_type, target.start_date, target.end_date
        EXCEPT
        SELECT source.campaign_name, source.campaign_type, source.start_date, source.end_date
    );

    INSERT INTO gold.dim_campaign
    (
        campaign_id,
        campaign_name,
        campaign_type,
        start_date,
        end_date
    )
    SELECT
        source.campaign_id,
        source.campaign_name,
        source.campaign_type,
        source.start_date,
        source.end_date
    FROM #CampaignSource AS source
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM gold.dim_campaign AS target
        WHERE target.campaign_id = source.campaign_id
    );

    IF EXISTS
    (
        SELECT 1
        FROM gold.dim_campaign
        WHERE start_date IS NULL OR end_date IS NULL
    )
    BEGIN
        ;THROW 50015, 'Gold dim_campaign contains a NULL campaign start or end date.', 1;
    END;

    ALTER TABLE gold.dim_campaign ALTER COLUMN start_date date NOT NULL;
    ALTER TABLE gold.dim_campaign ALTER COLUMN end_date date NOT NULL;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

DROP TABLE #CampaignSource;
GO
