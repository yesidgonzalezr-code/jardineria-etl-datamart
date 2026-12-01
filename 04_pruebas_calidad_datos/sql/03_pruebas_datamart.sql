-- ============================================================
-- PRUEBAS DE CALIDAD DE DATOS - CAPA 3: DATA MART (datamart_jardineria)
-- Objetivo: comprobar que los problemas encontrados en el origen y
-- reportados por Staging quedaron CORREGIDOS en el data mart, que el
-- modelo estrella es íntegro y que las cifras cuadran con Staging.
--   valor = 0 -> OK      valor <> 0 -> FALLA
-- Requisito: scripts 01, 02 y 03 ejecutados.
-- Dimensiones: unicidad, validez, consistencia, integridad referencial
-- del modelo estrella, exactitud de los cálculos y reconciliación.
-- ============================================================

-- ------------------------------------------------------------
-- 1. RESUMEN DE PRUEBAS
-- ------------------------------------------------------------
SELECT prueba, dimension, regla, valor,
       CASE WHEN valor = 0 THEN 'OK' ELSE 'FALLA' END AS estado
FROM (
  -- Unicidad (corrige O-10)
  SELECT 'D-01' AS prueba, 'Unicidad' AS dimension, 'Clientes duplicados en dim_cliente (mismo nombre y ciudad)' AS regla,
         (SELECT COUNT(*) FROM datamart_jardineria.dim_cliente c
           WHERE EXISTS (SELECT 1 FROM datamart_jardineria.dim_cliente c2
                          WHERE c2.nombre_cliente = c.nombre_cliente AND c2.ciudad = c.ciudad AND c2.sk_cliente < c.sk_cliente)) AS valor
  UNION ALL SELECT 'D-02', 'Unicidad', 'Llaves de negocio repetidas en las dimensiones',
         (SELECT COUNT(*) - COUNT(DISTINCT id_cliente) FROM datamart_jardineria.dim_cliente)
       + (SELECT COUNT(*) - COUNT(DISTINCT id_producto) FROM datamart_jardineria.dim_producto)
       + (SELECT COUNT(*) - COUNT(DISTINCT id_empleado) FROM datamart_jardineria.dim_empleado)
  UNION ALL SELECT 'D-03', 'Unicidad', 'Fechas repetidas en dim_tiempo',
         (SELECT COUNT(*) - COUNT(DISTINCT fecha) FROM datamart_jardineria.dim_tiempo)
  -- Validez / normalización (corrige O-02, O-08, O-14, O-22, O-23, O-24, O-28)
  UNION ALL SELECT 'D-04', 'Validez', 'Clientes con país sin normalizar',
         (SELECT COUNT(*) FROM datamart_jardineria.dim_cliente
           WHERE pais NOT IN ('España', 'Estados Unidos', 'Francia', 'Reino Unido', 'Australia', 'Japón'))
  UNION ALL SELECT 'D-05', 'Validez', 'Oficinas de empleados con país sin normalizar',
         (SELECT COUNT(*) FROM datamart_jardineria.dim_empleado
           WHERE pais_oficina NOT IN ('España', 'Estados Unidos', 'Francia', 'Reino Unido', 'Australia', 'Japón'))
  UNION ALL SELECT 'D-06', 'Validez', 'Clientes con región NULL o vacía (debe decir Sin región)',
         (SELECT COUNT(*) FROM datamart_jardineria.dim_cliente WHERE region IS NULL OR TRIM(region) = '')
  UNION ALL SELECT 'D-07', 'Validez', 'Región escrita como Islas Canarias (debe ser Canarias)',
         (SELECT COUNT(*) FROM datamart_jardineria.dim_cliente WHERE region = 'Islas Canarias')
  UNION ALL SELECT 'D-08', 'Validez', 'Textos con espacios sobrantes o dobles',
         (SELECT COUNT(*) FROM datamart_jardineria.dim_cliente WHERE CHAR_LENGTH(nombre_cliente) <> CHAR_LENGTH(TRIM(nombre_cliente)) OR CHAR_LENGTH(ciudad) <> CHAR_LENGTH(TRIM(ciudad)))
       + (SELECT COUNT(*) FROM datamart_jardineria.dim_empleado WHERE CHAR_LENGTH(nombre_completo) <> CHAR_LENGTH(TRIM(nombre_completo)) OR nombre_completo LIKE '%  %')
       + (SELECT COUNT(*) FROM datamart_jardineria.dim_producto WHERE CHAR_LENGTH(nombre_producto) <> CHAR_LENGTH(TRIM(nombre_producto)))
  UNION ALL SELECT 'D-09', 'Validez', 'Productos con precio de proveedor = 0 (debe quedar NULL)',
         (SELECT COUNT(*) FROM datamart_jardineria.dim_producto WHERE precio_proveedor = 0)
  UNION ALL SELECT 'D-10', 'Validez', 'Rango de crédito fuera del dominio (Bajo, Medio, Alto, Sin dato)',
         (SELECT COUNT(*) FROM datamart_jardineria.dim_cliente WHERE rango_credito NOT IN ('Bajo', 'Medio', 'Alto', 'Sin dato'))
  UNION ALL SELECT 'D-11', 'Validez', 'Hechos de venta con cantidad o precio <= 0',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_ventas WHERE cantidad <= 0 OR precio_unidad <= 0)
  UNION ALL SELECT 'D-12', 'Validez', 'Pagos con total <= 0',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_pagos WHERE total <= 0)
  -- Consistencia (corrige O-25, O-26, O-27, O-07)
  UNION ALL SELECT 'D-13', 'Consistencia', 'Rango de crédito que no corresponde al límite',
         (SELECT COUNT(*) FROM datamart_jardineria.dim_cliente
           WHERE rango_credito <> CASE WHEN limite_credito IS NULL THEN 'Sin dato'
                                       WHEN limite_credito < 10000 THEN 'Bajo'
                                       WHEN limite_credito < 50000 THEN 'Medio'
                                       ELSE 'Alto' END)
  UNION ALL SELECT 'D-14', 'Consistencia', 'Días de entrega negativos',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_ventas WHERE dias_entrega < 0)
  UNION ALL SELECT 'D-15', 'Consistencia', 'Tiempos de entrega calculados en pedidos no entregados',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_ventas f
            JOIN datamart_jardineria.dim_estado_pedido e ON e.sk_estado = f.sk_estado
           WHERE e.estado <> 'Entregado' AND (f.dias_entrega IS NOT NULL OR f.sk_tiempo_entrega IS NOT NULL))
  UNION ALL SELECT 'D-16', 'Consistencia', 'Tiempos de entrega calculados en pedidos con fecha inconsistente',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_ventas WHERE ind_fecha_inconsistente = 1 AND dias_entrega IS NOT NULL)
  UNION ALL SELECT 'D-17', 'Consistencia', 'entrega_a_tiempo no coincide con días de retraso',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_ventas
           WHERE dias_retraso IS NOT NULL AND entrega_a_tiempo <> CASE WHEN dias_retraso <= 0 THEN 1 ELSE 0 END)
  UNION ALL SELECT 'D-18', 'Consistencia', 'Atributos de dim_tiempo que no corresponden a la fecha',
         (SELECT COUNT(*) FROM datamart_jardineria.dim_tiempo
           WHERE anio <> YEAR(fecha) OR mes <> MONTH(fecha) OR dia <> DAY(fecha)
              OR sk_tiempo <> YEAR(fecha) * 10000 + MONTH(fecha) * 100 + DAY(fecha)
              OR trimestre <> FLOOR((mes + 2) / 3) OR semestre <> CASE WHEN mes <= 6 THEN 1 ELSE 2 END)
  UNION ALL SELECT 'D-19', 'Consistencia', 'Días faltantes en el calendario 2006-2009',
         DATEDIFF('2009-12-31', '2006-01-01') + 1 - (SELECT COUNT(*) FROM datamart_jardineria.dim_tiempo)
  -- Integridad referencial del modelo estrella (corrige O-29, O-30, O-31)
  UNION ALL SELECT 'D-20', 'Integridad referencial', 'Ventas sin cliente en dim_cliente',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_ventas f LEFT JOIN datamart_jardineria.dim_cliente d ON d.sk_cliente = f.sk_cliente WHERE d.sk_cliente IS NULL)
  UNION ALL SELECT 'D-21', 'Integridad referencial', 'Ventas sin producto en dim_producto',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_ventas f LEFT JOIN datamart_jardineria.dim_producto d ON d.sk_producto = f.sk_producto WHERE d.sk_producto IS NULL)
  UNION ALL SELECT 'D-22', 'Integridad referencial', 'Ventas sin empleado en dim_empleado',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_ventas f LEFT JOIN datamart_jardineria.dim_empleado d ON d.sk_empleado = f.sk_empleado WHERE d.sk_empleado IS NULL)
  UNION ALL SELECT 'D-23', 'Integridad referencial', 'Ventas sin estado en dim_estado_pedido',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_ventas f LEFT JOIN datamart_jardineria.dim_estado_pedido d ON d.sk_estado = f.sk_estado WHERE d.sk_estado IS NULL)
  UNION ALL SELECT 'D-24', 'Integridad referencial', 'Ventas con fecha (pedido, esperada o entrega) fuera de dim_tiempo',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_ventas f
           WHERE NOT EXISTS (SELECT 1 FROM datamart_jardineria.dim_tiempo t WHERE t.sk_tiempo = f.sk_tiempo_pedido)
              OR NOT EXISTS (SELECT 1 FROM datamart_jardineria.dim_tiempo t WHERE t.sk_tiempo = f.sk_tiempo_esperada)
              OR (f.sk_tiempo_entrega IS NOT NULL
                  AND NOT EXISTS (SELECT 1 FROM datamart_jardineria.dim_tiempo t WHERE t.sk_tiempo = f.sk_tiempo_entrega)))
  UNION ALL SELECT 'D-25', 'Integridad referencial', 'Pagos sin cliente, fecha o forma de pago',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_pagos f
           WHERE NOT EXISTS (SELECT 1 FROM datamart_jardineria.dim_cliente d WHERE d.sk_cliente = f.sk_cliente)
              OR NOT EXISTS (SELECT 1 FROM datamart_jardineria.dim_tiempo t WHERE t.sk_tiempo = f.sk_tiempo_pago)
              OR NOT EXISTS (SELECT 1 FROM datamart_jardineria.dim_forma_pago p WHERE p.sk_forma_pago = f.sk_forma_pago))
  UNION ALL SELECT 'D-26', 'Integridad referencial', 'Ventas de pedidos reportados como huérfanos en Staging',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_ventas f
           WHERE EXISTS (SELECT 1 FROM staging_jardineria.stg_reporte_calidad r
                          WHERE r.tabla = 'pedido' AND r.tipo_hallazgo = 'Huérfano' AND r.llave = f.id_pedido))
  -- Exactitud de los cálculos
  UNION ALL SELECT 'D-27', 'Exactitud de cálculos', 'total_linea distinto de cantidad x precio',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_ventas WHERE ROUND(total_linea - cantidad * precio_unidad, 2) <> 0)
  UNION ALL SELECT 'D-28', 'Exactitud de cálculos', 'margen_linea distinto de total_linea - costo_linea',
         (SELECT COUNT(*) FROM datamart_jardineria.fact_ventas WHERE costo_linea IS NOT NULL AND ROUND(margen_linea - (total_linea - costo_linea), 2) <> 0)
  UNION ALL SELECT 'D-29', 'Exactitud de cálculos', 'margen_unitario distinto de precio_venta - precio_proveedor',
         (SELECT COUNT(*) FROM datamart_jardineria.dim_producto
           WHERE precio_proveedor IS NOT NULL AND ROUND(margen_unitario - (precio_venta - precio_proveedor), 2) <> 0)
  UNION ALL SELECT 'D-30', 'Exactitud de cálculos', 'Productos sin proveedor válido que tienen margen calculado',
         (SELECT COUNT(*) FROM datamart_jardineria.dim_producto WHERE precio_proveedor IS NULL AND margen_unitario IS NOT NULL)
  -- Reconciliación con Staging (staging = data mart + excluido)
  UNION ALL SELECT 'D-31', 'Reconciliación', 'Clientes: staging - data mart - duplicados reportados',
         (SELECT COUNT(*) FROM staging_jardineria.stg_cliente) - (SELECT COUNT(*) FROM datamart_jardineria.dim_cliente)
       - (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'cliente' AND accion_en_transformacion = 'Excluir del data mart')
  UNION ALL SELECT 'D-32', 'Reconciliación', 'Líneas de pedido: staging - data mart - huérfanas reportadas',
         (SELECT COUNT(*) FROM staging_jardineria.stg_detalle_pedido) - (SELECT COUNT(*) FROM datamart_jardineria.fact_ventas)
       - (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'detalle_pedido' AND accion_en_transformacion = 'Excluir del data mart')
  UNION ALL SELECT 'D-33', 'Reconciliación', 'Pagos: staging - data mart - huérfanos reportados',
         (SELECT COUNT(*) FROM staging_jardineria.stg_pago) - (SELECT COUNT(*) FROM datamart_jardineria.fact_pagos)
       - (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'pago' AND accion_en_transformacion = 'Excluir del data mart')
  UNION ALL SELECT 'D-34', 'Reconciliación', 'Productos y empleados: staging - data mart',
         (SELECT COUNT(*) FROM staging_jardineria.stg_producto) - (SELECT COUNT(*) FROM datamart_jardineria.dim_producto)
       + (SELECT COUNT(*) FROM staging_jardineria.stg_empleado) - (SELECT COUNT(*) FROM datamart_jardineria.dim_empleado)
  UNION ALL SELECT 'D-35', 'Reconciliación', 'Ventas (cantidad x precio): staging - data mart - excluido',
         ROUND((SELECT SUM(cantidad * precio_unidad) FROM staging_jardineria.stg_detalle_pedido)
             - (SELECT SUM(total_linea) FROM datamart_jardineria.fact_ventas)
             - (SELECT COALESCE(SUM(d.cantidad * d.precio_unidad), 0) FROM staging_jardineria.stg_detalle_pedido d
                 WHERE NOT EXISTS (SELECT 1 FROM staging_jardineria.stg_pedido p
                                    JOIN staging_jardineria.stg_cliente c ON c.id_cliente = p.id_cliente
                                   WHERE p.id_pedido = d.id_pedido)), 2)
  UNION ALL SELECT 'D-36', 'Reconciliación', 'Unidades vendidas: staging - data mart - excluido',
         (SELECT SUM(cantidad) FROM staging_jardineria.stg_detalle_pedido)
       - (SELECT SUM(cantidad) FROM datamart_jardineria.fact_ventas)
       - (SELECT COALESCE(SUM(d.cantidad), 0) FROM staging_jardineria.stg_detalle_pedido d
           WHERE NOT EXISTS (SELECT 1 FROM staging_jardineria.stg_pedido p
                              JOIN staging_jardineria.stg_cliente c ON c.id_cliente = p.id_cliente
                             WHERE p.id_pedido = d.id_pedido))
  UNION ALL SELECT 'D-37', 'Reconciliación', 'Total de pagos: staging - data mart - excluido',
         ROUND((SELECT SUM(total) FROM staging_jardineria.stg_pago)
             - (SELECT SUM(total) FROM datamart_jardineria.fact_pagos)
             - (SELECT COALESCE(SUM(g.total), 0) FROM staging_jardineria.stg_pago g
                 WHERE NOT EXISTS (SELECT 1 FROM staging_jardineria.stg_cliente c WHERE c.id_cliente = g.id_cliente)), 2)
) t
ORDER BY prueba;

-- ------------------------------------------------------------
-- 2. VALORES NULL ESPERADOS (no son errores: son datos faltantes del origen
--    que se dejaron en NULL a propósito). Se muestran para documentarlos.
-- ------------------------------------------------------------
SELECT 'dim_producto: productos sin margen (precio_proveedor 0 en origen)' AS control, COUNT(*) AS registros
FROM datamart_jardineria.dim_producto WHERE margen_unitario IS NULL
UNION ALL SELECT 'dim_producto: productos sin dimensiones', COUNT(*) FROM datamart_jardineria.dim_producto WHERE dimensiones IS NULL
UNION ALL SELECT 'fact_ventas: líneas sin tiempos de entrega', COUNT(*) FROM datamart_jardineria.fact_ventas WHERE dias_entrega IS NULL
UNION ALL SELECT 'fact_ventas: líneas con indicador de fecha inconsistente', COUNT(*) FROM datamart_jardineria.fact_ventas WHERE ind_fecha_inconsistente = 1
UNION ALL SELECT 'dim_cliente: clientes con región Sin región', COUNT(*) FROM datamart_jardineria.dim_cliente WHERE region = 'Sin región';
