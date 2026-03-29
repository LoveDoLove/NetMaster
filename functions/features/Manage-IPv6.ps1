# ==============================================================================
# LDL NetMaster - IPv6 Manager
# ==============================================================================

function Set-IPv6State {
    <#
    .SYNOPSIS
        Enables or disables IPv6 binding on ALL network adapters.
    #>
    param([bool]$Enable)

    $verb = if ($Enable) { "Enabling" } else { "Disabling" }
    Write-NM "..." "Yellow" "$verb IPv6 on all adapters..."

    Get-NetAdapter | ForEach-Object {
        Write-Host "      → $($_.Name)" -ForegroundColor DarkGray
        if ($Enable) {
            Enable-NetAdapterBinding  -Name $_.Name -ComponentID ms_tcpip6 -ErrorAction SilentlyContinue
        } else {
            Disable-NetAdapterBinding -Name $_.Name -ComponentID ms_tcpip6 -ErrorAction SilentlyContinue
        }
    }

    Clear-DnsClientCache
    $past = if ($Enable) { "Enabled" } else { "Disabled" }
    Write-NM "OK" "Green" "IPv6 $past on all adapters. DNS cache cleared."
}

function Menu-IPv6 {
    <#
    .SYNOPSIS
        Interactive IPv6 enable/disable menu.
    #>
    while ($true) {
        Show-SectionHeader "IPv6 MANAGER"

        # Show current state per adapter
        $bindings = Get-NetAdapterBinding -ComponentID ms_tcpip6 -ErrorAction SilentlyContinue
        if ($bindings) {
            Write-Host "  Current Status:" -ForegroundColor DarkGray
            foreach ($b in $bindings) {
                $stateColor = if ($b.Enabled) { "Yellow" } else { "DarkGray" }
                $stateText  = if ($b.Enabled) { "ON " } else { "OFF" }
                Write-Host "    $stateText  $($b.Name)" -ForegroundColor $stateColor
            }
            Write-Host ""
        }

        Write-Host "    [1]  ENABLE IPv6    " -ForegroundColor Yellow  -NoNewline
        Write-Host "- Restore default (on)"                            -ForegroundColor DarkGray
        Write-Host "    [2]  DISABLE IPv6   " -ForegroundColor DarkGray -NoNewline
        Write-Host "- Force IPv4 only (fixes public IP leak)"          -ForegroundColor DarkGray
        Write-Host "    [0]  Back" -ForegroundColor DarkRed
        Write-Host ""

        switch (Read-Host "  Select option") {
            "1" { Set-IPv6State $true;  Wait-Key }
            "2" { Set-IPv6State $false; Wait-Key }
            "0" { return }
            default { Write-NM "?" "DarkGray" "Invalid selection." }
        }
    }
}
