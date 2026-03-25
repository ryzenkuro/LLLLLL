@echo off
:: Kuro Override Launcher (PRODUCTION HARDENED)
:: Run this file as Administrator to start Kuro Override
:: Version: 2.0.0

setlocal EnableDelayedExpansion

:: Check for Administrator privileges
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo.
    echo  ============================================
    echo   ADMINISTRATOR REQUIRED
    echo  ============================================
    echo.
    echo   Please run this file as Administrator!
    echo   Right-click and select "Run as Administrator"
    echo.
    pause
    exit /b 1
)

:: Get the directory where this batch file is located
cd /d "%~dp0"

:: Verify PowerShell is available
where powershell >nul 2>&1
if %errorLevel% neq 0 (
    echo.
    echo  ============================================
    echo   POWERSHELL NOT FOUND
    echo  ============================================
    echo.
    echo   PowerShell is required but not found.
    echo.
    pause
    exit /b 1
)

:: Verify main script exists
if not exist "%~dp0KuroOverride.ps1" (
    echo.
    echo  ============================================
    echo   SCRIPT NOT FOUND
    echo  ============================================
    echo.
    echo   KuroOverride.ps1 not found in:
    echo   %~dp0
    echo.
    pause
    exit /b 1
)

:: Run PowerShell script with Bypass policy
echo Starting Kuro Override...
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0KuroOverride.ps1"
set EXIT_CODE=%errorLevel%

:: Keep window open if there's an error
if %EXIT_CODE% neq 0 (
    echo.
    echo  ============================================
    echo   SCRIPT EXITED WITH ERROR
    echo  ============================================
    echo.
    echo   Exit code: %EXIT_CODE%
    echo.
    pause
)

exit /b %EXIT_CODE%
