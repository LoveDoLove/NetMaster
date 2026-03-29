@REM ==============================================================================
@REM NetMaster Code Signing Script
@REM Requires: signtool.exe (Windows SDK) and a valid code signing certificate
@REM ==============================================================================

@echo off
setlocal enabledelayedexpansion

if "%~1"=="" (
    echo Usage: sign.bat ^<script.ps1^> [certificate_name]
    echo.
    echo Examples:
    echo   sign.bat NetMaster.ps1
    echo   sign.bat NetMaster.ps1 "MY CODE SIGNING CERT"
    echo.
    echo Certificate names can be listed with:
    echo   certmgr.msc
    exit /b 1
)

set SCRIPT=%~1
set CERT=%~2
if "!CERT!"=="" set CERT=LoveDoLove LLC

echo.
echo [*] Code Signing Configuration
echo     Script: !SCRIPT!
echo     Certificate: !CERT!
echo.

@REM Check if signtool.exe is available
where signtool.exe >nul 2>&1
if errorlevel 1 (
    echo [!] ERROR: signtool.exe not found
    echo     Please install the Windows SDK or Standalone signtool
    echo     Download: https://developer.microsoft.com/en-us/windows/downloads/windows-sdk/
    exit /b 1
)

@REM Check if script exists
if not exist "!SCRIPT!" (
    echo [!] ERROR: Script not found: !SCRIPT!
    exit /b 1
)

@REM Sign the script with timestamp (required for long-term validity)
echo [*] Signing !SCRIPT!...
signtool.exe sign ^
    /td sha256 ^
    /tr http://timestamp.digicert.com ^
    /fd sha256 ^
    /n "!CERT!" ^
    "!SCRIPT!"

if errorlevel 1 (
    echo.
    echo [!] ERROR: Signing failed
    echo.
    echo Troubleshooting:
    echo  1. Verify certificate exists: certmgr.msc
    echo  2. Check certificate has private key
    echo  3. Try copying the EXACT cert name from certmgr.msc
    echo.
    exit /b 1
)

echo.
echo [+] SUCCESS: Script signed
echo     Timestamp: http://timestamp.digicert.com
echo.

@REM Verify signature
echo [*] Verifying signature...
signtool.exe verify /pa "!SCRIPT!"

if errorlevel 1 (
    echo.
    echo [!] WARNING: Signature verification failed
    exit /b 1
)

echo [+] Verification successful
echo.
endlocal
