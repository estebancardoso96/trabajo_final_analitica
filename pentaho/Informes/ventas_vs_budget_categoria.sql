USE [base_esteban];
GO

DROP TABLE IF EXISTS #MonthlyCategoryResults;
GO

/*
    Compara ventas mensuales de 2018 contra V2 Final por categoría presupuestaria.
    sales_amount suma el valor de los productos (price), sin flete,
    para comparar GMV con la columna budget_brl.
*/
;WITH SalesByCategory AS
(
    SELECT
        DATEFROMPARTS(YEAR(o.[order_purchase_timestamp]), MONTH(o.[order_purchase_timestamp]), 1) AS [month_start],
        COALESCE(NULLIF(LTRIM(RTRIM(c.[budget_category])), ''), 'Unmapped') AS [budget_category],
        SUM(COALESCE(oi.[price], 0)) AS [sales_amount],
        SUM(COALESCE(oi.[freight_value], 0)) AS [freight_amount]
    FROM [silver].[orders] AS o
    INNER JOIN [silver].[order_items] AS oi
        ON oi.[order_id] = o.[order_id]
    LEFT JOIN [silver].[products] AS p
        ON LTRIM(RTRIM(p.[product_id])) = LTRIM(RTRIM(oi.[product_id]))
    LEFT JOIN [silver].[categories] AS c
        ON LTRIM(RTRIM(c.[olist_category])) = LTRIM(RTRIM(p.[product_category_name]))
       AND c.[is_current] = 1
    WHERE o.[order_purchase_timestamp] >= CONVERT(datetime2(0), '20180101', 112)
      AND o.[order_purchase_timestamp] <  CONVERT(datetime2(0), '20190101', 112)
      AND UPPER(LTRIM(RTRIM(COALESCE(o.[order_status], ''))))
          NOT IN ('CANCELED', 'UNAVAILABLE')
    GROUP BY
        DATEFROMPARTS(YEAR(o.[order_purchase_timestamp]), MONTH(o.[order_purchase_timestamp]), 1),
        COALESCE(NULLIF(LTRIM(RTRIM(c.[budget_category])), ''), 'Unmapped')
),
BudgetByCategory AS
(
    SELECT
        DATEFROMPARTS(YEAR(b.[budget_date]), MONTH(b.[budget_date]), 1) AS [month_start],
        COALESCE(NULLIF(LTRIM(RTRIM(b.[category])), ''), 'Unmapped') AS [budget_category],
        SUM(COALESCE(b.[budget_brl], 0) * 1000) AS [budget_amount]
    FROM [silver].[budget_2018] AS b
    WHERE LTRIM(RTRIM(b.[version])) = 'V2 Final'
      AND b.[budget_date] >= CONVERT(date, '20180101', 112)
      AND b.[budget_date] <  CONVERT(date, '20190101', 112)
    GROUP BY
        DATEFROMPARTS(YEAR(b.[budget_date]), MONTH(b.[budget_date]), 1),
        COALESCE(NULLIF(LTRIM(RTRIM(b.[category])), ''), 'Unmapped')
)
SELECT
    COALESCE(s.[month_start], b.[month_start]) AS [month_start],
    COALESCE(s.[budget_category], b.[budget_category]) AS [budget_category],
    COALESCE(s.[sales_amount], 0) AS [sales_amount],
    COALESCE(s.[freight_amount], 0) AS [freight_amount],
    b.[budget_amount],
    CASE WHEN b.[budget_amount] IS NOT NULL
         THEN COALESCE(s.[sales_amount], 0) - b.[budget_amount]
    END AS [variance_amount],
    CASE WHEN b.[budget_amount] IS NOT NULL AND b.[budget_amount] <> 0
         THEN CAST(COALESCE(s.[sales_amount], 0) / b.[budget_amount] AS decimal(9, 2))
    END AS [budget_attainment_pct]
INTO #MonthlyCategoryResults
FROM SalesByCategory AS s
FULL OUTER JOIN BudgetByCategory AS b
    ON b.[month_start] = s.[month_start]
   AND b.[budget_category] = s.[budget_category]
WHERE b.month_start < '2018-09-01'
;

/* Resultset 1: monthly detail. */
SELECT
    [month_start], [budget_category], [sales_amount], [freight_amount], [budget_amount],
    [variance_amount], [budget_attainment_pct]
FROM #MonthlyCategoryResults
ORDER BY [month_start], [budget_category];

/* Resultset 2: total for the months included above, grouped by budget category. */
SELECT
    [budget_category],
    SUM([sales_amount]) AS [sales_amount],
    SUM([freight_amount]) AS [freight_amount],
    SUM([budget_amount]) AS [budget_amount],
    SUM([sales_amount]) - SUM([budget_amount]) AS [variance_amount],
    CASE WHEN SUM([budget_amount]) <> 0
         THEN CAST(SUM([sales_amount]) / SUM([budget_amount]) AS decimal(9, 2))
    END AS [budget_attainment_pct]
FROM #MonthlyCategoryResults
GROUP BY [budget_category]
ORDER BY [budget_category];
GO
