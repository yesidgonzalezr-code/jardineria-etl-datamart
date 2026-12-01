# Resultados de las pruebas de calidad de datos

Ejecución: 2026-12-01 17:34. Datos: respaldos (BK) del repositorio.
Ejecutado con `automatizacion/ejecutar_pruebas.py` (SQLite). En MySQL Workbench se obtienen los mismos valores.

## Capa: Origen (`sql/01_pruebas_origen.sql`)

### 

| prueba | dimension | regla | valor | estado |
|---|---|---|---|---|
| O-01 | Completitud | Clientes sin país | 0 | OK |
| O-02 | Completitud | Clientes sin región | 5 | HALLAZGO |
| O-03 | Completitud | Clientes sin límite de crédito | 0 | OK |
| O-04 | Completitud | Clientes sin representante de ventas | 0 | OK |
| O-05 | Completitud | Productos sin proveedor | 0 | OK |
| O-06 | Completitud | Productos sin dimensiones | 62 | HALLAZGO |
| O-07 | Completitud | Pedidos Entregado sin fecha de entrega | 3 | HALLAZGO |
| O-08 | Completitud | Empleados con apellido2 como cadena vacía (debería ser NULL) | 16 | HALLAZGO |
| O-09 | Completitud | Pedidos sin ninguna línea de detalle | 13 | HALLAZGO |
| O-10 | Unicidad | Clientes duplicados (mismo nombre y ciudad) | 1 | HALLAZGO |
| O-11 | Unicidad | Empleados con correo repetido | 0 | OK |
| O-12 | Unicidad | Número de línea repetido dentro de un mismo pedido | 3 | HALLAZGO |
| O-13 | Validez | Productos con precio de venta <= 0 | 0 | OK |
| O-14 | Validez | Productos con precio de proveedor = 0 | 10 | HALLAZGO |
| O-15 | Validez | Productos con precio de proveedor mayor al de venta | 0 | OK |
| O-16 | Validez | Productos con stock negativo | 0 | OK |
| O-17 | Validez | Líneas de pedido con cantidad <= 0 | 0 | OK |
| O-18 | Validez | Líneas de pedido con precio unitario <= 0 | 0 | OK |
| O-19 | Validez | Pagos con total <= 0 | 0 | OK |
| O-20 | Validez | Pedidos con estado fuera del dominio (Entregado, Pendiente, Rechazado) | 0 | OK |
| O-21 | Validez | Empleados con correo sin formato válido | 0 | OK |
| O-22 | Validez | Clientes con país en inglés o abreviado (sin normalizar) | 34 | HALLAZGO |
| O-23 | Validez | Oficinas con país en inglés o abreviado (sin normalizar) | 3 | HALLAZGO |
| O-24 | Validez | Textos con espacios sobrantes al inicio o al final | 47 | HALLAZGO |
| O-25 | Consistencia | Pedidos con fecha de entrega anterior a la fecha del pedido | 3 | HALLAZGO |
| O-26 | Consistencia | Pedidos con fecha esperada anterior a la fecha del pedido | 4 | HALLAZGO |
| O-27 | Consistencia | Pedidos no entregados que tienen fecha de entrega | 16 | HALLAZGO |
| O-28 | Consistencia | Misma región escrita de dos formas (Canarias / Islas Canarias) | 1 | HALLAZGO |
| O-29 | Integridad referencial | Pedidos de clientes que no existen | 5 | HALLAZGO |
| O-30 | Integridad referencial | Pagos de clientes que no existen | 1 | HALLAZGO |
| O-31 | Integridad referencial | Líneas de detalle de pedidos que no existen | 21 | HALLAZGO |
| O-32 | Integridad referencial | Líneas de detalle de productos que no existen | 0 | OK |
| O-33 | Integridad referencial | Clientes con representante de ventas inexistente | 0 | OK |
| O-34 | Integridad referencial | Empleados con jefe inexistente | 0 | OK |
| O-35 | Integridad referencial | Empleados con oficina inexistente | 0 | OK |
| O-36 | Integridad referencial | Productos con categoría inexistente | 0 | OK |

