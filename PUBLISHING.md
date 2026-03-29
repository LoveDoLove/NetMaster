# LDL NetMaster Publishing Guide

## Overview

The NetMaster publishing workflow provides a complete end-to-end pipeline for compilation, testing, code signing, and release distribution. This workflow is designed to match the patterns used by **winutil** while adapting to NetMaster's specific requirements.

**Key Features:**
- ✅ Automated compilation from modular files
- ✅ Multi-phase testing & validation
- ✅ Code signing with timestamped certificates
- ✅ Release package generation with checksums
- ✅ Version management
- ✅ Draft & production releases

---

## Quick Start

### 1. Compile the Project

```powershell
.\Compile.ps1
```

Output: `NetMaster.ps1` (single distributable script)

### 2. Run Tests

```powershell
.\Publish-Workflow.ps1 test
```

### 3. Full Release (Compile → Test → Sign → Package)

```powershell
.\Publish-Workflow.ps1 release -ReleaseNotes "Your release notes here"
```

---

## Architecture

### File Structure

```
NetMaster/
├── Compile.ps1                    # Bundler: modular → single script
├── sign.bat                       # Code signing orchestrator
├── Publish-Workflow.ps1           # Main publishing workflow
├── version.txt                    # Version management
│
├── functions/
│   ├── core/
│   │   ├── Get-NetMasterConfig.ps1
│   │   └── Utilities.ps1
│   ├── features/
│   │   ├── Get-NetworkStatus.ps1
│   │   ├── Manage-Gateway.ps1
│   │   ├── Set-DNS.ps1
│   │   ├── ... (other features)
│   └── ui/
│       └── Show-NetMasterUI.ps1
│
├── NetMaster.ps1                  # Generated: Main distributable
├── Run_NetMaster.bat              # Launcher
│
└── releases/
    ├── v5.0/
    ├── v5.1/
    └── ... (version folders)
```

### Compilation Process

The `Compile.ps1` script performs the following steps:

1. **Header Generation** - Embeds version, timestamp, and metadata
2. **Module Loading** - Combines all functions from `functions/` in order:
   - `functions/core/` (configuration, utilities)
   - `functions/features/` (feature implementations)
   - `functions/ui/` (user interface)
3. **Entry Point** - Adds self-elevation, console setup, and main loop
4. **Syntax Validation** - Parses compiled script for PowerShell errors
5. **Optional Signing** - Code signs if requested
6. **Output** - Single `NetMaster.ps1` (ready for distribution)

**Key Technical Decisions:**

- **UTF-8 No-BOM:** All files use ASCII/UTF-8 without BOM for PS5.1 compatibility
- **Single-File Distribution:** Eliminates dependency on folder structure
- **Modular Development:** During development, edit individual files in `functions/`
- **Automatic Versioning:** Version pulled from `version.txt` at compile time

---

## Publishing Workflow

### Phase 1: Compilation

```powershell
.\Publish-Workflow.ps1 compile
```

**What happens:**
- Reads `version.txt`
- Bundles all modular files using `Compile.ps1`
- Validates syntax
- Outputs: `NetMaster.ps1`

### Phase 2: Testing (Automated)

```powershell
.\Publish-Workflow.ps1 test
```

**Tests performed:**
1. **File Existence** - Verifies NetMaster.ps1 exists
2. **Syntax Validation** - PowerShell parser check
3. **File Size** - Warns if suspiciously small (< 5 KB)
4. **Module Integrity** - Counts embedded functions (should be 10+)

**Skip tests (not recommended):**
```powershell
.\Publish-Workflow.ps1 test -SkipTests
```

### Phase 3: Code Signing

```powershell
.\Publish-Workflow.ps1 sign
```

**Requirements:**
- Windows SDK `signtool.exe` installed
- Valid code signing certificate in your certificate store

**Certificate Setup:**

1. **View installed certificates:**
   ```powershell
   certmgr.msc
   ```

2. **Use custom certificate:**
   ```powershell
   .\Publish-Workflow.ps1 sign -Certificate "YOUR CERT NAME"
   ```

