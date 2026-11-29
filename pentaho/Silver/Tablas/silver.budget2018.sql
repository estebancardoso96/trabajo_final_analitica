USE [base_esteban];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

CREATE TABLE [silver].[budget2018]
(
    [version]                     varchar(50) NULL,
    [region]                      varchar(50) NULL,
    [category]                    varchar(200) NULL,
    [budget_date]                 date NULL,
    [budget_thousand_brl]         decimal(18, 3) NULL,
    [month]                       varchar(3) NULL,
    [year]                        int NULL
);
GO
