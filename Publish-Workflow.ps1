#Requires -RunAsAdministrator
param (
    [ValidateSet("compile", "sign", "test", "release", "draft", "help")]
    [string]$Action = "help",
    
    [string]$ReleaseNotes = "",
    [string]$Tag = "",
    [switch]$SkipTests,
    [switch]$SkipSigning,
    [string]$Certificate = "LoveDoLove LLC"
)

# ==============================================================================
# LDL NetMaster Publishing Workflow
# Orchestrates: compile → test → sign → release
# ==============================================================================

$ErrorActionPreference = "Stop"
$WarningPreference = "Continue"

$workingDir = $PSScriptRoot
$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

# --- Color Functions ---
function Write-Header {
    param([string]$Message)
    Write-Host "`n$('='*70)" -ForegroundColor Cyan
    Write-Host "  $Message" -ForegroundColor Cyan
    Write-Host "$('='*70)`n" -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host "  [✓] $Message" -ForegroundColor Green
}

function Write-Error {
    param([string]$Message)
    Write-Host "  [✗] $Message" -ForegroundColor Red
}

function Write-Warning {
    param([string]$Message)
    Write-Host "  [!] $Message" -ForegroundColor Yellow
}

function Write-Info {
    param([string]$Message)
    Write-Host "  [*] $Message" -ForegroundColor Gray
}

# --- Version Management ---
function Get-NetMasterVersion {
    $versionFile = Join-Path $workingDir "version.txt"
    if (Test-Path $versionFile) {
        return (Get-Content $versionFile -Raw).Trim()
    }
    return Get-Date -Format "yy.MM.dd"
}

function Update-VersionFile {
    param([string]$NewVersion)
    $versionFile = Join-Path $workingDir "version.txt"
    Set-Content -Path $versionFile -Value $NewVersion -Encoding UTF8
}

# --- Compilation Phase ---
function Invoke-Compilation {
    Write-Header "PHASE 1: Compilation"
    
    Write-Info "Compiling NetMaster modules into single distributable script..."
    
    $compilePath = Join-Path $workingDir "Compile.ps1"
    if (-not (Test-Path $compilePath)) {
        Write-Error "Compile.ps1 not found at: $compilePath"
        return $false
    }
    
    try {
        & $compilePath -ErrorAction Stop
        Write-Success "Compilation completed successfully"
        return $true
    } catch {
        Write-Error "Compilation failed: $_"
        return $false
    }
}

# --- Testing Phase ---
function Invoke-Testing {
    param([switch]$SkipTests)
    
    if ($SkipTests) {
        Write-Info "Skipping tests (--SkipTests specified)"
        return $true
    }
    
    Write-Header "PHASE 2: Testing"
    
    $scriptPath = Join-Path $workingDir "NetMaster.ps1"
    
    # Test 1: File Existence
    Write-Info "Test 1/4: File existence check..."
    if (-not (Test-Path $scriptPath)) {
        Write-Error "NetMaster.ps1 not found"
        return $false
    }
    Write-Success "File exists"
    
    # Test 2: Syntax Validation
    Write-Info "Test 2/4: PowerShell syntax validation..."
    try {
        Get-Command -Syntax $scriptPath -ErrorAction Stop | Out-Null
        Write-Success "Syntax validation passed"
    } catch {
        Write-Error "Syntax validation failed: $_"
        return $false
    }
    
    # Test 3: File Size Check
    Write-Info "Test 3/4: File size validation..."
    $fileSize = (Get-Item $scriptPath).Length
    $fileSizeKB = $fileSize / 1KB
    Write-Info "Compiled size: $([math]::Round($fileSizeKB, 2)) KB"
    
    if ($fileSize -lt 5KB) {
        Write-Error "File size suspiciously small: $fileSizeKB KB"
        return $false
    }
    Write-Success "File size acceptable"
    
    # Test 4: Module Integrity Check
    Write-Info "Test 4/4: Module integrity check..."
    $moduleCount = (Select-String -Path $scriptPath -Pattern "^function " | Measure-Object).Count
    Write-Info "Functions found: $moduleCount"
    
    if ($moduleCount -lt 10) {
        Write-Warning "Fewer than expected functions found: $moduleCount"
    } else {
        Write-Success "Module integrity verified"
    }
    
    return $true
}

