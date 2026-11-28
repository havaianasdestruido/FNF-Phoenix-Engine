@echo off
rem Use Git Bash through PowerShell, not WSL. Forward -SkipLibs / -SkipAudio.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0prepare-flash.ps1" %*
exit /b %ERRORLEVEL%