**Total:** HALLAZGO: 18, OK: 18

### 

| ID_cliente | nombre_cliente | ciudad | duplicado_de |
|---|---|---|---|
| 11 | Lasas S.A. | Fuenlabrada | 5 |

### 

| tabla | llave | ID_cliente |
|---|---|---|
| pedido | 96 | 38 |
| pedido | 97 | 38 |
| pedido | 103 | 38 |
| pedido | 104 | 38 |
| pedido | 115 | 38 |
| pago | ak-std-000026 | 38 |

### 

| ID_pedido | lineas |
|---|---|
| 116 | 5 |
| 117 | 4 |
| 118 | 1 |
| 119 | 1 |
| 120 | 1 |
| 121 | 1 |
| 122 | 1 |
| 123 | 1 |
| 124 | 1 |
| 125 | 1 |
| 126 | 1 |
| 127 | 1 |
| 128 | 2 |

### 

| ID_pedido | fecha_pedido | fecha_esperada | fecha_entrega | estado |
|---|---|---|---|---|
| 42 | 2009-04-01 | 2009-03-04 | 2009-03-07 | Entregado |
| 43 | 2009-04-03 | 2009-03-04 | 2009-03-05 | Rechazado |
| 44 | 2009-04-15 | 2009-03-17 | 2009-03-17 | Entregado |
| 77 | 2009-02-07 | 2008-02-17 |  | Pendiente |

### 

| ID_producto | nombre | precio_venta | precio_proveedor |
|---|---|---|---|
| AR-001 | Ajedrea | 1 | 0 |
| AR-002 | Lavándula Dentata | 1 | 0 |
| AR-003 | Mejorana | 1 | 0 |
| AR-004 | Melissa  | 1 | 0 |
| AR-005 | Mentha Sativa | 1 | 0 |
| AR-006 | Petrosilium Hortense (Peregil) | 1 | 0 |
| AR-007 | Salvia Mix | 1 | 0 |
| AR-008 | Thymus Citriodra (Tomillo limón) | 1 | 0 |
| AR-009 | Thymus Vulgaris | 1 | 0 |
| AR-010 | Santolina Chamaecyparys | 1 | 0 |

### 

| tabla | pais | registros |
|---|---|---|
| cliente | Australia | 2 |
| cliente | France | 2 |
| cliente | Spain | 27 |
| cliente | USA | 4 |
| cliente | United Kingdom | 1 |
| oficina | Australia | 1 |
| oficina | EEUU | 2 |
| oficina | España | 3 |
| oficina | Francia | 1 |
| oficina | Inglaterra | 1 |
| oficina | Japón | 1 |

### 

| ID_pedido | estado | ID_cliente |
|---|---|---|
| 5 | Entregado | 1 |
| 6 | Entregado | 1 |
| 7 | Pendiente | 3 |
| 69 | Pendiente | 15 |
| 70 | Entregado | 15 |
| 71 | Entregado | 28 |
| 72 | Pendiente | 28 |
| 73 | Rechazado | 28 |
| 84 | Entregado | 35 |
| 85 | Pendiente | 35 |
| 86 | Pendiente | 16 |
| 87 | Entregado | 16 |
| 88 | Rechazado | 16 |

### 

| campo | minimo | maximo | promedio |
|---|---|---|---|
| producto.precio_venta | 1 | 462 | 22.59 |
| producto.cantidad_en_stock | 0 | 400 | 122.27 |
| detalle_pedido.cantidad | 1 | 450 | 26.86 |
| pago.total | 232 | 23,794 | 7,613.08 |
| cliente.limite_credito | 1,500 | 600,000 | 54,329.75 |

## Capa: Staging (`sql/02_pruebas_staging.sql`)

### 

