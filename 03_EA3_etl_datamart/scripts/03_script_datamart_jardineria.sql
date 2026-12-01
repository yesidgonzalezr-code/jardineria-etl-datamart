-- ============================================================
-- EA3 - Proceso ETL: Staging -> Data Mart (modelo estrella) de Jardinería
-- Motor: MySQL 8 / MariaDB 10.5+
-- Requisitos: tener creadas las bases "jardineria" y "staging_jardineria"
-- (scripts 01 y 02). Staging contiene TODO el origen; aquí, en la transformación,
-- se excluyen duplicados y huérfanos y se limpian los datos antes de cargar.
-- Este script crea y carga "datamart_jardineria".
-- ============================================================

-- ------------------------------------------------------------
-- 0. VERIFICACIÓN DE LA BASE DE DATOS STAGING (preparación)
-- ------------------------------------------------------------
-- 0.1 Disponibilidad: las 9 tablas deben existir
SELECT table_name AS tabla_staging
FROM information_schema.tables
WHERE table_schema = 'staging_jardineria'
ORDER BY table_name;

-- 0.2 Staging contiene todo el origen: registros por tabla
SELECT 'stg_cliente' AS tabla, COUNT(*) AS registros FROM staging_jardineria.stg_cliente
UNION ALL SELECT 'stg_producto', COUNT(*) FROM staging_jardineria.stg_producto
UNION ALL SELECT 'stg_pedido', COUNT(*) FROM staging_jardineria.stg_pedido
UNION ALL SELECT 'stg_detalle_pedido', COUNT(*) FROM staging_jardineria.stg_detalle_pedido
UNION ALL SELECT 'stg_pago', COUNT(*) FROM staging_jardineria.stg_pago
UNION ALL SELECT 'stg_reporte_calidad (hallazgos)', COUNT(*) FROM staging_jardineria.stg_reporte_calidad;

-- 0.3 Problemas que Staging reporta y qué se hará con ellos en la transformación
SELECT tabla, tipo_hallazgo, accion_en_transformacion, COUNT(*) AS registros
FROM staging_jardineria.stg_reporte_calidad
GROUP BY tabla, tipo_hallazgo, accion_en_transformacion
ORDER BY tabla, tipo_hallazgo;

-- ------------------------------------------------------------
-- 1. CREACIÓN DEL DATA MART (modelo estrella)
-- ------------------------------------------------------------
DROP DATABASE IF EXISTS datamart_jardineria;
CREATE DATABASE datamart_jardineria CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE datamart_jardineria;
SET NAMES utf8mb4;

-- ---------- Dimensiones ----------
CREATE TABLE dim_tiempo (
  sk_tiempo     INT NOT NULL,               -- llave inteligente AAAAMMDD
  fecha         DATE NOT NULL,
  anio          SMALLINT NOT NULL,
  semestre      TINYINT NOT NULL,
  trimestre     TINYINT NOT NULL,
  mes           TINYINT NOT NULL,
  nombre_mes    VARCHAR(12) NOT NULL,
  dia           TINYINT NOT NULL,
  dia_semana    TINYINT NOT NULL,           -- 1 = lunes ... 7 = domingo
  nombre_dia    VARCHAR(12) NOT NULL,
  es_fin_semana TINYINT NOT NULL,
  PRIMARY KEY (sk_tiempo),
  UNIQUE KEY uk_dim_tiempo_fecha (fecha)
);

CREATE TABLE dim_cliente (
  sk_cliente          INT NOT NULL AUTO_INCREMENT,
  id_cliente          INT NOT NULL,         -- llave de negocio
  nombre_cliente      VARCHAR(50) NOT NULL,
  ciudad              VARCHAR(50) NOT NULL,
  region              VARCHAR(50) NOT NULL,
  pais                VARCHAR(50) NOT NULL,
  limite_credito      DECIMAL(15,2) NULL,
  rango_credito       VARCHAR(10) NOT NULL, -- Bajo / Medio / Alto / Sin dato
  representante_ventas VARCHAR(150) NULL,
  ciudad_oficina_rep  VARCHAR(30) NULL,
  fecha_carga         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (sk_cliente),
  UNIQUE KEY uk_dim_cliente_id (id_cliente)
);

