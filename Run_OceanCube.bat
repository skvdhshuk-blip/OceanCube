@echo off
setlocal enabledelayedexpansion

rem Ocean Cube launcher.
rem   run_ocean_cube.bat          launch the game in its own window
rem   run_ocean_cube.bat test     run the headless logic tests (Phase 1 + Phase 2)
rem   run_ocean_cube.bat reset    delete saved settings, then launch
rem   run_ocean_cube.bat console  launch with a console that shows errors (use if nothing appears)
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

rem The .godot cache is git-ignored; rebuild it on a fresh checkout so the
rem class_name globals exist before the first run.
if not exist "%PROJECT%\.godot\global_script_class_cache.cfg" (
    echo First run: importing project...
    "%GODOT_CON%" --headless --path "%PROJECT%" --import
)

if /i "%~1"=="test" (
    set "FAILED=0"
    "%GODOT_CON%" --headless --path "%PROJECT%" res://tests/desktop/test_phase1.tscn
    if errorlevel 1 set "FAILED=1"
    "%GODOT_CON%" --headless --path "%PROJECT%" res://tests/ocean/test_phase2.tscn
    if errorlevel 1 set "FAILED=1"
    "%GODOT_CON%" --headless --path "%PROJECT%" res://tests/ocean/test_phase3.tscn
    if errorlevel 1 set "FAILED=1"
    "%GODOT_CON%" --headless --path "%PROJECT%" res://tests/ocean/test_phase4.tscn
    if errorlevel 1 set "FAILED=1"
    "%GODOT_CON%" --headless --path "%PROJECT%" res://tests/fish/test_phase5.tscn
    if errorlevel 1 set "FAILED=1"
    "%GODOT_CON%" --headless --path "%PROJECT%" res://tests/game/test_fishing.tscn
    if errorlevel 1 set "FAILED=1"
    echo.
    echo Test result: !FAILED!  (0 = all checks passed in all six suites^)
    pause
    exit /b !FAILED!
)

if /i "%~1"=="reset" (
    del "%APPDATA%\Godot\app_userdata\Ocean Cube\settings.cfg" 2>nul
    echo Saved settings deleted.
)

if /i "%~1"=="console" (
    echo Launching with console. Close the Ocean Cube window or press Ctrl+C to stop.
    "%GODOT_CON%" --path "%PROJECT%"
    echo.
    echo Godot exited with code %ERRORLEVEL%.
    pause
    exit /b %ERRORLEVEL%
)

rem GUI executable + start: no console window stays open behind the cube.
start "Ocean Cube" "%GODOT_GUI%" --path "%PROJECT%"
endlocal