| prueba | dimension | regla | valor | estado |
|---|---|---|---|---|
| S-01 | Completitud de la carga | oficina: filas origen - filas staging | 0 | OK |
| S-02 | Completitud de la carga | empleado: filas origen - filas staging | 0 | OK |
| S-03 | Completitud de la carga | categoria_producto: filas origen - filas staging | 0 | OK |
| S-04 | Completitud de la carga | cliente: filas origen - filas staging | 0 | OK |
| S-05 | Completitud de la carga | producto: filas origen - filas staging | 0 | OK |
| S-06 | Completitud de la carga | pedido: filas origen - filas staging | 0 | OK |
| S-07 | Completitud de la carga | detalle_pedido: filas origen - filas staging | 0 | OK |
| S-08 | Completitud de la carga | pago: filas origen - filas staging | 0 | OK |
| S-09 | Exactitud (totales de control) | Suma cantidad x precio: origen - staging | 0 | OK |
| S-10 | Exactitud (totales de control) | Suma de pagos: origen - staging | 0 | OK |
| S-11 | Exactitud (totales de control) | Suma de límites de crédito: origen - staging | 0 | OK |
| S-12 | Exactitud (totales de control) | Suma de stock: origen - staging | 0 | OK |
| S-13 | Conservación del dato | Clientes con algún campo distinto al origen | 0 | OK |
| S-14 | Conservación del dato | Pedidos con algún campo distinto al origen | 0 | OK |
| S-15 | Conservación del dato | Líneas de detalle con algún campo distinto al origen | 0 | OK |
| S-16 | Conservación del dato | Productos con algún campo distinto al origen | 0 | OK |
| S-17 | Conservación del dato | Pagos con algún campo distinto al origen | 0 | OK |
| S-18 | Cobertura del reporte | Clientes duplicados: detectados - reportados | 0 | OK |
| S-19 | Cobertura del reporte | Pedidos huérfanos: detectados - reportados | 0 | OK |
| S-20 | Cobertura del reporte | Pagos huérfanos: detectados - reportados | 0 | OK |
| S-21 | Cobertura del reporte | Líneas de detalle huérfanas: detectadas - reportadas | 0 | OK |
| S-22 | Cobertura del reporte | Pedidos con fechas inconsistentes: detectados - reportados | 0 | OK |
| S-23 | Cobertura del reporte | Pedidos Entregado sin fecha de entrega: detectados - reportados | 0 | OK |
| S-24 | Cobertura del reporte | Pedidos no entregados con fecha de entrega: detectados - reportados | 0 | OK |
| S-25 | Cobertura del reporte | Productos con precio de proveedor = 0: detectados - reportados | 0 | OK |
| S-26 | Cobertura del reporte | Empleados con apellido2 vacío: detectados - reportados | 0 | OK |
| S-27 | Validez del reporte | Hallazgos sin acción definida para la transformación | 0 | OK |
| S-28 | Validez del reporte | Hallazgos de cliente cuya llave no existe en Staging | 0 | OK |

**Total:** OK: 28

### 

_Consulta solo para MySQL (usa information_schema). Resultado esperado en Workbench: 0 filas._

### 

| tabla | tipo_hallazgo | accion_en_transformacion | registros |
|---|---|---|---|
| cliente | Duplicado | Excluir del data mart | 1 |
| detalle_pedido | Huérfano | Excluir del data mart | 33 |
| empleado | Dato vacío | Convertir a NULL | 16 |
| pago | Huérfano | Excluir del data mart | 1 |
| pedido | Dato faltante | Conservar; tiempos de entrega en NULL | 3 |
| pedido | Dato inconsistente | Ignorar la fecha de entrega | 16 |
| pedido | Fecha inconsistente | Conservar con indicador; sin días de entrega | 4 |
| pedido | Huérfano | Excluir del data mart | 5 |
| producto | Dato dudoso | Tratar como NULL; sin margen | 10 |

## Capa: Data mart (`sql/03_pruebas_datamart.sql`)

### 