CREATE TABLE dim_producto (
  sk_producto         INT NOT NULL AUTO_INCREMENT,
  id_producto         VARCHAR(15) NOT NULL, -- llave de negocio
  nombre_producto     VARCHAR(70) NOT NULL,
  nombre_presentacion VARCHAR(110) NOT NULL, -- nombre + dimensiones
  categoria           VARCHAR(50) NOT NULL,
  dimensiones         VARCHAR(25) NULL,
  proveedor           VARCHAR(50) NULL,
  cantidad_en_stock   SMALLINT NOT NULL,
  precio_venta        DECIMAL(15,2) NOT NULL,
  precio_proveedor    DECIMAL(15,2) NULL,   -- NULL cuando el origen trae 0
  margen_unitario     DECIMAL(15,2) NULL,
  margen_porcentual   DECIMAL(7,2) NULL,
  fecha_carga         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (sk_producto),
  UNIQUE KEY uk_dim_producto_id (id_producto)
);

CREATE TABLE dim_empleado (
  sk_empleado    INT NOT NULL AUTO_INCREMENT,
  id_empleado    INT NOT NULL,              -- llave de negocio
  nombre_completo VARCHAR(160) NOT NULL,
  puesto         VARCHAR(50) NULL,
  ciudad_oficina VARCHAR(30) NOT NULL,
  pais_oficina   VARCHAR(50) NOT NULL,
  jefe           VARCHAR(110) NULL,
  fecha_carga    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (sk_empleado),
  UNIQUE KEY uk_dim_empleado_id (id_empleado)
);

CREATE TABLE dim_estado_pedido (
  sk_estado         TINYINT NOT NULL AUTO_INCREMENT,
  estado            VARCHAR(15) NOT NULL,
  cuenta_como_venta TINYINT NOT NULL,       -- 1 = Entregado/Pendiente, 0 = Rechazado
  PRIMARY KEY (sk_estado),
  UNIQUE KEY uk_dim_estado (estado)
);

CREATE TABLE dim_forma_pago (
  sk_forma_pago TINYINT NOT NULL AUTO_INCREMENT,
  forma_pago    VARCHAR(40) NOT NULL,
  PRIMARY KEY (sk_forma_pago),
  UNIQUE KEY uk_dim_forma_pago (forma_pago)
);

-- ---------- Tablas de hechos ----------
CREATE TABLE fact_ventas (               -- grano: una línea de pedido
  id_pedido           INT NOT NULL,       -- dimensión degenerada
  sk_producto         INT NOT NULL,
  numero_linea        SMALLINT NOT NULL,
  sk_tiempo_pedido    INT NOT NULL,
  sk_tiempo_esperada  INT NOT NULL,
  sk_tiempo_entrega   INT NULL,
  sk_cliente          INT NOT NULL,
  sk_empleado         INT NOT NULL,
  sk_estado           TINYINT NOT NULL,
  cantidad            INT NOT NULL,
  precio_unidad       DECIMAL(15,2) NOT NULL,
  total_linea         DECIMAL(17,2) NOT NULL,
  costo_linea         DECIMAL(17,2) NULL,
  margen_linea        DECIMAL(17,2) NULL,
  dias_entrega        INT NULL,
  dias_retraso        INT NULL,           -- positivo = llegó tarde
  entrega_a_tiempo    TINYINT NULL,
  ind_fecha_inconsistente TINYINT NOT NULL DEFAULT 0,
  fecha_carga         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_pedido, sk_producto),
  CONSTRAINT fk_fv_producto  FOREIGN KEY (sk_producto)        REFERENCES dim_producto (sk_producto),
  CONSTRAINT fk_fv_t_pedido  FOREIGN KEY (sk_tiempo_pedido)   REFERENCES dim_tiempo (sk_tiempo),
  CONSTRAINT fk_fv_t_esp     FOREIGN KEY (sk_tiempo_esperada) REFERENCES dim_tiempo (sk_tiempo),
  CONSTRAINT fk_fv_t_entrega FOREIGN KEY (sk_tiempo_entrega)  REFERENCES dim_tiempo (sk_tiempo),
  CONSTRAINT fk_fv_cliente   FOREIGN KEY (sk_cliente)         REFERENCES dim_cliente (sk_cliente),
  CONSTRAINT fk_fv_empleado  FOREIGN KEY (sk_empleado)        REFERENCES dim_empleado (sk_empleado),
  CONSTRAINT fk_fv_estado    FOREIGN KEY (sk_estado)          REFERENCES dim_estado_pedido (sk_estado)
);

