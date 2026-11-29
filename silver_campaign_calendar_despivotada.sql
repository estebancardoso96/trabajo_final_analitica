;WITH CampaignDates AS
(
    SELECT
        campaign_id,
        campaign_name,
        campaign_type,
        CAST(start_date AS DATE) AS start_date,
        CAST(end_date AS DATE) AS end_date,
        CAST(start_date AS DATE) AS CampaignDate
    FROM bronze.campaign_calendar
    WHERE start_date IS NOT NULL
      AND end_date IS NOT NULL

    UNION ALL

    SELECT
        campaign_id,
        campaign_name,
        campaign_type,
        start_date,
        end_date,
        DATEADD(DAY, 1, CampaignDate)
    FROM CampaignDates
    WHERE DATEADD(DAY, 1, CampaignDate) <= end_date
)

SELECT
    CampaignDate,
    campaign_id,
    campaign_name,
    campaign_type,
    start_date,
    end_date
FROM CampaignDates
ORDER BY campaign_id, CampaignDate
OPTION (MAXRECURSION 0);