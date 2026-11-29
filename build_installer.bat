@echo off
setlocal enabledelayedexpansion

echo ========================================================
echo   Battery Notification Manager - Windows Installer Build
echo ========================================================
echo.

set "APP_VERSION=%~1"
if "%APP_VERSION%"=="" set "APP_VERSION=1.0.0"

set "PATH=C:\flutter\bin;%PATH%"

echo [1/4] Fetching dependencies and building Windows release (v%APP_VERSION%)...
call flutter pub get
if %ERRORLEVEL% neq 0 (
    echo Error: flutter pub get failed.
    exit /b %ERRORLEVEL%
)

call flutter build windows --release
if %ERRORLEVEL% neq 0 (
    echo Error: flutter build windows --release failed.
    exit /b %ERRORLEVEL%
)

if not exist "build\windows\x64\runner\Release\battery_notification_manager.exe" (
    echo Error: Release executable not found!
    exit /b 1
)

echo.
echo [2/4] Locating Inno Setup Compiler (ISCC.exe)...
set "ISCC_PATH="
where iscc >nul 2>&1
if %ERRORLEVEL% equ 0 (
    for /f "delims=" %%i in ('where iscc') do set "ISCC_PATH=%%i"
)
if "%ISCC_PATH%"=="" if exist "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe" set "ISCC_PATH=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
if "%ISCC_PATH%"=="" if exist "%ProgramFiles%\Inno Setup 6\ISCC.exe" set "ISCC_PATH=%ProgramFiles%\Inno Setup 6\ISCC.exe"
if "%ISCC_PATH%"=="" if exist "%LocalAppData%\Programs\Inno Setup 6\ISCC.exe" set "ISCC_PATH=%LocalAppData%\Programs\Inno Setup 6\ISCC.exe"

if "%ISCC_PATH%"=="" (
    echo Inno Setup 6 not found. Attempting installation via winget...
    winget install --id JRSoftware.InnoSetup -e --accept-source-agreements --accept-package-agreements
    if exist "%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe" set "ISCC_PATH=%ProgramFiles(x86)%\Inno Setup 6\ISCC.exe"
    if exist "%LocalAppData%\Programs\Inno Setup 6\ISCC.exe" set "ISCC_PATH=%LocalAppData%\Programs\Inno Setup 6\ISCC.exe"
)

if "%ISCC_PATH%"=="" (
    echo Error: ISCC.exe could not be found. Please install Inno Setup 6 from https://jrsoftware.org/isdl.php
    exit /b 1
)

echo Found ISCC: "%ISCC_PATH%"

echo.
echo [3/4] Compiling Windows Installer...
if not exist "dist" mkdir dist
"%ISCC_PATH%" /DMyAppVersion=%APP_VERSION% "installer\setup_script.iss"
if %ERRORLEVEL% neq 0 (
    echo Error: Inno Setup compilation failed.
    exit /b %ERRORLEVEL%
)

echo.
echo [4/4] Generating SHA-256 checksum...
set "SETUP_FILE=dist\BatteryNotificationManager-Setup-v%APP_VERSION%.exe"
powershell -NoProfile -Command "$hash = (Get-FileHash -Path '%SETUP_FILE%' -Algorithm SHA256).Hash.ToLower(); Set-Content -Path '%SETUP_FILE%.sha256' -Value ($hash + '  BatteryNotificationManager-Setup-v%APP_VERSION%.exe')"

echo.
echo ========================================================
echo   Build Complete!
echo   Installer: %SETUP_FILE%
echo   Checksum:  %SETUP_FILE%.sha256
echo ========================================================
endlocal
