@echo off
setlocal
REM ============================================================
REM Crea el repositorio Git con commits descriptivos y lo sube a GitHub.
REM Uso: doble clic en este archivo (o ejecutarlo desde CMD).
REM Requisitos: Git instalado y un repositorio VACIO creado en GitHub.
REM ============================================================
chcp 65001 >nul
cd /d "%~dp0.."

where git >nul 2>nul || (echo [ERROR] Git no esta instalado. Descarguelo de https://git-scm.com & pause & exit /b 1)
if exist ".git" (echo [ERROR] Esta carpeta ya es un repositorio Git. Si quiere empezar de cero, borre la carpeta oculta .git & pause & exit /b 1)

echo.
echo === 1. Autor de los commits ===
for /f "delims=" %%a in ('git config --global user.name') do set NOMBRE=%%a
for /f "delims=" %%a in ('git config --global user.email') do set CORREO=%%a
if "%NOMBRE%"=="" set /p NOMBRE=Escriba su nombre completo: 
if "%CORREO%"=="" set /p CORREO=Escriba el correo de su cuenta de GitHub: 
echo Los commits quedaran a nombre de: %NOMBRE% ^<%CORREO%^>
git config --global user.name "%NOMBRE%"
git config --global user.email "%CORREO%"

echo.
echo === 2. Archivos pendientes ===
if not exist "02_EA2_staging\informe\*.pdf" echo [AVISO] Falta el informe de la EA2 en 02_EA2_staging\informe
if not exist "01_base_origen\scripts\original_profesor\*" echo [AVISO] Falta el script original del curso en 01_base_origen\scripts\original_profesor
if not exist "04_pruebas_calidad_datos\resultados\capturas\*.png" echo [AVISO] Faltan las capturas de Workbench en 04_pruebas_calidad_datos\resultados\capturas
echo Si falta algo, cierre esta ventana, copie los archivos y vuelva a ejecutar.
pause

echo.
echo === 3. Creando commits ===
git init -q -b main
call :agregar README.md .gitignore
call :confirmar "Inicializa el repositorio con README general y .gitignore"
call :agregar 01_base_origen
call :confirmar "Agrega la base origen Jardineria adaptada a MySQL y su respaldo"
call :agregar 02_EA2_staging\README.md 02_EA2_staging\scripts 02_EA2_staging\backups
call :confirmar "EA2: agrega el script de Staging (carga completa y reporte de calidad) y su respaldo"
call :agregar 02_EA2_staging\informe
call :confirmar "EA2: agrega el informe de la evidencia en PDF"
call :agregar 03_EA3_etl_datamart\README.md 03_EA3_etl_datamart\scripts 03_EA3_etl_datamart\backups
call :confirmar "EA3: agrega el script ETL del data mart (modelo estrella) y su respaldo"
call :agregar 03_EA3_etl_datamart\diagramas
call :confirmar "EA3: agrega el diagrama del modelo estrella (PNG y Mermaid)"
call :agregar 03_EA3_etl_datamart\informe
call :confirmar "EA3: agrega el informe de la evidencia en PDF"
call :agregar 04_pruebas_calidad_datos\sql
call :confirmar "Pruebas de calidad: agrega 101 pruebas SQL para origen, Staging y data mart"
call :agregar 04_pruebas_calidad_datos\automatizacion
call :confirmar "Pruebas de calidad: agrega la ejecucion automatica de las pruebas desde los BK"
call :agregar 04_pruebas_calidad_datos\README.md 04_pruebas_calidad_datos\resultados
call :confirmar "Pruebas de calidad: agrega resultados, capturas y matriz de hallazgos y correcciones"
call :agregar 05_EA4_entrega
call :confirmar "EA4: agrega el documento de entrega con portada y enlace del repositorio"
call :agregar herramientas
call :confirmar "Agrega el script para crear los commits y publicar el repositorio"
echo.
git log --oneline

echo.
echo === 4. Subir a GitHub ===
set URL=https://github.com/yesidgonzalezr-code/jardineria-etl-datamart.git
echo Repositorio de destino: %URL%
echo (Debe estar creado en GitHub, VACIO: sin README, sin .gitignore y sin licencia)
set /p RESP=Escriba S para subir ahora o N para terminar: 
if /i not "%RESP%"=="S" (echo Puede subirlo despues con: git remote add origin %URL% y git push -u origin main & pause & exit /b 0)
git remote add origin %URL%
git push -u origin main
echo.
echo Listo. Revise el repositorio en https://github.com/yesidgonzalezr-code/jardineria-etl-datamart
pause
exit /b 0

:agregar
for %%f in (%*) do if exist "%%~f" git add -- "%%~f"
exit /b 0

:confirmar
REM Sin bloques entre parentesis: los mensajes llevan "(" y ")" y romperian el bloque
git diff --cached --quiet
if errorlevel 1 goto hacer_commit
echo   [OMITIDO] %~1 - no hay archivos
exit /b 0
:hacer_commit
git commit -q -m "%~1"
echo   [OK] %~1
exit /b 0
