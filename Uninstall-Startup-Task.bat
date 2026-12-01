@echo off
setlocal

:: Auto-elevate to Administrator if not already elevated
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting Administrator privileges...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

set "TASK_NAME=ALC892_SPDIF_Unlock"

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "if (Get-ScheduledTask -TaskName '%TASK_NAME%' -ErrorAction SilentlyContinue) {" ^
  "  Unregister-ScheduledTask -TaskName '%TASK_NAME%' -Confirm:$false;" ^
  "  Write-Host 'Removed scheduled task: %TASK_NAME%' -ForegroundColor Green;" ^
  "} else {" ^
  "  Write-Host 'Scheduled task %TASK_NAME% was not installed.' -ForegroundColor Yellow;" ^
  "}"

echo.
echo (Optional: run restore_alc892_defaults.reg if you also want to undo the registry override.)
pause
