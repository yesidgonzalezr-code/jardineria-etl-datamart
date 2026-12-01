# Evidencia de aprendizaje 2: base de datos Staging

Se construyó la base `staging_jardineria` a partir del modelo relacional de Jardinería.

| Archivo | Descripción |
|---|---|
| `scripts/02_script_staging_jardineria.sql` | Crea las tablas `stg_`, carga todo el origen, llena el reporte de calidad y valida la carga |
| `backups/BK_staging_jardineria.sql` | Respaldo de la base `staging_jardineria` |
| `informe/` | Informe de la evidencia en PDF (formato APA) |

## Decisiones de diseño

- Una tabla `stg_` por cada tabla del origen, solo con las columnas relevantes para el análisis
  (se excluyeron teléfonos, fax, correos, direcciones y textos libres).
- **Staging recibe todo y solo reporta.** No filtra, no corrige y no tiene llaves foráneas.
  Los problemas se registran en `stg_reporte_calidad` con la acción que se tomará en la transformación.
- Columna de control `fecha_carga` en cada tabla.

Esta versión incluye la corrección indicada por la tutora en la retroalimentación de la EA2:
en la primera entrega Staging rechazaba registros; ahora los carga todos y los reporta.

## Resultado de la carga

Origen = Staging en las 8 tablas. El reporte de calidad registra 89 hallazgos
(1 cliente duplicado, 5 pedidos y 1 pago huérfanos, 33 líneas de detalle huérfanas,
4 pedidos con fechas inconsistentes, 3 pedidos entregados sin fecha, 16 pedidos no entregados con fecha,
10 productos con precio de proveedor en 0 y 16 empleados con segundo apellido vacío).
