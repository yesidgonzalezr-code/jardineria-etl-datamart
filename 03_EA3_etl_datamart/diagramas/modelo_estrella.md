# Modelo estrella del data mart de Jardinería

Imagen: [modelo_estrella.png](modelo_estrella.png). Abajo, el mismo modelo en Mermaid (GitHub lo dibuja automáticamente).

```mermaid
erDiagram
    dim_tiempo ||--o{ fact_ventas : "fecha pedido / esperada / entrega"
    dim_cliente ||--o{ fact_ventas : sk_cliente
    dim_producto ||--o{ fact_ventas : sk_producto
    dim_empleado ||--o{ fact_ventas : sk_empleado
    dim_estado_pedido ||--o{ fact_ventas : sk_estado
    dim_tiempo ||--o{ fact_pagos : sk_tiempo_pago
    dim_cliente ||--o{ fact_pagos : sk_cliente
    dim_forma_pago ||--o{ fact_pagos : sk_forma_pago

    fact_ventas {
        int id_pedido PK
        int sk_producto PK
        int sk_cliente FK
        int sk_empleado FK
        int sk_estado FK
        int sk_tiempo_pedido FK
        int cantidad
        decimal precio_unidad
        decimal total_linea
        decimal margen_linea
        int dias_entrega
        int entrega_a_tiempo
    }
    fact_pagos {
        int sk_cliente PK
        varchar id_transaccion PK
        int sk_tiempo_pago FK
        int sk_forma_pago FK
        decimal total
    }
    dim_tiempo {
        int sk_tiempo PK "AAAAMMDD"
        date fecha
        int anio
        int trimestre
        int mes
    }
    dim_cliente {
        int sk_cliente PK
        int id_cliente "llave de negocio"
        varchar nombre_cliente
        varchar pais "normalizado"
        varchar rango_credito
    }
    dim_producto {
        int sk_producto PK
        varchar id_producto "llave de negocio"
        varchar nombre_producto
        varchar categoria
        decimal margen_unitario
    }
    dim_empleado {
        int sk_empleado PK
        int id_empleado "llave de negocio"
        varchar nombre_completo
        varchar pais_oficina
    }
    dim_estado_pedido {
        int sk_estado PK
        varchar estado
        int cuenta_como_venta
    }
    dim_forma_pago {
        int sk_forma_pago PK
        varchar forma_pago
    }
```
