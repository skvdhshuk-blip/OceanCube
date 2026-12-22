@echo off
setlocal

rem Ocean Cube editor launcher.
rem   Open_Editor.bat             open the project in the Godot editor
rem   Open_Editor.bat console     same, but keep a console open that shows editor/script errors
rem
rem Godot is not on PATH on this machine. Override the location with the
rem GODOT_DIR environment variable if you move or reinstall the engine.

if not defined GODOT_DIR set "GODOT_DIR=D:\CodeDev\godot\bin"
set "GODOT_GUI=%GODOT_DIR%\godot.windows.editor.x86_64.exe"
set "GODOT_CON=%GODOT_DIR%\godot.windows.editor.x86_64.console.exe"
set "PROJECT=%~dp0."

if not exist "%GODOT_CON%" (
    echo Godot not found at "%GODOT_CON%".
    echo Set GODOT_DIR to the folder that contains the Godot executables.
    pause
    exit /b 1
)

rem The .godot cache is git-ignored. On a fresh checkout, import first so the
rem class_name globals and new assets (e.g. .glb files) exist when the editor opens.
if not exist "%PROJECT%\.godot\global_script_class_cache.cfg" (
    echo First run: importing project...
    "%GODOT_CON%" --headless --path "%PROJECT%" --import
)

if /i "%~1"=="console" (
    echo Launching the editor with console. Close the editor or press Ctrl+C to stop.
    "%GODOT_CON%" --editor --path "%PROJECT%"
    echo.
    echo Godot exited with code %ERRORLEVEL%.
    pause
    exit /b %ERRORLEVEL%
)

rem GUI executable + start: no console window stays open behind the editor.
start "Ocean Cube Editor" "%GODOT_GUI%" --editor --path "%PROJECT%"
endlocal
