# Factorio Server Startup Script
# Starts Factorio as a server with RCON enabled

# Configuration
$SavePath = "C:\Users\tsmit\AppData\Roaming\Factorio\saves\AI Test World.zip"
$RconPort = 27015
$RconPassword = "factorio"

# Display startup information
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Factorio Server Startup" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Save File:      " -NoNewline
Write-Host $SavePath -ForegroundColor Yellow
Write-Host "RCON Port:      " -NoNewline
Write-Host $RconPort -ForegroundColor Yellow
Write-Host "RCON Password:  " -NoNewline
Write-Host $RconPassword -ForegroundColor Yellow
Write-Host ""

# Check if save file exists
if (-not (Test-Path $SavePath)) {
    Write-Host "ERROR: Save file not found!" -ForegroundColor Red
    Write-Host "Expected location: $SavePath" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please ensure the save file exists or update the `$SavePath variable in this script." -ForegroundColor Yellow
    Write-Host ""
    Read-Host "Press Enter to exit"
    exit 1
}

# Check if factorio.exe is in PATH
$factorioPath = Get-Command factorio.exe -ErrorAction SilentlyContinue
if (-not $factorioPath) {
    Write-Host "ERROR: Factorio executable not found in PATH!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please ensure Factorio is installed and added to your system PATH," -ForegroundColor Yellow
    Write-Host "or modify this script to use the full path to factorio.exe" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Example: C:\Program Files\Factorio\bin\x64\factorio.exe" -ForegroundColor Gray
    Write-Host ""
    Read-Host "Press Enter to exit"
    exit 1
}

# Start the server
Write-Host "Starting Factorio server..." -ForegroundColor Green
Write-Host ""
Write-Host "The server will be accessible via RCON at localhost:$RconPort" -ForegroundColor Cyan
Write-Host "Press Ctrl+C to stop the server" -ForegroundColor Gray
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Launch Factorio with server flags
& factorio --start-server "$SavePath" `
    --rcon-port $RconPort `
    --rcon-password $RconPassword
