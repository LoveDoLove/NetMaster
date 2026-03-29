# ==============================================================================
# LDL NetMaster - Network Stack Reset
# ==============================================================================

function Invoke-NetworkReset {
    <#
    .SYNOPSIS
        Full network stack reset: Winsock, WinHTTP proxy, IP stack, DNS cache,
        ARP table, and IP lease renewal. Pattern from winutil Invoke-WPFFixesNetwork.
    #>
    Show-SectionHeader "RESET NETWORK STACK"

    Write-Host "  This will perform a FULL network stack reset:" -ForegroundColor DarkGray
    Write-Host "    • Winsock reset (netsh winsock reset)" -ForegroundColor DarkGray
    Write-Host "    • WinHTTP proxy reset (netsh winhttp reset proxy)" -ForegroundColor DarkGray
    Write-Host "    • IP stack reset (netsh int ip reset)" -ForegroundColor DarkGray
    Write-Host "    • Flush DNS cache"  -ForegroundColor DarkGray
    Write-Host "    • Clear ARP table"  -ForegroundColor DarkGray
    Write-Host "    • Release + Renew IP lease" -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "  [!] A restart may be recommended after this operation." -ForegroundColor DarkYellow
    Write-Host ""

    $confirm = Read-Host "  Proceed? (y/n)"
    if ($confirm -ne "y") {
        Write-NM "i" "DarkGray" "Reset cancelled."
        Wait-Key
        return
    }

    Write-Host ""

    # Step 1: Winsock reset
    Write-NM "1/6" "Yellow" "Resetting Winsock catalog..."
    try {
        Start-Process -FilePath "netsh" -ArgumentList "winsock", "reset" `
            -Wait -NoNewWindow -ErrorAction Stop
        Write-NM "OK" "Green" "Winsock reset complete."
    } catch {
        Write-NM "ERR" "Red" "Winsock reset failed: $_"
    }

    # Step 2: WinHTTP proxy reset
    Write-NM "2/6" "Yellow" "Resetting WinHTTP proxy to DIRECT..."
    try {
        Start-Process -FilePath "netsh" -ArgumentList "winhttp", "reset", "proxy" `
            -Wait -NoNewWindow -ErrorAction Stop
        Write-NM "OK" "Green" "WinHTTP proxy reset complete."
    } catch {
        Write-NM "ERR" "Red" "WinHTTP reset failed: $_"
    }

    # Step 3: IP stack reset
    Write-NM "3/6" "Yellow" "Resetting IP stack..."
    try {
        Start-Process -FilePath "netsh" -ArgumentList "int", "ip", "reset" `
            -Wait -NoNewWindow -ErrorAction Stop
        Write-NM "OK" "Green" "IP stack reset complete."
    } catch {
        Write-NM "ERR" "Red" "IP stack reset failed: $_"
    }

    # Step 4: Flush DNS
    Write-NM "4/6" "Yellow" "Flushing DNS resolver cache..."
    try {
        Clear-DnsClientCache -ErrorAction Stop
        Write-NM "OK" "Green" "DNS cache cleared."
    } catch {
        Write-NM "ERR" "Red" "DNS flush failed: $_"
    }

    # Step 5: ARP table
    Write-NM "5/6" "Yellow" "Clearing ARP table..."
    arp.exe -d * 2>&1 | Out-Null
    Write-NM "OK" "Green" "ARP table cleared."

    # Step 6: IP release/renew
    Write-NM "6/6" "Yellow" "Releasing and renewing IP lease..."
    try {
        ipconfig /release 2>&1 | Out-Null
        ipconfig /renew   2>&1 | Out-Null
        Write-NM "OK" "Green" "IP lease renewed."
    } catch {
        Write-NM "ERR" "Red" "IP renewal failed: $_"
    }

    Write-Host ""
    Write-NM "DONE" "Cyan" "Network stack reset complete. A restart is recommended."
    Wait-Key
}
