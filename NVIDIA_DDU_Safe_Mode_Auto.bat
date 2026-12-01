@echo off
setlocal EnableExtensions
title NVIDIA Driver Clean Install - Safe Mode

REM ============================================================
REM GLOBAL CONFIGURATION - EDIT THESE VALUES IF PATHS CHANGE
REM ============================================================
set "DDU_EXE=C:\Program Files\Display Driver Uninstaller\Display Driver Uninstaller.exe"
set "DDU_UPDATE_URL=https://www.wagnardsoft.com/software"
set "NVIDIA_APP_URL=https://www.nvidia.com/en-us/software/nvidia-app/"
set "SAFE_MODE_TYPE=minimal"
set "INITIAL_RESTART_SECONDS=15"
set "FINAL_RESTART_SECONDS=10"
set "UPDATE_POLL_SECONDS=15"
REM ============================================================

set "TASKNAME=DDU_AutoSafeMode"
set "STATE=%ProgramData%\DDU_AutoSafeMode"
set "PATH_CONFIG=%ProgramData%\DDU_AutoSafeMode_DDUPath.txt"
set "RUNONCE=HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce"

if /i "%~1"=="/safe" goto SAFE_MODE_PHASE

REM ---- NORMAL WINDOWS: validate and resolve DDU location ----
net session >nul 2>&1
if not "%errorlevel%"=="0" (
    echo.
    echo ERROR: Right-click this file and select "Run as administrator".
    pause
    exit /b 1
)

call :RESOLVE_DDU_PATH
if errorlevel 1 exit /b 1

if exist "%STATE%\started.txt" (
    echo A previous DDU workflow appears to be in progress.
    echo If Windows is already in normal mode, remove:
    echo "%STATE%"
    pause
    exit /b 1
)

call :CHECK_DDU_UPDATE

if /i "%UPDATE_STATUS%"=="UPDATE" (
    echo.
    echo DDU update available.
    echo Installed: %LOCAL_VERSION%
    echo Latest:    %LATEST_VERSION%
    echo.
    echo Opening the official DDU download page.
    echo Install or extract the updated DDU into the configured DDU folder.
    start "" "%DDU_UPDATE_URL%"
    call :WAIT_FOR_DDU_UPDATE
    if errorlevel 1 (
        echo Update wait cancelled. No reboot changes have been made.
        pause
        exit /b 1
    )
) else if /i "%UPDATE_STATUS%"=="CURRENT" (
    echo.
    echo DDU is up to date: %LOCAL_VERSION%
) else (
    echo.
    echo WARNING: Could not verify the installed and latest DDU versions.
    echo The official update page will be opened so you can check manually.
    start "" "%DDU_UPDATE_URL%"
    choice /c YN /n /m "Continue with the currently detected DDU? [Y/N] "
    if errorlevel 2 exit /b 1
)

REM Re-resolve and verify the executable before changing boot settings.
call :RESOLVE_DDU_PATH
if errorlevel 1 exit /b 1

call :CHECK_DDU_UPDATE
if /i "%UPDATE_STATUS%"=="UPDATE" (
    echo.
    echo DDU is still older than the latest published version.
    call :WAIT_FOR_DDU_UPDATE
    if errorlevel 1 exit /b 1
)

mkdir "%STATE%" 2>nul
> "%STATE%\started.txt" echo DDU workflow started.

REM RunOnce entry prefixed with * is allowed to run in Safe Mode.
reg add "%RUNONCE%" /v "*%TASKNAME%" /t REG_SZ /d "cmd.exe /c ""%~f0"" /safe" /f >nul
if errorlevel 1 (
    echo ERROR: Could not register the Safe Mode startup command.
    rmdir /s /q "%STATE%"
    pause
    exit /b 1
)

bcdedit /set {current} safeboot %SAFE_MODE_TYPE%
if errorlevel 1 (
    echo ERROR: Could not configure Safe Mode boot.
    reg delete "%RUNONCE%" /v "*%TASKNAME%" /f >nul 2>&1
    rmdir /s /q "%STATE%"
    pause
    exit /b 1
)

echo.
echo DDU verified at:
echo "%DDU_EXE%"
echo Restarting into Safe Mode in %INITIAL_RESTART_SECONDS% seconds.
echo Save your work before the restart.
shutdown /r /t %INITIAL_RESTART_SECONDS%
exit /b 0


:RESOLVE_DDU_PATH
REM Use the last path explicitly selected by the user, if one was saved.
if exist "%PATH_CONFIG%" (
    set /p "SAVED_DDU_EXE="<"%PATH_CONFIG%"
    if defined SAVED_DDU_EXE set "DDU_EXE=%SAVED_DDU_EXE%"
)

REM First verify the configured/saved path.
if exist "%DDU_EXE%" exit /b 0

echo.
echo DDU was not found at the configured location:
echo "%DDU_EXE%"
echo.
echo Checking common installation/extraction locations...

set "FOUND_DDU="
for %%D in ("%ProgramFiles%" "%ProgramFiles(x86)%" "%SystemDrive%\DDU" "%USERPROFILE%\Downloads" "%USERPROFILE%\Desktop") do (
    if exist "%%~D" (
        for /f "delims=" %%F in ('where /r "%%~D" "Display Driver Uninstaller.exe" 2^>nul') do (
            set "FOUND_DDU=%%F"
            goto DDU_SEARCH_DONE
        )
    )
)

:DDU_SEARCH_DONE
if defined FOUND_DDU (
    set "DDU_EXE=%FOUND_DDU%"
    echo Found DDU here:
    echo "%DDU_EXE%"
    > "%PATH_CONFIG%" echo %DDU_EXE%
    exit /b 0
)