CREATE TABLE fact_pagos (                -- grano: un pago
  sk_cliente     INT NOT NULL,
  id_transaccion VARCHAR(50) NOT NULL,   -- dimensión degenerada
  sk_tiempo_pago INT NOT NULL,
  sk_forma_pago  TINYINT NOT NULL,
  total          DECIMAL(15,2) NOT NULL,
  fecha_carga    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (sk_cliente, id_transaccion),
  CONSTRAINT fk_fp_cliente FOREIGN KEY (sk_cliente)     REFERENCES dim_cliente (sk_cliente),
  CONSTRAINT fk_fp_tiempo  FOREIGN KEY (sk_tiempo_pago) REFERENCES dim_tiempo (sk_tiempo),
  CONSTRAINT fk_fp_forma   FOREIGN KEY (sk_forma_pago)  REFERENCES dim_forma_pago (sk_forma_pago)
);

-- ---------- Tabla de apoyo para normalizar países ----------
CREATE TABLE map_pais (
  pais_origen      VARCHAR(50) NOT NULL,
  pais_normalizado VARCHAR(50) NOT NULL,
  PRIMARY KEY (pais_origen)
);
INSERT INTO map_pais (pais_origen, pais_normalizado) VALUES
 ('Spain','España'),('España','España'),
 ('USA','Estados Unidos'),('EEUU','Estados Unidos'),
 ('France','Francia'),('Francia','Francia'),
 ('United Kingdom','Reino Unido'),('Inglaterra','Reino Unido'),
 ('Australia','Australia'),('Japón','Japón');

-- ------------------------------------------------------------
-- 2. TRANSFORMACIÓN Y CARGA DE DIMENSIONES (staging -> data mart)
-- ------------------------------------------------------------
-- 2.1 dim_tiempo: calendario 2006-2009 generado con una tabla auxiliar de dígitos
CREATE TABLE aux_digitos (d TINYINT NOT NULL);
INSERT INTO aux_digitos (d) VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9);

INSERT INTO dim_tiempo (sk_tiempo, fecha, anio, semestre, trimestre, mes, nombre_mes, dia, dia_semana, nombre_dia, es_fin_semana)
SELECT YEAR(f) * 10000 + MONTH(f) * 100 + DAY(f), f, YEAR(f),
       IF(MONTH(f) <= 6, 1, 2), QUARTER(f), MONTH(f),
       ELT(MONTH(f), 'Enero','Febrero','Marzo','Abril','Mayo','Junio','Julio','Agosto','Septiembre','Octubre','Noviembre','Diciembre'),
       DAY(f), WEEKDAY(f) + 1,
       ELT(WEEKDAY(f) + 1, 'Lunes','Martes','Miércoles','Jueves','Viernes','Sábado','Domingo'),
       IF(WEEKDAY(f) >= 5, 1, 0)
FROM (
  SELECT DATE_ADD('2006-01-01', INTERVAL n DAY) AS f
  FROM (SELECT a.d + b.d * 10 + c.d * 100 + e.d * 1000 AS n
        FROM aux_digitos a CROSS JOIN aux_digitos b CROSS JOIN aux_digitos c CROSS JOIN aux_digitos e) x
  WHERE n <= DATEDIFF('2009-12-31', '2006-01-01')
) y;
DROP TABLE aux_digitos;

