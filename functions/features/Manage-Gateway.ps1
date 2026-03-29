# ==============================================================================
# LDL NetMaster - Network Operations (Gateway / Route Management)
# ==============================================================================

function Clear-DefaultRoutes {
    <#
    .SYNOPSIS
        Removes all existing 0.0.0.0/0 default routes.
    #>
    $routes = Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue
    foreach ($r in $routes) {
        Remove-NetRoute -DestinationPrefix "0.0.0.0/0" -NextHop $r.NextHop `
            -Confirm:$false -ErrorAction SilentlyContinue
    }
}

function Switch-Gateway {
    <#
    .SYNOPSIS
        Switches the default IPv4 gateway. Pings first, asks to force if unreachable.
    #>
    param(
        [string]$GatewayIP,
        [string]$Name,
        [switch]$Force
    )

    $CONFIG = Get-NetMasterConfig
    Write-NM "..." "Yellow" "Checking reachability of $Name ($GatewayIP)..."
    $reachable = Test-Connection -ComputerName $GatewayIP -Count 1 -Quiet -ErrorAction SilentlyContinue

    if (-not $reachable) {
        Write-NM "WARN" "Red" "Gateway $GatewayIP is NOT reachable."
        if (-not $Force) {
            $ans = Read-Host "  Force switch anyway? (y/n)"
            if ($ans -ne "y") { return }
        }
    }

    Write-NM "..." "Yellow" "Switching to $Name ($GatewayIP)..."
    try {
        Clear-DefaultRoutes
        route.exe add 0.0.0.0 mask 0.0.0.0 $GatewayIP metric $CONFIG.Metrics.Primary | Out-Null
        Clear-DnsClientCache
        arp.exe -d * 2>&1 | Out-Null
        Write-NM "OK" "Green" "Gateway switched to $Name ($GatewayIP)."
    } catch {
        Write-NM "ERR" "Red" "Failed to switch gateway: $_"
    }
}
