-- ============================================================
-- PRUEBAS DE CALIDAD DE DATOS - CAPA 1: BASE DE DATOS ORIGEN (jardineria)
-- Objetivo: diagnosticar la calidad del origen antes del proceso ETL.
-- Cada prueba cuenta los registros que NO cumplen la regla.
--   valor = 0  -> OK
--   valor > 0  -> HALLAZGO (se documenta y se trata en Staging / data mart)
-- Motor: MySQL 8 (MySQL Workbench). Requisito: script 01 ejecutado.
-- Dimensiones evaluadas: completitud, unicidad, validez, consistencia,
-- integridad referencial.
-- ============================================================

-- ------------------------------------------------------------
-- 1. RESUMEN DE PRUEBAS (una fila por prueba)
-- ------------------------------------------------------------
SELECT prueba, dimension, regla, valor,
       CASE WHEN valor = 0 THEN 'OK' ELSE 'HALLAZGO' END AS estado
FROM (
  -- Completitud
  SELECT 'O-01' AS prueba, 'Completitud' AS dimension, 'Clientes sin país' AS regla,
         (SELECT COUNT(*) FROM jardineria.cliente WHERE pais IS NULL OR TRIM(pais) = '') AS valor
  UNION ALL SELECT 'O-02', 'Completitud', 'Clientes sin región',
         (SELECT COUNT(*) FROM jardineria.cliente WHERE region IS NULL OR TRIM(region) = '')
  UNION ALL SELECT 'O-03', 'Completitud', 'Clientes sin límite de crédito',
         (SELECT COUNT(*) FROM jardineria.cliente WHERE limite_credito IS NULL)
  UNION ALL SELECT 'O-04', 'Completitud', 'Clientes sin representante de ventas',
         (SELECT COUNT(*) FROM jardineria.cliente WHERE ID_empleado_rep_ventas IS NULL)
  UNION ALL SELECT 'O-05', 'Completitud', 'Productos sin proveedor',
         (SELECT COUNT(*) FROM jardineria.producto WHERE proveedor IS NULL OR TRIM(proveedor) = '')
  UNION ALL SELECT 'O-06', 'Completitud', 'Productos sin dimensiones',
         (SELECT COUNT(*) FROM jardineria.producto WHERE dimensiones IS NULL OR TRIM(dimensiones) = '')
  UNION ALL SELECT 'O-07', 'Completitud', 'Pedidos Entregado sin fecha de entrega',
         (SELECT COUNT(*) FROM jardineria.pedido WHERE estado = 'Entregado' AND fecha_entrega IS NULL)
  UNION ALL SELECT 'O-08', 'Completitud', 'Empleados con apellido2 como cadena vacía (debería ser NULL)',
         (SELECT COUNT(*) FROM jardineria.empleado WHERE apellido2 = '')
  UNION ALL SELECT 'O-09', 'Completitud', 'Pedidos sin ninguna línea de detalle',
         (SELECT COUNT(*) FROM jardineria.pedido p
           WHERE NOT EXISTS (SELECT 1 FROM jardineria.detalle_pedido d WHERE d.ID_pedido = p.ID_pedido))
  -- Unicidad
  UNION ALL SELECT 'O-10', 'Unicidad', 'Clientes duplicados (mismo nombre y ciudad)',
         (SELECT COUNT(*) FROM jardineria.cliente c
           WHERE EXISTS (SELECT 1 FROM jardineria.cliente c2
                          WHERE c2.nombre_cliente = c.nombre_cliente AND c2.ciudad = c.ciudad
                            AND c2.ID_cliente < c.ID_cliente))
  UNION ALL SELECT 'O-11', 'Unicidad', 'Empleados con correo repetido',
         (SELECT COUNT(*) FROM jardineria.empleado e
           WHERE EXISTS (SELECT 1 FROM jardineria.empleado e2
                          WHERE e2.email = e.email AND e2.ID_empleado < e.ID_empleado))
  UNION ALL SELECT 'O-12', 'Unicidad', 'Número de línea repetido dentro de un mismo pedido',
         (SELECT COUNT(*) FROM jardineria.detalle_pedido d
           WHERE EXISTS (SELECT 1 FROM jardineria.detalle_pedido d2
                          WHERE d2.ID_pedido = d.ID_pedido AND d2.numero_linea = d.numero_linea
                            AND d2.ID_producto < d.ID_producto))
  -- Validez
  UNION ALL SELECT 'O-13', 'Validez', 'Productos con precio de venta <= 0',
         (SELECT COUNT(*) FROM jardineria.producto WHERE precio_venta <= 0)
  UNION ALL SELECT 'O-14', 'Validez', 'Productos con precio de proveedor = 0',
         (SELECT COUNT(*) FROM jardineria.producto WHERE precio_proveedor = 0)
  UNION ALL SELECT 'O-15', 'Validez', 'Productos con precio de proveedor mayor al de venta',
         (SELECT COUNT(*) FROM jardineria.producto WHERE precio_proveedor > precio_venta)
  UNION ALL SELECT 'O-16', 'Validez', 'Productos con stock negativo',
         (SELECT COUNT(*) FROM jardineria.producto WHERE cantidad_en_stock < 0)
  UNION ALL SELECT 'O-17', 'Validez', 'Líneas de pedido con cantidad <= 0',
         (SELECT COUNT(*) FROM jardineria.detalle_pedido WHERE cantidad <= 0)
  UNION ALL SELECT 'O-18', 'Validez', 'Líneas de pedido con precio unitario <= 0',
         (SELECT COUNT(*) FROM jardineria.detalle_pedido WHERE precio_unidad <= 0)
  UNION ALL SELECT 'O-19', 'Validez', 'Pagos con total <= 0',
         (SELECT COUNT(*) FROM jardineria.pago WHERE total <= 0)
  UNION ALL SELECT 'O-20', 'Validez', 'Pedidos con estado fuera del dominio (Entregado, Pendiente, Rechazado)',
         (SELECT COUNT(*) FROM jardineria.pedido WHERE estado NOT IN ('Entregado', 'Pendiente', 'Rechazado'))
  UNION ALL SELECT 'O-21', 'Validez', 'Empleados con correo sin formato válido',
         (SELECT COUNT(*) FROM jardineria.empleado WHERE email NOT REGEXP '^[^@ ]+@[^@ ]+[.][a-zA-Z]{2,}$')
  UNION ALL SELECT 'O-22', 'Validez', 'Clientes con país en inglés o abreviado (sin normalizar)',
         (SELECT COUNT(*) FROM jardineria.cliente WHERE pais IN ('Spain', 'USA', 'EEUU', 'France', 'United Kingdom', 'Inglaterra'))
  UNION ALL SELECT 'O-23', 'Validez', 'Oficinas con país en inglés o abreviado (sin normalizar)',
         (SELECT COUNT(*) FROM jardineria.oficina WHERE pais IN ('Spain', 'USA', 'EEUU', 'France', 'United Kingdom', 'Inglaterra'))
  -- Se usa CHAR_LENGTH porque con la intercalación utf8mb4_unicode_ci MySQL ignora los espacios finales al comparar con <>
  UNION ALL SELECT 'O-24', 'Validez', 'Textos con espacios sobrantes al inicio o al final',
         (SELECT COUNT(*) FROM jardineria.cliente WHERE CHAR_LENGTH(nombre_cliente) <> CHAR_LENGTH(TRIM(nombre_cliente)) OR CHAR_LENGTH(ciudad) <> CHAR_LENGTH(TRIM(ciudad)))
       + (SELECT COUNT(*) FROM jardineria.producto WHERE CHAR_LENGTH(nombre) <> CHAR_LENGTH(TRIM(nombre)) OR CHAR_LENGTH(ID_producto) <> CHAR_LENGTH(TRIM(ID_producto)))
  -- Consistencia
  UNION ALL SELECT 'O-25', 'Consistencia', 'Pedidos con fecha de entrega anterior a la fecha del pedido',
         (SELECT COUNT(*) FROM jardineria.pedido WHERE fecha_entrega < fecha_pedido)
  UNION ALL SELECT 'O-26', 'Consistencia', 'Pedidos con fecha esperada anterior a la fecha del pedido',
         (SELECT COUNT(*) FROM jardineria.pedido WHERE fecha_esperada < fecha_pedido)
  UNION ALL SELECT 'O-27', 'Consistencia', 'Pedidos no entregados que tienen fecha de entrega',
         (SELECT COUNT(*) FROM jardineria.pedido WHERE estado <> 'Entregado' AND fecha_entrega IS NOT NULL)
  UNION ALL SELECT 'O-28', 'Consistencia', 'Misma región escrita de dos formas (Canarias / Islas Canarias)',
         (SELECT COUNT(*) FROM jardineria.cliente WHERE region = 'Islas Canarias')
  -- Integridad referencial
  UNION ALL SELECT 'O-29', 'Integridad referencial', 'Pedidos de clientes que no existen',
         (SELECT COUNT(*) FROM jardineria.pedido p LEFT JOIN jardineria.cliente c ON c.ID_cliente = p.ID_cliente WHERE c.ID_cliente IS NULL)
  UNION ALL SELECT 'O-30', 'Integridad referencial', 'Pagos de clientes que no existen',
         (SELECT COUNT(*) FROM jardineria.pago g LEFT JOIN jardineria.cliente c ON c.ID_cliente = g.ID_cliente WHERE c.ID_cliente IS NULL)
  UNION ALL SELECT 'O-31', 'Integridad referencial', 'Líneas de detalle de pedidos que no existen',
         (SELECT COUNT(*) FROM jardineria.detalle_pedido d LEFT JOIN jardineria.pedido p ON p.ID_pedido = d.ID_pedido WHERE p.ID_pedido IS NULL)
  UNION ALL SELECT 'O-32', 'Integridad referencial', 'Líneas de detalle de productos que no existen',
         (SELECT COUNT(*) FROM jardineria.detalle_pedido d LEFT JOIN jardineria.producto p ON p.ID_producto = d.ID_producto WHERE p.ID_producto IS NULL)
  UNION ALL SELECT 'O-33', 'Integridad referencial', 'Clientes con representante de ventas inexistente',
         (SELECT COUNT(*) FROM jardineria.cliente c LEFT JOIN jardineria.empleado e ON e.ID_empleado = c.ID_empleado_rep_ventas
           WHERE c.ID_empleado_rep_ventas IS NOT NULL AND e.ID_empleado IS NULL)
  UNION ALL SELECT 'O-34', 'Integridad referencial', 'Empleados con jefe inexistente',
         (SELECT COUNT(*) FROM jardineria.empleado e LEFT JOIN jardineria.empleado j ON j.ID_empleado = e.ID_jefe
           WHERE e.ID_jefe IS NOT NULL AND j.ID_empleado IS NULL)
  UNION ALL SELECT 'O-35', 'Integridad referencial', 'Empleados con oficina inexistente',
         (SELECT COUNT(*) FROM jardineria.empleado e LEFT JOIN jardineria.oficina o ON o.ID_oficina = e.ID_oficina WHERE o.ID_oficina IS NULL)
  UNION ALL SELECT 'O-36', 'Integridad referencial', 'Productos con categoría inexistente',
         (SELECT COUNT(*) FROM jardineria.producto p LEFT JOIN jardineria.Categoria_producto c ON c.Id_Categoria = p.Categoria WHERE c.Id_Categoria IS NULL)
) t
ORDER BY prueba;

