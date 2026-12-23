@echo off
cd /d "%~dp0"
if exist "LINK\LINK-0.7.exe" (
    start "" "%~dp0LINK\LINK-0.7.exe"
    exit /b
)
if exist "LINK\LINK.exe" (
    start "" "%~dp0LINK\LINK.exe"
    exit /b
)
start "" "D:\steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe" --path "%~dp0app"

