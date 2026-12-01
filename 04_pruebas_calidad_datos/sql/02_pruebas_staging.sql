-- ============================================================
-- PRUEBAS DE CALIDAD DE DATOS - CAPA 2: STAGING (staging_jardineria)
-- Objetivo: comprobar que Staging recibió TODO el origen sin perder ni
-- alterar datos, y que reportó cada problema encontrado en el origen.
-- Cada prueba devuelve una diferencia o un conteo de errores:
--   valor = 0 -> OK      valor <> 0 -> FALLA
-- Requisito: scripts 01 y 02 ejecutados.
-- Dimensiones: completitud de la carga, exactitud (reconciliación),
-- conservación del dato, cobertura del reporte de calidad.
-- ============================================================

-- ------------------------------------------------------------
-- 1. RESUMEN DE PRUEBAS
-- ------------------------------------------------------------
SELECT prueba, dimension, regla, valor,
       CASE WHEN valor = 0 THEN 'OK' ELSE 'FALLA' END AS estado
FROM (
  -- Completitud de la carga: origen - staging
  SELECT 'S-01' AS prueba, 'Completitud de la carga' AS dimension, 'oficina: filas origen - filas staging' AS regla,
         (SELECT COUNT(*) FROM jardineria.oficina) - (SELECT COUNT(*) FROM staging_jardineria.stg_oficina) AS valor
  UNION ALL SELECT 'S-02', 'Completitud de la carga', 'empleado: filas origen - filas staging',
         (SELECT COUNT(*) FROM jardineria.empleado) - (SELECT COUNT(*) FROM staging_jardineria.stg_empleado)
  UNION ALL SELECT 'S-03', 'Completitud de la carga', 'categoria_producto: filas origen - filas staging',
         (SELECT COUNT(*) FROM jardineria.Categoria_producto) - (SELECT COUNT(*) FROM staging_jardineria.stg_categoria_producto)
  UNION ALL SELECT 'S-04', 'Completitud de la carga', 'cliente: filas origen - filas staging',
         (SELECT COUNT(*) FROM jardineria.cliente) - (SELECT COUNT(*) FROM staging_jardineria.stg_cliente)
  UNION ALL SELECT 'S-05', 'Completitud de la carga', 'producto: filas origen - filas staging',
         (SELECT COUNT(*) FROM jardineria.producto) - (SELECT COUNT(*) FROM staging_jardineria.stg_producto)
  UNION ALL SELECT 'S-06', 'Completitud de la carga', 'pedido: filas origen - filas staging',
         (SELECT COUNT(*) FROM jardineria.pedido) - (SELECT COUNT(*) FROM staging_jardineria.stg_pedido)
  UNION ALL SELECT 'S-07', 'Completitud de la carga', 'detalle_pedido: filas origen - filas staging',
         (SELECT COUNT(*) FROM jardineria.detalle_pedido) - (SELECT COUNT(*) FROM staging_jardineria.stg_detalle_pedido)
  UNION ALL SELECT 'S-08', 'Completitud de la carga', 'pago: filas origen - filas staging',
         (SELECT COUNT(*) FROM jardineria.pago) - (SELECT COUNT(*) FROM staging_jardineria.stg_pago)
  -- Exactitud: totales de control (diferencia redondeada a 2 decimales)
  UNION ALL SELECT 'S-09', 'Exactitud (totales de control)', 'Suma cantidad x precio: origen - staging',
         ROUND((SELECT SUM(cantidad * precio_unidad) FROM jardineria.detalle_pedido)
             - (SELECT SUM(cantidad * precio_unidad) FROM staging_jardineria.stg_detalle_pedido), 2)
  UNION ALL SELECT 'S-10', 'Exactitud (totales de control)', 'Suma de pagos: origen - staging',
         ROUND((SELECT SUM(total) FROM jardineria.pago) - (SELECT SUM(total) FROM staging_jardineria.stg_pago), 2)
  UNION ALL SELECT 'S-11', 'Exactitud (totales de control)', 'Suma de límites de crédito: origen - staging',
         ROUND((SELECT SUM(limite_credito) FROM jardineria.cliente) - (SELECT SUM(limite_credito) FROM staging_jardineria.stg_cliente), 2)
  UNION ALL SELECT 'S-12', 'Exactitud (totales de control)', 'Suma de stock: origen - staging',
         (SELECT SUM(cantidad_en_stock) FROM jardineria.producto) - (SELECT SUM(cantidad_en_stock) FROM staging_jardineria.stg_producto)
  -- Conservación del dato: registros cuyo contenido cambió al pasar a Staging
  UNION ALL SELECT 'S-13', 'Conservación del dato', 'Clientes con algún campo distinto al origen',
         (SELECT COUNT(*) FROM staging_jardineria.stg_cliente s
           WHERE NOT EXISTS (SELECT 1 FROM jardineria.cliente o
                              WHERE o.ID_cliente = s.id_cliente AND o.nombre_cliente = s.nombre_cliente AND o.ciudad = s.ciudad
                                AND COALESCE(o.region, '~') = COALESCE(s.region, '~') AND COALESCE(o.pais, '~') = COALESCE(s.pais, '~')
                                AND COALESCE(o.ID_empleado_rep_ventas, -1) = COALESCE(s.id_empleado_rep_ventas, -1)
                                AND COALESCE(o.limite_credito, -1) = COALESCE(s.limite_credito, -1)))
  UNION ALL SELECT 'S-14', 'Conservación del dato', 'Pedidos con algún campo distinto al origen',
         (SELECT COUNT(*) FROM staging_jardineria.stg_pedido s
           WHERE NOT EXISTS (SELECT 1 FROM jardineria.pedido o
                              WHERE o.ID_pedido = s.id_pedido AND o.fecha_pedido = s.fecha_pedido AND o.fecha_esperada = s.fecha_esperada
                                AND COALESCE(o.fecha_entrega, '1900-01-01') = COALESCE(s.fecha_entrega, '1900-01-01')
                                AND o.estado = s.estado AND o.ID_cliente = s.id_cliente))
  UNION ALL SELECT 'S-15', 'Conservación del dato', 'Líneas de detalle con algún campo distinto al origen',
         (SELECT COUNT(*) FROM staging_jardineria.stg_detalle_pedido s
           WHERE NOT EXISTS (SELECT 1 FROM jardineria.detalle_pedido o
                              WHERE o.ID_pedido = s.id_pedido AND o.ID_producto = s.id_producto AND o.cantidad = s.cantidad
                                AND o.precio_unidad = s.precio_unidad AND o.numero_linea = s.numero_linea))
  UNION ALL SELECT 'S-16', 'Conservación del dato', 'Productos con algún campo distinto al origen',
         (SELECT COUNT(*) FROM staging_jardineria.stg_producto s
           WHERE NOT EXISTS (SELECT 1 FROM jardineria.producto o
                              WHERE o.ID_producto = s.id_producto AND o.nombre = s.nombre AND o.Categoria = s.id_categoria
                                AND o.cantidad_en_stock = s.cantidad_en_stock AND o.precio_venta = s.precio_venta
                                AND COALESCE(o.precio_proveedor, -1) = COALESCE(s.precio_proveedor, -1)))
  UNION ALL SELECT 'S-17', 'Conservación del dato', 'Pagos con algún campo distinto al origen',
         (SELECT COUNT(*) FROM staging_jardineria.stg_pago s
           WHERE NOT EXISTS (SELECT 1 FROM jardineria.pago o
                              WHERE o.ID_cliente = s.id_cliente AND o.id_transaccion = s.id_transaccion AND o.forma_pago = s.forma_pago
                                AND o.fecha_pago = s.fecha_pago AND o.total = s.total))
  -- Cobertura del reporte de calidad: hallazgos detectados - hallazgos reportados
  UNION ALL SELECT 'S-18', 'Cobertura del reporte', 'Clientes duplicados: detectados - reportados',
         (SELECT COUNT(*) FROM staging_jardineria.stg_cliente c
           WHERE EXISTS (SELECT 1 FROM staging_jardineria.stg_cliente c2
                          WHERE c2.nombre_cliente = c.nombre_cliente AND c2.ciudad = c.ciudad AND c2.id_cliente < c.id_cliente))
       - (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'cliente' AND tipo_hallazgo = 'Duplicado')
  UNION ALL SELECT 'S-19', 'Cobertura del reporte', 'Pedidos huérfanos: detectados - reportados',
         (SELECT COUNT(*) FROM staging_jardineria.stg_pedido p
           WHERE NOT EXISTS (SELECT 1 FROM staging_jardineria.stg_cliente c WHERE c.id_cliente = p.id_cliente))
       - (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'pedido' AND tipo_hallazgo = 'Huérfano')
  UNION ALL SELECT 'S-20', 'Cobertura del reporte', 'Pagos huérfanos: detectados - reportados',
         (SELECT COUNT(*) FROM staging_jardineria.stg_pago g
           WHERE NOT EXISTS (SELECT 1 FROM staging_jardineria.stg_cliente c WHERE c.id_cliente = g.id_cliente))
       - (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'pago' AND tipo_hallazgo = 'Huérfano')
  UNION ALL SELECT 'S-21', 'Cobertura del reporte', 'Líneas de detalle huérfanas: detectadas - reportadas',
         (SELECT COUNT(*) FROM staging_jardineria.stg_detalle_pedido d
           WHERE NOT EXISTS (SELECT 1 FROM staging_jardineria.stg_pedido p
                              JOIN staging_jardineria.stg_cliente c ON c.id_cliente = p.id_cliente
                             WHERE p.id_pedido = d.id_pedido))
       - (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'detalle_pedido' AND tipo_hallazgo = 'Huérfano')
  UNION ALL SELECT 'S-22', 'Cobertura del reporte', 'Pedidos con fechas inconsistentes: detectados - reportados',
         (SELECT COUNT(*) FROM staging_jardineria.stg_pedido WHERE fecha_entrega < fecha_pedido OR fecha_esperada < fecha_pedido)
       - (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'pedido' AND tipo_hallazgo = 'Fecha inconsistente')
  UNION ALL SELECT 'S-23', 'Cobertura del reporte', 'Pedidos Entregado sin fecha de entrega: detectados - reportados',
         (SELECT COUNT(*) FROM staging_jardineria.stg_pedido WHERE estado = 'Entregado' AND fecha_entrega IS NULL)
       - (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'pedido' AND tipo_hallazgo = 'Dato faltante')
  UNION ALL SELECT 'S-24', 'Cobertura del reporte', 'Pedidos no entregados con fecha de entrega: detectados - reportados',
         (SELECT COUNT(*) FROM staging_jardineria.stg_pedido WHERE estado <> 'Entregado' AND fecha_entrega IS NOT NULL)
       - (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'pedido' AND tipo_hallazgo = 'Dato inconsistente')
  UNION ALL SELECT 'S-25', 'Cobertura del reporte', 'Productos con precio de proveedor = 0: detectados - reportados',
         (SELECT COUNT(*) FROM staging_jardineria.stg_producto WHERE precio_proveedor = 0)
       - (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'producto' AND tipo_hallazgo = 'Dato dudoso')
  UNION ALL SELECT 'S-26', 'Cobertura del reporte', 'Empleados con apellido2 vacío: detectados - reportados',
         (SELECT COUNT(*) FROM staging_jardineria.stg_empleado WHERE apellido2 = '')
       - (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'empleado' AND tipo_hallazgo = 'Dato vacío')
  -- Validez del propio reporte
  UNION ALL SELECT 'S-27', 'Validez del reporte', 'Hallazgos sin acción definida para la transformación',
         (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE accion_en_transformacion IS NULL OR TRIM(accion_en_transformacion) = '')
  UNION ALL SELECT 'S-28', 'Validez del reporte', 'Hallazgos de cliente cuya llave no existe en Staging',
         (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad r
           WHERE r.tabla = 'cliente'
             AND NOT EXISTS (SELECT 1 FROM staging_jardineria.stg_cliente c WHERE c.id_cliente = r.llave))
) t
ORDER BY prueba;

-- ------------------------------------------------------------
-- 2. STAGING NO TIENE LLAVES FORÁNEAS (solo MySQL: usa information_schema)
--    Resultado esperado: 0 filas.
-- ------------------------------------------------------------
SELECT TABLE_NAME, CONSTRAINT_NAME
FROM information_schema.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'staging_jardineria' AND CONSTRAINT_TYPE = 'FOREIGN KEY';

-- ------------------------------------------------------------
-- 3. RESUMEN DEL REPORTE DE CALIDAD DE STAGING
-- ------------------------------------------------------------
SELECT tabla, tipo_hallazgo, accion_en_transformacion, COUNT(*) AS registros
FROM staging_jardineria.stg_reporte_calidad
GROUP BY tabla, tipo_hallazgo, accion_en_transformacion
ORDER BY tabla, tipo_hallazgo;
