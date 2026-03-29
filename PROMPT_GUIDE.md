# Prompt Guide - LDL NetMaster

This guide outlines the standards, best practices, and context for generating prompts and code for the **LDL NetMaster** project.

## Project Context

LDL NetMaster is a PowerShell-based network dashboard for Windows. It allows users to manage gateways, DNS, and troubleshoot connectivity.

## Required Analysis Order

- 1) Analyze the project repository and referenced projects (notably `winutil`) to gather implementation patterns and existing tooling.
- 2) Analyze all prompt files and guides in the workspace (this file, `ANALYSIS.md`, and any `.prompt.md` files) to preserve intent and history.
- 3) Apply the Rules below when authoring new prompts or making code changes. Always keep a clear history of analyses in `PROMPT_HISTORY.md` or `ANALYSIS.md`.

## Core Guidelines

### 1. Technology Stack

- **Primary Language**: **PowerShell** (Use `v5.1+` compatible syntax).
- **Launcher**: Batch files (`.bat`) are _only_ used as one-line launchers to bypass execution policies.
- **Avoid Legacy Batch**: Do not suggest writing complex logic in `.bat` files anymore. The project has migrated to PowerShell for stability.

### 2. Design Philosophy ("Friendly Horizon")

Even though this is a CLI tool, the user experience must be premium:

- **Visuals**: Use colors (Cyan for headers, Green for success, Red for errors, Yellow for warnings).
- **Clarity**: Output should be spaced out and easy to read.
- **Safety**: Always ask for confirmation before potentially destructive actions (like force-switching an unreachable gateway).
- **Diagnostics**: Provide detailed, meaningful feedback (e.g., instead of just "Failed", say "Gateway Unreachable").

### 3. Technical Rules

#### Architecture

- **Self-Elevation**: Every script _must_ check for Administrator privileges at the start and self-elevate if missing.
- **Single File**: Prefer keeping logic in `NetMaster.ps1` rather than scattering across many files, unless necessary.

#### Network Operations

- **Gateway Switching**:
  - Always **check reachability** (Ping) before switching.
  - Always **Flush ARP** (`arp -d *`) and **DNS** (`Clear-DnsClientCache`) after switching to prevent stale connections.
  - Use `Metric 10` for the default route to ensure high priority.
  - **Dual Gateway Strategy**: Configure Fiber as Primary (Metric 10) and 4G as Backup (Metric 20) for failover.
  - **Custom Gateways**: When providing tools to add custom routes manually, ensure users can also view, edit, and remove them cleanly using `Get-NetRoute` and `Remove-NetRoute`.
- **DNS Management**:
  - Apply DNS settings to **ALL** active adapters (`Status -eq "Up"`), not just "Wi-Fi" or "Ethernet" specifically, to ensure coverage.
- **IPv6**:
  - Be aware that IPv6 can bypass IPv4 gateway settings.
  - Offer options to **Enable/Disable** IPv6 via `Disable-NetAdapterBinding`.
  - Support **IPv6 DNS** (e.g., Google `2001:4860:4860::8888`) when setting DNS.

#### Error Handling

- Use `Try/Catch` blocks for all critical network cmdlets (`Set-NetRoute`, `Set-DnsClientServerAddress`).
- Suppress errors (`-ErrorAction SilentlyContinue`) only when they are benign (e.g., removing a route that doesn't exist).

### 4. Future Prompts

When requesting changes, reference these specific components:

- "Update the **Diagnostics** module..."
- "Refine the **Gateway logic**..."
- "Fix the **IPv6 leak**..."

## Main Page: Required Status Items

The main page (PowerShell UI) must display the following items:

- Current IP
- DNS
- Public IP (IPv4/IPv6)
- Gateway
- IPv6 Status

Notes: The following legacy/temporary features exist in the spec but MUST NOT be shown in the PowerShell UI (they are listed here only for planning/future reference):

- Switch to Fiber (EX510) [192.168.1.254] [Temp Remove] [Do not show in the powershell]
- Switch to 4G (c5v) [192.168.1.1] [Temp Remove] [Do not show in the powershell]
- Dual Gateway (Failover) [Primary: Fiber / Backup: 4G] [Temp Remove] [Do not show in the powershell]

When creating prompts to rewrite `NetMaster.ps1`, explicitly state "analyze repo first, then prompts" so the agent maintains the required ordering and preserves history.

## Reference: Common Commands

- **Check IP**: `Get-NetIPAddress`
- **Check Route**: `Get-NetRoute -DestinationPrefix "0.0.0.0/0"`
- **Set DNS**: `Set-DnsClientServerAddress`
- **Disable IPv6**: `Disable-NetAdapterBinding -ComponentID ms_tcpip6`

## Prompt Files Order, History & Rules

- Required analysis order (must be enforced every time):
  1. Analyze the project repository and referenced projects first (explicitly: `winutil/`).
  2. Then analyze all prompt files and guides in the workspace (`*.prompt.md`, `PROMPT_GUIDE.md`, `ANALYSIS.md`).
  3. Only after those analyses, apply the rules below and produce changes — always preserve prior analysis history in `ANALYSIS.md`.

- Always use PowerShell for implementation examples and runnable snippets. Mark PowerShell version compatibility (e.g., v5.1+ or PowerShell Core) when relevant.

- When authoring or updating prompts, include evidence of the repository analysis (files inspected, high-level patterns found) before suggesting code changes.

### Rules to apply next time

- Keep history: append any new analysis to `ANALYSIS.md` rather than replacing older notes.
- Refer to `winutil/` for patterns: modular PowerShell files, `Compile.ps1`, and safety/elevation idioms.
- Maintain the required main page items (Current IP, DNS, Public IP, Gateway, IPv6 Status) and do not show temporary legacy features in the PowerShell UI.
- For feature requests include: scope, PowerShell version, target Windows versions, and prioritized list of behaviors.

### Quick checklist for prompt authors

- Step 1: "I inspected `winutil/` and `NetMaster.ps1` — found X patterns"
- Step 2: "I inspected `*.prompt.md` files — found PUA steering rules and previous prompt history"
- Step 3: "Proposed change and verification plan (how I will test using PowerShell locally)"

Keep this section as the canonical short-form for what an agent must do before asking clarifying questions.
