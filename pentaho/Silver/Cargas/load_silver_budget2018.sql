USE [base_esteban];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

/* BUDGET 2018 */
DROP TABLE IF EXISTS silver.budget2018;
GO

CREATE TABLE [silver].[budget2018]
(
    [version]             varchar(50) NULL,
    [region]              varchar(50) NULL,
    [category]            varchar(200) NULL,
    [budget_date]         date NULL,
    [budget_brl]           decimal(18, 3) NULL,
    [month]               varchar(3) NULL,
    [year]                int NULL
);
GO

INSERT INTO [silver].[budget2018]
(
    [version],
    [region],
    [category],
    [budget_date],
    [budget_brl],
    [month],
    [year]
)
SELECT
    NULLIF(LTRIM(RTRIM([version])), ''),
    NULLIF(LTRIM(RTRIM([region])), ''),
    NULLIF(LTRIM(RTRIM([category])), ''),
    DATEFROMPARTS
    (
        2018,
        CASE LOWER([month_name])
            WHEN 'jan' THEN 1
            WHEN 'feb' THEN 2
            WHEN 'mar' THEN 3
            WHEN 'apr' THEN 4
            WHEN 'may' THEN 5
            WHEN 'jun' THEN 6
            WHEN 'jul' THEN 7
            WHEN 'aug' THEN 8
            WHEN 'sep' THEN 9
            WHEN 'oct' THEN 10
            WHEN 'nov' THEN 11
            WHEN 'dec' THEN 12
        END,
        1
    ),
    SUM([budget_value]),
    [month_name],
    2018
FROM
(
    SELECT
        [version],
        [region],
        [category],
        [month_name],
        [budget_value]
    FROM
    (
        SELECT DISTINCT
            [version], [region], [category],
            [jan], [feb], [mar], [apr], [may], [jun],
            [jul], [aug], [sep], [oct], [nov], [dec],
            [total_2018]
        FROM [bronze].[budget_2018]
    ) AS distinct_budget
    UNPIVOT
    (
        [budget_value] FOR [month_name] IN
        (
            [jan], [feb], [mar], [apr], [may], [jun],
            [jul], [aug], [sep], [oct], [nov], [dec]
        )
    ) AS unpivoted_budget
) AS monthly_budget
WHERE LTRIM(RTRIM([region])) IN
(
    'Center-West',
    'North',
    'Northeast',
    'South',
    'Southeast'
)
GROUP BY
    NULLIF(LTRIM(RTRIM([version])), ''),
    NULLIF(LTRIM(RTRIM([region])), ''),
    NULLIF(LTRIM(RTRIM([category])), ''),
    DATEFROMPARTS
    (
        2018,
        CASE LOWER([month_name])
            WHEN 'jan' THEN 1
            WHEN 'feb' THEN 2
            WHEN 'mar' THEN 3
            WHEN 'apr' THEN 4
            WHEN 'may' THEN 5
            WHEN 'jun' THEN 6
            WHEN 'jul' THEN 7
            WHEN 'aug' THEN 8
            WHEN 'sep' THEN 9
            WHEN 'oct' THEN 10
            WHEN 'nov' THEN 11
            WHEN 'dec' THEN 12
        END,
        1
    ),
    [month_name];
GO
