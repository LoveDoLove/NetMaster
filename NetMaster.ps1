# ============================================================================
# LDL NetMaster - Network Dashboard
# Version: 4.0
# Author: LDL
# ============================================================================

# --- SELF-ELEVATION ----------------------------------------------------------
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]"Administrator")) {
    $arg = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    Start-Process powershell -Verb RunAs -ArgumentList $arg
    Exit
}

# --- CONFIGURATION -----------------------------------------------------------
$NetMasterVersion = "4.0"
$CONFIG = @{ 
    FiberGateway  = "192.168.1.254"   # EX510
    DongleGateway = "192.168.1.1"     # C5v
    Metrics       = @{ Primary = 10; Backup = 20 }
    PublicIpV4Url = "https://api4.ipify.org"
    PublicIpV6Url = "https://api6.ipify.org"
}

[Console]::ForegroundColor = "Gray"
[Console]::BackgroundColor = "Black"
Clear-Host

# --- UTILS -------------------------------------------------------------------
function Show-Title ($Title) {
    Clear-Host
    Write-Host "`n  ================================================================" -ForegroundColor Cyan
    Write-Host "    $Title" -ForegroundColor White
    Write-Host "  ================================================================`n" -ForegroundColor Cyan
}

function Show-Header {
    Show-Title "LDL NETMASTER - NETWORK DASHBOARD v$NetMasterVersion"
}

function Wait-Key {
    Write-Host "`n  Press any key to return..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Write-Cus ($Prefix, $Color, $Message) {
    Write-Host "  [$Prefix] " -ForegroundColor $Color -NoNewline
    Write-Host $Message -ForegroundColor Gray
}

function Invoke-ApiUrl ($Url) {
    try { (Invoke-RestMethod -Uri $Url -TimeoutSec 3 -ErrorAction Stop).Trim() } catch { $null }
}

function Get-ActiveAdapters {
    Get-NetAdapter | Where-Object Status -eq "Up"
}

# --- NETWORK OPERATIONS ------------------------------------------------------
function Clear-DefaultRoutes {
    $routes = Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue
    if (-not $routes) { return }
    foreach ($r in $routes) {
        Remove-NetRoute -DestinationPrefix "0.0.0.0/0" -NextHop $r.NextHop -Confirm:$false -ErrorAction SilentlyContinue
    }
}

function Switch-Gateway ($GatewayIP, $Name, [switch]$Force) {
    Write-Cus "!" "Yellow" "Checking reachability of $Name ($GatewayIP)..."
    $reachable = Test-Connection -ComputerName $GatewayIP -Count 1 -Quiet
    if (-not $reachable) {
        Write-Cus "WARN" "Red" "Gateway is NOT reachable."
        if (-not $Force) {
            if ((Read-Host "  Force switch anyway? (y/n)") -ne 'y') { return }
        }
    }

    Write-Cus "!" "Yellow" "Switching to $Name..."
    try {
        Clear-DefaultRoutes
        route.exe add 0.0.0.0 mask 0.0.0.0 $GatewayIP metric $CONFIG.Metrics.Primary | Out-Null
        Clear-DnsClientCache
        arp.exe -d * | Out-Null
        Write-Cus "OK" "Green" "Gateway switched to $Name."
    } catch {
        Write-Cus "ERR" "Red" "Failed to switch gateway: $_"
    }
}

function Switch-DualGateways {
    Write-Cus "!" "Yellow" "Configuring DUAL GATEWAY (Failover Mode)..."

    $fiberOK  = Test-Connection -ComputerName $CONFIG.FiberGateway -Count 1 -Quiet
    $dongleOK = Test-Connection -ComputerName $CONFIG.DongleGateway -Count 1 -Quiet

    if (-not $fiberOK -and -not $dongleOK) { Write-Cus "ERR" "Red" "Both gateways are unreachable!"; return }

    try {
        Clear-DefaultRoutes

        if ($fiberOK) {
            Write-Cus "+" "Green" "Adding FIBER (Primary, Metric $($CONFIG.Metrics.Primary))..."
            route.exe add 0.0.0.0 mask 0.0.0.0 $CONFIG.FiberGateway metric $CONFIG.Metrics.Primary | Out-Null
        } else { Write-Cus "-" "Red" "FIBER unreachable, skipping." }

        if ($dongleOK) {
            Write-Cus "+" "Green" "Adding 4G DONGLE (Backup, Metric $($CONFIG.Metrics.Backup))..."
            route.exe add 0.0.0.0 mask 0.0.0.0 $CONFIG.DongleGateway metric $CONFIG.Metrics.Backup | Out-Null
        } else { Write-Cus "-" "Red" "4G unreachable, skipping." }

        Clear-DnsClientCache
        arp.exe -d * | Out-Null
        Write-Cus "OK" "Cyan" "Dual Gateway configuration applied."
    } catch {
        Write-Cus "ERR" "Red" $_
    }
}

