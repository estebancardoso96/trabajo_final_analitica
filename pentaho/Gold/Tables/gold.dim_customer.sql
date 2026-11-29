CREATE TABLE [gold].[dim_customer]
(
    [customer_id] varchar(200) NOT NULL CONSTRAINT [PK_gold_dim_customer] PRIMARY KEY,
    [customer_zip_code_prefix] varchar(200) NULL,
    [customer_city] varchar(200) NULL,
    [customer_state] varchar(200) NULL
);
GO