# --- Signing Phase ---
function Invoke-Signing {
    param([switch]$SkipSigning, [string]$Certificate)
    
    if ($SkipSigning) {
        Write-Info "Skipping code signing (--SkipSigning specified)"
        return $true
    }
    
    Write-Header "PHASE 3: Code Signing"
    
    if (-not (Get-Command signtool.exe -ErrorAction SilentlyContinue)) {
        Write-Warning "signtool.exe not found - signing skipped"
        Write-Info "To enable signing, install Windows SDK or standalone signtool"
        return $true
    }
    
    Write-Info "Singing certificate: $Certificate"
    
    $signBat = Join-Path $workingDir "sign.bat"
    $scriptPath = Join-Path $workingDir "NetMaster.ps1"
    
    try {
        & cmd /c "$signBat `"$scriptPath`" `"$Certificate`"" | Write-Output
        
        if ($LASTEXITCODE -eq 0) {
            Write-Success "Code signing completed"
            return $true
        } else {
            Write-Error "Code signing failed with exit code: $LASTEXITCODE"
            return $false
        }
    } catch {
        Write-Error "Signing failed: $_"
        return $false
    }
}

# --- Release Preparation ---
function New-ReleasePackage {
    param(
        [string]$Version,
        [string]$ReleaseNotes,
        [switch]$IsDraft
    )
    
    Write-Header "PHASE 4: Release Package Preparation"
    
    $releaseDir = Join-Path $workingDir "releases"
    if (-not (Test-Path $releaseDir)) {
        New-Item -ItemType Directory -Path $releaseDir | Out-Null
        Write-Success "Created releases directory"
    }
    
    $packageDir = Join-Path $releaseDir "v$Version"
    if (Test-Path $packageDir) {
        Remove-Item -Path $packageDir -Recurse -Force
    }
    
    New-Item -ItemType Directory -Path $packageDir | Out-Null
    Write-Success "Created release directory: v$Version"
    
    # Copy main script
    $scriptPath = Join-Path $workingDir "NetMaster.ps1"
    $signedScript = Join-Path $packageDir "NetMaster.ps1"
    Copy-Item -Path $scriptPath -Destination $signedScript
    Write-Success "Copied NetMaster.ps1"
    
    # Copy launcher
    $launcherPath = Join-Path $workingDir "Run_NetMaster.bat"
    if (Test-Path $launcherPath) {
        Copy-Item -Path $launcherPath -Destination (Join-Path $packageDir "Run_NetMaster.bat")
        Write-Success "Copied Run_NetMaster.bat"
    }
    
    # Create Release Notes
    $releaseNotesPath = Join-Path $packageDir "RELEASE_NOTES.md"
    $releaseNotesContent = @"
# LDL NetMaster v$Version

**Release Date**: $timestamp

## Release Type
$(if ($IsDraft) { "DRAFT RELEASE (Not yet published)" } else { "PUBLIC RELEASE" })

## Release Notes
$(if ($ReleaseNotes) { $ReleaseNotes } else { "No release notes provided" })

## Installation

1. Download `NetMaster.ps1`
2. Right-click `Run_NetMaster.bat` and select "Run as administrator"
   OR
3. Open PowerShell as administrator and run:
   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   .\NetMaster.ps1
   ```

## Features
- Current IP, DNS, Public IP, Gateway, IPv6 Status
- Deep Network Diagnostics
- DNS Switcher (Google, Cloudflare, Quad9, Auto)
- IPv6 Manager
- Network Reset (DNS, ARP, IP Stack, Winsock)
- Continuous Ping Monitor
- WiFi Profile Manager
- Custom Gateway Management

## System Requirements
- Windows 7 or later
- Administrator privileges
- PowerShell 3.0+

## Support
For issues, visit: https://github.com/LoveDoLove/NetMaster

---
**Generated**: $timestamp
**Version**: $Version
"@
    
    Set-Content -Path $releaseNotesPath -Value $releaseNotesContent -Encoding UTF8
    Write-Success "Created RELEASE_NOTES.md"
    
    # Create Checksums
    $checksumPath = Join-Path $packageDir "SHA256SUMS.txt"
    $checksums = Get-ChildItem $packageDir -File | ForEach-Object {
        $hash = (Get-FileHash -Path $_.FullName -Algorithm SHA256).Hash
        "$hash  $($_.Name)"
    }
    Set-Content -Path $checksumPath -Value $checksums -Encoding UTF8
    Write-Success "Generated SHA256SUMS.txt"
    
    Write-Host "`nRelease package ready at: $packageDir`n" -ForegroundColor Green
    return $packageDir
}

# --- Main Workflow ---
function Invoke-PublishingWorkflow {
    param(
        [string]$Action,
        [string]$ReleaseNotes,
        [string]$Tag,
        [switch]$SkipTests,
        [switch]$SkipSigning,
        [string]$Certificate
    )
    
    Write-Host "`n" -ForegroundColor Cyan
    Write-Header "LDL NetMaster Publishing Workflow"
    
    $currentVersion = Get-NetMasterVersion
    Write-Info "Current version: $currentVersion"
    Write-Info "Working directory: $workingDir"
    Write-Info "Timestamp: $timestamp`n"
    
    switch ($Action) {
        "compile" {
            if (-not (Invoke-Compilation)) { exit 1 }
        }
        
        "test" {
            if (-not (Invoke-Testing -SkipTests:$SkipTests)) { exit 1 }
        }
        
        "sign" {
            if (-not (Invoke-Compilation)) { exit 1 }
            if (-not (Invoke-Testing -SkipTests:$SkipTests)) { exit 1 }
            if (-not (Invoke-Signing -SkipSigning:$SkipSigning -Certificate $Certificate)) { exit 1 }
        }
        
        "draft" {
            if (-not (Invoke-Compilation)) { exit 1 }
            if (-not (Invoke-Testing -SkipTests:$SkipTests)) { exit 1 }
            
            $draftVersion = "$currentVersion-draft"
            $packageDir = New-ReleasePackage -Version $draftVersion -ReleaseNotes $ReleaseNotes -IsDraft
            Write-Success "Draft release prepared"
        }
        
        "release" {
            if (-not (Invoke-Compilation)) { exit 1 }
            if (-not (Invoke-Testing -SkipTests:$SkipTests)) { exit 1 }
            if (-not (Invoke-Signing -Certificate $Certificate)) { exit 1 }
            
            $releaseVersion = if ($Tag) { $Tag } else { $currentVersion }
            $packageDir = New-ReleasePackage -Version $releaseVersion -ReleaseNotes $ReleaseNotes -IsDraft:$false
            Write-Success "Release package created and ready for distribution"
        }
        
        "help" {
            Show-Help
        }
        
        default {
            Write-Error "Unknown action: $Action"
            Show-Help
            exit 1
        }
    }
    
    Write-Header "Workflow Complete"
    Write-Success "All phases completed successfully"
}