function Set-DNSConfig ($Addresses, $ProviderName) {
    Write-Cus "!" "Yellow" "Applying $ProviderName DNS to active adapters..."

    $adapters = Get-ActiveAdapters
    if (-not $adapters) { Write-Cus "ERR" "Red" "No active adapters found."; return }

    foreach ($adapter in $adapters) {
        Write-Host "      - $($adapter.Name)" -ForegroundColor DarkGray
        try {
            if ($ProviderName -eq "Auto/DHCP") {
                Set-DnsClientServerAddress -InterfaceIndex $adapter.InterfaceIndex -ResetServerAddresses -ErrorAction Stop
            } else {
                Set-DnsClientServerAddress -InterfaceIndex $adapter.InterfaceIndex -ServerAddresses $Addresses -ErrorAction Stop
            }
        } catch {
            Write-Cus "ERR" "Red" "Error setting DNS on $($adapter.Name): $_"
        }
    }

    Write-Cus "OK" "Green" "DNS configuration applied."
}

function Set-IPv6State ($Enable) {
    $state = if ($Enable) { "Enabling" } else { "Disabling" }
    Write-Cus "!" "Yellow" "$state IPv6 on all adapters..."

    Get-NetAdapter | ForEach-Object {
        Write-Host "      - $($_.Name)" -ForegroundColor DarkGray
        if ($Enable) { Enable-NetAdapterBinding -Name $_.Name -ComponentID ms_tcpip6 -ErrorAction SilentlyContinue }
        else { Disable-NetAdapterBinding -Name $_.Name -ComponentID ms_tcpip6 -ErrorAction SilentlyContinue }
    }

    Clear-DnsClientCache
    Write-Cus "OK" "Green" "IPv6 $($state -replace 'ing','ed')."
}

# --- MENUS ------------------------------------------------------------------
function Menu-Diagnostics {
    $Host.UI.RawUI.BackgroundColor = "DarkBlue"; Clear-Host
    Write-Host "`n  [ DEEP DIAGNOSTICS REPORT ]" -ForegroundColor Cyan
    Write-Host "  ----------------------------------------------------------------" -ForegroundColor Gray

    Write-Host "  LOCAL IP(s):" -ForegroundColor Yellow
    Get-NetIPAddress -AddressFamily IPv4 | Where-Object PrefixOrigin -ne "WellKnown" | ForEach-Object {
        Write-Host "    - $($_.IPAddress) ($($_.InterfaceAlias))" -ForegroundColor White
    }

    Write-Host "`n  IPv6 ADAPTER STATUS:" -ForegroundColor Yellow
    Get-NetAdapterBinding -ComponentID ms_tcpip6 | ForEach-Object {
        if ($_.Enabled) { Write-Host "    - $($_.Name): ON" -ForegroundColor Green }
        else { Write-Host "    - $($_.Name): OFF" -ForegroundColor DarkGray }
    }

    Write-Host "`n  PUBLIC IP:" -ForegroundColor Yellow
    $v4 = Invoke-ApiUrl $CONFIG.PublicIpV4Url
    if ($v4) { Write-Host "    - IPv4: $v4" -ForegroundColor White } else { Write-Host "    - IPv4: (Unreachable)" -ForegroundColor Red }

    $v6 = Invoke-ApiUrl $CONFIG.PublicIpV6Url
    if ($v6) { Write-Host "    - IPv6: $v6 " -ForegroundColor White -NoNewline; Write-Host "(WARNING: Might bypass routing!)" -ForegroundColor Red }
    else { Write-Host "    - IPv6: (Not Detected)" -ForegroundColor DarkGray }

    Write-Host "`n  ACTIVE DEFAULT GATEWAYS (0.0.0.0/0):" -ForegroundColor Yellow
    $routes = Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue
    if ($routes) {
        $routes | Sort-Object RouteMetric | ForEach-Object {
            Write-Host "    - $($_.NextHop) (Metric: $($_.RouteMetric))" -ForegroundColor White
        }
    } else { Write-Host "    - No default gateway found." -ForegroundColor Red }

    Write-Host "`n  DNS SERVERS:" -ForegroundColor Yellow
    Get-DnsClientServerAddress -AddressFamily IPv4 | Where-Object ServerAddresses | ForEach-Object {
        Write-Host "    - $($_.InterfaceAlias): $($_.ServerAddresses -join ', ')" -ForegroundColor White
    }

    Write-Host "`n  LATENCY TO 8.8.8.8:" -ForegroundColor Yellow
    $ping = Test-Connection -ComputerName 8.8.8.8 -Count 3 -ErrorAction SilentlyContinue
    if ($ping) {
        $times = $ping | ForEach-Object { if ($null -ne $_.ResponseTime) { $_.ResponseTime } else { $_.Latency } }
        if ($times) {
            $avg = ($times | Measure-Object -Average).Average
            Write-Host "    - Average: $([math]::Round($avg, 2)) ms" -ForegroundColor White
        }
    } else { Write-Host "    - Failed to reach 8.8.8.8." -ForegroundColor Red }

    Write-Host "`n  ----------------------------------------------------------------" -ForegroundColor Gray
    Wait-Key
    $Host.UI.RawUI.BackgroundColor = "Black"
}

