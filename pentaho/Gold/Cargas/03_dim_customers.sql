/* Load only gold.dim_customers. Run 02_dim_geography.sql before this job. */
/* Fact Sales depends on Customers, so remove it before a full dimension reload. */
IF OBJECT_ID(N'gold.fact_sales', N'U') IS NOT NULL
    DROP TABLE gold.fact_sales;

IF OBJECT_ID(N'gold.dim_customers', N'U') IS NOT NULL
    DROP TABLE gold.dim_customers;

CREATE TABLE gold.dim_customers
(
    id_customer int IDENTITY(1,1) NOT NULL CONSTRAINT PK_gold_dim_customers PRIMARY KEY,
    customer_id varchar(100) NOT NULL,
    id_geography int NOT NULL,
    CONSTRAINT UQ_gold_dim_customers_customer_id UNIQUE (customer_id),
    CONSTRAINT FK_gold_dim_customers_geography
        FOREIGN KEY (id_geography) REFERENCES gold.dim_geography (id_geography)
);

INSERT INTO gold.dim_customers (customer_id, id_geography)
SELECT
    customer.customer_id,
    COALESCE(geography.id_geography, -1)
FROM silver.customers AS customer
LEFT JOIN gold.dim_geography AS geography
    ON geography.zip_code = RIGHT('00000' + LTRIM(RTRIM(CAST(customer.customer_zip_code_prefix AS varchar(10)))), 5)
   AND geography.city = LOWER(LTRIM(RTRIM(customer.customer_city)))
   AND geography.state = UPPER(LTRIM(RTRIM(customer.customer_state)))
   AND geography.is_current = 1
WHERE customer.customer_id IS NOT NULL;
