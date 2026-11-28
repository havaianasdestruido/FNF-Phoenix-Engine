# Port of run-flash-group-draw-order.sh; keep the launchers in sync.
$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path
$work = Join-Path ([IO.Path]::GetTempPath()) ("phoenix-flash-group-draw-" + [Guid]::NewGuid().ToString("N"))
$haxe = if ($env:HAXE) { $env:HAXE } else { "haxe" }

try {
    New-Item -ItemType Directory -Force (Join-Path $work "flixel/group") | Out-Null
    Copy-Item (Join-Path $root "source/source-haxelib-patches/flixel/group/FlxGroup.hx") (Join-Path $work "flixel/group/FlxGroup.hx")
    Copy-Item (Join-Path $root "tests/haxe/stubs/flash-group-draw/*") $work -Recurse -Force

    Push-Location $root
    try {
        & $haxe -cp $work -cp (Join-Path $root "tests/haxe") -main FlashGroupDrawOrderSpec --interp
        if ($LASTEXITCODE -ne 0) { throw "FlashGroupDrawOrderSpec --interp failed ($LASTEXITCODE)" }
        & $haxe -cp $work -cp (Join-Path $root "tests/haxe") -main FlashGroupDrawOrderSpec -swf (Join-Path $work "flash-check.swf")
        if ($LASTEXITCODE -ne 0) { throw "FlashGroupDrawOrderSpec -swf failed ($LASTEXITCODE)" }
    }
    finally {
        Pop-Location
    }
}
finally {
    Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
}