function Menu-WifiProfiles {
    Show-Title "SAVED WI-FI PROFILES"
    $profiles = (netsh wlan show profiles) -match "All User Profile"
    if (-not $profiles) { Write-Cus "i" "Cyan" "No Wi-Fi profiles found."; Wait-Key; return }

    $profileList = @()
    $i = 1
    foreach ($line in $profiles) {
        if ($line -match ":\s+(.*)") {
            $name = $matches[1].Trim()
            Write-Host "    [$i] $name" -ForegroundColor White
            $profileList += $name
            $i++
        }
    }

    $selection = Read-Host "`n  Enter number to reveal password (or 0 to exit)"
    if ($selection -match "^\d+$" -and $selection -gt 0 -and $selection -le $profileList.Count) {
        $target = $profileList[$selection - 1]
        Write-Host "`n  ----------------------------------------------------------------" -ForegroundColor Gray
        $keyLine = netsh wlan show profile name="$target" key=clear | Select-String "Key Content"
        if ($keyLine) {
            Write-Host "  Password for '$target': " -ForegroundColor Cyan -NoNewline
            Write-Host ($keyLine -split ":")[1].Trim() -ForegroundColor Green
        } else { Write-Host "  No password found for '$target' (Open network?)." -ForegroundColor DarkGray }
        Write-Host "  ----------------------------------------------------------------" -ForegroundColor Gray
        Wait-Key
    }
}

function Menu-IPv6 {
    while ($true) {
        Show-Title "IPv6 MANAGER"
        Write-Host "    [1] ENABLE IPv6 (Default)" -ForegroundColor White
        Write-Host "    [2] DISABLE IPv6 (Fix Public IP Leak)" -ForegroundColor White
        Write-Host "    [0] BACK" -ForegroundColor Gray

        switch (Read-Host "`n  Select option") {
            "1" { Set-IPv6State $true; Wait-Key }
            "2" { Set-IPv6State $false; Wait-Key }
            "0" { return }
        }
    }
}

