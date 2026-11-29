SELECT

    -- Order Items
    CAST(oi.order_id AS VARCHAR(50)) AS order_id,
    CAST(oi.order_item_id AS BIGINT) AS order_item_id,
    CAST(oi.product_id AS VARCHAR(50)) AS product_id,
    CAST(oi.seller_id AS VARCHAR(50)) AS seller_id,
    CAST(oi.shipping_limit_date AS DATETIME) AS shipping_limit_date,
    CAST(oi.price AS DECIMAL(10,2)) AS price,
    CAST(oi.freight_value AS DECIMAL(10,2)) AS freight_value,

    -- Orders
    CAST(o.customer_id AS VARCHAR(50)) AS customer_id,

    -- Order Status transformado
    REPLACE(
        UPPER(
            LTRIM(RTRIM(
                CAST(o.order_status AS VARCHAR(50))
            ))
        ),
        'CANCELLED',
        'CANCELED'
    ) AS order_status,

    -- Longitud del status
    LEN(
        REPLACE(
            UPPER(
                LTRIM(RTRIM(
                    CAST(o.order_status AS VARCHAR(50))
                ))
            ),
            'CANCELLED',
            'CANCELED'
        )
    ) AS longitud_order_status,

    -- Fechas corregidas (2081 -> 2018)
    CASE
        WHEN YEAR(o.order_purchase_timestamp) = 2081
        THEN DATEADD(YEAR,-63,o.order_purchase_timestamp)
        ELSE o.order_purchase_timestamp
    END AS order_purchase_timestamp,

    CASE
        WHEN YEAR(o.order_approved_at) = 2081
        THEN DATEADD(YEAR,-63,o.order_approved_at)
        ELSE o.order_approved_at
    END AS order_approved_at,

    CASE
        WHEN YEAR(o.order_delivered_carrier_date) = 2081
        THEN DATEADD(YEAR,-63,o.order_delivered_carrier_date)
        ELSE o.order_delivered_carrier_date
    END AS order_delivered_carrier_date,

    CASE
        WHEN YEAR(o.order_delivered_customer_date) = 2081
        THEN DATEADD(YEAR,-63,o.order_delivered_customer_date)
        ELSE o.order_delivered_customer_date
    END AS order_delivered_customer_date,

    CASE
        WHEN YEAR(o.order_estimated_delivery_date) = 2081
        THEN DATEADD(YEAR,-63,o.order_estimated_delivery_date)
        ELSE o.order_estimated_delivery_date
    END AS order_estimated_delivery_date,

    -- Columna Date (equivale a la copia convertida a date)
    CAST(
        CASE
            WHEN YEAR(o.order_purchase_timestamp) = 2081
            THEN DATEADD(YEAR,-63,o.order_purchase_timestamp)
            ELSE o.order_purchase_timestamp
        END
        AS DATE
    ) AS [Date]

FROM bronze.order_items oi

LEFT JOIN bronze.orders o
    ON oi.order_id = o.order_id

WHERE o.order_purchase_timestamp <> '1900-01-01'

ORDER BY
    CASE
        WHEN YEAR(o.order_purchase_timestamp) = 2081
        THEN DATEADD(YEAR,-63,o.order_purchase_timestamp)
        ELSE o.order_purchase_timestamp
    END DESC;