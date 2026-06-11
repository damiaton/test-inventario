@echo off
title Inventario IT - Actualizacion
color 0A
echo.
echo  ============================================
echo   INVENTARIO IT - Actualizacion del sistema
echo  ============================================
echo.

:: Verificar carpeta correcta
if not exist docker-compose.yml (
    echo  ERROR: Este bat debe estar en la carpeta del proyecto.
    echo  Ruta actual: %CD%
    pause
    exit /b 1
)

:: Mostrar version actual
echo  Version actual:
git describe --tags --abbrev=0 2>nul || git log --oneline -1
echo.

:: Hacer backup antes de actualizar
echo  [1/4] Creando backup de seguridad...
for /f "tokens=2 delims==" %%a in ('wmic OS Get localdatetime /value') do set "dt=%%a"
set "fecha=%dt:~0,8%_%dt:~8,4%"
if not exist backups mkdir backups
docker exec inventario_db pg_dump -U inventario_user inventario > "backups\backup_pre_actualizacion_%fecha%.sql" 2>nul
if %errorlevel%==0 (
    echo  Backup guardado: backups\backup_pre_actualizacion_%fecha%.sql
) else (
    echo  AVISO: No se pudo hacer backup automatico
)

:: Mostrar que branch/version estamos
echo.
for /f %%i in ('git branch --show-current') do set "BRANCH=%%i"
echo  Branch actual: %BRANCH%
echo.

:: Git pull
echo  [2/4] Bajando cambios de GitHub...
git pull origin %BRANCH%
if %errorlevel% neq 0 (
    echo.
    echo  ERROR: No se pudo bajar los cambios.
    echo  Tip: Verifica tu conexion a internet.
    pause
    exit /b 1
)

:: Mostrar que cambio
echo.
echo  Cambios descargados:
git log --oneline -3
echo.

:: Rebuild
echo  [3/4] Reconstruyendo contenedores...
docker compose down
docker rmi inventario-docker-backend inventario-docker-frontend 2>nul
docker compose up -d --build
if %errorlevel% neq 0 (
    echo.
    echo  ERROR en el rebuild. Revisando logs...
    docker logs inventario_backend --tail=20
    pause
    exit /b 1
)

:: Verificar
echo.
echo  [4/4] Verificando que el sistema levanto...
timeout /t 8 /nobreak >nul
curl -s http://localhost:3000/api/health >nul 2>&1
if %errorlevel%==0 (
    echo.
    echo  ============================================
    echo   Sistema actualizado y funcionando OK
    echo   Acceder en: http://localhost
    echo  ============================================
) else (
    echo.
    echo  El sistema esta iniciando, espera 30 segundos
    echo  y entra a http://localhost
)

echo.
pause