function Menu-CustomGateway {
    while ($true) {
        Show-Title "CUSTOM GATEWAY MANAGER"
        Write-Host "    [1] ADD CUSTOM GATEWAY" -ForegroundColor White
        Write-Host "    [2] REMOVE CUSTOM GATEWAY" -ForegroundColor White
        Write-Host "    [3] EDIT CUSTOM GATEWAY" -ForegroundColor White
        Write-Host "    [4] LIST ALL GATEWAYS" -ForegroundColor White
        Write-Host "    [0] BACK TO MAIN MENU" -ForegroundColor Gray

        switch (Read-Host "`n  Select option") {
            "1" {
                Write-Host "`n  [+] ADD CUSTOM GATEWAY" -ForegroundColor Yellow
                $ip = Read-Host "      Enter Gateway IP (e.g., 192.168.1.5)"
                if ($ip -match "^(?:[0-9]{1,3}\.){3}[0-9]{1,3}$") {
                    $metric = Read-Host "      Enter Metric [Default: 10]"
                    if (-not $metric) { $metric = "10" }
                    try {
                        route.exe add 0.0.0.0 mask 0.0.0.0 $ip metric $metric | Out-Null
                        Write-Cus "OK" "Green" "Added global route for $ip with metric $metric."
                    } catch { Write-Cus "ERR" "Red" "Failed to add route: $_" }
                } else { Write-Cus "ERR" "Red" "Invalid IP format." }
                Wait-Key
            }
            "2" {
                Write-Host "`n  [-] REMOVE CUSTOM GATEWAY" -ForegroundColor Yellow
                $routes = @(Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue)
                if (-not $routes) { Write-Cus "i" "DarkGray" "No active 0.0.0.0/0 routes found." }
                else {
                    $i = 1
                    foreach ($r in $routes) { Write-Host "      [$i] Gateway: $($r.NextHop) | Metric: $($r.RouteMetric)"; $i++ }
                    $delChoice = Read-Host "`n      Enter number to remove (or 0 to cancel)"
                    if ($delChoice -match "^\d+$" -and $delChoice -gt 0 -and $delChoice -le $routes.Count) {
                        try {
                            Remove-NetRoute -DestinationPrefix "0.0.0.0/0" -NextHop $routes[$delChoice - 1].NextHop -Confirm:$false -ErrorAction Stop
                            Write-Cus "OK" "Green" "Removed gateway $($routes[$delChoice - 1].NextHop)."
                        } catch { Write-Cus "ERR" "Red" "Failed to remove route: $_" }
                    }
                }
                Wait-Key
            }
            "3" {
                Write-Host "`n  [*] EDIT CUSTOM GATEWAY" -ForegroundColor Yellow
                $routes = @(Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue)
                if (-not $routes) { Write-Cus "i" "DarkGray" "No active 0.0.0.0/0 routes found." }
                else {
                    $i = 1
                    foreach ($r in $routes) { Write-Host "      [$i] Gateway: $($r.NextHop) | Metric: $($r.RouteMetric)"; $i++ }
                    $editChoice = Read-Host "`n      Enter number to edit (or 0 to cancel)"
                    if ($editChoice -match "^\d+$" -and $editChoice -gt 0 -and $editChoice -le $routes.Count) {
                        $target = $routes[$editChoice - 1]
                        Write-Host "`n      Editing Gateway: $($target.NextHop)" -ForegroundColor Cyan
                        $newIp = Read-Host "      Enter NEW Gateway IP [Enter to keep $($target.NextHop)]"
                        if (-not $newIp) { $newIp = $target.NextHop }

                        if ($newIp -match "^(?:[0-9]{1,3}\.){3}[0-9]{1,3}$") {
                            $newMetric = Read-Host "      Enter NEW Metric [Enter to keep $($target.RouteMetric)]"
                            if (-not $newMetric) { $newMetric = $target.RouteMetric }

                            try {
                                Remove-NetRoute -DestinationPrefix "0.0.0.0/0" -NextHop $target.NextHop -Confirm:$false -ErrorAction Stop
                                route.exe add 0.0.0.0 mask 0.0.0.0 $newIp metric $newMetric | Out-Null
                                Write-Cus "OK" "Green" "Updated gateway."
                            } catch { Write-Cus "ERR" "Red" "Failed to update." }
                        } else { Write-Cus "ERR" "Red" "Invalid IP format." }
                    }
                }
                Wait-Key
            }
            "4" {
                Write-Host "`n  [i] LIST ALL GATEWAYS (0.0.0.0/0)" -ForegroundColor Cyan
                $routes = Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue
                if (-not $routes) { Write-Cus "i" "DarkGray" "No active default gateways found." }
                else { $routes | Sort-Object RouteMetric | ForEach-Object { Write-Host "      Gateway: $($_.NextHop) | Metric: $($_.RouteMetric) | IfIndex: $($_.InterfaceIndex)" -ForegroundColor Gray } }
                Wait-Key
            }
            "0" { return }
        }
    }
}

