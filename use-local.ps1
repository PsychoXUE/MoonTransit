# Generates a local-only input module. This script never downloads data.
$ErrorActionPreference='Stop'
$files = foreach ($name in 'bus.mbt','shenzhen.mbt','transfers.mbt') {
  Get-Content -LiteralPath "$PSScriptRoot/.tools/city/$name" -Raw
}
$files += 'fn init { installed.push({rail:shenzhen,bus:bus_rows,hubs:interchanges,full_snapshot:true}) }'
$files -join "`n" | Set-Content "$PSScriptRoot/city_local.mbt" -Encoding utf8NoBOM