| prueba | dimension | regla | valor | estado |
|---|---|---|---|---|
| D-01 | Unicidad | Clientes duplicados en dim_cliente (mismo nombre y ciudad) | 0 | OK |
| D-02 | Unicidad | Llaves de negocio repetidas en las dimensiones | 0 | OK |
| D-03 | Unicidad | Fechas repetidas en dim_tiempo | 0 | OK |
| D-04 | Validez | Clientes con país sin normalizar | 0 | OK |
| D-05 | Validez | Oficinas de empleados con país sin normalizar | 0 | OK |
| D-06 | Validez | Clientes con región NULL o vacía (debe decir Sin región) | 0 | OK |
| D-07 | Validez | Región escrita como Islas Canarias (debe ser Canarias) | 0 | OK |
| D-08 | Validez | Textos con espacios sobrantes o dobles | 0 | OK |
| D-09 | Validez | Productos con precio de proveedor = 0 (debe quedar NULL) | 0 | OK |
| D-10 | Validez | Rango de crédito fuera del dominio (Bajo, Medio, Alto, Sin dato) | 0 | OK |
| D-11 | Validez | Hechos de venta con cantidad o precio <= 0 | 0 | OK |
| D-12 | Validez | Pagos con total <= 0 | 0 | OK |
| D-13 | Consistencia | Rango de crédito que no corresponde al límite | 0 | OK |
| D-14 | Consistencia | Días de entrega negativos | 0 | OK |
| D-15 | Consistencia | Tiempos de entrega calculados en pedidos no entregados | 0 | OK |
| D-16 | Consistencia | Tiempos de entrega calculados en pedidos con fecha inconsistente | 0 | OK |
| D-17 | Consistencia | entrega_a_tiempo no coincide con días de retraso | 0 | OK |
| D-18 | Consistencia | Atributos de dim_tiempo que no corresponden a la fecha | 0 | OK |
| D-19 | Consistencia | Días faltantes en el calendario 2006-2009 | 0 | OK |
| D-20 | Integridad referencial | Ventas sin cliente en dim_cliente | 0 | OK |
| D-21 | Integridad referencial | Ventas sin producto en dim_producto | 0 | OK |
| D-22 | Integridad referencial | Ventas sin empleado en dim_empleado | 0 | OK |
| D-23 | Integridad referencial | Ventas sin estado en dim_estado_pedido | 0 | OK |
| D-24 | Integridad referencial | Ventas con fecha (pedido, esperada o entrega) fuera de dim_tiempo | 0 | OK |
| D-25 | Integridad referencial | Pagos sin cliente, fecha o forma de pago | 0 | OK |
| D-26 | Integridad referencial | Ventas de pedidos reportados como huérfanos en Staging | 0 | OK |
| D-27 | Exactitud de cálculos | total_linea distinto de cantidad x precio | 0 | OK |
| D-28 | Exactitud de cálculos | margen_linea distinto de total_linea - costo_linea | 0 | OK |
| D-29 | Exactitud de cálculos | margen_unitario distinto de precio_venta - precio_proveedor | 0 | OK |
| D-30 | Exactitud de cálculos | Productos sin proveedor válido que tienen margen calculado | 0 | OK |
| D-31 | Reconciliación | Clientes: staging - data mart - duplicados reportados | 0 | OK |
| D-32 | Reconciliación | Líneas de pedido: staging - data mart - huérfanas reportadas | 0 | OK |
| D-33 | Reconciliación | Pagos: staging - data mart - huérfanos reportados | 0 | OK |
| D-34 | Reconciliación | Productos y empleados: staging - data mart | 0 | OK |
| D-35 | Reconciliación | Ventas (cantidad x precio): staging - data mart - excluido | 0 | OK |
| D-36 | Reconciliación | Unidades vendidas: staging - data mart - excluido | 0 | OK |
| D-37 | Reconciliación | Total de pagos: staging - data mart - excluido | 0 | OK |

**Total:** OK: 37

### 

| control | registros |
|---|---|
| dim_producto: productos sin margen (precio_proveedor 0 en origen) | 10 |
| dim_producto: productos sin dimensiones | 62 |
| fact_ventas: líneas sin tiempos de entrega | 140 |
| fact_ventas: líneas con indicador de fecha inconsistente | 6 |
| dim_cliente: clientes con región Sin región | 5 |

