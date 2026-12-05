# Pendientes de Gold

- Reservar el paso `03` para la carga de `dim_products` y ejecutarlo antes de `04_dim_categories.sql`. Products debe cargar `category_version_id` desde `silver.products`; la carga de Categories sincroniza ese mismo ID desde Silver y crea la FK contra `gold.dim_categories`.
- La clave Gold de Categories es `category_version_id bigint`, heredada de Silver; no se genera una identidad nueva. La definicion `Tables/gold.dim_product.sql` debe conservar ese tipo y apuntar a `gold.dim_categories(category_version_id)`.
- `gold.sql` es un script maestro obsoleto respecto de las cargas individuales de `Gold/Cargas`. Se conserva por ahora como referencia; no usarlo como proceso de carga vigente.
