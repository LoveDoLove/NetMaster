# ==============================================================================
# LDL NetMaster - Wi-Fi Password Viewer
# ==============================================================================

function Menu-WifiProfiles {
    <#
    .SYNOPSIS
        Lists saved Wi-Fi profiles and reveals the password on selection.
    #>
    Show-SectionHeader "WI-FI PASSWORD VIEWER"

    $profileLines = netsh wlan show profiles 2>&1 | Select-String "All User Profile"
    if (-not $profileLines) {
        Write-NM "i" "DarkGray" "No Wi-Fi profiles found on this machine."
        Wait-Key
        return
    }

    $profileNames = @()
    $i = 1
    foreach ($line in $profileLines) {
        if ($line -match ":\s+(.+)$") {
            $name = $matches[1].Trim()
            Write-Host "    [$($i.ToString().PadLeft(2))]  $name" -ForegroundColor White
            $profileNames += $name
            $i++
        }
    }

    Write-Host ""
    $sel = Read-Host "  Enter number to reveal password (0 to exit)"

    if ($sel -match "^\d+$" -and [int]$sel -gt 0 -and [int]$sel -le $profileNames.Count) {
        $target = $profileNames[[int]$sel - 1]
        Write-Host ""
        Write-Host "  ──────────────────────────────────────────────────────────────────" -ForegroundColor DarkCyan

        $keyLine = netsh wlan show profile name="$target" key=clear |
                   Select-String "Key Content"

        if ($keyLine) {
            $password = ($keyLine -split ":")[1].Trim()
            Write-Host "  Profile  " -ForegroundColor DarkGray -NoNewline
            Write-Host $target -ForegroundColor Cyan
            Write-Host "  Password " -ForegroundColor DarkGray -NoNewline
            Write-Host $password -ForegroundColor Green
        } else {
            Write-Host "  No password found for '$target'." -ForegroundColor DarkGray
            Write-Host "  (Open network or password not stored in cleartext)" -ForegroundColor DarkGray
        }

        Write-Host "  ──────────────────────────────────────────────────────────────────" -ForegroundColor DarkCyan
        Wait-Key
    }
}
