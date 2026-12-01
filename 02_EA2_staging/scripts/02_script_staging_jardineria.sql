-- ============================================================
-- STAGING de JARDINERIA (versión corregida)
-- Principio: Staging RECIBE TODO lo que hay en el origen y SOLO REPORTA los
-- problemas encontrados. No filtra, no corrige y no tiene llaves foráneas.
-- La limpieza (excluir duplicados y huérfanos, tratar vacíos, normalizar)
-- se hace después, en la transformación hacia el data mart.
-- Motor: MySQL / MariaDB. Requisito: base "jardineria" creada (script 01).
-- ============================================================

DROP DATABASE IF EXISTS staging_jardineria;
CREATE DATABASE staging_jardineria CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE staging_jardineria;
SET NAMES utf8mb4;

-- ------------------------------------------------------------
-- 1. ESTRUCTURA (solo llaves primarias; SIN llaves foráneas)
--    Se trasladan solo las columnas relevantes para el análisis.
-- ------------------------------------------------------------
CREATE TABLE stg_oficina (
  id_oficina   INT NOT NULL,
  descripcion  VARCHAR(10) NOT NULL,
  ciudad       VARCHAR(30) NOT NULL,
  pais         VARCHAR(50) NOT NULL,
  region       VARCHAR(50) NULL,
  fecha_carga  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_oficina)
);

CREATE TABLE stg_empleado (
  id_empleado  INT NOT NULL,
  nombre       VARCHAR(50) NOT NULL,
  apellido1    VARCHAR(50) NOT NULL,
  apellido2    VARCHAR(50) NULL,
  id_oficina   INT NOT NULL,
  id_jefe      INT NULL,
  puesto       VARCHAR(50) NULL,
  fecha_carga  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_empleado)
);

CREATE TABLE stg_categoria_producto (
  id_categoria      INT NOT NULL,
  desc_categoria    VARCHAR(50) NOT NULL,
  descripcion_texto TEXT NULL,
  fecha_carga       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_categoria)
);

CREATE TABLE stg_cliente (
  id_cliente             INT NOT NULL,
  nombre_cliente         VARCHAR(50) NOT NULL,
  ciudad                 VARCHAR(50) NOT NULL,
  region                 VARCHAR(50) NULL,
  pais                   VARCHAR(50) NULL,
  id_empleado_rep_ventas INT NULL,
  limite_credito         DECIMAL(15,2) NULL,
  fecha_carga            DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_cliente)
);

CREATE TABLE stg_producto (
  id_producto       VARCHAR(15) NOT NULL,
  nombre            VARCHAR(70) NOT NULL,
  id_categoria      INT NOT NULL,
  dimensiones       VARCHAR(25) NULL,
  proveedor         VARCHAR(50) NULL,
  cantidad_en_stock SMALLINT NOT NULL,
  precio_venta      DECIMAL(15,2) NOT NULL,
  precio_proveedor  DECIMAL(15,2) NULL,
  fecha_carga       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_producto)
);

CREATE TABLE stg_pedido (
  id_pedido      INT NOT NULL,
  fecha_pedido   DATE NOT NULL,
  fecha_esperada DATE NOT NULL,
  fecha_entrega  DATE NULL,
  estado         VARCHAR(15) NOT NULL,
  id_cliente     INT NOT NULL,
  fecha_carga    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_pedido)
);

CREATE TABLE stg_detalle_pedido (
  id_pedido     INT NOT NULL,
  id_producto   VARCHAR(15) NOT NULL,
  cantidad      INT NOT NULL,
  precio_unidad DECIMAL(15,2) NOT NULL,
  numero_linea  SMALLINT NOT NULL,
  fecha_carga   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_pedido, id_producto)
);

CREATE TABLE stg_pago (
  id_cliente     INT NOT NULL,
  forma_pago     VARCHAR(40) NOT NULL,
  id_transaccion VARCHAR(50) NOT NULL,
  fecha_pago     DATE NOT NULL,
  total          DECIMAL(15,2) NOT NULL,
  fecha_carga    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_cliente, id_transaccion)
);

-- Tabla de REPORTE: solo informa los problemas; los registros siguen en Staging
CREATE TABLE stg_reporte_calidad (
  id_reporte               INT NOT NULL AUTO_INCREMENT,
  tabla                    VARCHAR(30) NOT NULL,
  llave                    VARCHAR(60) NOT NULL,
  tipo_hallazgo            VARCHAR(30) NOT NULL,
  descripcion              VARCHAR(150) NOT NULL,
  accion_en_transformacion VARCHAR(60) NOT NULL,   -- qué se hará DESPUÉS, al pasar al data mart
  fecha_reporte            DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id_reporte)
);

