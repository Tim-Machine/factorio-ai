@echo off
REM Factorio Server Startup Script
REM Starts Factorio as a server with RCON enabled

setlocal

REM Configuration
set SAVE_PATH=C:\Users\tsmit\AppData\Roaming\Factorio\saves\AI Test World.zip
set RCON_PORT=27015
set RCON_PASSWORD=factorio

REM Display startup information
echo.
echo ========================================
echo   Factorio Server Startup
echo ========================================
echo.
echo Save File:      %SAVE_PATH%
echo RCON Port:      %RCON_PORT%
echo RCON Password:  %RCON_PASSWORD%
echo.

REM Check if save file exists
if not exist "%SAVE_PATH%" (
    echo ERROR: Save file not found!
    echo Expected location: %SAVE_PATH%
    echo.
    echo Please ensure the save file exists or update the SAVE_PATH variable in this script.
    echo.
    pause
    exit /b 1
)

REM Check if factorio.exe is accessible
where factorio >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Factorio executable not found in PATH!
    echo.
    echo Please ensure Factorio is installed and added to your system PATH,
    echo or modify this script to use the full path to factorio.exe
    echo.
    echo Example: "C:\Program Files\Factorio\bin\x64\factorio.exe"
    echo.
    pause
    exit /b 1
)

REM Start the server
echo Starting Factorio server...
echo.
echo The server will be accessible via RCON at localhost:%RCON_PORT%
echo Press Ctrl+C to stop the server
echo.
echo ========================================
echo.

REM Launch Factorio with server flags
factorio --start-server "%SAVE_PATH%" --rcon-port %RCON_PORT% --rcon-password %RCON_PASSWORD%
