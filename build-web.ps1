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
  (Get-Content web/template.html -Raw).Replace('<!--MAP_PANEL-->',(Get-Content web/map.html -Raw)).Replace('/*MAP_CSS*/',(Get-Content web/map.css -Raw)).Replace('/*MAP_JS*/',(Get-Content web/map.js -Raw)).Replace('/*MOON_ENGINE*/',$engine) | Set-Content MoonTransit.html -Encoding utf8NoBOM
} finally {
  Pop-Location
  $env:MOON_HOME=$oldHome
  $env:Path=$oldPath
}
