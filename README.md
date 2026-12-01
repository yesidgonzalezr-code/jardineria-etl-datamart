# Proyecto integrador: ETL y data mart de Jardinería

Repositorio que reúne todas las evidencias de aprendizaje del curso **Base de Datos II**
(Institución Universitaria Digital de Antioquia), desarrolladas a partir de la base de datos
**Jardinería** en MySQL (MySQL Workbench).

- **Autor:** Yesid Mauricio González Rodríguez (trabajo individual)
- **Tutora:** Carolina Márquez Narváez
- **Motor:** MySQL 8 / MySQL Workbench

## Flujo de los datos

```mermaid
flowchart LR
    A[(jardineria<br/>origen)] -->|Script 02<br/>carga completa| B[(staging_jardineria<br/>recibe todo y reporta)]
    B -->|Script 03<br/>limpieza y transformación| C[(datamart_jardineria<br/>modelo estrella)]
    P{{Pruebas de calidad<br/>04_pruebas_calidad_datos}} -.-> A
    P -.-> B
    P -.-> C
```

1. **Origen (`jardineria`)**: base entregada en el curso, adaptada de SQL Server a MySQL.
2. **Staging (EA2)**: recibe todos los registros del origen sin filtrarlos y deja en `stg_reporte_calidad` cada problema encontrado.
3. **Data mart (EA3)**: modelo estrella con 2 tablas de hechos y 6 dimensiones. Aquí se excluyen duplicados y huérfanos y se normalizan los datos.
4. **Pruebas de calidad (EA4)**: 101 pruebas SQL sobre las tres capas.

## Estructura del repositorio

```
jardineria-etl-datamart/
├── README.md                          ← este archivo
├── 01_base_origen/                    Base de datos origen
│   ├── scripts/                       Script de creación en MySQL (y el original de SQL Server)
│   └── backup/                        BK de la base jardineria
├── 02_EA2_staging/                    Evidencia 2: base de datos Staging
│   ├── scripts/                       Creación, carga, reporte de calidad y validación
│   ├── backups/                       BK de staging_jardineria
│   └── informe/                       Informe en PDF (APA)
├── 03_EA3_etl_datamart/               Evidencia 3: transformación y carga al data mart
│   ├── scripts/                       Creación del modelo estrella, ETL, validación y análisis
│   ├── diagramas/                     Modelo estrella (PNG y Mermaid)
│   ├── backups/                       BK de datamart_jardineria
│   └── informe/                       Informe en PDF (APA)
├── 04_pruebas_calidad_datos/          Evidencia 4: pruebas de verificación de calidad
│   ├── sql/                           Pruebas por capa: origen, staging y data mart
│   ├── automatizacion/                Ejecución automática de las pruebas (Python)
│   └── resultados/                    Resultados (Markdown, CSV) y capturas de Workbench
├── 05_EA4_entrega/                    Documento de entrega de la EA4 (portada y enlace)
└── herramientas/                      Script para crear los commits y subir el repositorio
```

Cada carpeta tiene su propio `README.md` con el detalle de los archivos.

## Cómo reproducir todo en MySQL Workbench

Ejecutar los scripts en este orden (File > Open SQL Script y el botón del rayo):

| Paso | Archivo | Resultado |
|---|---|---|
| 1 | `01_base_origen/scripts/01_jardineria_origen_mysql.sql` | Crea `jardineria` |
| 2 | `02_EA2_staging/scripts/02_script_staging_jardineria.sql` | Crea y carga `staging_jardineria` |
| 3 | `03_EA3_etl_datamart/scripts/03_script_datamart_jardineria.sql` | Crea y carga `datamart_jardineria` |
| 4 | `04_pruebas_calidad_datos/sql/01_pruebas_origen.sql` | Diagnóstico del origen |
| 5 | `04_pruebas_calidad_datos/sql/02_pruebas_staging.sql` | Verificación de Staging |
| 6 | `04_pruebas_calidad_datos/sql/03_pruebas_datamart.sql` | Verificación del data mart |

También se pueden restaurar los respaldos de las carpetas `backup/` y `backups/`
(Server > Data Import > Import from Self-Contained File).

## Resumen de las pruebas de calidad

| Capa | Pruebas | Resultado |
|---|---|---|
| Origen | 36 | 18 OK y 18 con hallazgos (problemas reales del origen) |
| Staging | 28 | 28 OK: carga completa, sin cambios en los datos y todos los hallazgos reportados |
| Data mart | 37 | 37 OK: los hallazgos del origen quedaron corregidos y las cifras cuadran |

El detalle está en [04_pruebas_calidad_datos/README.md](04_pruebas_calidad_datos/README.md) y en
[resultados_pruebas.md](04_pruebas_calidad_datos/resultados/resultados_pruebas.md).