-- ------------------------------------------------------------
-- 2. DETALLE DE LOS HALLAZGOS (qué registros fallan)
-- ------------------------------------------------------------
-- 2.1 Clientes duplicados (O-10)
SELECT c.ID_cliente, c.nombre_cliente, c.ciudad, c2.ID_cliente AS duplicado_de
FROM jardineria.cliente c
JOIN jardineria.cliente c2 ON c2.nombre_cliente = c.nombre_cliente AND c2.ciudad = c.ciudad AND c2.ID_cliente < c.ID_cliente;

-- 2.2 Pedidos y pagos de clientes inexistentes (O-29, O-30)
SELECT 'pedido' AS tabla, p.ID_pedido AS llave, p.ID_cliente
FROM jardineria.pedido p LEFT JOIN jardineria.cliente c ON c.ID_cliente = p.ID_cliente WHERE c.ID_cliente IS NULL
UNION ALL
SELECT 'pago', g.id_transaccion, g.ID_cliente
FROM jardineria.pago g LEFT JOIN jardineria.cliente c ON c.ID_cliente = g.ID_cliente WHERE c.ID_cliente IS NULL;

-- 2.3 Líneas de detalle huérfanas agrupadas por pedido (O-31)
SELECT d.ID_pedido, COUNT(*) AS lineas
FROM jardineria.detalle_pedido d LEFT JOIN jardineria.pedido p ON p.ID_pedido = d.ID_pedido
WHERE p.ID_pedido IS NULL
GROUP BY d.ID_pedido
ORDER BY d.ID_pedido;

