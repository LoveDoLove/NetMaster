param (
    [switch]$Run,
    [string]$Arguments,
    [switch]$Sign,
    [string]$Certificate = "LoveDoLove LLC"
)

# ==============================================================================
# NetMaster Compile Script
# Bundles modular PowerShell files into a single distributable script
# ==============================================================================

if ((Get-Item ".\NetMaster.ps1" -ErrorAction SilentlyContinue).IsReadOnly) {
    Remove-Item ".\NetMaster.ps1" -Force
}

$OFS = "`r`n"
$scriptname = "NetMaster.ps1"
$workingdir = $PSScriptRoot

# Synchronized hashtable for version/config management
$sync = [Hashtable]::Synchronized(@{})

function Update-Progress {
    param (
        [Parameter(Mandatory, position=0)]
        [string]$StatusMessage,

        [Parameter(Mandatory, position=1)]
        [ValidateRange(0,100)]
        [int]$Percent,

        [Parameter(position=2)]
        [string]$Activity = "Compiling"
    )
    Write-Progress -Activity $Activity -Status $StatusMessage -PercentComplete $Percent
}

# --- Build Header with Version ---
Update-Progress "Building header with version info..." 5

$versionFile = ".\version.txt"
if (Test-Path $versionFile) {
    $versionInfo = Get-Content $versionFile -Raw
} else {
    # Generate version as yy.MM.dd if file doesn't exist
    $versionInfo = Get-Date -Format "yy.MM.dd"
}

$header = @"
# ==============================================================================
# LDL NetMaster - Network Dashboard
# Version: $versionInfo | Author: LDL
# Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
# Publishing Workflow: https://github.com/LoveDoLove/NetMaster
# ==============================================================================
"@

# Create the script in memory
$script_content = [System.Collections.Generic.List[string]]::new()
$script_content.Add($header)

# --- Load Core Files ---
Update-Progress "Adding: Core Functions" 20

$coreFiles = @(
    "functions\core\Get-NetMasterConfig.ps1",
    "functions\core\Utilities.ps1"
)

foreach ($file in $coreFiles) {
    $fullPath = Join-Path $workingdir $file
    if (Test-Path $fullPath) {
        $script_content.Add((Get-Content $fullPath -Raw))
    } else {
        Write-Warning "Core file not found: $fullPath"
    }
}

# --- Load Feature Files ---
Update-Progress "Adding: Feature Functions" 40

$featureFiles = Get-ChildItem "$workingdir\functions\features" -Filter "*.ps1" | Sort-Object Name

foreach ($file in $featureFiles) {
    $script_content.Add((Get-Content $file.FullName -Raw))
}

Update-Progress "Adding: UI Functions" 55

$uiFiles = Get-ChildItem "$workingdir\functions\ui" -Filter "*.ps1" | Sort-Object Name

foreach ($file in $uiFiles) {
    $script_content.Add((Get-Content $file.FullName -Raw))
}

# --- Add Self-Elevation & Main Loop ---
Update-Progress "Adding: Main Entry Point" 70

$mainEntry = @'
# --- Self-Elevation -----------------------------------------------------------
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]"Administrator")) {
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    Exit
}

# --- Console Setup -----------------------------------------------------------
[Console]::OutputEncoding  = [System.Text.Encoding]::UTF8
[Console]::ForegroundColor = "Gray"
[Console]::BackgroundColor = "Black"
$Host.UI.RawUI.WindowTitle = "LDL NetMaster v$((Get-NetMasterConfig).Version)"
try { $Host.UI.RawUI.BufferSize = [System.Management.Automation.Host.Size]::new(120, 3000) } catch {}
try { $Host.UI.RawUI.WindowSize = [System.Management.Automation.Host.Size]::new(80, 35)   } catch {}

# --- Main Loop ---------------------------------------------------------------
while ($true) {
    $status = Get-NetworkStatus
    Show-NetMasterUI -Status $status
    Show-MainMenu

    $choice = Read-Host "  Select an option"

    switch ($choice) {
        "1" { Menu-Diagnostics }
        "2" { Menu-DNS }
        "3" { Menu-IPv6 }
        "4" { Invoke-NetworkReset }
        "5" { Invoke-ContinuousPing }
        "6" { Menu-WifiProfiles }
        "7" { Menu-CustomGateway }
        "0" {
            Clear-Host
            Write-Host "`n  Goodbye.`n" -ForegroundColor DarkGray
            Exit
        }
        default {
            Write-NM "?" "DarkGray" "Invalid option '$choice'. Use 0-7."
            Start-Sleep -Milliseconds 800
        }
    }
}
'@

$script_content.Add($mainEntry)

# --- Write Combined Script ---
Update-Progress "Writing compiled script..." 85

Set-Content -Path "$scriptname" -Value ($script_content -join "`r`n") -Encoding ASCII

# --- Syntax Validation ---
Update-Progress "Validating syntax..." 90

try {
    Get-Command -Syntax ".\$scriptname" | Out-Null
    Write-Host "✓ Syntax validation PASSED" -ForegroundColor Green
} catch {
    Write-Host "✗ Syntax validation FAILED" -ForegroundColor Red
    Write-Host "$($Error[0])" -ForegroundColor Red
    exit 1
}

# --- Code Signing (Optional) ---
if ($Sign) {
    Update-Progress "Signing script..." 95
    
    if (Get-Command signtool.exe -ErrorAction SilentlyContinue) {
        & ".\sign.bat" "$scriptname" "$Certificate"
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✓ Code signing completed" -ForegroundColor Green
        } else {
            Write-Host "✗ Code signing failed" -ForegroundColor Red
            exit 1
        }
    } else {
        Write-Host "⚠ signtool.exe not found - skipping signing" -ForegroundColor Yellow
    }
}

Write-Progress -Activity "Compiling" -Completed

# --- Summary ---
$compiledSize = (Get-Item ".\$scriptname").Length / 1KB
Write-Host "`nCompilation complete:`n" -ForegroundColor Cyan
Write-Host "  File: $scriptname" -ForegroundColor Gray
Write-Host "  Size: $('{0:F2}' -f $compiledSize) KB" -ForegroundColor Gray
Write-Host "  Version: $versionInfo" -ForegroundColor Gray

# --- Run if requested ---
if ($Run) {
    Write-Host "`nLaunching...$n" -ForegroundColor Cyan
    Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
    & ".\$scriptname" $Arguments
}
