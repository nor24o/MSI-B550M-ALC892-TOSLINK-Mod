@echo off
setlocal

:: Auto-elevate to Administrator if not already elevated
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting Administrator privileges...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

set "SCRIPT_DIR=%~dp0"
set "PS_SCRIPT=%SCRIPT_DIR%ensure_alc892_spdif.ps1"
set "TASK_NAME=ALC892_SPDIF_Unlock"

echo ============================================================
echo Installing self-healing startup task: %TASK_NAME%
echo Script: %PS_SCRIPT%
echo ============================================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ('-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File \"' + '%PS_SCRIPT%' + '\"');" ^
  "$trigger = New-ScheduledTaskTrigger -AtStartup;" ^
  "$principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest;" ^
  "$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable;" ^
  "Register-ScheduledTask -TaskName '%TASK_NAME%' -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description 'Keeps Realtek ALC892 Node 0x1E Optical S/PDIF unlocked across Windows updates' -Force | Out-Null;" ^
  "Write-Host 'Scheduled task registered successfully.' -ForegroundColor Green;" ^
  "Write-Host 'Running task once right now to verify...';" ^
  "& '%PS_SCRIPT%';" ^
  "Get-Content '%SCRIPT_DIR%last_run.log' -Tail 8"

echo.
echo Done! Digital Audio (S/PDIF) will now automatically self-heal on boot.
pause