-- 2.2 dim_estado_pedido y dim_forma_pago (valores distintos de staging)
INSERT INTO dim_estado_pedido (estado, cuenta_como_venta)
SELECT DISTINCT estado, CASE WHEN estado = 'Rechazado' THEN 0 ELSE 1 END
FROM staging_jardineria.stg_pedido
ORDER BY estado;

INSERT INTO dim_forma_pago (forma_pago)
SELECT DISTINCT forma_pago FROM staging_jardineria.stg_pago ORDER BY forma_pago;

-- 2.3 dim_empleado: nombre completo, oficina (país normalizado) y jefe
INSERT INTO dim_empleado (id_empleado, nombre_completo, puesto, ciudad_oficina, pais_oficina, jefe)
SELECT e.id_empleado,
       CONCAT_WS(' ', TRIM(e.nombre), TRIM(e.apellido1), NULLIF(TRIM(e.apellido2), '')),   -- apellido2 vacío se ignora
       NULLIF(TRIM(e.puesto), ''),
       TRIM(o.ciudad),
       COALESCE(m.pais_normalizado, TRIM(o.pais)),
       CONCAT_WS(' ', TRIM(j.nombre), TRIM(j.apellido1))
FROM staging_jardineria.stg_empleado e
JOIN staging_jardineria.stg_oficina o ON o.id_oficina = e.id_oficina
LEFT JOIN map_pais m ON m.pais_origen = TRIM(o.pais)
LEFT JOIN staging_jardineria.stg_empleado j ON j.id_empleado = e.id_jefe;

-- 2.4 dim_cliente: países y regiones normalizados, rango de crédito y representante
-- Se EXCLUYEN los clientes duplicados (se conserva el de menor id)
INSERT INTO dim_cliente (id_cliente, nombre_cliente, ciudad, region, pais, limite_credito, rango_credito, representante_ventas, ciudad_oficina_rep)
SELECT c.id_cliente,
       TRIM(c.nombre_cliente),
       TRIM(c.ciudad),
       COALESCE(CASE WHEN TRIM(c.region) = 'Islas Canarias' THEN 'Canarias' ELSE NULLIF(TRIM(c.region), '') END, 'Sin región'),
       COALESCE(m.pais_normalizado, NULLIF(TRIM(c.pais), ''), 'Sin dato'),
       c.limite_credito,
       CASE WHEN c.limite_credito IS NULL THEN 'Sin dato'
            WHEN c.limite_credito < 10000 THEN 'Bajo'
            WHEN c.limite_credito < 50000 THEN 'Medio'
            ELSE 'Alto' END,
       CONCAT_WS(' ', TRIM(e.nombre), TRIM(e.apellido1), NULLIF(TRIM(e.apellido2), '')),
       TRIM(o.ciudad)
FROM staging_jardineria.stg_cliente c
LEFT JOIN map_pais m ON m.pais_origen = TRIM(c.pais)
LEFT JOIN staging_jardineria.stg_empleado e ON e.id_empleado = c.id_empleado_rep_ventas
LEFT JOIN staging_jardineria.stg_oficina o ON o.id_oficina = e.id_oficina
WHERE NOT EXISTS (SELECT 1 FROM staging_jardineria.stg_cliente c2
                  WHERE c2.nombre_cliente = c.nombre_cliente AND c2.ciudad = c.ciudad AND c2.id_cliente < c.id_cliente);

-- 2.5 dim_producto: categoría desnormalizada, margen (precio_proveedor 0 se trata como dato faltante)
INSERT INTO dim_producto (id_producto, nombre_producto, nombre_presentacion, categoria, dimensiones, proveedor,
                          cantidad_en_stock, precio_venta, precio_proveedor, margen_unitario, margen_porcentual)
