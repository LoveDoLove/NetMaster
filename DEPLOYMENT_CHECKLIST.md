# NetMaster Publishing Workflow - Deployment Checklist

This checklist guides you through setting up and using the NetMaster publishing workflow for the first time.

---

## Pre-Deployment Setup (One-Time)

### 1. Verify Development Environment

```powershell
# Check PowerShell version (should be 5.1+)
$PSVersionTable.PSVersion

# Check Git is available
git --version

# Clone the repository (if not already done)
git clone https://github.com/LoveDoLove/NetMaster.git
cd NetMaster
```

**Status**: ☐ Complete

### 2. Verify All Module Files Exist

```powershell
# Check core functions
Test-Path "functions\core\Get-NetMasterConfig.ps1"
Test-Path "functions\core\Utilities.ps1"

# List all feature modules (should be 9+)
Get-ChildItem "functions\features" -Filter "*.ps1" | Measure-Object

# Check UI module
Test-Path "functions\ui\Show-NetMasterUI.ps1"
```

**Expected Output:**
```
Count      : 9
Name       :
```

**Status**: ☐ Complete

### 3. Initial Compilation Test

```powershell
# Test compile without signing
.\Compile.ps1

# Verify output exists and is reasonable size
Get-Item NetMaster.ps1 | Select-Object Length
# Should be ~50-80 KB
```

**Expected Output:**
```
✓ Syntax validation PASSED

Compilation complete:
  File: NetMaster.ps1
  Size: XX.XX KB
  Version: 5.0
```

**Status**: ☐ Complete

### 4. Test Launcher

```powershell
# Test running compiled script
.\NetMaster.ps1

# Should display dashboard (press Ctrl+C to exit)
```

**Status**: ☐ Complete

---

## Code Signing Setup (Optional but Recommended)

### 5. Check for signtool.exe

```powershell
# Verify signtool is available
where signtool.exe

# If not found, install Windows SDK
# Download: https://developer.microsoft.com/windows/downloads/windows-sdk/
```

**Status**: ☐ Complete

### 6. Set Up Code Signing Certificate

**Option A: Use Existing Organizational Certificate**

```powershell
# List installed certificates
certmgr.msc

# Find your code signing cert, note the EXACT name
# Use when signing:
.\Publish-Workflow.ps1 sign -Certificate "YOUR EXACT CERT NAME"
```

**Status**: ☐ Complete

**Option B: Create Self-Signed Test Certificate**

```powershell
# Create test certificate (development use only)
New-SelfSignedCertificate -Type CodeSigning `
    -Subject "CN=NetMaster Test" `
    -CertStoreLocation "Cert:\CurrentUser\My" `
    -NotAfter (Get-Date).AddYears(1)

# Verify it was created
Get-ChildItem Cert:\CurrentUser\My | Where-Object {$_.Subject -match "NetMaster"}

# Use when signing:
.\Publish-Workflow.ps1 sign -Certificate "NetMaster Test"
```

**Status**: ☐ Complete

---

## GitHub Setup (Optional but Recommended for CI/CD)

### 7. Push Workflow File to GitHub

If using GitHub for releases:

```powershell
# Stage the GitHub Actions workflow
git add .github/workflows/publish.yml
git commit -m "Add: Publishing workflow for GitHub Actions"
git push origin main

# Verify workflow file is accessible
# https://github.com/LoveDoLove/NetMaster/blob/main/.github/workflows/publish.yml
```

**Status**: ☐ Complete

### 8. Test GitHub Actions Workflow

```powershell
# Create a test tag
git tag v5.0-test

# Push tag to trigger workflow
git push origin v5.0-test

# Monitor workflow
# https://github.com/LoveDoLove/NetMaster/actions
# (Find "Publish NetMaster Release" workflow)

# If successful, delete test tag
git tag -d v5.0-test
git push origin :refs/tags/v5.0-test
```

**Status**: ☐ Complete

---

## First Production Release

### 9. Pre-Release Code Review

- [ ] All feature code reviewed and approved
- [ ] Version number updated in `version.txt`:
  ```powershell
  Set-Content version.txt "5.1"
  ```
- [ ] All tests pass locally:
  ```powershell
  .\Publish-Workflow.ps1 test
  ```
- [ ] Commit all changes:
  ```powershell
  git add .
  git commit -m "Release v5.1"
  git push origin main
  ```

**Status**: ☐ Complete

### 10. Create Release Package (Local)

```powershell
# Option A: Create draft release first (for testing)
.\Publish-Workflow.ps1 draft -ReleaseNotes "First production release"

# Option B: Full production release
.\Publish-Workflow.ps1 release `
    -ReleaseNotes "- New DNS switcher`n- Improved diagnostics`n- IPv6 fixes" `
    -Tag "v5.1"
```

**Expected Output:**
```
Compilation complete:
  File: NetMaster.ps1
  Size: XX.XX KB
  Version: 5.1

