CREATE TABLE [gold].[dim_product]
(
    [product_id] varchar(100) NOT NULL CONSTRAINT [PK_gold_dim_product] PRIMARY KEY,
    [product_category_name] varchar(100) NULL,
    [product_name_length] int NULL,
    [product_description_length] int NULL,
    [product_photos_qty] int NULL,
    [product_weight_g] int NULL,
    [product_length_cm] int NULL,
    [product_height_cm] int NULL,
    [product_width_cm] int NULL
);
GO
