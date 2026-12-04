param(
    [switch]$WithTunnel,
    [switch]$RebuildGodot
)

$ErrorActionPreference = 'Stop'
$SelfHostDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = Resolve-Path (Join-Path $SelfHostDir '..\..')

Set-Location $RepoRoot

if (-not (Test-Path 'deploy\selfhost\.env')) {
    Copy-Item 'deploy\selfhost\.env.example' 'deploy\selfhost\.env'
    Write-Host '[!] Da tao deploy\selfhost\.env tu mau. Hay mo file nay dien GEMINI_API_KEY va POSTGRES_PASSWORD roi chay lai!' -ForegroundColor Yellow
    exit 1
}

if ($RebuildGodot -or -not (Test-Path 'game_godot\build\web\index.wasm')) {
    if (Test-Path 'scripts\build_godot_cafe.py') {
        Write-Host '[1/3] Dang xuat ban Godot 4.3 WebGL2...' -ForegroundColor Cyan
        python scripts\build_godot_cafe.py
    }
}

Write-Host '[2/3] Khoi dong PostgreSQL + Redis + FastAPI + Godot Web...' -ForegroundColor Cyan
if ($WithTunnel) {
    docker compose -f deploy\selfhost\docker-compose.selfhost.yml --profile tunnel up -d --build
} else {
    docker compose -f deploy\selfhost\docker-compose.selfhost.yml up -d --build
}

$LanIp = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -notmatch 'Loopback|WSL|vEthernet' -and $_.IPAddress -notlike '169.*' } | Select-Object -First 1 -ExpandProperty IPAddress)
Write-Host '[3/3] MindClock Self-Host da san sang!' -ForegroundColor Green
Write-Host "  - Kiem tra Health: http://127.0.0.1:8000/v1/health"
Write-Host "  - Choi Godot 4 tren trinh duyet: http://127.0.0.1:8000/godot-game/"
if ($LanIp) {
    Write-Host "  - Nhap vao App (Menu & Cai dat -> May chu Tu Host): http://${LanIp}:8000" -ForegroundColor Yellow
}
