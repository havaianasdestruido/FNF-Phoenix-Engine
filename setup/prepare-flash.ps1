# Prepare Flash builds on Windows without invoking WSL's bash.exe.
# The shared script runs in Git for Windows' Bash and reports failures here.
param(
    [switch]$SkipLibs,
    [switch]$SkipAudio,
    [switch]$Help
)

$ErrorActionPreference = 'Stop'
$git = Get-Command git.exe -ErrorAction SilentlyContinue
$candidates = @()
if ($env:GIT_BASH) { $candidates += $env:GIT_BASH }
if ($git) {
    $gitRoot = Split-Path -Parent (Split-Path -Parent $git.Source)
    $candidates += (Join-Path $gitRoot 'bin\bash.exe')
}
if ($env:ProgramFiles) { $candidates += (Join-Path $env:ProgramFiles 'Git\bin\bash.exe') }
if ($env:LOCALAPPDATA) { $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\Git\bin\bash.exe') }
$bash = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (-not $bash) {
    Write-Error 'Git Bash not found. Install Git for Windows or set GIT_BASH to its bin\bash.exe path; WSL bash is not used.'
    exit 1
}

$script = (Join-Path $PSScriptRoot 'prepare-flash.sh').Replace('\', '/')
$scriptArgs = @()
if ($SkipLibs) { $scriptArgs += '--skip-libs' }
if ($SkipAudio) { $scriptArgs += '--skip-audio' }
if ($Help) { $scriptArgs += '--help' }
& $bash $script @scriptArgs
exit $LASTEXITCODE