✓ Syntax validation PASSED
✓ All tests PASSED
✓ Code signing completed

Release package ready at: d:\...\releases\v5.1\
```

**Verify output files:**
```powershell
Get-ChildItem "releases\v5.1\" -File
# Should contain: NetMaster.ps1, Run_NetMaster.bat, RELEASE_NOTES.md, SHA256SUMS.txt
```

**Status**: ☐ Complete

### 11. Push Git Tag

```powershell
# Create git tag (triggers GitHub Actions if configured)
git tag v5.1
git push origin v5.1

# This will trigger .github/workflows/publish.yml automatically
# If not using GitHub Actions, skip this step
```

**Status**: ☐ Complete

### 12. Create GitHub Release (If Using GitHub)

Visit: https://github.com/LoveDoLove/NetMaster/releases

1. Click "Create a new release"
2. Tag: `v5.1`
3. Title: `NetMaster v5.1`
4. Upload files from `releases/v5.1/`:
   - NetMaster.ps1
   - Run_NetMaster.bat
   - RELEASE_NOTES.md
   - SHA256SUMS.txt
5. Click "Publish release"

**Status**: ☐ Complete

### 13. User Verification Instructions

Send users this verification command:

```powershell
# Download SHA256SUMS.txt from release
# In PowerShell, run:

$expected = (Select-String "NetMaster.ps1" SHA256SUMS.txt).Line -split '\s+' | select -first 1
$actual = (Get-FileHash NetMaster.ps1 -Algorithm SHA256).Hash
if ($expected -eq $actual) {
    Write-Host "✓ Checksum verified - file is authentic" -ForegroundColor Green
} else {
    Write-Host "✗ Checksum mismatch - file may be corrupt" -ForegroundColor Red
}
```

**Status**: ☐ Complete

---

## Ongoing Release Workflow

After first release, use this process for all future releases:

### Recurring Release Steps

```powershell
# 1. Make code changes and test locally
# ... make changes, test, commit ...

# 2. Update version
$newVersion = "5.2"
Set-Content version.txt $newVersion
git add version.txt
git commit -m "Bump version to $newVersion"

# 3. Create release
.\Publish-Workflow.ps1 release `
    -ReleaseNotes "Release notes here" `
    -Tag "v$newVersion"

# 4. Push to GitHub
git push origin main v$newVersion

# 5. Verify release was created on GitHub (if using GitHub Actions):
# https://github.com/LoveDoLove/NetMaster/releases
```

**Total time**: ~5 minutes per release

---

## Troubleshooting

### Issue: "Compile.ps1 not found"

```powershell
# Verify you're in the NetMaster directory
Get-Location

# Should be: ...\NetMaster

# If not, cd there:
cd C:\Path\To\NetMaster
```

### Issue: "Syntax validation FAILED"

```powershell
# Check each module file
Get-Command -Syntax .\functions\features\*.ps1

# Look for errors in output
# Fix any syntax errors in the modules
```

### Issue: "signtool.exe not found"

```powershell
# Install Windows SDK:
# https://developer.microsoft.com/windows/downloads/windows-sdk/

# Or skip signing with -SkipSigning:
.\Publish-Workflow.ps1 release -SkipSigning
```

### Issue: "Certificate not found"

```powershell
# List certificates
Get-ChildItem Cert:\CurrentUser\My | Format-Table Subject

# Use the EXACT subject name:
.\Publish-Workflow.ps1 sign -Certificate "EXACT NAME FROM ABOVE"
```

---

## Quick Reference

| Task | Command |
|------|---------|
| Quick compile | `.\Compile.ps1` |
| Test only | `.\Publish-Workflow.ps1 test` |
| Draft release | `.\Publish-Workflow.ps1 draft` |
| Full release | `.\Publish-Workflow.ps1 release` |
| Show help | `.\Publish-Workflow.ps1 help` |
| List versions | `Get-ChildItem releases\` |
| Test script | `.\NetMaster.ps1` |

---

## Document References

- **Full Guide**: `PUBLISHING.md` (comprehensive with all details)
- **Quick Ref**: `PUBLISHING_QUICKREF.md` (1-page cheat sheet)
- **Project Analysis**: `ANALYSIS.md` (implementation history)
- **Development Guide**: `PROMPT_GUIDE.md` (coding standards)

---

## Support

If you encounter issues:

1. Check `PUBLISHING_QUICKREF.md` troubleshooting section
2. Review `PUBLISHING.md` for detailed explanations
3. Check `ANALYSIS.md` for workflow implementation details
4. Verify all prerequisite files exist in `functions/` directory

---

**Checklist Status**: Track your progress above with ☐ markers

**Setup Time**: ~15-30 minutes (one-time)
**Release Time**: ~5 minutes (recurring)

**Created**: 2026-03-29
**Last Updated**: 2026-03-29
