# Pendientes de Gold

- Orden de cargas: `01_dim_region.sql`, `02_dim_geography.sql`, `03_dim_customers.sql`, `04_dim_products.sql`, `05_dim_budget_category.sql`, `06_dim_categories.sql`, `07_fact_sales.sql` y `08_fact_budget.sql`.
- Geography conserva el nombre de region por consulta sencilla y guarda tambien `id_region` como FK. Cada version geografica mantiene la region que le correspondia en su periodo SCD2.
- Budget Gold carga solo `V2 Final`; su granularidad es fecha, region y categoria presupuestaria. No lleva una clave sustituta de fila ni conserva columnas `month`/`year`, que se derivan de `budget_date`.
- `07_fact_sales.sql` sigue vacio; su carga no se implemento en este ajuste.
- `gold.sql` es un script maestro obsoleto respecto de las cargas individuales de `Gold/Cargas`. Se conserva por ahora como referencia; no usarlo como proceso de carga vigente.
