# Base de datos origen: Jardinería

| Archivo | Descripción |
|---|---|
| `scripts/01_jardineria_origen_mysql.sql` | Crea la base `jardineria` en MySQL con sus 8 tablas y datos |
| `scripts/original_profesor/` | Script original entregado en el curso (sintaxis de SQL Server) |
| `backup/BK_jardineria.sql` | Respaldo completo de la base `jardineria` |

El script original estaba escrito para SQL Server (`identity(1,1)`, `INSERT` sin lista de columnas
y textos con la codificación dañada, por ejemplo `EspaÃ±a`). Se adaptó a MySQL sin cambiar los datos:
los registros con problemas (huérfanos, duplicados, fechas inconsistentes) se dejaron a propósito,
porque son los que después se analizan en Staging y en las pruebas de calidad. Por eso el script
desactiva `FOREIGN_KEY_CHECKS` durante la carga.

Tablas: `oficina` (9), `empleado` (31), `Categoria_producto` (5), `cliente` (36), `pedido` (115),
`producto` (276), `detalle_pedido` (318) y `pago` (26).
