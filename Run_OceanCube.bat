@echo off
setlocal enabledelayedexpansion

rem Ocean Cube launcher.
rem   .\Run_OceanCube.bat          launch the game in its own window
rem   .\Run_OceanCube.bat test     run the headless logic tests (Phase 1 + Phase 2)
rem   .\Run_OceanCube.bat reset    delete saved settings, then launch
rem   .\Run_OceanCube.bat console  launch with a console that shows errors (use if nothing appears)
rem
rem Godot is not on PATH on this machine. Override the location with the
rem GODOT_DIR environment variable if you move or reinstall the engine.

call "%~dp0Find_Godot.bat"
if errorlevel 1 (
    pause
    exit /b 1
)
set "PROJECT=%~dp0."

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
