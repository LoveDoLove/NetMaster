# ==============================================================================
# LDL NetMaster - Continuous Ping Monitor
# ==============================================================================

function Invoke-ContinuousPing {
    <#
    .SYNOPSIS
        PowerShell-native continuous ping with timestamps, latency coloring,
        packet loss counter, and clean Ctrl+C exit.
    #>
    Show-SectionHeader "CONTINUOUS PING MONITOR"

    $target = Read-Host "  Target host [default: 8.8.8.8]"
    if (-not $target) { $target = "8.8.8.8" }

    $divider = ([char]0x2500).ToString() * 66
    Write-Host ""
    Write-Host "  Pinging $target - Press Ctrl+C to stop." -ForegroundColor DarkGray
    Write-Host "  $divider" -ForegroundColor DarkCyan
    Write-Host ""

    $sent = 0; $lost = 0; $seq = 1

    try {
        while ($true) {
            $ts   = Get-Date -Format "HH:mm:ss"
            $ping = Test-Connection -ComputerName $target -Count 1 -ErrorAction SilentlyContinue
            $sent++

            if ($ping) {
                $ms = if ($null -ne $ping.ResponseTime) { $ping.ResponseTime } else { $ping.Latency }
                $color = if ($ms -lt 50) { "Green" } elseif ($ms -lt 150) { "Yellow" } else { "Red" }
                $lossRate = [math]::Round(($lost / $sent) * 100, 1)
                Write-Host "  [$ts]  #$($seq.ToString().PadLeft(4))  " -ForegroundColor DarkGray -NoNewline
                Write-Host "$($ms.ToString().PadLeft(4)) ms" -ForegroundColor $color -NoNewline
                Write-Host "   loss: $lossRate%" -ForegroundColor DarkGray
            } else {
                $lost++
                $lossRate = [math]::Round(($lost / $sent) * 100, 1)
                Write-Host "  [$ts]  #$($seq.ToString().PadLeft(4))  " -ForegroundColor DarkGray -NoNewline
                Write-Host "TIMEOUT  " -ForegroundColor Red -NoNewline
                Write-Host "   loss: $lossRate%" -ForegroundColor Red
            }

            $seq++
            Start-Sleep -Seconds 1
        }
    } catch [System.Management.Automation.PipelineStoppedException] {
        # Ctrl+C graceful exit
    } finally {
        Write-Host ""
        Write-Host "  $divider" -ForegroundColor DarkCyan
        $finalLoss = [math]::Round(($lost / [Math]::Max($sent, 1)) * 100, 1)
        Write-NM "STATS" "Cyan" "Sent: $sent  Lost: $lost  Loss rate: $finalLoss%"
        Wait-Key
    }
}