-- ------------------------------------------------------------
-- 2. CARGA COMPLETA (INSERT ... SELECT sin filtros)
-- ------------------------------------------------------------
INSERT INTO stg_oficina (id_oficina, descripcion, ciudad, pais, region)
SELECT ID_oficina, Descripcion, ciudad, pais, region FROM jardineria.oficina;

INSERT INTO stg_empleado (id_empleado, nombre, apellido1, apellido2, id_oficina, id_jefe, puesto)
SELECT ID_empleado, nombre, apellido1, apellido2, ID_oficina, ID_jefe, puesto FROM jardineria.empleado;

INSERT INTO stg_categoria_producto (id_categoria, desc_categoria, descripcion_texto)
SELECT Id_Categoria, Desc_Categoria, descripcion_texto FROM jardineria.Categoria_producto;

INSERT INTO stg_cliente (id_cliente, nombre_cliente, ciudad, region, pais, id_empleado_rep_ventas, limite_credito)
SELECT ID_cliente, nombre_cliente, ciudad, region, pais, ID_empleado_rep_ventas, limite_credito FROM jardineria.cliente;

INSERT INTO stg_producto (id_producto, nombre, id_categoria, dimensiones, proveedor, cantidad_en_stock, precio_venta, precio_proveedor)
SELECT ID_producto, nombre, Categoria, dimensiones, proveedor, cantidad_en_stock, precio_venta, precio_proveedor FROM jardineria.producto;

INSERT INTO stg_pedido (id_pedido, fecha_pedido, fecha_esperada, fecha_entrega, estado, id_cliente)
SELECT ID_pedido, fecha_pedido, fecha_esperada, fecha_entrega, estado, ID_cliente FROM jardineria.pedido;

INSERT INTO stg_detalle_pedido (id_pedido, id_producto, cantidad, precio_unidad, numero_linea)
SELECT ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea FROM jardineria.detalle_pedido;

INSERT INTO stg_pago (id_cliente, forma_pago, id_transaccion, fecha_pago, total)
SELECT ID_cliente, forma_pago, id_transaccion, fecha_pago, total FROM jardineria.pago;

-- ------------------------------------------------------------
-- 3. REPORTE DE CALIDAD (solo informa; no modifica ni elimina datos)
-- ------------------------------------------------------------
INSERT INTO stg_reporte_calidad (tabla, llave, tipo_hallazgo, descripcion, accion_en_transformacion)
SELECT 'cliente', CAST(c.id_cliente AS CHAR), 'Duplicado',
       CONCAT('Mismo nombre y ciudad que el cliente ', (SELECT MIN(c2.id_cliente) FROM stg_cliente c2 WHERE c2.nombre_cliente = c.nombre_cliente AND c2.ciudad = c.ciudad)),
       'Excluir del data mart'
FROM stg_cliente c
WHERE EXISTS (SELECT 1 FROM stg_cliente c2 WHERE c2.nombre_cliente = c.nombre_cliente AND c2.ciudad = c.ciudad AND c2.id_cliente < c.id_cliente);

INSERT INTO stg_reporte_calidad (tabla, llave, tipo_hallazgo, descripcion, accion_en_transformacion)
SELECT 'pedido', CAST(p.id_pedido AS CHAR), 'Huérfano', CONCAT('El cliente ', p.id_cliente, ' no existe'), 'Excluir del data mart'
FROM stg_pedido p
WHERE NOT EXISTS (SELECT 1 FROM stg_cliente c WHERE c.id_cliente = p.id_cliente);

INSERT INTO stg_reporte_calidad (tabla, llave, tipo_hallazgo, descripcion, accion_en_transformacion)
SELECT 'pago', CONCAT(g.id_cliente, '/', g.id_transaccion), 'Huérfano', CONCAT('El cliente ', g.id_cliente, ' no existe'), 'Excluir del data mart'
FROM stg_pago g
WHERE NOT EXISTS (SELECT 1 FROM stg_cliente c WHERE c.id_cliente = g.id_cliente);

INSERT INTO stg_reporte_calidad (tabla, llave, tipo_hallazgo, descripcion, accion_en_transformacion)
SELECT 'detalle_pedido', CONCAT(d.id_pedido, '/', d.id_producto), 'Huérfano',
       CASE WHEN EXISTS (SELECT 1 FROM stg_pedido p WHERE p.id_pedido = d.id_pedido)
            THEN CONCAT('El pedido ', d.id_pedido, ' existe pero su cliente no')
            ELSE CONCAT('El pedido ', d.id_pedido, ' no existe') END,
       'Excluir del data mart'
FROM stg_detalle_pedido d
WHERE NOT EXISTS (SELECT 1 FROM stg_pedido p JOIN stg_cliente c ON c.id_cliente = p.id_cliente WHERE p.id_pedido = d.id_pedido);

