-- 2. fact_sales
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'silver.orders') AND name = N'IX_silver_orders_order_id')
    CREATE INDEX IX_silver_orders_order_id
        ON silver.orders (order_id) INCLUDE (customer_id, order_status, order_purchase_timestamp);

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'silver.order_items') AND name = N'IX_silver_order_items_order_id')
    CREATE INDEX IX_silver_order_items_order_id
        ON silver.order_items (order_id) INCLUDE (order_item_id, product_id, price, freight_value);

IF EXISTS
(
    SELECT 1
    FROM silver.order_items AS item
    LEFT JOIN silver.orders AS order_header
        ON order_header.order_id = item.order_id
    WHERE order_header.order_id IS NULL
)
BEGIN
    ;THROW 50016, 'A Silver order item has no matching order.', 1;
END;

/* Clean and index the Bronze order IDs once for the rejected-row lookup. */
DROP TABLE IF EXISTS #bronze_orders;

SELECT
    CAST(NULLIF(LTRIM(RTRIM(order_id)), '') AS varchar(32)) AS order_id,
    MIN(order_purchase_timestamp) AS order_purchase_timestamp
INTO #bronze_orders
FROM bronze.orders
GROUP BY CAST(NULLIF(LTRIM(RTRIM(order_id)), '') AS varchar(32));

CREATE CLUSTERED INDEX IX_tmp_bronze_orders
    ON #bronze_orders (order_id);

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'errors')
    EXEC(N'CREATE SCHEMA [errors]');

IF OBJECT_ID(N'errors.fact_sales', N'U') IS NULL
BEGIN
    CREATE TABLE errors.fact_sales
    (
        rejection_id bigint IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_errors_fact_sales PRIMARY KEY,
        rejected_at datetime2(7) NOT NULL,
        rejection_reason varchar(60) NOT NULL,
        order_id varchar(32) NULL,
        order_item_id int NULL,
        product_id varchar(32) NULL,
        customer_id varchar(32) NULL,
        price decimal(15, 2) NULL,
        freight_value decimal(15, 2) NULL,
        order_status varchar(20) NULL,
        bronze_order_purchase_timestamp datetime2(0) NULL,
        silver_order_purchase_timestamp datetime2(0) NULL
    );
END;

BEGIN TRY
    BEGIN TRANSACTION;

    /* Refresh this error table with the rows excluded by this fact load. */
    DELETE FROM errors.fact_sales;

    INSERT INTO errors.fact_sales
    (
        rejected_at,
        rejection_reason,
        order_id,
        order_item_id,
        product_id,
        customer_id,
        price,
        freight_value,
        order_status,
        bronze_order_purchase_timestamp,
        silver_order_purchase_timestamp
    )
    SELECT
        SYSUTCDATETIME(),
        CASE
            WHEN YEAR(order_header.order_purchase_timestamp) = 1900
                THEN 'PURCHASE_DATE_YEAR_1900'
            WHEN order_header.order_purchase_timestamp >= '20190101'
                THEN 'PURCHASE_DATE_AFTER_2018'
            ELSE 'CUSTOMER_NOT_IN_GOLD_DIMENSION'
        END,
        item.order_id,
        item.order_item_id,
        item.product_id,
        order_header.customer_id,
        item.price,
        item.freight_value,
        order_header.order_status,
        bronze_order.order_purchase_timestamp,
        order_header.order_purchase_timestamp
    FROM silver.order_items AS item
    INNER JOIN silver.orders AS order_header
        ON order_header.order_id = item.order_id
    LEFT JOIN #bronze_orders AS bronze_order
        ON bronze_order.order_id = order_header.order_id
    LEFT JOIN gold.dim_customers AS customer
        ON customer.customer_id = order_header.customer_id
    WHERE YEAR(order_header.order_purchase_timestamp) = 1900
       OR order_header.order_purchase_timestamp >= '20190101'
       OR customer.id_customer IS NULL;

    DROP TABLE IF EXISTS gold.fact_sales;

    CREATE TABLE gold.fact_sales
    (
        id_order_item int IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_gold_fact_sales PRIMARY KEY,
        order_item_id int NOT NULL,
        id_order int NOT NULL,
        id_product int NOT NULL
            REFERENCES gold.dim_products (id_product),
        id_customer int NOT NULL
            REFERENCES gold.dim_customers (id_customer),
        price decimal(15, 2) NULL,
        freight_value decimal(15, 2) NULL,
        order_status varchar(20) NULL,
        order_purchase_timestamp datetime2(0) NULL,
        CONSTRAINT UQ_gold_fact_sales_order_item
            UNIQUE (id_order, order_item_id)
    );

    INSERT INTO gold.fact_sales
    (
        order_item_id,
        id_order,
        id_product,
        id_customer,
        price,
        freight_value,
        order_status,
        order_purchase_timestamp
    )
    SELECT
        item.order_item_id,
        DENSE_RANK() OVER (ORDER BY item.order_id),
        COALESCE(product.id_product, -1),
        customer.id_customer,
        item.price,
        item.freight_value,
        order_header.order_status,
        order_header.order_purchase_timestamp
    FROM silver.order_items AS item
    INNER JOIN silver.orders AS order_header
        ON order_header.order_id = item.order_id
    LEFT JOIN gold.dim_products AS product
        ON product.product_id = item.product_id
    INNER JOIN gold.dim_customers AS customer
        ON customer.customer_id = order_header.customer_id
    WHERE order_header.order_purchase_timestamp IS NULL
       OR (YEAR(order_header.order_purchase_timestamp) <> 1900
           AND order_header.order_purchase_timestamp < '20190101');

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

DROP TABLE IF EXISTS #bronze_orders;
