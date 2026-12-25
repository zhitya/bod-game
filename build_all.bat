@echo off
rem Builds the Web and Windows versions into build\web and build\windows.
rem Needs Godot 4.8 export templates: Editor - Manage Export Templates - Download and Install.
setlocal
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe"
if not exist "%GODOT%" set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT%" (
    echo [ERROR] Godot not found at:
    echo %GODOT%
    pause
    exit /b 1
)
if not exist "%APPDATA%\Godot\export_templates\4.8.stable\windows_release_x86_64.exe" (
    echo [ERROR] Export templates for Godot 4.8 are not installed.
    echo Open the project, then: Editor - Manage Export Templates - Download and Install.
    pause
    exit /b 1
)
cd /d "%~dp0"
if not exist build\web mkdir build\web
if not exist build\windows mkdir build\windows
if not exist build\.gdignore type nul > build\.gdignore
"%GODOT%" --headless --path . --import || goto :fail
"%GODOT%" --headless --path . --export-release "Web" build/web/index.html || goto :fail
"%GODOT%" --headless --path . --export-release "Windows Desktop" build/windows/B.O.D.exe || goto :fail
echo.
echo Done: build\web\index.html and build\windows\B.O.D.exe
echo The Web version must be opened through a web server, not by double click.
pause
exit /b 0
:fail
echo [ERROR] Build failed, see the messages above.
pause
exit /b 1
