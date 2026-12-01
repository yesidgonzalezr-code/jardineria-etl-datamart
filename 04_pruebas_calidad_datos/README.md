# Pruebas de verificación de calidad de datos

Esta carpeta contiene las pruebas que se hicieron para medir la calidad de los datos en las
tres capas del proceso: **origen**, **Staging** y **data mart**. Son 101 pruebas en SQL.

## Contenido

| Carpeta / archivo | Descripción |
|---|---|
| `sql/01_pruebas_origen.sql` | 36 pruebas de diagnóstico sobre `jardineria` y consultas con el detalle de cada hallazgo |
| `sql/02_pruebas_staging.sql` | 28 pruebas que comprueban que Staging recibió todo, sin cambios, y que reportó cada problema |
| `sql/03_pruebas_datamart.sql` | 37 pruebas que comprueban que los problemas quedaron corregidos en el data mart y que las cifras cuadran |
| `automatizacion/ejecutar_pruebas.py` | Ejecuta las tres capas de pruebas a partir de los BK y genera los resultados (no necesita MySQL) |
| `automatizacion/cargar_bk_sqlite.py` | Lee un BK de MySQL y lo carga en SQLite (lo usa el script anterior) |
| `resultados/resultados_pruebas.md` | Resultado completo de cada prueba y de las consultas de detalle |
| `resultados/resultados_pruebas.csv` | Resumen de las 101 pruebas (se abre en Excel) |
| `resultados/capturas/` | Capturas de pantalla de la ejecución en MySQL Workbench |

## Cómo se leen las pruebas

Cada archivo empieza con una consulta de **resumen** que devuelve una fila por prueba con las columnas
`prueba`, `dimension`, `regla`, `valor` y `estado`. El `valor` es la cantidad de registros que no cumplen
la regla (o la diferencia entre dos totales):

- En el **origen**, `valor > 0` se marca como **HALLAZGO**: es un problema real de los datos que hay que tratar.
- En **Staging** y en el **data mart**, el valor esperado es 0. Si no es 0, la prueba se marca como **FALLA**.

## Dimensiones de calidad evaluadas

| Dimensión | Qué se revisa | Ejemplos |
|---|---|---|
| Completitud | Campos vacíos o nulos y cargas incompletas | Clientes sin región, origen = Staging por tabla |
| Unicidad | Registros repetidos | Cliente duplicado, llaves de negocio repetidas |
| Validez | Valores fuera del dominio o del formato | Precios en 0, estados no permitidos, correos, países sin normalizar |
| Consistencia | Datos que se contradicen entre sí | Entrega antes del pedido, pedido rechazado con fecha de entrega |
| Integridad referencial | Registros sin padre | Pedidos de clientes que no existen, hechos sin dimensión |
| Exactitud | Cálculos y totales de control | `total_linea = cantidad × precio`, sumas origen = Staging |
| Reconciliación | Staging = data mart + lo excluido | Ventas, unidades, pagos, clientes |

## Hallazgos y cómo se corrigieron

Esta tabla une las tres capas: qué se encontró en el origen, qué hizo Staging y qué prueba del
data mart demuestra que el problema quedó resuelto.

| Hallazgo en el origen | Prueba | Registros | Staging | Corrección en el data mart | Verificación |
|---|---|---|---|---|---|
| Cliente duplicado (Lasas S.A., id 5 y 11) | O-10 | 1 | Lo reporta (S-18) | Se excluye el de mayor id | D-01, D-31 |
| Pedidos de un cliente inexistente (38) | O-29 | 5 | Los reporta (S-19) | Se excluyen sus líneas | D-26, D-32 |
| Pago de un cliente inexistente | O-30 | 1 | Lo reporta (S-20) | Se excluye | D-25, D-33, D-37 |
| Líneas de detalle de pedidos inexistentes (116-128) | O-31 | 21 | Reporta 33 líneas: estas 21 y 12 de los pedidos huérfanos (S-21) | Se excluyen | D-32, D-35, D-36 |
| Fechas de entrega o esperadas anteriores al pedido | O-25, O-26 | 4 pedidos | Los reporta (S-22) | Se conservan con `ind_fecha_inconsistente` y sin tiempos de entrega | D-14, D-16 |
| Pedidos Entregado sin fecha de entrega | O-07 | 3 | Los reporta (S-23) | Tiempos de entrega en NULL | D-14 |
| Pedidos no entregados con fecha de entrega | O-27 | 16 | Los reporta (S-24) | Se ignora esa fecha | D-15 |
| Precio de proveedor en 0 | O-14 | 10 | Los reporta (S-25) | Se guarda NULL y no se calcula margen | D-09, D-30 |
| Segundo apellido como texto vacío | O-08 | 16 | Los reporta (S-26) | Se convierte a NULL; nombres sin espacios dobles | D-08 |
| Países en inglés o abreviados (Spain, USA, EEUU, Inglaterra…) | O-22, O-23 | 34 + 3 | Se conservan tal cual | Tabla `map_pais` (España, Estados Unidos, Reino Unido…) | D-04, D-05 |
| Clientes sin región / «Islas Canarias» y «Canarias» | O-02, O-28 | 5 + 1 | Se conservan tal cual | «Sin región» y «Canarias» | D-06, D-07 |
| Espacios sobrantes al final de nombres de producto | O-24 | 47 | Se conservan tal cual | `TRIM` en la transformación | D-08 |

Hallazgos que se documentan pero no se corrigen, porque no se pueden reconstruir sin inventar datos:

- **O-06**: 62 productos sin dimensiones. Quedan en NULL en `dim_producto`.
- **O-09**: 13 pedidos sin líneas de detalle. No generan filas en `fact_ventas`, porque el grano es la línea de pedido.
- **O-12**: 3 números de línea repetidos dentro de un pedido. No afectan el data mart, porque la llave de `fact_ventas` es pedido + producto.

## Ejecución

**En MySQL Workbench** (después de los scripts 01, 02 y 03): abrir cada archivo de `sql/` y ejecutarlo con el rayo.
Cada consulta abre una pestaña *Result*. La primera pestaña de cada archivo es el resumen de pruebas.

**Automática, sin MySQL** (Python 3), desde la raíz del repositorio:

```
python 04_pruebas_calidad_datos/automatizacion/ejecutar_pruebas.py
```

Este script carga los tres BK, corre las mismas consultas y vuelve a generar los archivos de `resultados/`.
La consulta de `information_schema` (Staging sin llaves foráneas) solo funciona en MySQL y el script la omite.

## Resultado

| Capa | Pruebas | OK | Hallazgo / Falla |
|---|---|---|---|
| Origen | 36 | 18 | 18 hallazgos |
| Staging | 28 | 28 | 0 fallas |
| Data mart | 37 | 37 | 0 fallas |
