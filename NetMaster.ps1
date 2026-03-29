# ==============================================================================
# LDL NetMaster - Network Dashboard
# Version: 5.0 | Author: LDL
# Usage: Run via Run_NetMaster.bat or:
#   powershell -NoProfile -ExecutionPolicy Bypass -File NetMaster.ps1
# ==============================================================================

# --- Self-Elevation -----------------------------------------------------------
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]"Administrator")) {
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    Exit
}

# --- Load Modules -------------------------------------------------------------
$modulePaths = @(
    "functions\core\Get-NetMasterConfig.ps1",
    "functions\core\Utilities.ps1",
    "functions\features\Get-NetworkStatus.ps1",
    "functions\features\Manage-Gateway.ps1",
    "functions\features\Set-DNS.ps1",
    "functions\features\Manage-IPv6.ps1",
    "functions\features\Get-DeepDiagnostics.ps1",
    "functions\features\Invoke-NetworkReset.ps1",
    "functions\features\Invoke-ContinuousPing.ps1",
    "functions\features\Get-WifiProfiles.ps1",
    "functions\features\Manage-CustomGateway.ps1",
    "functions\ui\Show-NetMasterUI.ps1"
)

foreach ($mod in $modulePaths) {
    $full = Join-Path $PSScriptRoot $mod
    if (Test-Path $full) {
        . $full
    } else {
        Write-Warning "Module not found: $full"
    }
}

# --- Console Setup ------------------------------------------------------------
[Console]::OutputEncoding  = [System.Text.Encoding]::UTF8
[Console]::ForegroundColor = "Gray"
[Console]::BackgroundColor = "Black"
$Host.UI.RawUI.WindowTitle = "LDL NetMaster v$((Get-NetMasterConfig).Version)"
try { $Host.UI.RawUI.BufferSize = [System.Management.Automation.Host.Size]::new(120, 3000) } catch {}
try { $Host.UI.RawUI.WindowSize = [System.Management.Automation.Host.Size]::new(80, 35)   } catch {}

# --- Main Loop ----------------------------------------------------------------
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