SELECT p.id_producto,
       TRIM(p.nombre),
       CASE WHEN p.dim_limpia IS NULL THEN TRIM(p.nombre) ELSE CONCAT(TRIM(p.nombre), ' (', p.dim_limpia, ')') END,
       TRIM(cat.desc_categoria),
       p.dim_limpia,
       p.prov_limpia,
       p.cantidad_en_stock,
       p.precio_venta,
       NULLIF(p.precio_proveedor, 0),
       CASE WHEN NULLIF(p.precio_proveedor, 0) IS NULL THEN NULL ELSE p.precio_venta - p.precio_proveedor END,
       CASE WHEN NULLIF(p.precio_proveedor, 0) IS NULL OR p.precio_venta = 0 THEN NULL
            ELSE ROUND((p.precio_venta - p.precio_proveedor) / p.precio_venta * 100, 2) END
FROM (SELECT x.*, NULLIF(TRIM(x.dimensiones), '') AS dim_limpia, NULLIF(TRIM(x.proveedor), '') AS prov_limpia
      FROM staging_jardineria.stg_producto x) p
JOIN staging_jardineria.stg_categoria_producto cat ON cat.id_categoria = p.id_categoria;

-- ------------------------------------------------------------
-- 3. TRANSFORMACIÓN Y CARGA DE HECHOS
-- ------------------------------------------------------------
-- 3.1 fact_ventas: una fila por línea de pedido, con métricas calculadas.
--     Se EXCLUYEN las líneas huérfanas (pedido inexistente o pedido de un cliente inexistente)
--     mediante los JOIN. Las fechas de entrega solo se usan en pedidos Entregado con fechas consistentes.
INSERT INTO fact_ventas (id_pedido, sk_producto, numero_linea, sk_tiempo_pedido, sk_tiempo_esperada, sk_tiempo_entrega,
                         sk_cliente, sk_empleado, sk_estado, cantidad, precio_unidad, total_linea, costo_linea, margen_linea,
                         dias_entrega, dias_retraso, entrega_a_tiempo, ind_fecha_inconsistente)
SELECT d.id_pedido, dp.sk_producto, d.numero_linea,
       YEAR(p.fecha_pedido) * 10000 + MONTH(p.fecha_pedido) * 100 + DAY(p.fecha_pedido),
       YEAR(p.fecha_esperada) * 10000 + MONTH(p.fecha_esperada) * 100 + DAY(p.fecha_esperada),
       CASE WHEN p.entrega_valida = 1
            THEN YEAR(p.fecha_entrega) * 10000 + MONTH(p.fecha_entrega) * 100 + DAY(p.fecha_entrega) END,
       dc.sk_cliente, dem.sk_empleado, de.sk_estado,
       d.cantidad, d.precio_unidad, d.cantidad * d.precio_unidad,
       CASE WHEN dp.precio_proveedor IS NULL THEN NULL ELSE d.cantidad * dp.precio_proveedor END,
       CASE WHEN dp.precio_proveedor IS NULL THEN NULL ELSE d.cantidad * d.precio_unidad - d.cantidad * dp.precio_proveedor END,
       CASE WHEN p.entrega_valida = 1 THEN DATEDIFF(p.fecha_entrega, p.fecha_pedido) END,
       CASE WHEN p.entrega_valida = 1 THEN DATEDIFF(p.fecha_entrega, p.fecha_esperada) END,
       CASE WHEN p.entrega_valida = 1 THEN IF(p.fecha_entrega <= p.fecha_esperada, 1, 0) END,
       p.ind_fecha_inconsistente
FROM staging_jardineria.stg_detalle_pedido d
JOIN (SELECT x.*,
             CASE WHEN x.fecha_entrega < x.fecha_pedido OR x.fecha_esperada < x.fecha_pedido THEN 1 ELSE 0 END AS ind_fecha_inconsistente,
             CASE WHEN TRIM(x.estado) = 'Entregado' AND x.fecha_entrega IS NOT NULL
                       AND NOT (x.fecha_entrega < x.fecha_pedido OR x.fecha_esperada < x.fecha_pedido)
                  THEN 1 ELSE 0 END AS entrega_valida
      FROM staging_jardineria.stg_pedido x) p ON p.id_pedido = d.id_pedido
