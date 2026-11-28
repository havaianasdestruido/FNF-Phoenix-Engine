# Port of unix.sh - keep in sync with unix.sh / unix.bat.
# SETUP FOR MAC AND LINUX SYSTEMS (PowerShell 7+ on those platforms works too).
# REMINDER THAT YOU NEED HAXE INSTALLED PRIOR TO USING THIS
# https://haxe.org/download
Write-Host "Installing dependencies..."
Write-Host "This might take a few moments depending on your internet speed."
if ($env:SKIP_SYSTEM_DEPENDENCIES -ne "1") {
    if (-not (Get-Command apt-get -ErrorAction SilentlyContinue)) {
        Write-Host "Skipping system dependencies: install the required development packages with your platform's package manager."
    } else {
        sudo apt update
        sudo apt install libgtk-3-dev libgl-dev libx11-dev libxi-dev libxpm-dev libxrandr-dev libncurses-dev
    }
}
haxelib git lime https://github.com/JS-Engine-things/lime-8.1.2 45816ca456764761cbea8d3cc57701a592f892f1 --quiet
haxelib git openfl https://github.com/JS-Engine-things/openfl f2158f144bd77c950fb965939ea9bece48e45962 --quiet
haxelib git flixel https://github.com/JS-Engine-things/flixel-JS-Engine baa47998542eab29f4a9cc02a0283d6120d6b1ef --quiet
haxelib install flixel-addons 3.2.3 --quiet
haxelib install flixel-tools 1.5.1 --quiet
haxelib install flixel-ui 2.6.0 --quiet
haxelib git hscript https://github.com/CodenameCrew/hscript-improved 48ec0f4b013a4e5e18d6ce1456be7b3c3f12a1fa --quiet
haxelib install hxcpp-debug-server --quiet
haxelib install hxgamemode --quiet
haxelib git tjson https://github.com/moxie-coder/tjson 7e2b6540bee6c3d94cd3b957453ffb1e3e438c59 --quiet
haxelib git hxcpp https://github.com/FunkinCrew/hxcpp d5bda40ac13f2823fe1bdcb5476e0eb027f1e7e9 --quiet
haxelib git flxanimate https://github.com/Dot-Stuff/flxanimate 768740a56b26aa0c072720e0d1236b94afe68e3e --quiet
haxelib install hython 0.0.352-beta --quiet
haxelib git hxluajit https://github.com/ShadowEngineTeam/hxluajit a4b2a0a14a371dc404f3062854b8d0d6b404a0ed --quiet
haxelib git funkin.vis https://github.com/JS-Engine-things/funkVis-FrequencyFixed badf0368f0035d0d7bab6529fcbc1ca22e47d31a --quiet
haxelib git grig.audio https://github.com/JS-Engine-things/grig.audio eb5cad389e6110af6767457a62b9a80af2507826 --quiet
haxelib git hxdiscord_rpc https://github.com/MAJigsaw77/hxdiscord_rpc 2ca5930e9647c5de8c220f98427b5c50ddd244dd --quiet --skip-dependencies
haxelib git hxvlc https://github.com/JS-Engine-things/hxvlc 2bb1cb4d1e9277f2a64b7bcebf3622f05eddfaa2 --quiet --skip-dependencies
haxelib git hxnativefiledialog https://github.com/MAJigsaw77/hxnativefiledialog 7f2353172bd3d0e3b8324ad5de4eeb9bc9c44af9 --quiet --skip-dependencies
# Install declared transitive dependencies too; haxelib path rejects an incomplete docopt-ng install.
haxelib install docopt-ng 0.9.1 --quiet
haxelib install hxp
haxelib git hxcpp https://github.com/FunkinCrew/hxcpp d5bda40ac13f2823fe1bdcb5476e0eb027f1e7e9 --quiet
haxelib set hxcpp git
# The pinned FunkinCrew hxcpp checkout is a source version; build its tools
# only after the final install so they match the active Git revision.
$hxcppPath = (& haxelib path hxcpp 2>$null | Select-Object -First 1)
if ($hxcppPath -and (Test-Path (Join-Path $hxcppPath "tools"))) {
    Push-Location (Join-Path $hxcppPath "tools/run");  haxe compile.hxml; Pop-Location
    Push-Location (Join-Path $hxcppPath "tools/hxcpp"); haxe compile.hxml; Pop-Location
}
Write-Host "Finished!"
