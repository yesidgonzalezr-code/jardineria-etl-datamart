# Evidencia de aprendizaje 3: transformación y carga en el data mart

Proceso ETL desde `staging_jardineria` hasta `datamart_jardineria`, con un modelo estrella.

| Archivo | Descripción |
|---|---|
| `scripts/03_script_datamart_jardineria.sql` | Verifica Staging, crea el modelo estrella, transforma, carga, valida y trae 8 consultas de análisis |
| `diagramas/modelo_estrella.png` | Diagrama del modelo estrella |
| `diagramas/modelo_estrella.md` | El mismo modelo en Mermaid |
| `backups/BK_datamart_jardineria.sql` | Respaldo de la base `datamart_jardineria` |
| `informe/EA3_ProcesoETL_YESID_GONZALEZ.pdf` | Informe de la evidencia (formato APA) |

## Modelo estrella

![Modelo estrella](diagramas/modelo_estrella.png)

- **Hechos:** `fact_ventas` (una fila por línea de pedido) y `fact_pagos` (una fila por pago).
- **Dimensiones:** `dim_tiempo`, `dim_cliente`, `dim_producto`, `dim_empleado`, `dim_estado_pedido` y `dim_forma_pago`.

## Transformaciones aplicadas

- Exclusión del cliente duplicado y de los pedidos, líneas y pagos huérfanos reportados por Staging.
- Normalización de países con la tabla `map_pais` y de regiones («Sin región», «Canarias»).
- Limpieza de textos con `TRIM` y conversión de cadenas vacías a NULL.
- Precio de proveedor 0 tratado como dato faltante (sin margen).
- Cálculo de total, costo y margen por línea, días de entrega, retraso y entrega a tiempo.
- Calendario `dim_tiempo` 2006-2009 generado por SQL.

## Resultado de la carga

35 clientes, 276 productos, 31 empleados, 285 líneas de venta y 25 pagos.
Las ventas, las unidades y los pagos cuadran con Staging (Staging = data mart + excluido).