3. **Signing details:**
   - Uses SHA256 hashing
   - Includes DigiCert timestamp server (for validity beyond cert expiration)
   - Verifies signature after signing

### Phase 4: Release Packaging

```powershell
.\Publish-Workflow.ps1 release -ReleaseNotes "Bug fixes and improvements"
```

**Output structure:**
```
releases/v5.0/
├── NetMaster.ps1              # Signed script
├── Run_NetMaster.bat          # Launcher
├── RELEASE_NOTES.md           # Auto-generated notes
└── SHA256SUMS.txt             # Checksums for integrity verification
```

**Files included in release:**
- `NetMaster.ps1` - Main executable script (signed)
- `Run_NetMaster.bat` - Double-click launcher
- `RELEASE_NOTES.md` - Release notes with installation instructions
- `SHA256SUMS.txt` - SHA256 checksums for all files

---

## Version Management

### Current Version

View current version:
```powershell
Get-Content .\version.txt
```

### Updating Version

Edit `version.txt` with semantic versioning:
```
5.1
```

**Format:** `MAJOR.MINOR[.PATCH]`

**Automated Version Format:** If `version.txt` is missing, uses `yy.MM.dd`

### Version in Release Tags

```powershell
# Use git tag (recommended)
git tag v5.0
git push origin v5.0

# Or pass custom tag
.\Publish-Workflow.ps1 release -Tag "v5.0-rc1"
```

---

## Common Workflows

### Create a Draft Release (For Testing)

```powershell
.\Publish-Workflow.ps1 draft -ReleaseNotes "Testing new DNS switcher"
```

**Output:** `releases/v5.0-draft/`
- Does NOT sign the script
- Includes all release package files
- Useful for internal testing before public release

### Quick Compile & Test (No Signing)

```powershell
.\Publish-Workflow.ps1 test
```

### Full Production Release

```powershell
.\Publish-Workflow.ps1 release `
    -ReleaseNotes "- Fixed IPv6 detection`n- Improved DNS switcher stability`n- Added custom gateway CRUD" `
    -Tag "v5.1"
```

### Skip Specific Phases

```powershell
# Compile and sign, but skip tests
.\Publish-Workflow.ps1 release -SkipTests

# Compile only, no tests or signing
.\Publish-Workflow.ps1 compile
```

---

## Code Signing Details

### Why Sign?

1. **User Trust** - Signed scripts appear legitimate
2. **Compliance** - Many organizations require signed scripts
3. **Long-term Validity** - Timestamp server ensures validity beyond cert expiration
4. **Tampering Detection** - Signature breaks if script is modified

### Setup Code Signing Certificate

#### Option 1: Use Existing Organizational Certificate

```powershell
# List available certificates
certmgr.msc

# Use certificate name in signing
.\Publish-Workflow.ps1 sign -Certificate "YOUR ORG CERT NAME"
```

#### Option 2: Obtain a Code Signing Certificate

- **Commercial:** DigiCert, GlobalSign, Sectigo (~$200-400/year)
- **Free Options:** Limited; consider "Test Certificate" for development
- **Self-Signed:** For internal use only

#### Option 3: Create Test Certificate (Development Only)

```powershell
# Create self-signed certificate
New-SelfSignedCertificate -Type CodeSigning `
    -Subject "CN=NetMaster Test" `
    -CertStoreLocation "Cert:\CurrentUser\My"

# Use in publishing
.\Publish-Workflow.ps1 sign -Certificate "NetMaster Test"
```

### Signing Troubleshooting

**Error: "signtool.exe not found"**
- Install Windows SDK: https://developer.microsoft.com/windows/downloads/windows-sdk/
- Or download standalone signtool

**Error: "Certificate not found"**
```powershell
# Verify cert exists
certmgr.msc
# Use EXACT name from certificate properties
```

**Error: "Signing failed"**
- Certificate may lack private key
- Certificate may be expired
- User may lack permissions to private key

---

## Distribution

