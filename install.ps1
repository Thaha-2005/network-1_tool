Write-Host "`n[NetMon] Starting installation..." -ForegroundColor Cyan

# Check Node.js
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Host "[ERROR] Node.js not found. Install from https://nodejs.org" -ForegroundColor Red
    exit 1
}

# Check Nmap
if (-not (Get-Command nmap -ErrorAction SilentlyContinue)) {
    Write-Host "[WARN] Nmap not found. Download from https://nmap.org/download.html" -ForegroundColor Yellow
}

# Check MongoDB
if (-not (Get-Command mongod -ErrorAction SilentlyContinue)) {
    Write-Host "[WARN] MongoDB not found. Download from https://www.mongodb.com/try/download/community" -ForegroundColor Yellow
}

# Clone repo
Write-Host "[NetMon] Cloning repository..." -ForegroundColor Cyan
git clone https://github.com/thaha-2005/netmon.git
Set-Location netmon

# Install backend
Write-Host "[NetMon] Installing backend..." -ForegroundColor Cyan
Set-Location backend
npm install
Set-Location ..

# Install frontend
Write-Host "[NetMon] Installing frontend..." -ForegroundColor Cyan
Set-Location frontend
npm install
Set-Location ..

# Create .env if missing
if (-not (Test-Path "backend\.env")) {
    @"
PORT=3001
MONGODB_URI=mongodb://localhost:27017/netmon
MONITOR_INTERVAL_MS=15000
NMAP_PATH=C:\Program Files (x86)\Nmap\nmap.exe
"@ | Out-File -FilePath "backend\.env" -Encoding utf8
    Write-Host "[NetMon] Created backend\.env" -ForegroundColor Green
}

# Create launch script
@"
Start-Process powershell -ArgumentList '-NoExit', '-Command', 'Set-Location "$PWD\backend"; node server.js' -Verb RunAs
Start-Sleep -Seconds 2
Start-Process powershell -ArgumentList '-NoExit', '-Command', 'Set-Location "$PWD\frontend"; npm run dev'
Start-Sleep -Seconds 3
Start-Process "http://localhost:5173"
"@ | Out-File -FilePath "start.ps1" -Encoding utf8

Write-Host "`n[NetMon] Installation complete!" -ForegroundColor Green
Write-Host "[NetMon] Run the app anytime with:" -ForegroundColor Cyan
Write-Host "         .\start.ps1`n" -ForegroundColor White

# Ask to launch now
$launch = Read-Host "Launch NetMon now? (y/n)"
if ($launch -eq 'y') {
    .\start.ps1
}