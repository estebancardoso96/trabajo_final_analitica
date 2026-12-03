USE [base_esteban];
GO

/*
    Evolucion mensual de pedidos y montos para 2017 y 2018.
    Se excluyen los pedidos Canceled y Unavailable.
    El monto total incluye productos y flete; ambos se muestran por separado.

    CONSULTA 1
*/
;WITH ItemAmountsByOrder AS
(
    SELECT
        [order_id],
        SUM(COALESCE([price], 0)) AS [product_amount],
        SUM(COALESCE([freight_value], 0)) AS [freight_amount]
    FROM [silver].[order_items]
    WHERE [order_id] IS NOT NULL
    GROUP BY [order_id]
),
EligibleOrders AS
(
    SELECT
        o.[order_id],
        o.[order_purchase_timestamp],
        COALESCE(i.[product_amount], 0) AS [product_amount],
        COALESCE(i.[freight_amount], 0) AS [freight_amount]
    FROM [silver].[orders] AS o
    LEFT JOIN ItemAmountsByOrder AS i
        ON i.[order_id] = o.[order_id]
    WHERE o.[order_id] IS NOT NULL
      AND o.[order_purchase_timestamp] >= CONVERT(datetime2(0), '20170101', 112)
      AND o.[order_purchase_timestamp] <  CONVERT(datetime2(0), '20190101', 112)
      AND UPPER(LTRIM(RTRIM(COALESCE(o.[order_status], ''))))
          NOT IN ('CANCELED', 'UNAVAILABLE')
)
SELECT
    YEAR([order_purchase_timestamp]) AS [year],
    MONTH([order_purchase_timestamp]) AS [month],
    CONCAT(YEAR([order_purchase_timestamp]), ' - ', MONTH([order_purchase_timestamp])) AS [YearMonth],
    COUNT(*) AS [order_count],
    SUM([product_amount]) AS [product_sales_amount],
    SUM([freight_amount]) AS [freight_amount],
    SUM([product_amount] + [freight_amount]) AS [total_order_amount],
    AVG([product_amount] + [freight_amount]) AS [average_amount_per_order]
FROM EligibleOrders
GROUP BY
    YEAR([order_purchase_timestamp]),
    MONTH([order_purchase_timestamp])
ORDER BY
    [year],
    [month];
GO
