# ==============================================================================
# LDL NetMaster - Shared Utility Functions
# ==============================================================================

function Write-NM {
    <#
    .SYNOPSIS
        Styled output: [PREFIX] Message in consistent format.
    #>
    param(
        [string]$Prefix,
        [string]$Color,
        [string]$Message
    )
    Write-Host "  [$Prefix] " -ForegroundColor $Color -NoNewline
    Write-Host $Message -ForegroundColor Gray
}

function Wait-Key {
    <#
    .SYNOPSIS
        Pauses and waits for any keypress before returning.
    #>
    Write-Host "`n  Press any key to return..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Invoke-ApiUrl {
    <#
    .SYNOPSIS
        Performs a REST GET and returns trimmed string. Returns $null on failure.
    #>
    param([string]$Url)
    try {
        (Invoke-RestMethod -Uri $Url -TimeoutSec 4 -ErrorAction Stop).Trim()
    } catch {
        $null
    }
}

function Get-ActiveAdapters {
    <#
    .SYNOPSIS
        Returns all network adapters with Status = Up.
    #>
    Get-NetAdapter | Where-Object { $_.Status -eq "Up" }
}

function Show-SectionHeader {
    <#
    .SYNOPSIS
        Prints a titled section divider for sub-menus.
        Uses runtime [char] escapes so the file stays ASCII-safe (PS 5.1 / no BOM needed).
    #>
    param([string]$Title)
    $TL = [char]0x2554; $TR = [char]0x2557   # top-left / top-right    (╔ ╗)
    $BL = [char]0x255A; $BR = [char]0x255D   # bottom-left / bot-right  (╚ ╝)
    $H  = [char]0x2550; $V  = [char]0x2551   # horizontal / vertical    (═ ║)
    $bar = $H.ToString() * 64
    Clear-Host
    Write-Host ""
    Write-Host "  $TL$bar$TR" -ForegroundColor Cyan
    Write-Host "  $V  $($Title.PadRight(62))$V" -ForegroundColor Cyan
    Write-Host "  $BL$bar$BR" -ForegroundColor Cyan
    Write-Host ""
}
