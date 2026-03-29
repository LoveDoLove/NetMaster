# LDL NetMaster - Project Analysis

## Project Overview

**LDL NETMASTER** is a network management dashboard designed to easily switch between multiple internet gateways (Fiber vs. 4G Dongle), manage DNS settings, and diagnose connectivity issues.

Originally a Batch script, it has been ported to **PowerShell (v3.2)** to ensure stability, robust error handling, and access to advanced networking cmdlets.

## Architecture

- **Core Script**: `NetMaster.ps1` (PowerShell)
  - Handles all logic, UI, and network operations.
  - Self-elevates to Administrator privileges.
- **Launcher**: `Run_NetMaster.bat`
  - A simple wrapper to bypass execution policies and launch the PowerShell script via double-click.

## Key Technical Decisions

### 1. PowerShell vs. Batch

The migration to PowerShell was driven by:

- **Stability**: The Batch script would unexpectedly close during complex operations (like `netsh` calls).
- **Advanced Cmdlets**: PowerShell offers native cmdlets like `Set-DnsClientServerAddress` and `Get-NetRoute`, which are more reliable than parsing text output from legacy CLI tools.
- **Data Handling**: Objects (e.g., from `Get-NetAdapter`) are easier to manipulate than text streams.

### 2. Networking Logic

- **Gateway Switching**:
  - **Method**: The script manipulates the IPv4 default route (`0.0.0.0/0`).
  - **Process**:
    1. Ping target gateway to ensure reachability.
    2. Delete existing default route.
    3. Add new default route with `Metric 10` (High Priority).
    4. **Flush**: Clears DNS cache and ARP table to prevent stale connections.
- **DNS Management**:
  - Uses `Set-DnsClientServerAddress` to apply settings to _all_ active adapters (Wi-Fi and Ethernet) simultaneously, ensuring the setting "sticks" regardless of connection type.
- **IPv6 Handling**:
  - **Issue**: Public IP checks often showed the wrong IP even after switching Gateways because IPv6 traffic bypasses the IPv4 route changes.
  - **Solution**: Added a feature to **Disable IPv6** on all adapters (`Disable-NetAdapterBinding`), forcing traffic through the controlled IPv4 gateway.

## Feature Breakdown

| Feature              | Description                                | Technical Implementation                                           |
| :------------------- | :----------------------------------------- | :----------------------------------------------------------------- |
| **Switch to Fiber**  | Sets Gateway to `192.168.1.254`            | `route add ...`, ARP flush, Ping check                             |
| **Switch to 4G**     | Sets Gateway to `192.168.1.1`              | `route add ...`, ARP flush, Ping check                             |
| **Dual Gateway**     | Primary: Fiber (10), Backup: 4G (20)       | Active/Standby Failover logic                                      |
| **Deep Diagnostics** | Shows IP, DNS, Public IP (v4/v6), Latency  | `Get-NetIPAddress`, `Invoke-WebRequest` (ipify), `Test-Connection` |
| **Network Reset**    | Refreshes connection                       | `ipconfig /release`, `/renew`, `/flushdns`                         |
| **DNS Switcher**     | Google/Cloudflare (v4+v6) / DHCP           | `Set-DnsClientServerAddress` (Dual stack)                          |
| **Wi-Fi Passwords**  | Lists profiles and reveals keys            | Parses `netsh wlan show profiles` output                           |
| **Continuous Ping**  | Monitors stability                         | Legacy `ping.exe -t` (simple visual feedback)                      |
| **IPv6 Manager**     | Enable/Disable IPv6                        | `Enable/Disable-NetAdapterBinding -ComponentID ms_tcpip6`          |
| **Custom Gateways**  | Add, remove, edit, and list default routes | Uses `route add` and `Remove-NetRoute` with user-defined metrics   |

## Current State

- **Version**: 3.2
- **Status**: Stable. Public IP detection improved with dual v4/v6 checks and IPv6 disable toggle.
- **Known Issues**: None active.

## Recent Analysis (summary)

- Date: 2026-03-25
- Actions performed:
  - Reviewed workspace `winutil` README and structure to align patterns and build practices (winutil uses a Compile.ps1 and modular PS files).
  - Read existing prompt guidance in `PROMPT_GUIDE.md` and updated it to require the analysis order: (1) repo, (2) prompt files, (3) apply rules and keep history.
  - Added Main Page required status items and noted temporary features that must not show in the PowerShell UI.

## Next steps (for rewriting `NetMaster.ps1`)

1. Use PowerShell-centric design: prefer `Get-Net*`/`Set-Net*` cmdlets, `Try/Catch`, and self-elevation patterns.
2. Reference `winutil` patterns (modular files + `Compile.ps1`) when refactoring — consider a similar modular layout and a build/compile step to produce a single distributable `NetMaster.ps1`.
3. When requesting actual code rewrites, provide a prioritized feature list and any constraints (e.g., supported PowerShell version, target Windows versions).

## Prompt Files Analysis (new entries)

- `pua.prompt.md` (PUA Universal Motivation Engine): this steering file enforces a proactive methodology and analysis ordering. It mandates exhaustive investigation, switching approaches when blocked, and preserving analysis history. The PUA file is an instruction-layer for agents and should be preserved in full inside prompt-history entries.

- `PROMPT_GUIDE.md`: contains standards and the required analysis order. It must be consulted after repository inspection. Updated to include an explicit short checklist the agent must output before asking user questions.

## Rules & Actions to Apply Next Time (preserve history)

