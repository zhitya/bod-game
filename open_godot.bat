@echo off
setlocal
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64.exe"
set "PROJ_DIR=%~dp0"
if "%PROJ_DIR:~-1%"=="\" set "PROJ_DIR=%PROJ_DIR:~0,-1%"

if not exist "%GODOT%" (
    echo [ERROR] Godot not found at:
    echo %GODOT%
    pause
    exit /b 1
)

start "" "%GODOT%" --editor --path "%PROJ_DIR%"
