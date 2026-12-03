USE [base_esteban];
GO

/*
    Participación de categorías de producto dentro de cada región,
    para todo el período disponible en Silver.
    Granularidad: una fila por region y budget_category.
    El monto de ventas usa price y excluye el flete.
*/
;WITH SalesByRegionCategory AS
(
    SELECT
        COALESCE(r.[region], 'Unknown') AS [region],
        COALESCE(c.[budget_category], 'Unmapped') AS [budget_category],
        SUM(COALESCE(oi.[price], 0)) AS [sales_amount],
        SUM(COALESCE(oi.[freight_value], 0)) AS [freight_amount],
        COUNT(*) AS [order_item_count],
        COUNT(DISTINCT oi.[order_id]) AS [orders_with_category]
    FROM [silver].[orders] AS o
    INNER JOIN [silver].[order_items] AS oi
        ON oi.[order_id] = o.[order_id]
    LEFT JOIN [silver].[customers] AS customer
        ON customer.[customer_id] = o.[customer_id]
    LEFT JOIN [silver].[regions] AS r
        ON r.[state] = customer.[customer_state]
       AND r.[is_current] = 1
    LEFT JOIN [silver].[products] AS p
        ON p.[product_id] = oi.[product_id]
    LEFT JOIN [silver].[categories] AS c
        ON c.[olist_category] = p.[product_category_name]
       AND c.[is_current] = 1
    WHERE (o.[order_status] IS NULL
       OR o.[order_status] NOT IN ('Canceled', 'Unavailable'))
    GROUP BY
        COALESCE(r.[region], 'Unknown'),
        COALESCE(c.[budget_category], 'Unmapped')
),
RegionalTotals AS
(
    SELECT
        [region],
        SUM([sales_amount]) AS [region_sales_total]
    FROM SalesByRegionCategory
    GROUP BY [region]
),
NationalCategoryTotals AS
(
    SELECT
        [budget_category],
        SUM([sales_amount]) AS [national_category_sales]
    FROM SalesByRegionCategory
    GROUP BY [budget_category]
),
NationalTotal AS
(
    SELECT SUM([sales_amount]) AS [national_sales_total]
    FROM SalesByRegionCategory
)
SELECT
    sales.[region],
    sales.[budget_category],
    sales.[sales_amount],
    totals.[region_sales_total],
    CAST(100.0 * sales.[sales_amount] / NULLIF(totals.[region_sales_total], 0) AS decimal(9, 2))
        AS [regional_category_share_pct],
    CAST(100.0 * national_category.[national_category_sales] / NULLIF(n.[national_sales_total], 0) AS decimal(9, 2))
        AS [national_category_share_pct],
    CAST
    (
        100.0 * sales.[sales_amount] / NULLIF(totals.[region_sales_total], 0)
        - 100.0 * national_category.[national_category_sales] / NULLIF(n.[national_sales_total], 0)
        AS decimal(9, 2)
    ) AS [share_difference_pp],
    CAST
    (
        (1.0 * sales.[sales_amount] / NULLIF(totals.[region_sales_total], 0))
        / NULLIF(1.0 * national_category.[national_category_sales] / NULLIF(n.[national_sales_total], 0), 0)
        AS decimal(9, 2)
    ) AS [regional_mix_index],
    sales.[freight_amount],
    sales.[order_item_count],
    sales.[orders_with_category]
FROM SalesByRegionCategory AS sales
INNER JOIN RegionalTotals AS totals
    ON totals.[region] = sales.[region]
INNER JOIN NationalCategoryTotals AS national_category
    ON national_category.[budget_category] = sales.[budget_category]
CROSS JOIN NationalTotal AS n
ORDER BY
    sales.[region],
    [regional_category_share_pct] DESC,
    sales.[budget_category];
GO

/* Totales y promedio por región; una venta corresponde a un pedido. */
DROP TABLE IF EXISTS #SalesByOrderRegion;
GO

SELECT
    COALESCE(r.[region], 'Unknown') AS [region],
    o.[order_id],
    SUM(COALESCE(oi.[price], 0)) AS [sale_amount]
INTO #SalesByOrderRegion
FROM [silver].[orders] AS o
INNER JOIN [silver].[order_items] AS oi
    ON oi.[order_id] = o.[order_id]
LEFT JOIN [silver].[customers] AS customer
    ON customer.[customer_id] = o.[customer_id]
LEFT JOIN [silver].[regions] AS r
    ON r.[state] = customer.[customer_state]
   AND r.[is_current] = 1
WHERE (o.[order_status] IS NULL
   OR o.[order_status] NOT IN ('Canceled', 'Unavailable'))
GROUP BY
    COALESCE(r.[region], 'Unknown'),
    o.[order_id];

/* Resultset 2: total product sales by region. */
SELECT
    [region],
    SUM([sale_amount]) AS [total_sales_amount]
FROM #SalesByOrderRegion
GROUP BY [region]
ORDER BY [region];

/* Resultset 3: average order amount and order count by region. */
SELECT
    [region],
    AVG([sale_amount]) AS [average_sale_amount],
    COUNT(*) AS [sale_count]
FROM #SalesByOrderRegion
GROUP BY [region]
ORDER BY [region];
GO