JOIN staging_jardineria.stg_cliente c ON c.id_cliente = p.id_cliente
JOIN dim_cliente dc ON dc.id_cliente = p.id_cliente
JOIN dim_producto dp ON dp.id_producto = TRIM(d.id_producto)
JOIN dim_empleado dem ON dem.id_empleado = c.id_empleado_rep_ventas
JOIN dim_estado_pedido de ON de.estado = TRIM(p.estado);

-- 3.2 fact_pagos
INSERT INTO fact_pagos (sk_cliente, id_transaccion, sk_tiempo_pago, sk_forma_pago, total)
SELECT dc.sk_cliente, g.id_transaccion,
       YEAR(g.fecha_pago) * 10000 + MONTH(g.fecha_pago) * 100 + DAY(g.fecha_pago),
       dfp.sk_forma_pago, g.total
FROM staging_jardineria.stg_pago g
JOIN dim_cliente dc ON dc.id_cliente = g.id_cliente
JOIN dim_forma_pago dfp ON dfp.forma_pago = g.forma_pago;

-- ------------------------------------------------------------
-- 4. VALIDACIÓN DE LA CARGA
-- ------------------------------------------------------------
-- 4.1 Conteos: Staging, data mart y registros excluidos (deben coincidir con lo que reporta Staging)
SELECT elemento, staging, datamart, staging - datamart AS excluidos, reportados_para_excluir,
       IF(staging - datamart = reportados_para_excluir, 'Sí', 'No') AS cuadra
FROM (
  SELECT 'clientes' AS elemento, (SELECT COUNT(*) FROM staging_jardineria.stg_cliente) AS staging, (SELECT COUNT(*) FROM dim_cliente) AS datamart,
         (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'cliente' AND accion_en_transformacion = 'Excluir del data mart') AS reportados_para_excluir
  UNION ALL SELECT 'productos', (SELECT COUNT(*) FROM staging_jardineria.stg_producto), (SELECT COUNT(*) FROM dim_producto), 0
  UNION ALL SELECT 'empleados', (SELECT COUNT(*) FROM staging_jardineria.stg_empleado), (SELECT COUNT(*) FROM dim_empleado), 0
  UNION ALL SELECT 'estados de pedido', (SELECT COUNT(DISTINCT estado) FROM staging_jardineria.stg_pedido), (SELECT COUNT(*) FROM dim_estado_pedido), 0
  UNION ALL SELECT 'formas de pago', (SELECT COUNT(DISTINCT forma_pago) FROM staging_jardineria.stg_pago), (SELECT COUNT(*) FROM dim_forma_pago), 0
  UNION ALL SELECT 'líneas de pedido', (SELECT COUNT(*) FROM staging_jardineria.stg_detalle_pedido), (SELECT COUNT(*) FROM fact_ventas),
         (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'detalle_pedido' AND accion_en_transformacion = 'Excluir del data mart')
  UNION ALL SELECT 'pagos', (SELECT COUNT(*) FROM staging_jardineria.stg_pago), (SELECT COUNT(*) FROM fact_pagos),
         (SELECT COUNT(*) FROM staging_jardineria.stg_reporte_calidad WHERE tabla = 'pago' AND accion_en_transformacion = 'Excluir del data mart')
) t;

