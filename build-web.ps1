$ErrorActionPreference='Stop'
$oldHome=$env:MOON_HOME
$oldPath=$env:Path
Push-Location $PSScriptRoot
try {
  if(Test-Path .tools/moon/bin/moon.exe){
    $env:MOON_HOME="$PWD/.tools/moon"
    $env:Path="$env:MOON_HOME/bin;$oldPath"
  }
  moon build --target js --release
  if($LASTEXITCODE){throw 'MoonBit build failed'}
  $engine=Get-Content _build/js/release/build/moontransit.js -Raw
  if($engine -match '</script'){throw 'Unsafe inline script'}
  $licenses = foreach ($f in "LICENSE","NOTICE","CORE-NOTICE") { [Net.WebUtility]::HtmlEncode((Get-Content $f -Raw)) }
  $legal = '<details style="margin:1em 5%"><summary>Apache-2.0 · 开源声明</summary><pre style="white-space:pre-wrap">' + ($licenses -join "`n") + '</pre></details>'
  (Get-Content web/template.html -Raw).Replace("</footer>","</footer>$legal").Replace('<!--MAP_PANEL-->',(Get-Content web/map.html -Raw)).Replace('/*MAP_CSS*/',(Get-Content web/map.css -Raw)).Replace('/*MAP_JS*/',(Get-Content web/map.js -Raw)).Replace('/*MOON_ENGINE*/',$engine) | Set-Content MoonTransit.html -Encoding utf8NoBOM
} finally {
  Pop-Location
  $env:MOON_HOME=$oldHome
  $env:Path=$oldPath
}
