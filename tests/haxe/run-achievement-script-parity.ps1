$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
Set-Location $root
haxe -cp tests/haxe -main AchievementScriptParitySpec --interp
