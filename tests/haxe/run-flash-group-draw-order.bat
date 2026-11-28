@echo off
setlocal
set "ROOT=%~dp0..\.."
set "WORK=%TEMP%\phoenix-flash-group-draw-%RANDOM%-%RANDOM%"

mkdir "%WORK%\flixel\group" >nul 2>nul || goto fail
copy /y "%ROOT%\source\source-haxelib-patches\flixel\group\FlxGroup.hx" "%WORK%\flixel\group\" >nul || goto fail
xcopy /e /i /y "%ROOT%\tests\haxe\stubs\flash-group-draw" "%WORK%" >nul || goto fail

pushd "%ROOT%" >nul
if defined HAXE (
  "%HAXE%" -cp "%WORK%" -cp "%ROOT%\tests\haxe" -main FlashGroupDrawOrderSpec --interp
  if errorlevel 1 goto fail_popd
  "%HAXE%" -cp "%WORK%" -cp "%ROOT%\tests\haxe" -main FlashGroupDrawOrderSpec -swf "%WORK%\flash-check.swf"
  if errorlevel 1 goto fail_popd
) else (
  haxe -cp "%WORK%" -cp "%ROOT%\tests\haxe" -main FlashGroupDrawOrderSpec --interp
  if errorlevel 1 goto fail_popd
  haxe -cp "%WORK%" -cp "%ROOT%\tests\haxe" -main FlashGroupDrawOrderSpec -swf "%WORK%\flash-check.swf"
  if errorlevel 1 goto fail_popd
)
popd >nul
rmdir /s /q "%WORK%" >nul 2>nul
exit /b 0

:fail_popd
popd >nul
:fail
rmdir /s /q "%WORK%" >nul 2>nul
exit /b 1
