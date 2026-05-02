# NetMon One-Line Installer - v3
# irm https://raw.githubusercontent.com/thaha-2005/netmon/main/install.ps1 | iex

$Desktop    = [Environment]::GetFolderPath("Desktop")
$InstallDir = Join-Path $Desktop "netmon"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "   NetMon - Network Monitoring Tool     " -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Checks
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Host "[ERROR] Node.js not found. Install from https://nodejs.org" -ForegroundColor Red
    Read-Host "Press Enter to exit"; exit 1
}
Write-Host "[OK] Node.js $(node --version)" -ForegroundColor Green

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "[ERROR] Git not found. Install from https://git-scm.com/download/win" -ForegroundColor Red
    Read-Host "Press Enter to exit"; exit 1
}
Write-Host "[OK] Git found" -ForegroundColor Green

if (-not (Get-Command nmap -ErrorAction SilentlyContinue)) {
    Write-Host "[WARN] Nmap not found. Get it: https://nmap.org/download.html" -ForegroundColor Yellow
} else { Write-Host "[OK] Nmap found" -ForegroundColor Green }

if (-not (Get-Command mongod -ErrorAction SilentlyContinue)) {
    Write-Host "[WARN] MongoDB not found. Get it: https://www.mongodb.com/try/download/community" -ForegroundColor Yellow
} else { Write-Host "[OK] MongoDB found" -ForegroundColor Green }

# Remove old install
if (Test-Path $InstallDir) {
    Write-Host "[INFO] Removing old installation..." -ForegroundColor Yellow
    Remove-Item -Recurse -Force $InstallDir
}

# Clone
Write-Host ""
Write-Host "[INFO] Cloning to Desktop\netmon ..." -ForegroundColor Cyan
Set-Location $Desktop
git clone https://github.com/thaha-2005/netmon.git

if (-not (Test-Path $InstallDir)) {
    Write-Host "[ERROR] Clone failed." -ForegroundColor Red
    Read-Host "Press Enter to exit"; exit 1
}
Write-Host "[OK] Cloned" -ForegroundColor Green

# Show what was cloned
Write-Host ""
Write-Host "[INFO] Repo contents:" -ForegroundColor White
Get-ChildItem $InstallDir | ForEach-Object { Write-Host "       $_" -ForegroundColor Gray }

# Detect backend and frontend folders
$BackendDir  = $null
$FrontendDir = $null

# Check direct children for server.js or package.json with express
Get-ChildItem $InstallDir -Directory | ForEach-Object {
    $dir = $_.FullName
    $pkg = Join-Path $dir "package.json"
    if (Test-Path $pkg) {
        $content = Get-Content $pkg -Raw
        if ($content -match '"express"') { $BackendDir = $dir }
        if ($content -match '"vite"' -or $content -match '"react"') { $FrontendDir = $dir }
    }
    if (Test-Path (Join-Path $dir "server.js")) { $BackendDir = $dir }
}

# Fallback: check root for server.js
if (-not $BackendDir -and (Test-Path (Join-Path $InstallDir "server.js"))) {
    $BackendDir = $InstallDir
}

Write-Host ""
Write-Host "[INFO] Backend  found : $BackendDir"  -ForegroundColor White
Write-Host "[INFO] Frontend found : $FrontendDir" -ForegroundColor White

if (-not $BackendDir) {
    Write-Host ""
    Write-Host "[ERROR] Cannot find backend. Your GitHub repo may be missing backend\ folder." -ForegroundColor Red
    Write-Host "        Make sure backend\server.js and backend\package.json exist in your repo." -ForegroundColor Yellow
    Read-Host "Press Enter to exit"; exit 1
}

# Install backend
Write-Host ""
Write-Host "[INFO] Installing backend packages..." -ForegroundColor Cyan
Set-Location $BackendDir
npm install
if ($LASTEXITCODE -ne 0) {
    Write-Host "[ERROR] Backend npm install failed." -ForegroundColor Red
    Read-Host "Press Enter to exit"; exit 1
}
Write-Host "[OK] Backend ready" -ForegroundColor Green

# Install frontend
if ($FrontendDir -and (Test-Path $FrontendDir)) {
    Write-Host ""
    Write-Host "[INFO] Installing frontend packages..." -ForegroundColor Cyan
    Set-Location $FrontendDir
    npm install
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[ERROR] Frontend npm install failed." -ForegroundColor Red
        Read-Host "Press Enter to exit"; exit 1
    }
    Write-Host "[OK] Frontend ready" -ForegroundColor Green
}

# Create .env
$EnvPath = Join-Path $BackendDir ".env"
if (-not (Test-Path $EnvPath)) {
    "PORT=3001`nMONGODB_URI=mongodb://localhost:27017/netmon`nMONITOR_INTERVAL_MS=15000`nNMAP_PATH=C:\Program Files (x86)\Nmap\nmap.exe" | Set-Content -Path $EnvPath -Encoding utf8
    Write-Host "[OK] Created .env" -ForegroundColor Green
}

# Create start.ps1 using cmd windows (avoids PowerShell quoting issues)
$StartPath = Join-Path $InstallDir "start.ps1"
"Write-Host 'Starting backend...' -ForegroundColor Cyan" | Set-Content $StartPath -Encoding utf8
"Start-Process cmd -ArgumentList '/k cd /d `"$BackendDir`" && node server.js'" | Add-Content $StartPath -Encoding utf8
"Start-Sleep -Seconds 4" | Add-Content $StartPath -Encoding utf8
if ($FrontendDir) {
    "Write-Host 'Starting frontend...' -ForegroundColor Cyan" | Add-Content $StartPath -Encoding utf8
    "Start-Process cmd -ArgumentList '/k cd /d `"$FrontendDir`" && npm run dev'" | Add-Content $StartPath -Encoding utf8
    "Start-Sleep -Seconds 5" | Add-Content $StartPath -Encoding utf8
}
"Start-Process 'http://localhost:5173'" | Add-Content $StartPath -Encoding utf8
"Write-Host 'NetMon launched! Check the two new windows.' -ForegroundColor Green" | Add-Content $StartPath -Encoding utf8

Write-Host "[OK] Created start.ps1" -ForegroundColor Green

# Done
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "   Installation Complete!               " -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "To start NetMon anytime, open PowerShell and run:" -ForegroundColor Cyan
Write-Host "   cd `"$InstallDir`"" -ForegroundColor White
Write-Host "   .\start.ps1" -ForegroundColor White
Write-Host ""

$go = Read-Host "Launch NetMon now? (y/n)"
if ($go -eq 'y') {
    & $StartPath
}