echo.
echo DDU was not found automatically.
echo Enter the full path to "Display Driver Uninstaller.exe"
echo OR enter the folder containing that executable.
echo Example:
echo C:\Program Files\Display Driver Uninstaller
echo.
:ASK_DDU_PATH
set "USER_DDU_PATH="
set /p "USER_DDU_PATH=DDU path (or type Q to quit): "
if /i "%USER_DDU_PATH%"=="Q" exit /b 1
if not defined USER_DDU_PATH goto ASK_DDU_PATH

REM Remove surrounding quotes if the path was pasted with quotes.
for %%P in ("%USER_DDU_PATH%") do set "USER_DDU_PATH=%%~P"

if /i "%USER_DDU_PATH:~-4%"==".exe" (
    set "DDU_EXE=%USER_DDU_PATH%"
) else (
    set "DDU_EXE=%USER_DDU_PATH%\Display Driver Uninstaller.exe"
)

if not exist "%DDU_EXE%" (
    echo.
    echo Could not find:
    echo "%DDU_EXE%"
    echo Please check the path and try again.
    goto ASK_DDU_PATH
)

> "%PATH_CONFIG%" echo %DDU_EXE%
echo.
echo DDU path verified and saved for future runs:
echo "%DDU_EXE%"
exit /b 0


:CHECK_DDU_UPDATE
set "LOCAL_VERSION="
set "LATEST_VERSION="
set "UPDATE_STATUS=CHECK_FAILED"

for /f "tokens=1-3 delims=|" %%A in ('powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { $html=(Invoke-WebRequest -Uri $env:DDU_UPDATE_URL -UseBasicParsing -TimeoutSec 20).Content; $m=[regex]::Match($html,'Download\s+Display\s+Driver\s+Uninstaller\s+\(DDU\)\s*([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)','IgnoreCase'); if(-not $m.Success){ $m=[regex]::Match($html,'Display Driver Uninstaller[^0-9]{0,80}([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)','IgnoreCase') }; if(-not $m.Success){ throw 'Latest version not found on official page' }; $latest=$m.Groups[1].Value; $f=[Diagnostics.FileVersionInfo]::GetVersionInfo($env:DDU_EXE); $local=$f.ProductVersion; if([string]::IsNullOrWhiteSpace($local)){ $local=$f.FileVersion }; if($local -match '([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)'){ $local=$Matches[1] } else { $local='' }; if($local){ $status=if([version]$local -lt [version]$latest){'UPDATE'}else{'CURRENT'} } else { $status='UNKNOWN' }; Write-Output ($latest+'|'+$local+'|'+$status) } catch { Write-Output '||CHECK_FAILED' }" 2^>nul') do (
    set "LATEST_VERSION=%%A"
    set "LOCAL_VERSION=%%B"
    set "UPDATE_STATUS=%%C"
)
exit /b 0


:WAIT_FOR_DDU_UPDATE
echo.
echo Waiting for DDU to be updated...
echo The script checks every %UPDATE_POLL_SECONDS% seconds.
echo Press C at any check to cancel safely.
:UPDATE_WAIT_LOOP
choice /c WC /n /t %UPDATE_POLL_SECONDS% /d W /m "Waiting... [C]ancel "
if errorlevel 2 exit /b 1

REM DDU may have been updated in a different folder; resolve again each cycle.
if not exist "%DDU_EXE%" (
    echo The configured DDU executable is missing.
    call :RESOLVE_DDU_PATH
    if errorlevel 1 exit /b 1
)

call :CHECK_DDU_UPDATE
if /i "%UPDATE_STATUS%"=="CURRENT" (
    echo.
    echo Update detected. DDU is now current: %LOCAL_VERSION%
    exit /b 0
)
if /i "%UPDATE_STATUS%"=="UPDATE" (
    echo DDU still needs updating. Installed: %LOCAL_VERSION%  Latest: %LATEST_VERSION%
) else (
    echo Could not verify the version yet. Will retry.
)
goto UPDATE_WAIT_LOOP


:SAFE_MODE_PHASE
REM ---- SAFE MODE: launch the verified DDU executable ----
REM Reload the user-selected DDU path; environment variables do not survive reboot.
if exist "%PATH_CONFIG%" (
    set "SAVED_DDU_EXE="
    set /p "SAVED_DDU_EXE="<"%PATH_CONFIG%"
    if defined SAVED_DDU_EXE set "DDU_EXE=%SAVED_DDU_EXE%"
)

if not exist "%DDU_EXE%" (
    echo ERROR: DDU is not present at the saved path:
    echo "%DDU_EXE%"
    echo Safe Mode is still enabled. Do not restart until normal boot is restored.
    pause
    exit /b 1
)

echo.
echo Launching DDU from:
echo "%DDU_EXE%"
echo.
echo In DDU, select "Clean and do NOT restart".
echo When cleaning finishes, close DDU. This script will restore normal boot.
echo.
start "" /wait "%DDU_EXE%"

echo.
echo DDU has closed. Restoring normal Windows startup...
bcdedit /deletevalue {current} safeboot
if errorlevel 1 (
    echo.
    echo ERROR: Could not remove the Safe Mode boot setting.
    echo From an Administrator Command Prompt, run:
    echo bcdedit /deletevalue {current} safeboot
    pause
    exit /b 1
)

REM Open NVIDIA's official App page once normal Windows starts.
reg add "%RUNONCE%" /v "Open_NVIDIA_App_Download" /t REG_SZ /d "cmd.exe /c start """" ""%NVIDIA_APP_URL%""" /f >nul

rmdir /s /q "%STATE%" >nul 2>&1

echo.
echo Normal boot restored. Restarting in %FINAL_RESTART_SECONDS% seconds...
shutdown /r /t %FINAL_RESTART_SECONDS%
exit /b 0
