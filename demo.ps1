$oldHome = $env:MOON_HOME
$oldPath = $env:Path
Push-Location $PSScriptRoot
try {
  if (Test-Path .tools/moon/bin/moon.exe) {
    $env:MOON_HOME = Join-Path $PSScriptRoot '.tools/moon'
    $env:Path = "$env:MOON_HOME/bin;$oldPath"
  }
  moon run . -- @args
} finally {
  Pop-Location
  $env:MOON_HOME = $oldHome
  $env:Path = $oldPath
}
