USE [base_esteban];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE TABLE [silver].[categories]
(
    [category_version_id] bigint IDENTITY(1,1) NOT NULL
        CONSTRAINT [PK_silver_categories] PRIMARY KEY,
    [olist_category] varchar(100) NOT NULL,
    [product_category_name_english] varchar(100) NOT NULL,
    [budget_category] varchar(100) NULL,
    [valid_from] datetime2(7) NOT NULL,
    [valid_to] datetime2(7) NULL,
    [is_current] bit NOT NULL
);
GO

CREATE UNIQUE INDEX [UX_silver_categories_current]
    ON [silver].[categories] ([product_category_name_english])
    WHERE [is_current] = 1;
GO