# --- MAIN -------------------------------------------------------------------
while ($true) {
    Show-Header
    Write-Host "    [1] SWITCH TO FIBER (EX510)    " -ForegroundColor White -NoNewline; Write-Host "- $($CONFIG.FiberGateway)" -ForegroundColor DarkGray
    Write-Host "    [2] SWITCH TO 4G (C5v)         " -ForegroundColor White -NoNewline; Write-Host "- $($CONFIG.DongleGateway)" -ForegroundColor DarkGray
    Write-Host "    [3] DUAL GATEWAY (Failover)    " -ForegroundColor Cyan -NoNewline; Write-Host "- Primary: Fiber / Backup: 4G" -ForegroundColor DarkGray
    Write-Host "    [4] VIEW DEEP DIAGNOSTICS      " -ForegroundColor Green -NoNewline; Write-Host "- IP, DNS, Public IP, Latency" -ForegroundColor DarkGray
    Write-Host "    [5] RESET NETWORK STACK        " -ForegroundColor Yellow -NoNewline; Write-Host "- Flush DNS / Renew IP" -ForegroundColor DarkGray
    Write-Host "    [6] DNS SWITCHER               " -ForegroundColor Magenta -NoNewline; Write-Host "- Google / Cloudflare / Auto" -ForegroundColor DarkGray
    Write-Host "    [7] WI-FI PASSWORDS            " -ForegroundColor White -NoNewline; Write-Host "- View Saved Profiles" -ForegroundColor DarkGray
    Write-Host "    [8] CONTINUOUS PING            " -ForegroundColor White -NoNewline; Write-Host "- Monitor Connection" -ForegroundColor DarkGray
    Write-Host "    [9] IPv6 MANAGER               " -ForegroundColor White -NoNewline; Write-Host "- Enable / Disable IPv6" -ForegroundColor DarkGray
    Write-Host "   [10] CUSTOM GATEWAY MANAGER     " -ForegroundColor White -NoNewline; Write-Host "- Add / Remove / List" -ForegroundColor DarkGray
    Write-Host "    [0] EXIT" -ForegroundColor Red
    Write-Host "`n  ================================================================" -ForegroundColor Cyan

    switch (Read-Host "  Select an option") {
        "1" { Switch-Gateway $CONFIG.FiberGateway "FIBER" ; Wait-Key }
        "2" { Switch-Gateway $CONFIG.DongleGateway "4G DONGLE" ; Wait-Key }
        "3" { Switch-DualGateways ; Wait-Key }
        "4" { Menu-Diagnostics }
        "5" {
            Write-Cus "!" "Yellow" "Flushing DNS and Releasing/Renewing IP..."
            Clear-DnsClientCache
            ipconfig /release | Out-Null
            ipconfig /renew | Out-Null
            Write-Cus "OK" "Green" "Network stack reset completed."
            Wait-Key
        }
        "6" {
            Write-Host "`n    [1] Google (8.8.8.8 / 8.8.4.4)" -ForegroundColor Cyan
            Write-Host "    [2] Cloudflare (1.1.1.1 / 1.0.0.1)" -ForegroundColor Cyan
            Write-Host "    [3] Auto/DHCP" -ForegroundColor Cyan
            switch (Read-Host "    Select DNS") {
                "1" { Set-DNSConfig @("8.8.8.8","8.8.4.4","2001:4860:4860::8888","2001:4860:4860::8844") "Google" }
                "2" { Set-DNSConfig @("1.1.1.1","1.0.0.1","2606:4700:4700::1111","2606:4700:4700::1001") "Cloudflare" }
                "3" { Set-DNSConfig $null "Auto/DHCP" }
            }
            Wait-Key
        }
        "7" { Menu-WifiProfiles }
        "8" {
            Write-Cus "!" "Yellow" "Pinging 8.8.8.8 (Ctrl+C to stop)..."
            Ping.exe -t 8.8.8.8
        }
        "9" { Menu-IPv6 }
        "10" { Menu-CustomGateway }
        "0" { Exit }
    }
}
