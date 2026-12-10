USE [base_esteban];
GO

/*
    Comparación descriptiva entre días con y sin campañas.
    Se incluyen los días sin ventas y cada fecha de campaña se cuenta una sola vez.
    El monto suma price y excluye freight_value.
*/
DROP TABLE IF EXISTS #EligibleOrders;
DROP TABLE IF EXISTS #ItemAmountsByOrder;
DROP TABLE IF EXISTS #DailySales;
DROP TABLE IF EXISTS #CampaignDates;
DROP TABLE IF EXISTS #Calendar;
GO

DECLARE @StartDate date = '20170101';
DECLARE @EndDate date = '20180831';

SELECT DISTINCT
    o.[order_id],
    CONVERT(date, o.[order_purchase_timestamp]) AS [order_date]
INTO #EligibleOrders
FROM [silver].[orders] AS o
WHERE o.[order_id] IS NOT NULL
  AND o.[order_purchase_timestamp] IS NOT NULL
  AND o.[order_purchase_timestamp] >= @StartDate
  AND o.[order_purchase_timestamp] < DATEADD(DAY, 1, @EndDate)
  AND (o.[order_status] IS NULL
       OR o.[order_status] NOT IN ('Canceled', 'Unavailable'));

CREATE INDEX [IX_EligibleOrders_order_id]
    ON #EligibleOrders ([order_id]) INCLUDE ([order_date]);

SELECT
    items.[order_id],
    SUM(COALESCE(items.[price], 0)) AS [sales_amount]
INTO #ItemAmountsByOrder
FROM [silver].[order_items] AS items
WHERE items.[order_id] IS NOT NULL
GROUP BY items.[order_id];

CREATE UNIQUE CLUSTERED INDEX [IX_ItemAmountsByOrder_order_id]
    ON #ItemAmountsByOrder ([order_id]);

SELECT
    orders.[order_date],
    SUM(COALESCE(items.[sales_amount], 0)) AS [sales_amount],
    COUNT(*) AS [order_count]
INTO #DailySales
FROM #EligibleOrders AS orders
LEFT JOIN #ItemAmountsByOrder AS items
    ON items.[order_id] = orders.[order_id]
GROUP BY orders.[order_date];

CREATE UNIQUE CLUSTERED INDEX [IX_DailySales_order_date]
    ON #DailySales ([order_date]);

CREATE TABLE #Calendar
(
    [calendar_date] date NOT NULL PRIMARY KEY
);

;WITH DateSeries AS
(
    SELECT @StartDate AS [calendar_date]
    WHERE @StartDate IS NOT NULL

    UNION ALL

    SELECT DATEADD(DAY, 1, [calendar_date])
    FROM DateSeries
    WHERE [calendar_date] < @EndDate
)
INSERT INTO #Calendar ([calendar_date])
SELECT [calendar_date]
FROM DateSeries
OPTION (MAXRECURSION 0);

SELECT DISTINCT
    campaign.[campaign_date]
INTO #CampaignDates
FROM [silver].[campaign_calendar] AS campaign
WHERE campaign.[campaign_date] >= @StartDate
  AND campaign.[campaign_date] <= @EndDate;

CREATE UNIQUE CLUSTERED INDEX [IX_CampaignDates_campaign_date]
    ON #CampaignDates ([campaign_date]);

SELECT
    CASE WHEN campaign.[campaign_date] IS NOT NULL THEN 'Campaign day' ELSE 'Non-campaign day' END AS [day_type],
    COUNT(*) AS [day_count],
    SUM(COALESCE(sales.[sales_amount], 0)) AS [total_sales_amount],
    AVG(CAST(COALESCE(sales.[sales_amount], 0) AS decimal(18, 2))) AS [average_daily_sales_amount],
    SUM(COALESCE(sales.[order_count], 0)) AS [total_orders],
    AVG(CAST(COALESCE(sales.[order_count], 0) AS decimal(18, 2))) AS [average_daily_orders],
    SUM(COALESCE(sales.[sales_amount], 0))
        / NULLIF(SUM(COALESCE(sales.[order_count], 0)), 0) AS [average_order_amount]
FROM #Calendar AS calendar
LEFT JOIN #DailySales AS sales
    ON sales.[order_date] = calendar.[calendar_date]
LEFT JOIN #CampaignDates AS campaign
    ON campaign.[campaign_date] = calendar.[calendar_date]
GROUP BY CASE WHEN campaign.[campaign_date] IS NOT NULL THEN 'Campaign day' ELSE 'Non-campaign day' END
ORDER BY [day_type] DESC;
GO
