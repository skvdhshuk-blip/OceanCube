@echo off
rem Called within the launcher's setlocal. An explicit GODOT_DIR takes priority.
if defined GODOT_DIR (
    call :check "%GODOT_DIR%"
    if not errorlevel 1 exit /b 0
    echo No Godot editor and console pair found in "%GODOT_DIR%".
    exit /b 1
)
for %%D in ("D:\CodeDev\godot\bin" "D:\Code\godot\bin" "D:\Code\godot") do (
    call :check "%%~D"
    if not errorlevel 1 exit /b 0
)
echo Godot not found in D:\CodeDev\godot\bin, D:\Code\godot\bin or D:\Code\godot.
echo Set GODOT_DIR to the folder containing the Godot editor and console executables.
exit /b 1

:check
set "GODOT_GUI=%~1\godot.windows.editor.x86_64.exe"
set "GODOT_CON=%~1\godot.windows.editor.x86_64.console.exe"
if exist "%GODOT_GUI%" if exist "%GODOT_CON%" exit /b 0
set "GODOT_GUI=%~1\Godot_v4.8-stable_win64.exe"
set "GODOT_CON=%~1\Godot_v4.8-stable_win64_console.exe"
if exist "%GODOT_GUI%" if exist "%GODOT_CON%" exit /b 0
exit /b 1
