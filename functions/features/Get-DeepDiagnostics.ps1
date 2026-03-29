# ==============================================================================
# LDL NetMaster - Deep Diagnostics
# ==============================================================================

function Menu-Diagnostics {
    <#
    .SYNOPSIS
        Full network diagnostic report: IPs, adapters, DNS, public IP, latency, routes.
    #>
    Show-SectionHeader "DEEP DIAGNOSTICS REPORT"

    # ── Local IPs ────────────────────────────────────────────────────────────
    Write-Host "  LOCAL IP ADDRESSES" -ForegroundColor Yellow
    $ips = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
           Where-Object { $_.PrefixOrigin -ne "WellKnown" }
    if ($ips) {
        foreach ($i in $ips) {
            Write-Host "    $($i.IPAddress.PadRight(18))  [$($i.InterfaceAlias)]" -ForegroundColor White
        }
    } else {
        Write-Host "    No IPv4 addresses found." -ForegroundColor DarkGray
    }
    Write-Host ""

    # ── IPv6 Adapter Bindings ────────────────────────────────────────────────
    Write-Host "  IPv6 ADAPTER STATUS" -ForegroundColor Yellow
    $v6 = Get-NetAdapterBinding -ComponentID ms_tcpip6 -ErrorAction SilentlyContinue
    foreach ($b in $v6) {
        if ($b.Enabled) {
            Write-Host "    [ON]   $($b.Name)" -ForegroundColor DarkYellow
        } else {
            Write-Host "    [OFF]  $($b.Name)" -ForegroundColor DarkGray
        }
    }
    Write-Host ""

    # ── Active Default Routes ────────────────────────────────────────────────
    Write-Host "  DEFAULT GATEWAYS (0.0.0.0/0)" -ForegroundColor Yellow
    $routes = Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue |
              Sort-Object RouteMetric
    if ($routes) {
        foreach ($r in $routes) {
            $tag = if ($r.RouteMetric -eq ($routes[0].RouteMetric)) { "[PRIMARY]" } else { "[BACKUP] " }
            Write-Host "    $tag  $($r.NextHop.PadRight(18))  Metric: $($r.RouteMetric)  IfIndex: $($r.InterfaceIndex)" -ForegroundColor White
        }
    } else {
        Write-Host "    No default gateway configured." -ForegroundColor Red
    }
    Write-Host ""

    # ── DNS Servers ──────────────────────────────────────────────────────────
    Write-Host "  DNS SERVERS" -ForegroundColor Yellow
    $dns = Get-DnsClientServerAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
           Where-Object { $_.ServerAddresses.Count -gt 0 }
    if ($dns) {
        foreach ($d in $dns) {
            Write-Host "    $($d.InterfaceAlias.PadRight(22))  $($d.ServerAddresses -join '  ')" -ForegroundColor White
        }
    } else {
        Write-Host "    No DNS servers configured." -ForegroundColor DarkGray
    }
    Write-Host ""

    # ── Public IP ────────────────────────────────────────────────────────────
    Write-Host "  PUBLIC IP" -ForegroundColor Yellow
    Write-Host "    Fetching..." -ForegroundColor DarkGray

    $CONFIG = Get-NetMasterConfig
    $v4 = Invoke-ApiUrl $CONFIG.PublicIpV4Url
    $v6 = Invoke-ApiUrl $CONFIG.PublicIpV6Url

    # Clear "Fetching..." line
    $pos = $Host.UI.RawUI.CursorPosition
    $pos.Y -= 1
    $Host.UI.RawUI.CursorPosition = $pos
    Write-Host "                        " -NoNewline
    $Host.UI.RawUI.CursorPosition = $pos

    if ($v4) {
        Write-Host "    IPv4: $v4" -ForegroundColor White
    } else {
        Write-Host "    IPv4: Unreachable" -ForegroundColor Red
    }
    if ($v6) {
        Write-Host "    IPv6: $v6  " -ForegroundColor DarkYellow -NoNewline
        Write-Host "(WARNING: IPv6 traffic bypasses IPv4 gateway!)" -ForegroundColor Red
    } else {
        Write-Host "    IPv6: Not detected  (IPv6 likely disabled or blocked)" -ForegroundColor DarkGray
    }
    Write-Host ""

    # ── Latency Tests ────────────────────────────────────────────────────────
    Write-Host "  LATENCY" -ForegroundColor Yellow
    $targets = @(
        @{ Host = "8.8.8.8";  Label = "Google DNS " },
        @{ Host = "1.1.1.1";  Label = "Cloudflare " },
        @{ Host = "9.9.9.9";  Label = "Quad9      " }
    )
    foreach ($t in $targets) {
        $ping = Test-Connection -ComputerName $t.Host -Count 3 -ErrorAction SilentlyContinue
        if ($ping) {
            $times = $ping | ForEach-Object { if ($null -ne $_.ResponseTime) { $_.ResponseTime } else { $_.Latency } }
            $avg   = [math]::Round(($times | Measure-Object -Average).Average, 1)
            $min   = ($times | Measure-Object -Minimum).Minimum
            $max   = ($times | Measure-Object -Maximum).Maximum
            $color = if ($avg -lt 50) { "Green" } elseif ($avg -lt 150) { "Yellow" } else { "Red" }
            Write-Host "    $($t.Label)  Avg: $($avg)ms   Min: ${min}ms   Max: ${max}ms" -ForegroundColor $color
        } else {
            Write-Host "    $($t.Label)  Unreachable" -ForegroundColor Red
        }
    }
    Write-Host ""

    Write-Host "  ──────────────────────────────────────────────────────────────────" -ForegroundColor DarkCyan
    Wait-Key
}
