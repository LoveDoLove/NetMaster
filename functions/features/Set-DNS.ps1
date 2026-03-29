# ==============================================================================
# LDL NetMaster - DNS Switcher
# ==============================================================================

function Set-DNSConfig {
    <#
    .SYNOPSIS
        Applies DNS server addresses to ALL active adapters.
        Pass $null addresses to reset to DHCP/Auto.
    #>
    param(
        [string[]]$Addresses,
        [string]$ProviderName
    )

    Write-NM "..." "Yellow" "Applying $ProviderName DNS to all active adapters..."

    $adapters = Get-ActiveAdapters
    if (-not $adapters) {
        Write-NM "ERR" "Red" "No active adapters found."
        return
    }

    foreach ($adapter in $adapters) {
        Write-Host "      → $($adapter.Name)" -ForegroundColor DarkGray
        try {
            if ($null -eq $Addresses) {
                Set-DnsClientServerAddress -InterfaceIndex $adapter.InterfaceIndex `
                    -ResetServerAddresses -ErrorAction Stop
            } else {
                Set-DnsClientServerAddress -InterfaceIndex $adapter.InterfaceIndex `
                    -ServerAddresses $Addresses -ErrorAction Stop
            }
        } catch {
            Write-NM "ERR" "Red" "Error on $($adapter.Name): $_"
        }
    }

    Clear-DnsClientCache
    Write-NM "OK" "Green" "DNS set to $ProviderName and cache flushed."
}

function Menu-DNS {
    <#
    .SYNOPSIS
        Interactive DNS switcher menu with 5 provider options.
    #>
    $CONFIG = Get-NetMasterConfig

    while ($true) {
        Show-SectionHeader "DNS SWITCHER"
        Write-Host "    [1]  Google            " -ForegroundColor Cyan -NoNewline
        Write-Host "8.8.8.8 / 8.8.4.4"           -ForegroundColor DarkGray
        Write-Host "    [2]  Cloudflare         " -ForegroundColor Cyan -NoNewline
        Write-Host "1.1.1.1 / 1.0.0.1"           -ForegroundColor DarkGray
        Write-Host "    [3]  Quad9              " -ForegroundColor Cyan -NoNewline
        Write-Host "9.9.9.9 / 149.112.112.112"   -ForegroundColor DarkGray
        Write-Host "    [4]  Cloudflare+Google  " -ForegroundColor Cyan -NoNewline
        Write-Host "1.1.1.1 / 8.8.8.8 (combo)"   -ForegroundColor DarkGray
        Write-Host "    [5]  Auto / DHCP        " -ForegroundColor Cyan -NoNewline
        Write-Host "Reset to automatic"           -ForegroundColor DarkGray
        Write-Host "    [0]  Back" -ForegroundColor DarkRed
        Write-Host ""

        $choice = Read-Host "  Select DNS provider"
        switch ($choice) {
            "1" { Set-DNSConfig $CONFIG.DNS.Google       "Google";           Wait-Key }
            "2" { Set-DNSConfig $CONFIG.DNS.Cloudflare   "Cloudflare";       Wait-Key }
            "3" { Set-DNSConfig $CONFIG.DNS.Quad9        "Quad9";            Wait-Key }
            "4" { Set-DNSConfig $CONFIG.DNS.CFPlusGoogle "Cloudflare+Google"; Wait-Key }
            "5" { Set-DNSConfig $null                    "Auto/DHCP";        Wait-Key }
            "0" { return }
            default { Write-NM "?" "DarkGray" "Invalid selection." }
        }
    }
}
