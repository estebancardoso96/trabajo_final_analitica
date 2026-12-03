USE [base_esteban];
GO

/*
    Concentración de ventas por categoría de producto para todo Silver.
    sales_amount usa price y excluye freight_value.
    average_category_sales_per_order promedia el gasto de esa categoría
    por cada pedido que la contiene.
*/
/* One output row per budget_category. */
DROP TABLE IF EXISTS #BudgetCategoryOrderSales;
GO

SELECT
    COALESCE(c.[budget_category], 'Unmapped') AS [budget_category],
    o.[order_id],
    SUM(COALESCE(oi.[price], 0)) AS [order_budget_category_sales],
    COUNT(*) AS [item_count]
INTO #BudgetCategoryOrderSales
FROM [silver].[orders] AS o
INNER JOIN [silver].[order_items] AS oi
    ON oi.[order_id] = o.[order_id]
LEFT JOIN [silver].[products] AS p
    ON p.[product_id] = oi.[product_id]
LEFT JOIN [silver].[categories] AS c
    ON c.[olist_category] = p.[product_category_name]
   AND c.[is_current] = 1
WHERE o.[order_id] IS NOT NULL
  AND (o.[order_status] IS NULL
       OR o.[order_status] NOT IN ('Canceled', 'Unavailable'))
GROUP BY
    COALESCE(c.[budget_category], 'Unmapped'),
    o.[order_id];

;WITH BudgetCategoryTotals AS
(
    SELECT
        [budget_category],
        SUM([order_budget_category_sales]) AS [sales_amount],
        SUM([item_count]) AS [item_count],
        COUNT(*) AS [orders_with_category],
        SUM([order_budget_category_sales]) / NULLIF(SUM([item_count]), 0) AS [average_item_price],
        AVG(CAST([order_budget_category_sales] AS decimal(18, 2))) AS [average_category_sales_per_order]
    FROM #BudgetCategoryOrderSales
    GROUP BY [budget_category]
),
BudgetCategoryShares AS
(
    SELECT
        *,
        ROW_NUMBER() OVER (ORDER BY [sales_amount] DESC, [budget_category]) AS [category_rank],
        SUM([sales_amount]) OVER () AS [all_category_sales],
        SUM([sales_amount]) OVER
        (
            ORDER BY [sales_amount] DESC, [budget_category]
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS [cumulative_sales_amount]
    FROM BudgetCategoryTotals
)
SELECT
    [category_rank],
    [budget_category],
    [sales_amount],
    CAST(100.0 * [sales_amount] / NULLIF([all_category_sales], 0) AS decimal(9, 2))
        AS [sales_share_pct],
    CAST(100.0 * [cumulative_sales_amount] / NULLIF([all_category_sales], 0) AS decimal(9, 2))
        AS [cumulative_sales_share_pct],
    [item_count],
    [average_item_price],
    [orders_with_category],
    [average_category_sales_per_order]
FROM BudgetCategoryShares
ORDER BY [category_rank];
GO
