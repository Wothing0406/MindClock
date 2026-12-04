@echo off
setlocal
cd /d "%~dp0.."
if not exist "game_godot\assets\cafe_v2\maps\cafe-main.png" (
    python scripts\build_godot_cafe.py --prepare-only
)
if exist ".local-sdk\godot\Godot_v4.3-stable_win64.exe" (
    start "" ".local-sdk\godot\Godot_v4.3-stable_win64.exe" -e --path "%~dp0"
) else (
    echo Khong tim thay Godot 4.3 tai .local-sdk\godot\Godot_v4.3-stable_win64.exe
    echo Luu y: Godot-MCP v5 yeu cau Godot 4.1 - 4.8+ (khong chay tren Godot 3.6).
    pause
)
