# NetMon One-Line Installer - Fixed Version
# Usage: irm https://raw.githubusercontent.com/thaha-2005/netmon/main/install.ps1 | iex

# Always install to Desktop where user has full permissions
$Desktop = [Environment]::GetFolderPath("Desktop")
$InstallDir = Join-Path $Desktop "netmon"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "   NetMon - Network Monitoring Tool     " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "[INFO] Installing to: $InstallDir" -ForegroundColor White

# ── Check Node.js ────────────────────────────────────────────────────────────
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Host "[ERROR] Node.js not found." -ForegroundColor Red
    Write-Host "        Download from: https://nodejs.org" -ForegroundColor Yellow
    Write-Host "        Install it, then run this command again." -ForegroundColor Yellow
    Read-Host "Press Enter to exit"
    exit 1
}
Write-Host "[OK] Node.js found: $(node --version)" -ForegroundColor Green

# ── Check Git ────────────────────────────────────────────────────────────────
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "[ERROR] Git not found." -ForegroundColor Red
    Write-Host "        Download from: https://git-scm.com/download/win" -ForegroundColor Yellow
    Read-Host "Press Enter to exit"
    exit 1
}
Write-Host "[OK] Git found" -ForegroundColor Green

# ── Warn about Nmap ──────────────────────────────────────────────────────────
if (-not (Get-Command nmap -ErrorAction SilentlyContinue)) {
    Write-Host "[WARN] Nmap not found - device scanning will not work." -ForegroundColor Yellow
    Write-Host "       Download: https://nmap.org/download.html" -ForegroundColor Yellow
} else {
    Write-Host "[OK] Nmap found" -ForegroundColor Green
}

# ── Warn about MongoDB ───────────────────────────────────────────────────────
if (-not (Get-Command mongod -ErrorAction SilentlyContinue)) {
    Write-Host "[WARN] MongoDB not found - database will not work." -ForegroundColor Yellow
    Write-Host "       Download: https://www.mongodb.com/try/download/community" -ForegroundColor Yellow
} else {
    Write-Host "[OK] MongoDB found" -ForegroundColor Green
}

Write-Host ""

# ── Remove old install if exists ─────────────────────────────────────────────
if (Test-Path $InstallDir) {
    Write-Host "[INFO] Removing previous installation..." -ForegroundColor Yellow
    Remove-Item -Recurse -Force $InstallDir
}

# ── Clone repo to Desktop ────────────────────────────────────────────────────
Write-Host "[INFO] Cloning NetMon to Desktop..." -ForegroundColor Cyan
Set-Location $Desktop
git clone https://github.com/thaha-2005/netmon.git

if (-not (Test-Path $InstallDir)) {
    Write-Host "[ERROR] Clone failed. Check your internet connection." -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

Write-Host "[OK] Repository cloned" -ForegroundColor Green

# ── Install backend dependencies ─────────────────────────────────────────────
Write-Host ""
Write-Host "[INFO] Installing backend packages..." -ForegroundColor Cyan
Set-Location (Join-Path $InstallDir "backend")
npm install
if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] Backend npm install failed." -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}
Write-Host "[OK] Backend packages installed" -ForegroundColor Green

# ── Install frontend dependencies ─────────────────────────────────────────────
Write-Host ""
Write-Host "[INFO] Installing frontend packages..." -ForegroundColor Cyan
Set-Location (Join-Path $InstallDir "frontend")
npm install
if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] Frontend npm install failed." -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}
Write-Host "[OK] Frontend packages installed" -ForegroundColor Green

# ── Create .env file ──────────────────────────────────────────────────────────
$EnvFile = Join-Path $InstallDir "backend\.env"
if (-not (Test-Path $EnvFile)) {
    $EnvContent = @"
PORT=3001
MONGODB_URI=mongodb://localhost:27017/netmon
MONITOR_INTERVAL_MS=15000
NMAP_PATH=C:\Program Files (x86)\Nmap\nmap.exe
"@
    Set-Content -Path $EnvFile -Value $EnvContent -Encoding utf8
    Write-Host "[OK] Created .env file" -ForegroundColor Green
}

# ── Create start.ps1 launcher ─────────────────────────────────────────────────
$StartScript = Join-Path $InstallDir "start.ps1"
$StartContent = @"
Write-Host 'Starting NetMon...' -ForegroundColor Cyan

# Start backend in new window
Start-Process powershell -ArgumentList "-NoExit -Command `"Set-Location '$InstallDir\backend'; node server.js`""

# Wait for backend to boot
Start-Sleep -Seconds 3

# Start frontend in new window  
Start-Process powershell -ArgumentList "-NoExit -Command `"Set-Location '$InstallDir\frontend'; npm run dev`""

# Wait for frontend to boot
Start-Sleep -Seconds 4

# Open browser
Start-Process 'http://localhost:5173'
Write-Host 'NetMon is running! Browser opening...' -ForegroundColor Green
"@
Set-Content -Path $StartScript -Value $StartContent -Encoding utf8
Write-Host "[OK] Created start.ps1 launcher" -ForegroundColor Green

# ── Done ──────────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "   Installation Complete!               " -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "Installed to: $InstallDir" -ForegroundColor White
Write-Host ""
Write-Host "To launch NetMon anytime, run:" -ForegroundColor Cyan
Write-Host "   cd `"$InstallDir`"" -ForegroundColor White
Write-Host "   .\start.ps1" -ForegroundColor White
Write-Host ""

$launch = Read-Host "Launch NetMon now? (y/n)"
if ($launch -eq 'y') {
    Set-Location $InstallDir
    & $StartScript
}
