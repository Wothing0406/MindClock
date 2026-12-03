# Backup PostgreSQL volume cho MindClock (non-destructive)
param(
  [string]$OutDir = "backups"
)

if (!(Test-Path $OutDir)) {
  New-Item -ItemType Directory -Path $OutDir | Out-Null
}
$stamp = Get-Date -Format "yyyyMMdd_HHmmss"
$outFile = Join-Path $OutDir "mindclock_pg_$stamp.sql"
docker exec api-postgres-1 pg_dump -U mindclock mindclock | Out-File -FilePath $outFile -Encoding utf8
if ($LASTEXITCODE -ne 0) {
  Write-Error "pg_dump failed"
  exit $LASTEXITCODE
}
Write-Output "Saved PostgreSQL backup: $outFile"
