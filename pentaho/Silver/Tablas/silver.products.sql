USE [base_esteban]
GO

/****** Object:  Table [silver].[products]    Script Date: 5/12/2026 22:28:15 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [silver].[products](
	[product_id] [varchar](100) NULL,
	[product_category_name] [varchar](100) NULL,
	[product_name_length] [int] NULL,
	[product_description_length] [int] NULL,
	[product_photos_qty] [int] NULL,
	[product_weight_g] [int] NULL,
	[product_length_cm] [int] NULL,
	[product_height_cm] [int] NULL,
	[product_width_cm] [int] NULL
) ON [PRIMARY]
GO