-- 2.4 Pedidos con fechas inconsistentes (O-25, O-26)
SELECT ID_pedido, fecha_pedido, fecha_esperada, fecha_entrega, estado
FROM jardineria.pedido
WHERE fecha_entrega < fecha_pedido OR fecha_esperada < fecha_pedido
ORDER BY ID_pedido;

-- 2.5 Productos con precio de proveedor = 0 (O-14)
SELECT ID_producto, nombre, precio_venta, precio_proveedor
FROM jardineria.producto
WHERE precio_proveedor = 0
ORDER BY ID_producto;

-- 2.6 Países como aparecen en cliente y en oficina (O-22, O-23)
SELECT 'cliente' AS tabla, pais, COUNT(*) AS registros FROM jardineria.cliente GROUP BY pais
UNION ALL
SELECT 'oficina', pais, COUNT(*) FROM jardineria.oficina GROUP BY pais
ORDER BY tabla, pais;

-- 2.7 Pedidos sin líneas de detalle (O-09)
SELECT p.ID_pedido, p.estado, p.ID_cliente
FROM jardineria.pedido p
WHERE NOT EXISTS (SELECT 1 FROM jardineria.detalle_pedido d WHERE d.ID_pedido = p.ID_pedido)
ORDER BY p.ID_pedido;

-- 2.8 Perfil de los datos numéricos (mínimo, máximo y promedio)
SELECT 'producto.precio_venta' AS campo, MIN(precio_venta) AS minimo, MAX(precio_venta) AS maximo, ROUND(AVG(precio_venta), 2) AS promedio FROM jardineria.producto
UNION ALL SELECT 'producto.cantidad_en_stock', MIN(cantidad_en_stock), MAX(cantidad_en_stock), ROUND(AVG(cantidad_en_stock), 2) FROM jardineria.producto
UNION ALL SELECT 'detalle_pedido.cantidad', MIN(cantidad), MAX(cantidad), ROUND(AVG(cantidad), 2) FROM jardineria.detalle_pedido
UNION ALL SELECT 'pago.total', MIN(total), MAX(total), ROUND(AVG(total), 2) FROM jardineria.pago
UNION ALL SELECT 'cliente.limite_credito', MIN(limite_credito), MAX(limite_credito), ROUND(AVG(limite_credito), 2) FROM jardineria.cliente;
