# ==============================================================================
# LDL NetMaster - Network Status Reader
# ==============================================================================

function Get-NetworkStatus {
    <#
    .SYNOPSIS
        Collects current local IP, gateway, DNS, IPv6 state, and public IP.
        Returns a hashtable of status values. Public IP lookup is async-fast.
    #>

    $status = @{
        LocalIP    = "Unknown"
        Gateway    = "None"
        GwMetric   = ""
        DNS        = "Unknown"
        IPv6State  = "Unknown"
        PublicIPv4 = $null
        PublicIPv6 = $null
    }

    # --- Local IPv4 (prefer non-APIPA, non-loopback) ---
    $ip = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
          Where-Object { $_.PrefixOrigin -ne "WellKnown" -and $_.IPAddress -notmatch "^169\." } |
          Select-Object -First 1
    if ($ip) { $status.LocalIP = $ip.IPAddress }

    # --- Default Gateway (lowest metric) ---
    $gw = Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue |
          Sort-Object RouteMetric |
          Select-Object -First 1
    if ($gw) {
        $status.Gateway  = $gw.NextHop
        $status.GwMetric = $gw.RouteMetric
    }

    # --- DNS (first active adapter) ---
    $dns = Get-DnsClientServerAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
           Where-Object { $_.ServerAddresses.Count -gt 0 } |
           Select-Object -First 1
    if ($dns) { $status.DNS = $dns.ServerAddresses -join ", " }

    # --- IPv6 State (any adapter enabled?) ---
    $v6bindings = Get-NetAdapterBinding -ComponentID ms_tcpip6 -ErrorAction SilentlyContinue
    if ($v6bindings) {
        $anyOn = $v6bindings | Where-Object Enabled -eq $true
        $status.IPv6State = if ($anyOn) { "Enabled" } else { "Disabled" }
    }

    # --- Public IPs (parallel jobs for speed) ---
    $CONFIG = Get-NetMasterConfig
    $v4job = Start-Job -ScriptBlock {
        param($url)
        try { (Invoke-RestMethod -Uri $url -TimeoutSec 4 -ErrorAction Stop).Trim() } catch { $null }
    } -ArgumentList $CONFIG.PublicIpV4Url

    $v6job = Start-Job -ScriptBlock {
        param($url)
        try { (Invoke-RestMethod -Uri $url -TimeoutSec 4 -ErrorAction Stop).Trim() } catch { $null }
    } -ArgumentList $CONFIG.PublicIpV6Url

    $null = Wait-Job $v4job, $v6job -Timeout 5
    $status.PublicIPv4 = Receive-Job $v4job -ErrorAction SilentlyContinue
    $status.PublicIPv6 = Receive-Job $v6job -ErrorAction SilentlyContinue
    Remove-Job $v4job, $v6job -Force -ErrorAction SilentlyContinue

    return $status
}
