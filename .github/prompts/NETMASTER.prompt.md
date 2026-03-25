# NETMASTER Prompts - Guidance for rewriting and tasking

This prompt file captures the exact expectations when asking an agent (or a developer) to analyze and rewrite `NetMaster.ps1` or related assets.

Required order of actions for every request:
1. Analyze the repository (read code, build scripts, and referenced projects such as `winutil`).
2. Analyze the prompt files and guides in the repo (this file, `PROMPT_GUIDE.md`, `ANALYSIS.md`) and preserve history of analyses.
3. Produce a plan and then implement changes (or generate code) using PowerShell only unless explicitly instructed otherwise.

Constraints and hard rules:
- Use PowerShell (v5.1+) idioms and cmdlets (`Get-NetAdapter`, `Get-NetRoute`, `Set-DnsClientServerAddress`, etc.).
- Do NOT modify existing project source files unless explicitly requested — this prompt file is to guide development and future rewrites.
- Reference `winutil` for modular layout and the `Compile.ps1` pattern if proposing multi-file refactors.
- Main UI must display: Current IP, DNS, Public IP (v4/v6), Gateway, IPv6 Status.
- The following items are for planning only and must NOT be shown in the PowerShell UI: Switch to Fiber, Switch to 4G, Dual Gateway (marked as Temp Remove).

What to include in responses when asked to rewrite:
- A short repository analysis summary (what files/functions matter, any gotchas).
- A step-by-step implementation plan (small incremental commits / patches).
- PowerShell-focused code snippets and a test plan (how to run them on Windows).
- A rollback and safety checklist (self-elevation checks, confirmations before destructive ops).

"Better prompt next time" checklist (include with every task):
- Which files did you read (list path + short note)?
- Which external projects did you reference (e.g., `winutil`)?
- Target PowerShell version and Windows versions.
- Priority list of features to implement.
- Any non-obvious assumptions (e.g., privileged access required).

History and audit:
- Append any analysis summaries to `ANALYSIS.md` and `PROMPT_HISTORY.md` (create if missing) to preserve prior reasoning.

Example starter prompt a user can give when they want a rewrite:

"Analyze the repo and `winutil`, then produce a PowerShell refactor plan to modularize `NetMaster.ps1` into a compiled single `NetMaster.ps1` using a `Compile.ps1` pattern. Keep Main Page UI items (Current IP, DNS, Public IP, Gateway, IPv6 Status). Don't change runtime scripts yet — only provide the plan and sample modules. Include a 'better prompt next time' checklist."
