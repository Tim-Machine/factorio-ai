# Initialize Factorio Docker Save File
# Creates the initial save file in the Docker container

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Factorio Docker Save Initialization" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Check if container is running
$containerRunning = docker ps --filter "name=factorio-server" --format "{{.Names}}" 2>$null

if (-not $containerRunning) {
    Write-Host "Factorio container is not running. Starting it now..." -ForegroundColor Yellow
    Write-Host ""
    docker-compose up -d factorio

    if ($LASTEXITCODE -ne 0) {
        Write-Host ""
        Write-Host "ERROR: Failed to start Factorio container" -ForegroundColor Red
        Write-Host ""
        Read-Host "Press Enter to exit"
        exit 1
    }

    Write-Host ""
    Write-Host "Waiting for container to be ready..." -ForegroundColor Yellow
    Start-Sleep -Seconds 5
}

Write-Host "Container is running ✓" -ForegroundColor Green
Write-Host ""

# Ask user which option they want
Write-Host "Choose save file setup method:" -ForegroundColor Cyan
Write-Host ""
Write-Host "  1. Create new save file (fresh start)" -ForegroundColor Yellow
Write-Host "  2. Copy existing save from Windows installation" -ForegroundColor Yellow
Write-Host ""
$choice = Read-Host "Enter choice (1 or 2)"

if ($choice -eq "1") {
    # Create new save
    Write-Host ""
    Write-Host "Creating new save file 'ai-test-world.zip'..." -ForegroundColor Green
    Write-Host "Using settings:" -ForegroundColor Cyan
    Write-Host "  - No enemies (peaceful mode)" -ForegroundColor Yellow
    Write-Host "  - Rich resources (3x richness, 2x size)" -ForegroundColor Yellow
    Write-Host "  - Large starting area" -ForegroundColor Yellow
    Write-Host ""

    docker-compose exec -T factorio /bin/bash -c "factorio --create ./saves/ai-test-world.zip --map-gen-settings /factorio/config/map-gen-settings.json --map-settings /factorio/config/map-settings.json"

    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "✓ Save file created successfully!" -ForegroundColor Green
    } else {
        Write-Host ""
        Write-Host "ERROR: Failed to create save file" -ForegroundColor Red
        Write-Host ""
        Read-Host "Press Enter to exit"
        exit 1
    }

} elseif ($choice -eq "2") {
    # Copy existing save
    $defaultPath = "$env:APPDATA\Factorio\saves\AI Test World.zip"

    Write-Host ""
    Write-Host "Default save location: $defaultPath" -ForegroundColor Gray
    Write-Host ""
    $savePath = Read-Host "Enter path to save file (or press Enter for default)"

    if (-not $savePath) {
        $savePath = $defaultPath
    }

    if (-not (Test-Path $savePath)) {
        Write-Host ""
        Write-Host "ERROR: Save file not found at: $savePath" -ForegroundColor Red
        Write-Host ""
        Read-Host "Press Enter to exit"
        exit 1
    }

    Write-Host ""
    Write-Host "Copying save file to container..." -ForegroundColor Green
    Write-Host ""

    docker cp "$savePath" factorio-server:/factorio/saves/ai-test-world.zip

    if ($LASTEXITCODE -eq 0) {
        Write-Host ""
        Write-Host "✓ Save file copied successfully!" -ForegroundColor Green
    } else {
        Write-Host ""
        Write-Host "ERROR: Failed to copy save file" -ForegroundColor Red
        Write-Host ""
        Read-Host "Press Enter to exit"
        exit 1
    }

} else {
    Write-Host ""
    Write-Host "Invalid choice. Exiting." -ForegroundColor Red
    Write-Host ""
    Read-Host "Press Enter to exit"
    exit 1
}

# Restart container to load the save
Write-Host ""
Write-Host "Restarting container to load save file..." -ForegroundColor Green
docker-compose restart factorio

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Green
    Write-Host "  Setup Complete!" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "The Factorio server is now running with your save file." -ForegroundColor Green
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Cyan
    Write-Host "  1. Connect Factorio client to: " -NoNewline
    Write-Host "localhost:34197" -ForegroundColor Yellow
    Write-Host "  2. Start the agent: " -NoNewline
    Write-Host "cd agent_server && cargo run" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "View logs: " -NoNewline
    Write-Host "docker-compose logs -f factorio" -ForegroundColor Gray
    Write-Host ""
} else {
    Write-Host ""
    Write-Host "ERROR: Failed to restart container" -ForegroundColor Red
    Write-Host ""
}

Read-Host "Press Enter to exit"
