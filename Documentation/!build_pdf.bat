@echo off
setlocal
chcp 65001 >nul
cd /d "%~dp0"

where typst >nul 2>&1
if errorlevel 1 (
    echo [BLAD] Nie znaleziono polecenia "typst" w PATH.
    pause
    exit /b 1
)

echo Kompilowanie Main.typ -^> Main.pdf...
typst compile --root . "Main.typ" "Main.pdf"

if errorlevel 1 (
    echo.
    echo [BLAD] Kompilacja nie powiodla sie.
    pause
    exit /b 1
)

echo.
echo [OK] Wygenerowano: "%CD%\Main.pdf"
REM Odkomentuj ponizsza linie, aby automatycznie otwierac PDF po kompilacji:
REM start "" "Main.pdf"
pause
