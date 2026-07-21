@echo off
cd /d "%~dp0"

:: 管理者権限チェック・昇格
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

:: ファイアウォール許可（初回のみ有効）
netsh advfirewall firewall add rule name="App Port 8080" dir=in action=allow protocol=TCP localport=8080 >nul 2>&1

PowerShell -ExecutionPolicy Bypass -File "%~dp0server_start.ps1"
pause
