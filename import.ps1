$ErrorActionPreference = 'Stop'
$url = 'https://jtys.sz.gov.cn/ydmh/jtcx/dtcx_180970/dtxl/content/post_12601090.html'
$page = (Invoke-WebRequest $url).Content -replace '<[^>]+>',"`n"
$lines = foreach ($row in $page.Split("`n")) {
  $s = [Net.WebUtility]::HtmlDecode($row.Trim())
  if ($s -match '^\d+号线') { $name = $s }
  if ($s.StartsWith('沿途站点：')) {
    $stops = $s.Substring(5).TrimEnd('。').Split('—') | ForEach-Object { if ($_ -eq '学城') { '大学城' } elseif ($_ -eq '深圳北') { '深圳北站' } else { $_ } }
    if (!$name -or $stops.Count -lt 2 -or $stops -contains '') { throw $s }
    [PSCustomObject]@{name=$name; stops=$stops}
    $name = $null
  }
}
if ($lines.Count -ne 16) { throw 'Source changed, review manually' }
Push-Location $PSScriptRoot
try {
  New-Item -ItemType Directory -Force .tools | Out-Null
  $lines | ConvertTo-Json -Depth 4 | Set-Content .tools/lines.json -Encoding utf8NoBOM
  Invoke-RestMethod https://www.szmc.net/styles/index/js/metroStationsList.js | Set-Content .tools/list.txt -Encoding utf8NoBOM
  node audit.cjs
  if ($LASTEXITCODE) { throw 'Metro audit failed' }
} finally { Pop-Location }
