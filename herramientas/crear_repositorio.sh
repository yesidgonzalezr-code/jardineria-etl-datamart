#!/usr/bin/env bash
# Crea el repositorio Git con commits descriptivos y lo sube a GitHub.
# Uso (Git Bash, Linux o Mac), desde cualquier carpeta:  bash herramientas/crear_repositorio.sh
set -e
cd "$(dirname "$0")/.."
URL="https://github.com/yesidgonzalezr-code/jardineria-etl-datamart.git"

[ -d .git ] && { echo "[ERROR] Esta carpeta ya es un repositorio Git. Borre la carpeta .git para empezar de cero."; exit 1; }

NOMBRE=$(git config --global user.name || true); CORREO=$(git config --global user.email || true)
[ -z "$NOMBRE" ] && read -rp "Escriba su nombre completo: " NOMBRE
[ -z "$CORREO" ] && read -rp "Escriba el correo de su cuenta de GitHub: " CORREO
git config --global user.name "$NOMBRE"; git config --global user.email "$CORREO"
echo "Los commits quedaran a nombre de: $NOMBRE <$CORREO>"

ls 02_EA2_staging/informe/*.pdf >/dev/null 2>&1 || echo "[AVISO] Falta el informe de la EA2 en 02_EA2_staging/informe"
ls 01_base_origen/scripts/original_profesor/* >/dev/null 2>&1 || echo "[AVISO] Falta el script original del curso en 01_base_origen/scripts/original_profesor"
ls 04_pruebas_calidad_datos/resultados/capturas/*.png >/dev/null 2>&1 || echo "[AVISO] Faltan las capturas de Workbench en 04_pruebas_calidad_datos/resultados/capturas"

git init -q -b main
paso() {  # paso "mensaje" ruta1 ruta2 ...
  local msg="$1"; shift
  for r in "$@"; do [ -e "$r" ] && git add -- "$r"; done
  if git diff --cached --quiet; then echo "  [OMITIDO] $msg - no hay archivos"; else git commit -q -m "$msg"; echo "  [OK] $msg"; fi
}
paso "Inicializa el repositorio con README general y .gitignore" README.md .gitignore
paso "Agrega la base origen Jardineria adaptada a MySQL y su respaldo" 01_base_origen
paso "EA2: agrega el script de Staging (carga completa y reporte de calidad) y su respaldo" 02_EA2_staging/README.md 02_EA2_staging/scripts 02_EA2_staging/backups
paso "EA2: agrega el informe de la evidencia en PDF" 02_EA2_staging/informe
paso "EA3: agrega el script ETL del data mart (modelo estrella) y su respaldo" 03_EA3_etl_datamart/README.md 03_EA3_etl_datamart/scripts 03_EA3_etl_datamart/backups
paso "EA3: agrega el diagrama del modelo estrella (PNG y Mermaid)" 03_EA3_etl_datamart/diagramas
paso "EA3: agrega el informe de la evidencia en PDF" 03_EA3_etl_datamart/informe
paso "Pruebas de calidad: agrega 101 pruebas SQL para origen, Staging y data mart" 04_pruebas_calidad_datos/sql
paso "Pruebas de calidad: agrega la ejecucion automatica de las pruebas desde los BK" 04_pruebas_calidad_datos/automatizacion
paso "Pruebas de calidad: agrega resultados, capturas y matriz de hallazgos y correcciones" 04_pruebas_calidad_datos/README.md 04_pruebas_calidad_datos/resultados
paso "EA4: agrega el documento de entrega con portada y enlace del repositorio" 05_EA4_entrega
paso "Agrega el script para crear los commits y publicar el repositorio" herramientas
git log --oneline

read -rp "Subir ahora a $URL (debe existir y estar VACIO)? [s/N] " R
if [ "$R" = "s" ] || [ "$R" = "S" ]; then git remote add origin "$URL"; git push -u origin main; fi
