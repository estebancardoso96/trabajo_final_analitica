SELECT
    -- Columnas descriptivas en formato texto
    CAST([Version] AS VARCHAR(50)) AS [Version],
    CAST([Region] AS VARCHAR(50)) AS [Region],
    CAST([Category] AS VARCHAR(200)) AS [Category],

    -- Fecha construida a partir del mes y año 2018
    DATEFROMPARTS(
        2018,
        CASE Mes
            WHEN 'Jan' THEN 1
            WHEN 'Feb' THEN 2
            WHEN 'Mar' THEN 3
            WHEN 'Apr' THEN 4
            WHEN 'May' THEN 5
            WHEN 'Jun' THEN 6
            WHEN 'Jul' THEN 7
            WHEN 'Aug' THEN 8
            WHEN 'Sep' THEN 9
            WHEN 'Oct' THEN 10
            WHEN 'Nov' THEN 11
            WHEN 'Dec' THEN 12
        END,
        1
    ) AS [Mes-Año],

    -- Presupuesto
    CAST(Budget AS DECIMAL(18,2)) AS [Budget (en miles de reales)],

    -- Mes y año auxiliares
    Mes,
    2018 AS Año

FROM
(
    -- Desnormalización de los meses (equivalente a Unpivot)
    SELECT
        [Version],
        [Region],
        [Category],
        Mes,
        Budget
    FROM bronze.budget_2018
    UNPIVOT
    (
        Budget FOR Mes IN (
            [Jan],[Feb],[Mar],[Apr],[May],[Jun],
            [Jul],[Aug],[Sep],[Oct],[Nov],[Dec]
        )
    ) U
) T

-- Filtrado de regiones
WHERE [Region] IN (
    'Center-West',
    'North',
    'Northeast',
    'South',
    'Southeast'
);