1. Analyze projects first — explicitly open and read `winutil/` to learn modular layout, `Compile.ps1` patterns, and any helper functions (e.g., `Get-WinUtil*` helpers).
2. After code analysis, analyze prompt files in this order: `pua.prompt.md`, `PROMPT_GUIDE.md`, then `ANALYSIS.md` (append-only).
3. Use PowerShell for all runnable examples; note the minimum supported PowerShell version.
4. Keep a running history section in `ANALYSIS.md` (append a dated entry each time). Do not delete historical entries.
5. When proposing code changes, provide a verification plan (how to run and test in PowerShell), and list potential side-effects (e.g., IPv6 behavior, DNS caching, adapter metrics).

### Better prompt next time — concise checklist for authors

- Start with: "I reviewed `winutil/` and these files: [list files]. Key findings: [1-3 bullets]."
- Then: "I reviewed prompt files: `pua.prompt.md`, `PROMPT_GUIDE.md`, `ANALYSIS.md`. Key steering rules: [one-liner]."
- Then: "Proposed change: [short description]. Verification: [PowerShell verification steps]."
- Finally: "History: appended to `ANALYSIS.md` on YYYY-MM-DD by [agent name]."

All new analyses must be appended with a date and short signature so the history is traceable.

---

## Analysis Entry — 2026-03-29 (Antigravity / v5.0 Rewrite)

### Actions Performed

1. **Reviewed `winutil/`**: Inspected `Compile.ps1` (modular dot-source + single file compile pattern), `Invoke-WPFFixesNetwork.ps1` (winsock/winhttp/IP reset via `Start-Process netsh`). Key patterns: `Invoke-*` function naming, `Try/Catch` everywhere, progress tracking.

2. **Reviewed prompt files**: `PROMPT_GUIDE.md` (analysis order, Friendly Horizon design philosophy, PowerShell-first rules), `ANALYSIS.md` (history of decisions, append-only rule).

3. **Identified v4.0 issues**:
   - Fiber/4G/Dual GW still showing in menu (spec: TEMP REMOVE)
   - DNS Switcher only had 3 options; spec requires Quad9 + CF+Google combo
   - Main page had no live network status (spec requires IP, DNS, Public IP, Gateway, IPv6 Status)
   - Network Reset missing winsock/proxy/IP stack reset (winutil pattern)
   - Continuous Ping used raw `ping.exe -t` with no UX
   - Single monolithic file made features hard to isolate

4. **Implemented v5.0** (modular, winutil-inspired structure):

### New File Structure

```
NetMaster.ps1                          (entry point, self-elevation, dot-source loader)
functions/
  core/
    Get-NetMasterConfig.ps1            (singleton config hashtable)
    Utilities.ps1                      (Write-NM, Wait-Key, Invoke-ApiUrl, Get-ActiveAdapters, Show-SectionHeader)
  features/
    Get-NetworkStatus.ps1              (live status: IP, GW, DNS, IPv6, public IP via parallel jobs)
    Manage-Gateway.ps1                 (Switch-Gateway, Clear-DefaultRoutes - internal, not in menu)
    Set-DNS.ps1                        (Set-DNSConfig, Menu-DNS - 5 providers)
    Manage-IPv6.ps1                    (Set-IPv6State, Menu-IPv6 - shows per-adapter live state)
    Get-DeepDiagnostics.ps1            (Menu-Diagnostics - 3-target latency with color thresholds)
    Invoke-NetworkReset.ps1            (6-step winsock+proxy+ip+dns+arp+renew)
    Invoke-ContinuousPing.ps1          (PS loop, timestamps, live loss%, graceful Ctrl+C + summary)
    Get-WifiProfiles.ps1               (Menu-WifiProfiles)
    Manage-CustomGateway.ps1           (Menu-CustomGateway - CRUD for 0.0.0.0/0 routes)
  ui/
    Show-NetMasterUI.ps1               (Show-NetMasterUI live dashboard panel, Show-MainMenu)
```

### Key Technical Decisions

- **UTF-8 no-BOM safe**: All box-drawing chars use `[char]0xNNNN` runtime escapes so files can be saved as ASCII and parsed safely by PS 5.1 without requiring BOM.
- **Parallel Public IP fetch**: `Get-NetworkStatus` uses `Start-Job` + `Wait-Job -Timeout 5` to fetch IPv4 and IPv6 public IP concurrently, keeping dashboard load time under 5s.
- **winutil network reset pattern**: `Invoke-NetworkReset` mirrors `Invoke-WPFFixesNetwork.ps1` using `Start-Process -Wait -NoNewWindow` for each netsh command.
- **Temp-removed features**: Fiber/4G/DualGW gateway switch logic preserved in `Manage-Gateway.ps1` for future re-enablement but NOT referenced from main menu per spec.
- **Menu renumbered**: [1] Diagnostics [2] DNS [3] IPv6 [4] Reset [5] Ping [6] WiFi [7] Custom GW [0] Exit

### Verification

- Full PS parser syntax check: all 13 files CLEAN (zero errors).
- Pattern search confirmed: FIBER, 4G DONGLE, DUAL GATEWAY, EX510, C5v absent from `NetMaster.ps1` and UI module.

### Next Steps

- Re-enable Fiber/4G/Dual GW options by adding calls back to `Switch-Gateway` in the main loop (just add cases to the switch and a menu entry in `Show-MainMenu`) when spec allows.
- Consider adding a `Compile.ps1` (like winutil) to bundle all modules into a single distributable `NetMaster.dist.ps1`.

