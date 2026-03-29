# ==============================================================================
# LDL NetMaster - Custom Gateway Manager
# ==============================================================================

function Menu-CustomGateway {
    <#
    .SYNOPSIS
        Interactive manager for adding, removing, editing, and listing
        custom 0.0.0.0/0 default routes.
    #>

    function Get-DefaultRoutes {
        @(Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue |
          Sort-Object RouteMetric)
    }

    function Show-Routes {
        $routes = Get-DefaultRoutes
        if (-not $routes) {
            Write-NM "i" "DarkGray" "No default routes (0.0.0.0/0) currently active."
            return $routes
        }
        $i = 1
        foreach ($r in $routes) {
            Write-Host "    [$i]  $($r.NextHop.PadRight(18))  Metric: $($r.RouteMetric)  IfIndex: $($r.InterfaceIndex)" -ForegroundColor Gray
            $i++
        }
        return $routes
    }

    while ($true) {
        Show-SectionHeader "CUSTOM GATEWAY MANAGER"
        Write-Host "  Active routes:" -ForegroundColor DarkGray
        $null = Show-Routes
        Write-Host ""
        Write-Host "    [1]  ADD    custom gateway" -ForegroundColor Green
        Write-Host "    [2]  REMOVE custom gateway" -ForegroundColor Red
        Write-Host "    [3]  EDIT   custom gateway" -ForegroundColor Yellow
        Write-Host "    [4]  LIST   all gateways (verbose)" -ForegroundColor Cyan
        Write-Host "    [0]  Back"  -ForegroundColor DarkRed
        Write-Host ""

        switch (Read-Host "  Select option") {

            "1" {
                # ADD
                Write-Host ""
                $ip = Read-Host "  Gateway IP (e.g. 192.168.2.1)"
                if ($ip -notmatch "^(?:[0-9]{1,3}\.){3}[0-9]{1,3}$") {
                    Write-NM "ERR" "Red" "Invalid IP format."
                } else {
                    $metric = Read-Host "  Metric [default: 10]"
                    if (-not $metric -or $metric -notmatch "^\d+$") { $metric = "10" }
                    try {
                        route.exe add 0.0.0.0 mask 0.0.0.0 $ip metric $metric | Out-Null
                        Write-NM "OK" "Green" "Added route: $ip with metric $metric."
                    } catch {
                        Write-NM "ERR" "Red" "Failed: $_"
                    }
                }
                Wait-Key
            }

            "2" {
                # REMOVE
                Write-Host ""
                $routes = Get-DefaultRoutes
                if (-not $routes) { Wait-Key; continue }
                $i = 1; foreach ($r in $routes) { Write-Host "    [$i]  $($r.NextHop)  Metric: $($r.RouteMetric)" -ForegroundColor Gray; $i++ }
                $del = Read-Host "`n  Enter number to remove (0 to cancel)"
                if ($del -match "^\d+$" -and [int]$del -gt 0 -and [int]$del -le $routes.Count) {
                    $target = $routes[[int]$del - 1]
                    try {
                        Remove-NetRoute -DestinationPrefix "0.0.0.0/0" -NextHop $target.NextHop `
                            -Confirm:$false -ErrorAction Stop
                        Write-NM "OK" "Green" "Removed route: $($target.NextHop)."
                    } catch {
                        Write-NM "ERR" "Red" "Failed: $_"
                    }
                }
                Wait-Key
            }

            "3" {
                # EDIT
                Write-Host ""
                $routes = Get-DefaultRoutes
                if (-not $routes) { Wait-Key; continue }
                $i = 1; foreach ($r in $routes) { Write-Host "    [$i]  $($r.NextHop)  Metric: $($r.RouteMetric)" -ForegroundColor Gray; $i++ }
                $edit = Read-Host "`n  Enter number to edit (0 to cancel)"
                if ($edit -match "^\d+$" -and [int]$edit -gt 0 -and [int]$edit -le $routes.Count) {
                    $target = $routes[[int]$edit - 1]
                    Write-Host "`n  Editing: $($target.NextHop)  Metric: $($target.RouteMetric)" -ForegroundColor Cyan

                    $newIp = Read-Host "  New Gateway IP [Enter to keep $($target.NextHop)]"
                    if (-not $newIp) { $newIp = $target.NextHop }

                    if ($newIp -notmatch "^(?:[0-9]{1,3}\.){3}[0-9]{1,3}$") {
                        Write-NM "ERR" "Red" "Invalid IP format."
                    } else {
                        $newMetric = Read-Host "  New Metric [Enter to keep $($target.RouteMetric)]"
                        if (-not $newMetric -or $newMetric -notmatch "^\d+$") { $newMetric = $target.RouteMetric }
                        try {
                            Remove-NetRoute -DestinationPrefix "0.0.0.0/0" -NextHop $target.NextHop `
                                -Confirm:$false -ErrorAction Stop
                            route.exe add 0.0.0.0 mask 0.0.0.0 $newIp metric $newMetric | Out-Null
                            Write-NM "OK" "Green" "Updated: $newIp  Metric: $newMetric."
                        } catch {
                            Write-NM "ERR" "Red" "Failed: $_"
                        }
                    }
                }
                Wait-Key
            }

            "4" {
                # VERBOSE LIST
                Write-Host ""
                $routes = Get-DefaultRoutes
                if ($routes) {
                    $routes | Format-Table NextHop, RouteMetric, InterfaceIndex, InterfaceAlias, Protocol -AutoSize
                } else {
                    Write-NM "i" "DarkGray" "No default routes found."
                }
                Wait-Key
            }

            "0" { return }

            default { Write-NM "?" "DarkGray" "Invalid selection." }
        }
    }
}
