USE [base_esteban];
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;

/* Normalize customer_city in the existing Silver customers table. */
UPDATE silver.customers
SET customer_city =
    LOWER(LTRIM(RTRIM(
        REPLACE(
            REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
                customer_city,
                '''', ' '),
                N'´', ' '),
                '`', ' '),
                N'’', ' '),
                N'‘', ' '),
                '-', ' '),
            '  ', ' ')
    )))
WHERE customer_city IS NOT NULL;