-- 4.2 Totales de control: staging = data mart + excluido (el excluido se calcula de forma independiente)
SELECT control, staging, datamart, excluido, IF(staging = datamart + excluido, 'Sí', 'No') AS cuadra
FROM (
  SELECT 'ventas (cantidad x precio)' AS control,
         (SELECT SUM(cantidad * precio_unidad) FROM staging_jardineria.stg_detalle_pedido) AS staging,
         (SELECT SUM(total_linea) FROM fact_ventas) AS datamart,
         (SELECT COALESCE(SUM(d.cantidad * d.precio_unidad), 0) FROM staging_jardineria.stg_detalle_pedido d
           WHERE d.id_pedido NOT IN (SELECT p.id_pedido FROM staging_jardineria.stg_pedido p
                                     JOIN staging_jardineria.stg_cliente c ON c.id_cliente = p.id_cliente)) AS excluido
  UNION ALL SELECT 'cantidad vendida',
         (SELECT SUM(cantidad) FROM staging_jardineria.stg_detalle_pedido),
         (SELECT SUM(cantidad) FROM fact_ventas),
         (SELECT COALESCE(SUM(d.cantidad), 0) FROM staging_jardineria.stg_detalle_pedido d
           WHERE d.id_pedido NOT IN (SELECT p.id_pedido FROM staging_jardineria.stg_pedido p
                                     JOIN staging_jardineria.stg_cliente c ON c.id_cliente = p.id_cliente))
  UNION ALL SELECT 'total de pagos',
         (SELECT SUM(total) FROM staging_jardineria.stg_pago),
         (SELECT SUM(total) FROM fact_pagos),
         (SELECT COALESCE(SUM(g.total), 0) FROM staging_jardineria.stg_pago g
           WHERE g.id_cliente NOT IN (SELECT id_cliente FROM staging_jardineria.stg_cliente))
  UNION ALL SELECT 'limite de credito',
         (SELECT SUM(limite_credito) FROM staging_jardineria.stg_cliente),
         (SELECT SUM(limite_credito) FROM dim_cliente),
         (SELECT COALESCE(SUM(c.limite_credito), 0) FROM staging_jardineria.stg_cliente c
           WHERE EXISTS (SELECT 1 FROM staging_jardineria.stg_cliente c2
                         WHERE c2.nombre_cliente = c.nombre_cliente AND c2.ciudad = c.ciudad AND c2.id_cliente < c.id_cliente))
) t;

-- 4.3 Calidad en el data mart (todos deben dar 0, salvo los valores NULL esperados)
SELECT 'hechos sin cliente' AS chequeo, COUNT(*) AS valor FROM fact_ventas f LEFT JOIN dim_cliente d ON d.sk_cliente = f.sk_cliente WHERE d.sk_cliente IS NULL
UNION ALL SELECT 'hechos sin producto', COUNT(*) FROM fact_ventas f LEFT JOIN dim_producto d ON d.sk_producto = f.sk_producto WHERE d.sk_producto IS NULL
UNION ALL SELECT 'hechos sin fecha de pedido', COUNT(*) FROM fact_ventas f LEFT JOIN dim_tiempo d ON d.sk_tiempo = f.sk_tiempo_pedido WHERE d.sk_tiempo IS NULL
UNION ALL SELECT 'pagos sin fecha', COUNT(*) FROM fact_pagos f LEFT JOIN dim_tiempo d ON d.sk_tiempo = f.sk_tiempo_pago WHERE d.sk_tiempo IS NULL
UNION ALL SELECT 'clientes con país sin normalizar', COUNT(*) FROM dim_cliente WHERE pais IN ('Spain','USA','France','United Kingdom','EEUU','Inglaterra')
UNION ALL SELECT 'total_linea mal calculado', COUNT(*) FROM fact_ventas WHERE total_linea <> cantidad * precio_unidad
UNION ALL SELECT 'productos sin margen (precio_proveedor = 0 en origen)', COUNT(*) FROM dim_producto WHERE margen_unitario IS NULL
UNION ALL SELECT 'líneas con dias_entrega calculado', COUNT(*) FROM fact_ventas WHERE dias_entrega IS NOT NULL;

-- ------------------------------------------------------------
-- 5. ANÁLISIS SOBRE EL DATA MART
--    (ventas válidas = pedidos Entregado o Pendiente; se excluyen los Rechazados)
-- ------------------------------------------------------------
-- 5.1 Producto más vendido (top 10 por unidades)
SELECT RANK() OVER (ORDER BY SUM(f.cantidad) DESC) AS posicion,
       dp.id_producto, dp.nombre_presentacion AS producto, dp.categoria,
       SUM(f.cantidad) AS unidades_vendidas, SUM(f.total_linea) AS ingresos
FROM fact_ventas f
JOIN dim_producto dp ON dp.sk_producto = f.sk_producto
JOIN dim_estado_pedido e ON e.sk_estado = f.sk_estado
WHERE e.cuenta_como_venta = 1
GROUP BY dp.id_producto, dp.nombre_presentacion, dp.categoria
ORDER BY unidades_vendidas DESC
LIMIT 10;

