-- SELECTS genéricos
SELECT TOP 100 *
FROM bronze.budget_2018;

SELECT TOP 100 *
FROM bronze.campaign_calendar
--WHERE end_date < start_date;

SELECT TOP 100 *
FROM bronze.categories;

SELECT TOP 100 *
FROM bronze.product_category_name_translation;

SELECT TOP 100 *
FROM bronze.products;

SELECT TOP 100 *
FROM bronze.regions;

SELECT TOP 100 *
FROM bronze.orders;

SELECT TOP 100 *
FROM silver.categories;

SELECT *
FROM silver.products;

-- Pruebas para limpieza

SELECT *
FROM bronze.products p
	LEFT JOIN bronze.product_category_name_translation ptra ON p.product_category_name = ptra.product_category_name
	LEFT JOIN bronze.categories c ON ptra.product_category_name_english = c.olist_category --32328

SELECT *
FROM bronze.products p
	INNER JOIN bronze.order_items o ON o.product_id = p.product_id
WHERE p.product_category_name IS NULL --1603

SELECT *
FROM bronze.categories c
WHERE c.budget_category IS NULL OR c.olist_category IS NULL

---------------------------------

SELECT COUNT (*)
FROM bronze.products --32951


------------------------------------


SELECT *
FROM bronze.order_items oi
	LEFT JOIN bronze.orders o ON o.order_id = oi.order_id
WHERE shipping_limit_date = '1900-01-01 00:00:00';


SELECT *
FROM bronze.order_items
WHERE order_id IS NULL

SELECT *
FROM bronze.order_items oi
	RIGHT JOIN bronze.orders o ON o.order_id = oi.order_id
WHERE oi.order_id IS NULL





SELECT [customer_zip_code_prefix]
      ,[customer_city]
FROM (
    SELECT [customer_id]
          ,[customer_zip_code_prefix]
          ,[customer_city]
          ,[customer_state]
      FROM [base_esteban].[silver].[customers]
      WHERE customer_zip_code_prefix IN (
        select customer_zip_code_prefix
        from silver.customers
        group by customer_zip_code_prefix
        having count(distinct customer_city)>1
      )
      --ORDER BY [customer_zip_code_prefix]
    ) AS Q
GROUP BY [customer_zip_code_prefix]
      ,[customer_city]
ORDER BY [customer_zip_code_prefix]