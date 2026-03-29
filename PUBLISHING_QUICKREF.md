# NetMaster Publishing - Quick Reference

## Pre-Release Checklist

- [ ] All code changes committed to `main` branch
- [ ] Update `version.txt` with new version number
- [ ] Verify all `functions/*.ps1` files are syntactically correct
- [ ] Test manually: `.\Run_NetMaster.bat` (double-click)
- [ ] Test from PowerShell: `.\NetMaster.ps1`
- [ ] Update release notes (tested features, bug fixes, known issues)
- [ ] Code review completed
- [ ] Git tag created: `git tag v5.x`

## One-Command Release

```powershell
# Full release pipeline (compile → test → sign → package)
.\Publish-Workflow.ps1 release -ReleaseNotes "Your release notes"
```

## Step-by-Step Manual Release

```powershell
# Step 1: Compile all modules into single script
.\Compile.ps1

# Step 2: Run all validation tests
.\Publish-Workflow.ps1 test

# Step 3: Code sign the script
.\Publish-Workflow.ps1 sign

# Step 4: Create release package with checksums
.\Publish-Workflow.ps1 draft
```

## Quick Commands

| Task | Command |
|------|---------|
| Compile | `.\Compile.ps1` |
| Test | `.\Publish-Workflow.ps1 test` |
| Sign | `.\Publish-Workflow.ps1 sign` |
| Draft Release | `.\Publish-Workflow.ps1 draft` |
| Full Release | `.\Publish-Workflow.ps1 release` |
| Help | `.\Publish-Workflow.ps1 help` |

## Output Locations

| Phase | Output |
|-------|--------|
| Compilation | `./NetMaster.ps1` |
| Tests | Console output |
| Release Package | `./releases/v{VERSION}/` |
| Checksums | `./releases/v{VERSION}/SHA256SUMS.txt` |
| Release Notes | `./releases/v{VERSION}/RELEASE_NOTES.md` |

## File Structure for Distribution

Package a release with:
```
NetMaster-v5.0/
├── NetMaster.ps1           ← Main signed executable
├── Run_NetMaster.bat       ← User launcher
├── RELEASE_NOTES.md        ← Release info
├── SHA256SUMS.txt          ← Integrity check
└── INSTALL.md              ← Installation guide
```

## Common Issues

### Syntax Error During Compilation
```powershell
# Check individual files
Get-Command -Syntax .\functions\features\*.ps1
```

### Certificate Not Found
```powershell
# List certificates
certmgr.msc
# Use EXACT name from certificate
.\Publish-Workflow.ps1 sign -Certificate "EXACT CERT NAME"
```

### File Size Too Small
- Verify all `functions/` files exist
- Check for errors during compilation
- Rerun `Compile.ps1`

## GitHub Release Publishing

After local testing:
```powershell
# Tag release
git tag v5.1
git push origin v5.1

# Trigger GitHub Actions workflow
# (If configured at .github/workflows/publish.yml)
```

## User Download & Installation

Users should:
1. Download `NetMaster.ps1` from release page
2. Run `Run_NetMaster.bat` as administrator
   OR
3. Open PowerShell as admin and run:
   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   .\NetMaster.ps1
   ```

## Verify Integrity (For Users)

```powershell
$expected = Select-String "NetMaster.ps1" .\SHA256SUMS.txt | % { $_.Line -split '\s+' | select -first 1 }
$actual = (Get-FileHash NetMaster.ps1 -Algorithm SHA256).Hash
if ($expected -eq $actual) { Write-Host "✓ Valid" } else { Write-Host "✗ Invalid" }
```

## Rollback (If Release Issues Found)

```powershell
# Delete bad tag
git tag -d v5.1
git push origin :refs/tags/v5.1

# Delete release on GitHub (web UI)

# Fix code and re-release
git tag v5.1.1
```

## Reference Files

- **Compilation:** `Compile.ps1`
- **Signing:** `sign.bat`
- **Workflow:** `Publish-Workflow.ps1`
- **Version:** `version.txt`
- **Full Docs:** `PUBLISHING.md`
- **CI/CD:** `.github/workflows/publish.yml`

---

**Last Updated:** 2026-03-29
**Part of:** LDL NetMaster Publishing Workflow
