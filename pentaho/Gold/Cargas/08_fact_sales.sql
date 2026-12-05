-- 2. fact_sales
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

IF EXISTS
(
    SELECT 1
    FROM silver.order_items AS item
    INNER JOIN silver.orders AS order_header
        ON order_header.order_id = item.order_id
    LEFT JOIN gold.dim_customers AS customer
        ON customer.customer_id = order_header.customer_id
    WHERE customer.id_customer IS NULL
)
BEGIN
    ;THROW 50017, 'An order item has a customer absent from gold.dim_customers.', 1;
END;

DROP TABLE IF EXISTS gold.fact_sales;

CREATE TABLE gold.fact_sales (
    id_order_item             int identity(1,1) primary key,  -- surrogate secuencial
    order_item_id             int           not null,         -- clave natural (nro. de ítem dentro de la orden)
    id_order                  int           not null,         -- se repite por order_id
    id_product                int           not null
        references gold.dim_products(id_product),
    id_customer               int           not null
        references gold.dim_customers(id_customer),
    price                     decimal(15,2) null,
    freight_value             decimal(15,2) null,
    order_status              varchar(20)   null,
    order_purchase_timestamp  datetime2(0)  null,
    constraint uq_order_item unique (id_order, order_item_id)
);

-- carga
INSERT INTO gold.fact_sales
    (order_item_id, id_order, id_product, id_customer,
     price, freight_value, order_status, order_purchase_timestamp)
SELECT
    oi.order_item_id,
    DENSE_RANK() OVER (ORDER BY oi.order_id),
    COALESCE(dp.id_product, -1),
    dc.id_customer,
    oi.price,
    oi.freight_value,
    o.order_status,
    o.order_purchase_timestamp
FROM silver.order_items oi
JOIN silver.orders o
     ON o.order_id = oi.order_id
LEFT JOIN gold.dim_products dp
     ON dp.product_id = oi.product_id
JOIN gold.dim_customers dc
     ON dc.customer_id = o.customer_id;