# --- Help Display ---
function Show-Help {
    $help = @"

LDL NetMaster Publishing Workflow
==================================

USAGE:
    .\Publish-Workflow.ps1 [Action] [Options]

ACTIONS:
    compile         Compile modular files into NetMaster.ps1
    test            Run all validation tests
    sign            Compile, test, and sign the script
    draft           Create a draft release package
    release         Full publishing workflow: compile → test → sign → package
    help            Show this help message

OPTIONS:
    -ReleaseNotes <text>        Release notes for the package
    -Tag <version>              Version tag (e.g., "v1.2.3")
    -SkipTests                  Skip test phase
    -SkipSigning                Skip code signing phase
    -Certificate <name>         Certificate name (default: "LoveDoLove LLC")

EXAMPLES:
    # Compile and run tests
    .\Publish-Workflow.ps1 compile
    .\Publish-Workflow.ps1 test

    # Full release with signing
    .\Publish-Workflow.ps1 release -ReleaseNotes "Fixed DNS switcher bug"

    # Create draft release
    .\Publish-Workflow.ps1 draft -ReleaseNotes "New IPv6 diagnostic tool"

    # Publish without tests (not recommended)
    .\Publish-Workflow.ps1 release -SkipTests

WORKFLOW PHASES:
    [1] Compilation    - Combines modular files into single distributable
    [2] Testing        - Syntax validation, file integrity checks
    [3] Signing        - Code signing with timestamped certificate
    [4] Packaging      - Creates release bundle with checksums

OUTPUT:
    Compiled script:   d:\Projects\WinProjects\NetMaster\NetMaster.ps1
    Release packages: d:\Projects\WinProjects\NetMaster\releases\v*\

REQUIREMENTS:
    - PowerShell 3.0+
    - Administrator privileges (for signing)
    - signtool.exe (from Windows SDK) for code signing
    - Valid code signing certificate

"@
    Write-Host $help -ForegroundColor Gray
}

# --- Entry Point ---
Invoke-PublishingWorkflow -Action $Action -ReleaseNotes $ReleaseNotes -Tag $Tag `
    -SkipTests:$SkipTests -SkipSigning:$SkipSigning -Certificate $Certificate
