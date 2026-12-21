$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$temp = Join-Path ([System.IO.Path]::GetTempPath()) ([System.Guid]::NewGuid().ToString())
try {
  New-Item -ItemType Directory -Path (Join-Path $temp 'play/objects') -Force | Out-Null
  Copy-Item (Join-Path $root 'source/play/objects/PopupLines.hx') (Join-Path $temp 'play/objects')
  & haxe -cp $temp -cp (Join-Path $root 'tests/haxe') -main PopupLinesSpec --interp
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  & haxe -cp $temp -cp (Join-Path $root 'tests/haxe') -main PopupLinesSpec -js (Join-Path $temp 'popup.js')
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  & node (Join-Path $temp 'popup.js')
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
  if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