INSERT INTO stg_reporte_calidad (tabla, llave, tipo_hallazgo, descripcion, accion_en_transformacion)
SELECT 'pedido', CAST(id_pedido AS CHAR), 'Fecha inconsistente',
       'La fecha de entrega o la fecha esperada es anterior a la fecha del pedido',
       'Conservar con indicador; sin días de entrega'
FROM stg_pedido
WHERE fecha_entrega < fecha_pedido OR fecha_esperada < fecha_pedido;

INSERT INTO stg_reporte_calidad (tabla, llave, tipo_hallazgo, descripcion, accion_en_transformacion)
SELECT 'pedido', CAST(id_pedido AS CHAR), 'Dato faltante', 'Pedido Entregado sin fecha de entrega', 'Conservar; tiempos de entrega en NULL'
FROM stg_pedido
WHERE estado = 'Entregado' AND fecha_entrega IS NULL;

INSERT INTO stg_reporte_calidad (tabla, llave, tipo_hallazgo, descripcion, accion_en_transformacion)
SELECT 'pedido', CAST(id_pedido AS CHAR), 'Dato inconsistente', CONCAT('Pedido ', estado, ' con fecha de entrega'), 'Ignorar la fecha de entrega'
FROM stg_pedido
WHERE estado <> 'Entregado' AND fecha_entrega IS NOT NULL;

INSERT INTO stg_reporte_calidad (tabla, llave, tipo_hallazgo, descripcion, accion_en_transformacion)
SELECT 'producto', id_producto, 'Dato dudoso', 'precio_proveedor = 0', 'Tratar como NULL; sin margen'
FROM stg_producto
WHERE precio_proveedor = 0;

INSERT INTO stg_reporte_calidad (tabla, llave, tipo_hallazgo, descripcion, accion_en_transformacion)
SELECT 'empleado', CAST(id_empleado AS CHAR), 'Dato vacío', 'apellido2 es una cadena vacía', 'Convertir a NULL'
FROM stg_empleado
WHERE apellido2 = '';

-- ------------------------------------------------------------
-- 4. VALIDACIÓN DE LA CARGA A STAGING
-- ------------------------------------------------------------
-- 4.1 Origen = Staging en TODAS las tablas (no se pierde ni se filtra nada)
SELECT 'oficina' AS tabla, (SELECT COUNT(*) FROM jardineria.oficina) AS origen, (SELECT COUNT(*) FROM stg_oficina) AS staging
UNION ALL SELECT 'empleado', (SELECT COUNT(*) FROM jardineria.empleado), (SELECT COUNT(*) FROM stg_empleado)
UNION ALL SELECT 'categoria_producto', (SELECT COUNT(*) FROM jardineria.Categoria_producto), (SELECT COUNT(*) FROM stg_categoria_producto)
UNION ALL SELECT 'cliente', (SELECT COUNT(*) FROM jardineria.cliente), (SELECT COUNT(*) FROM stg_cliente)
UNION ALL SELECT 'producto', (SELECT COUNT(*) FROM jardineria.producto), (SELECT COUNT(*) FROM stg_producto)
UNION ALL SELECT 'pedido', (SELECT COUNT(*) FROM jardineria.pedido), (SELECT COUNT(*) FROM stg_pedido)
UNION ALL SELECT 'detalle_pedido', (SELECT COUNT(*) FROM jardineria.detalle_pedido), (SELECT COUNT(*) FROM stg_detalle_pedido)
UNION ALL SELECT 'pago', (SELECT COUNT(*) FROM jardineria.pago), (SELECT COUNT(*) FROM stg_pago);

-- 4.2 Totales de control (origen = staging)
SELECT 'detalle: cantidad * precio' AS control,
       (SELECT SUM(cantidad * precio_unidad) FROM jardineria.detalle_pedido) AS origen,
       (SELECT SUM(cantidad * precio_unidad) FROM stg_detalle_pedido) AS staging
UNION ALL SELECT 'pago: total', (SELECT SUM(total) FROM jardineria.pago), (SELECT SUM(total) FROM stg_pago)
UNION ALL SELECT 'cliente: limite_credito', (SELECT SUM(limite_credito) FROM jardineria.cliente), (SELECT SUM(limite_credito) FROM stg_cliente)
UNION ALL SELECT 'producto: cantidad_en_stock', (SELECT SUM(cantidad_en_stock) FROM jardineria.producto), (SELECT SUM(cantidad_en_stock) FROM stg_producto);

-- 4.3 Resumen del reporte de calidad (qué se encontró y qué se hará después)
SELECT tabla, tipo_hallazgo, accion_en_transformacion, COUNT(*) AS registros
FROM stg_reporte_calidad
GROUP BY tabla, tipo_hallazgo, accion_en_transformacion
ORDER BY tabla, tipo_hallazgo;
