$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
Push-Location $root
try {
  haxe --cwd $root -cp tests/haxe -main TextCallbacksSpec --interp
}
finally {
  Pop-Location
}
