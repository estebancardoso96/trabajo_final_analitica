# Gold

## Orden actual de cargas

1. `01_dim_region.sql`
2. `02_dim_geography.sql`
3. `03_dim_customers.sql`
4. `04_dim_products.sql`
5. `05_dim_budget_category.sql`
6. `06_dim_categories.sql`
7. `07_dim_campaign.sql`
8. `08_fact_sales.sql`
9. `09_fact_budget.sql`

## Pendiente

- `gold.sql` se conserva como referencia, pero esta desactualizado respecto de las cargas individuales de `Gold/Cargas`. No usarlo como proceso vigente.

## Fuera del alcance actual

- `dim_date` y `bridge_campaign_date` no forman parte de estas nueve cargas. Ninguna de las cargas actuales depende de ellas; las fechas diarias de campaña permanecen en Silver.