-- 5.2 Producto más vendido considerando solo pedidos Entregados
SELECT RANK() OVER (ORDER BY SUM(f.cantidad) DESC) AS posicion,
       dp.id_producto, dp.nombre_presentacion AS producto,
       SUM(f.cantidad) AS unidades_vendidas, SUM(f.total_linea) AS ingresos
FROM fact_ventas f
JOIN dim_producto dp ON dp.sk_producto = f.sk_producto
JOIN dim_estado_pedido e ON e.sk_estado = f.sk_estado
WHERE e.estado = 'Entregado'
GROUP BY dp.id_producto, dp.nombre_presentacion
ORDER BY unidades_vendidas DESC
LIMIT 5;

-- 5.3 Producto con más ingresos (top 5)
SELECT RANK() OVER (ORDER BY SUM(f.total_linea) DESC) AS posicion,
       dp.id_producto, dp.nombre_presentacion AS producto, SUM(f.total_linea) AS ingresos, SUM(f.cantidad) AS unidades
FROM fact_ventas f
JOIN dim_producto dp ON dp.sk_producto = f.sk_producto
JOIN dim_estado_pedido e ON e.sk_estado = f.sk_estado
WHERE e.cuenta_como_venta = 1
GROUP BY dp.id_producto, dp.nombre_presentacion
ORDER BY ingresos DESC
LIMIT 5;

-- 5.4 Ventas, unidades y margen por categoría
SELECT dp.categoria, SUM(f.cantidad) AS unidades, SUM(f.total_linea) AS ingresos,
       SUM(f.margen_linea) AS margen_conocido
FROM fact_ventas f
JOIN dim_producto dp ON dp.sk_producto = f.sk_producto
JOIN dim_estado_pedido e ON e.sk_estado = f.sk_estado
WHERE e.cuenta_como_venta = 1
GROUP BY dp.categoria
ORDER BY ingresos DESC;

-- 5.5 Ventas por país del cliente y año
SELECT dc.pais, t.anio, SUM(f.total_linea) AS ingresos, COUNT(DISTINCT f.id_pedido) AS pedidos
FROM fact_ventas f
JOIN dim_cliente dc ON dc.sk_cliente = f.sk_cliente
JOIN dim_tiempo t ON t.sk_tiempo = f.sk_tiempo_pedido
JOIN dim_estado_pedido e ON e.sk_estado = f.sk_estado
WHERE e.cuenta_como_venta = 1
GROUP BY dc.pais, t.anio
ORDER BY t.anio, ingresos DESC;

-- 5.6 Top 5 clientes por ingresos
SELECT dc.nombre_cliente, dc.pais, SUM(f.total_linea) AS ingresos
FROM fact_ventas f
JOIN dim_cliente dc ON dc.sk_cliente = f.sk_cliente
JOIN dim_estado_pedido e ON e.sk_estado = f.sk_estado
WHERE e.cuenta_como_venta = 1
GROUP BY dc.nombre_cliente, dc.pais
ORDER BY ingresos DESC
LIMIT 5;

-- 5.7 Pagos por forma de pago
SELECT fp.forma_pago, COUNT(*) AS pagos, SUM(f.total) AS total_pagado
FROM fact_pagos f
JOIN dim_forma_pago fp ON fp.sk_forma_pago = f.sk_forma_pago
GROUP BY fp.forma_pago
ORDER BY total_pagado DESC;

-- 5.8 Cumplimiento de entregas (pedidos Entregados con fechas consistentes)
SELECT COUNT(DISTINCT f.id_pedido) AS pedidos_evaluados,
       ROUND(AVG(f.dias_entrega), 1) AS promedio_dias_entrega,
       ROUND(100 * AVG(f.entrega_a_tiempo), 1) AS pct_a_tiempo
FROM fact_ventas f
WHERE f.dias_entrega IS NOT NULL;
