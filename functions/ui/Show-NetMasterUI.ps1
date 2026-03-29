# ==============================================================================
# LDL NetMaster - Main Dashboard UI
# ==============================================================================

function Show-NetMasterUI {
    <#
    .SYNOPSIS
        Renders the main dashboard header with live network status panel.
        Called at the top of every main menu loop iteration.
        Uses [char] escapes for box-drawing so the file is ASCII-safe (PS 5.1).
    #>
    param(
        [hashtable]$Status
    )

    # Box-drawing chars via codepoints (avoids UTF-8 BOM requirement in PS 5.1)
    $TL  = [char]0x2554; $TR  = [char]0x2557   # (╔ ╗)
    $BL  = [char]0x255A; $BR  = [char]0x255D   # (╚ ╝)
    $V   = [char]0x2551; $H   = [char]0x2550   # (║ ═)
    $CL  = [char]0x2560; $CR  = [char]0x2563   # mid-left/right joint (╠ ╣)
    $VG  = [char]0x2502                         # thin vertical (│)
    $bar = $H.ToString() * 70

    $CONFIG  = Get-NetMasterConfig
    $version = $CONFIG.Version
    $appName = $CONFIG.AppName

    Clear-Host
    Write-Host ""

    # ── Top banner ────────────────────────────────────────────────────────────
    Write-Host "  $TL$bar$TR" -ForegroundColor Cyan
    $titlePad = "  $appName  *  NETWORK DASHBOARD  v$version".PadRight(70)
    Write-Host "  $V$titlePad$V" -ForegroundColor Cyan
    Write-Host "  $CL$bar$CR" -ForegroundColor DarkCyan

    # ── Status rows ───────────────────────────────────────────────────────────
    function Write-StatusRow ($Label, $Value, $Color) {
        $row = "  $($Label.PadRight(11))$VG $($Value.PadRight(57))"
        Write-Host "  $V  " -ForegroundColor DarkCyan -NoNewline
        Write-Host $Label.PadRight(11) -ForegroundColor DarkGray -NoNewline
        Write-Host "$VG " -ForegroundColor DarkCyan -NoNewline
        Write-Host $Value.PadRight(57) -ForegroundColor $Color -NoNewline
        Write-Host $V -ForegroundColor DarkCyan
    }

    if ($null -ne $Status) {
        $ipVal  = if ($Status.LocalIP)  { $Status.LocalIP }  else { "-" }
        $gwVal  = if ($Status.Gateway -and $Status.Gateway -ne "None") {
                      "$($Status.Gateway)  (Metric: $($Status.GwMetric))"
                  } else { "No default gateway" }
        $dnsVal = if ($Status.DNS)      { $Status.DNS }      else { "Not set" }
        $pubV4  = if ($Status.PublicIPv4) { $Status.PublicIPv4 } else { "Unreachable" }
        $pubV6  = if ($Status.PublicIPv6) { " (IPv6: $($Status.PublicIPv6))" } else { "" }
        $pubStr = "$pubV4$pubV6"
        $v6Str  = if ($Status.IPv6State) { $Status.IPv6State } else { "Unknown" }

        Write-StatusRow "IP Address"  $ipVal  "White"
        Write-StatusRow "Gateway"     $gwVal  "White"
        Write-StatusRow "DNS"         $dnsVal "White"
        Write-StatusRow "Public IP"   $pubStr $(if ($Status.PublicIPv4) { "White" } else { "Red" })
        Write-StatusRow "IPv6"        $v6Str  $(if ($v6Str -eq "Enabled") { "DarkYellow" } else { "DarkGray" })
    } else {
        $row = "  Loading network status...".PadRight(70)
        Write-Host "  $V$row$V" -ForegroundColor DarkGray
    }

    Write-Host "  $CL$bar$CR" -ForegroundColor DarkCyan
    Write-Host ""
}

function Show-MainMenu {
    <#
    .SYNOPSIS
        Renders the main action menu items.
    #>
    $BL = [char]0x255A; $BR = [char]0x255D
    $H  = [char]0x2550
    $bar = $H.ToString() * 70

    Write-Host "    [1]  VIEW DEEP DIAGNOSTICS    " -ForegroundColor Green    -NoNewline
    Write-Host "- IP, DNS, Public IP, Latency"        -ForegroundColor DarkGray
    Write-Host "    [2]  DNS SWITCHER             " -ForegroundColor Magenta  -NoNewline
    Write-Host "- Google / Cloudflare / Quad9 / Auto"  -ForegroundColor DarkGray
    Write-Host "    [3]  IPv6 MANAGER             " -ForegroundColor Yellow   -NoNewline
    Write-Host "- Enable / Disable IPv6"               -ForegroundColor DarkGray
    Write-Host "    [4]  RESET NETWORK STACK      " -ForegroundColor Red      -NoNewline
    Write-Host "- Flush DNS / Winsock / Renew IP"      -ForegroundColor DarkGray
    Write-Host "    [5]  CONTINUOUS PING          " -ForegroundColor Cyan     -NoNewline
    Write-Host "- Monitor Connection Stability"        -ForegroundColor DarkGray
    Write-Host "    [6]  WI-FI PASSWORDS          " -ForegroundColor White    -NoNewline
    Write-Host "- View Saved Profiles"                 -ForegroundColor DarkGray
    Write-Host "    [7]  CUSTOM GATEWAY MANAGER   " -ForegroundColor White    -NoNewline
    Write-Host "- Add / Remove / Edit / List"          -ForegroundColor DarkGray
    Write-Host "    [0]  EXIT" -ForegroundColor DarkRed
    Write-Host ""
    Write-Host "  $BL$bar$BR" -ForegroundColor Cyan
    Write-Host ""
}