### GitHub Releases (Recommended)

1. Create release on GitHub:
   ```bash
   git tag v5.0
   git push origin v5.0
   # Then add release notes on GitHub web UI
   ```

2. Upload files from `releases/v5.0/`

### Direct Download

Create a download page that provides:
- `NetMaster.ps1` (signed)
- `RELEASE_NOTES.md`
- `SHA256SUMS.txt` (for verification)

### Verification

Users can verify integrity:
```powershell
# Compare checksums
$expected = Get-Content SHA256SUMS.txt
$actual = (Get-FileHash NetMaster.ps1 -Algorithm SHA256).Hash
$expected -contains $actual
```

### Installation Instructions for Users

```markdown
## Installation

1. Download `NetMaster.ps1`
2. Right-click `Run_NetMaster.bat` and select "Run as administrator"
   OR
3. Open PowerShell as administrator and run:
   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   .\NetMaster.ps1
   ```
```

---

## Automation (GitHub Actions)

To automate releases, create `.github/workflows/publish.yml`:

```yaml
name: Publish NetMaster

on:
  push:
    tags:
      - 'v*'

jobs:
  publish:
    runs-on: windows-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Compile
        run: .\Compile.ps1
        shell: powershell
      
      - name: Test
        run: .\Publish-Workflow.ps1 test
        shell: powershell
      
      - name: Create Release Package
        run: .\Publish-Workflow.ps1 draft
        shell: powershell
      
      - name: Upload to GitHub Release
        uses: softprops/action-gh-release@v1
        with:
          files: |
            releases/v*/*
```

---

## Troubleshooting

### "Syntax validation FAILED"

**Cause:** Error in compiled script syntax

**Solution:**
1. Check individual module files for syntax errors
2. Run PowerShell parser on each file:
   ```powershell
   Get-Command -Syntax .\functions\features\*.ps1
   ```
3. Look for common issues:
   - Unclosed braces `{}` or parentheses `()`
   - Unmatched quotes
   - Invalid PowerShell syntax

### "File size suspiciously small"

**Cause:** Compilation may have skipped files

**Solution:**
1. Verify all module files exist in `functions/`
2. Re-run `Compile.ps1` with verbose output
3. Check for errors during compilation

### "Certificate not found"

**Cause:** Signing certificate doesn't exist or name is incorrect

**Solution:**
1. List available certificates:
   ```powershell
   Get-ChildItem Cert:\CurrentUser\My | Format-Table Subject, Thumbprint
   ```
2. Use exact subject name from output
3. Verify certificate has private key (should show in certmgr.msc)

### "About to graduate" (PUA Escalation)

If stuck after multiple attempts, follow the debugging checklist:
- [ ] Read full error message (don't skim)
- [ ] Search for similar issues (GitHub Issues, Stack Overflow)
- [ ] Read raw material (official PowerShell docs)
- [ ] Verify assumptions (cert exists, path is correct, permissions OK)
- [ ] Try fundamentally different approach (different cert, different signing tool)

---

## Future Enhancements

- [ ] Automated versioning from git tags
- [ ] GitHub Actions CI/CD pipeline
- [ ] Automated release notes generation from commits
- [ ] Multi-certificate support (sign with multiple certs for distribution)
- [ ] Digital badge/indicator in compiled script
- [ ] Telemetry/usage statistics collection (opt-in)

---

## References

- **Compile Pattern:** Based on winutil's `Compile.ps1` (https://github.com/ChrisTitusTech/winutil)
- **Code Signing:** Windows Authenticode (https://docs.microsoft.com/windows/win32/seccrypto/authenticode)
- **PowerShell Best Practices:** Microsoft PowerShell Documentation (https://docs.microsoft.com/powershell/)

---

## Questions or Issues?

Refer to:
- `ANALYSIS.md` - Project analysis and history
- `PROMPT_GUIDE.md` - Development standards
- GitHub Issues - Known problems and solutions

---

**Last Updated:** 2026-03-29
**Maintained by:** LDL NetMaster Team
