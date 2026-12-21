$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$temp = Join-Path ([System.IO.Path]::GetTempPath()) ([System.Guid]::NewGuid().ToString())
try {
  New-Item -ItemType Directory -Path (Join-Path $temp 'backend') | Out-Null
  Copy-Item (Join-Path $root 'source/backend/DeathRestartInput.hx') (Join-Path $temp 'backend')
  & haxe -cp $temp -cp (Join-Path $root 'tests/haxe') -main DeathRestartInputSpec --interp
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  & haxe -cp $temp -cp (Join-Path $root 'tests/haxe') -main DeathRestartInputSpec -js (Join-Path $temp 'death-restart.js')
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  & node (Join-Path $temp 'death-restart.js')
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
  if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
