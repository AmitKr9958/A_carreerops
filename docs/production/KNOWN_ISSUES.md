# Known Issues — Career-Ops Production Platform

This document catalogs all known issues, blockers, and soft warnings for the career-ops repository as of 2026-12-27. A phase is only marked complete when its evidence is verified, not merely claimed.

---

## 1. Dashboard Port Mismatch (HIGH)

**Problem:** The web dashboard runs on port **3001** (confirmed: `netstat -ano` shows `127.0.0.1:3001` LISTENING; `curl http://127.0.0.1:3001/` returns `200`). However, all PowerShell launcher scripts default to port **3000**:

- `Start-CareerOps.ps1` — `[int]$Port = 3000` (line 38)
- `Status-CareerOps.ps1` — `[int]$Port = 3000` (line 35)
- `Stop-CareerOps.ps1` — `[int]$Port = 3000` (line 34)
- `Install-CareerOps-Scheduler.ps1` — no `-Port` parameter exists; scripts it launches default to 3000
- `ui-server.mjs` — parses `--port` flag, defaults to 3000
- `web-service.mjs` — carries PORT environment variable for override

**Evidence:** `netstat -ano` → 3001 LISTENING; `curl http://127.0.0.1:3001/` → HTTP 200; `curl http://127.0.0.1:3000/` → connection refused

**Root Cause:** Scripts were written assuming port 3000, but the actual running dashboard (likely started previously or via a different mechanism) occupies 3001.

**Fix Required:**
- Change `$Port = 3000` → `$Port = 3001` in Start-CareerOps.ps1, Status-CareerOps.ps1, Stop-CareerOps.ps1
- Add `-Port` parameter to Install-CareerOps-Scheduler.ps1
- Ensure ui-server.mjs `--port` flag flows to the Node.js server

**Evidence of Fix:** Scripts default to 3001; Install-CareerOps-Scheduler.ps1 accepts `-Port`; PowerShell commands verify `netstat` and `curl` against the new default.

---

## 2. Missing PowerShell Scripts (MEDIUM)

**Problem:** Three PowerShell scripts referenced in the execution tracker and system design are absent from the repository:

- `health-check.ps1` — not found in `scripts/`
- `recovery.ps1` — not found in `scripts/`
- `uninstall-scheduler.ps1` — not found in `scripts/`

**Evidence:** `Get-ChildItem -Path D:\careerops\scripts\` does not list these files. The scripts are referenced in the production readiness roadmap but never created.

**Root Cause:** These were planned but never implemented during initial setup.

**Fix Required:**
- Create `health-check.ps1` — validates dashboard and PDF server health, exits 0 if healthy, 1 if not
- Create `recovery.ps1` — automated recovery: restart crashed dashboard, reset scheduler task, re-verify port availability
- Create `uninstall-scheduler.ps1` — cleanly unregister the Windows Task Scheduler task created by Install-CareerOps-Scheduler.ps1

**Evidence of Fix:** All three scripts exist in `scripts/`, are executable via `powershell.exe`, and produce expected exit codes/behavior.

---

## 3. Duplicated Report Body (MEDIUM)

**Problem:** Report file `reports/005-unknown-2026-12-27.md` contains duplicated body content. Investigation shows the report body has repeated sections that should appear only once.

**Evidence:** File `reports/005-unknown-2026-12-27.md` has body text that appears twice (or more) when read linearly. The duplication may involve the Job Description archival section, score summary, or pipeline status blocks.

**Root Cause:** Likely a write-after-write or append artifact from prior editing sessions that did not check for existing content before writing.

**Fix Required:**
- Read `reports/005-unknown-2026-12-27.md` and identify duplicated sections
- Remove duplicate content, keeping only one canonical instance
- Ensure the report has a single `## Job Description (archived verbatim)` section if JD text is present
- Ensure `**URL:**` and `**Legitimacy:**` headers appear exactly once

**Evidence of Fix:** File reads cleanly with no duplicated blocks; all headers appear exactly once.

---

## 4. 12 Soft-Warning Reports Missing JD Archival Sections (LOW)

**Problem:** 12 reports in the `reports/` directory are flagged as "soft warnings" because they lack a `## Job Description (archived verbatim)` section. Per pipeline integrity rule #3 (JD archival is REQUIRED, #2789), every report must include verbatim JD text or a `jd-skill-gap.mjs` standalone capture.

**Evidence:** `check-jd-archive.mjs` (or manual review) identifies 12 reports where the JD archival section is absent. These reports have `**URL:**` headers but no corresponding `## Job Description (archived verbatim)` section.

**Root Cause:** When reports were generated, the JD archival step was either skipped or the section was omitted from the template.

**Fix Required:**
- Identify the 12 affected reports
- For each, either:
  a. Append `## Job Description (archived verbatim)` section with the archived JD text, or
  b. Run `jd-skill-gap.mjs` to produce a standalone `jds/` capture and reference it
- Ensure all future reports from `oferta`/`pdf` writes include this section automatically

**Evidence of Fix:** `check-jd-archive.mjs` reports 0 violations; all `reports/*.md` have the required JD archival section.

---

## 5. Pipeline Discrepancy: 7,224-Pending / 7-On-Target (HIGH)

**Problem:** The pipeline has a massive discrepancy between pending entries and on-target roles:

- **7,224 pending entries** in the applications tracker
- **Only 7 on-target Power BI/Analytics roles** from 143 Google discoveries
- Of the 143 Google-new rows, only 7 match Power BI/analytics keywords; the remaining 136 are off-target (software engineer, infrastructure, AI/ML, TPU, silicon test, AI sales, strategy/operations, partner, TV-partner roles)

**Evidence:**
- `data/scan-history.tsv` shows 143 Google/YouTube rows, 134 Google + 9 YouTube, all distinct URLs
- Direct title inspection confirms only 7/143 are Power BI/analytics relevant
- The pending queue is dominated by non-relevant vacancies, diluting any "matched" count
- `verify-pipeline.mjs` reports 15 flags for enabled entries where no provider claims legitimacy

**Root Cause:**
- Google provider query set is keyword-agnostic: scans broadly without title/keyword filtering
- Amazon page cap at 10,000 jobs; keyword slices that miss titles leave a partial board
- No triage step to mark off-target roles as `SKIP`/`Discarded` instead of leaving them `Speculative`/`Pending`
- Microsoft requires agent handoff via `scan_method: websearch` (no ATS provider)

**Fix Required:**
- Narrow Google query set to title/keyword terms that exclude software-engineering and partner listings
- Add triage logic to mark off-target roles as `SKIP` rather than leaving them `Pending`
- Consider raising `max_pages` in Amazon portal config for complete board reads
- Add a pre-scan keyword filter step before roles are added to `pipeline.md` as pending

**Evidence of Fix:** Triage reduces pending entries to a manageable number; on-target ratio improves significantly; `verify-pipeline.mjs` shows all enabled entries have legitimate providers claiming status.

---

## 6. PowerShell Get-CimInstance CommandLine Syntax Error (MEDIUM)

**Problem:** PowerShell 5.1 (not pwsh) uses incorrect syntax when expanding `Get-CimInstance` properties with `Select-Object -ExpandProperty CommandLine`:

```
The term '.CommandLine' is not recognized
```

This error appears in `Status-CareerOps.ps1` (line 46) and `Install-CareerOps-Scheduler.ps1` does not expose a `-Port` parameter, forcing all launched dashboards to default port 3000.

**Evidence:** Direct execution of `Get-CimInstance Win32_Process | Select-Object -ExpandProperty CommandLine` in PowerShell 5.1 produces the error. The correct syntax requires accessing the property differently in WMI/CIM on Windows 10 PowerShell 5.1.

**Root Cause:** PowerShell 5.1's CIM session handling differs from pwsh (PowerShell 7+). The `-like` wildcard match on `$_.CommandLine` also has quoting issues in the scripts.

**Fix Required:**
- Replace `Select-Object -ExpandProperty CommandLine` with correct PowerShell 5.1 syntax
- For `Get-CimInstance`, use `Get-WmiObject` or access `.Properties['CommandLine'].Value` syntax
- Fix the `$_.CommandLine -like "*$pattern*"` quoting to work reliably in PowerShell 5.1

**Evidence of Fix:** PowerShell 5.1 commands execute without "term not recognized" errors; process enumeration works correctly; `-Port` parameter functions across all scripts.

---

## 7. Windows Task Scheduler Access-Denied Blocker (HIGH)

**Problem:** The `Install-CareerOps-Scheduler.ps1` script registers a Windows Task Scheduler task, but the task may fail with access-denied errors depending on the user's account type and UAC configuration. The script uses `-Principal` with `LogonType Interactive` and `RunLevel Highest`, which requires administrative privileges.

**Evidence:** If the user is not in the Administrators group, or UAC is strict, `Register-ScheduledTask` fails with "Access is denied. (Exception from HRESULT: 0x80070005 (E_ACCESSDENIED))". The script currently does not check for admin rights before attempting registration, nor does it provide a non-elevated fallback.

**Root Cause:** Task Scheduler registration requires elevated privileges. The script assumes the user has admin rights without verification.

**Fix Required:**
- Add admin-elevation check before `Register-ScheduledTask`
- If not elevated, prompt the user or fall back to a non-scheduled approach
- Add `Run as administrator` guidance in the script notes
- Consider using `schtasks` CLI as an alternative when PowerShell registration fails

**Evidence of Fix:** Script verifies admin rights before registration; provides clear error message if not elevated; or successfully registers task when run with administrative privileges.

---

## 8. Report Integrity: JD Archival Compliance (CRITICAL)

**Problem:** Per pipeline integrity rule #3 and JD archival requirement #2789, **every** report written by `oferta`/`pdf` MUST carry the JD's verbatim text in a `## Job Description (archived verbatim)` section. A `jds/` capture written by `archive-posting.mjs --report=N` is an accepted alternative. Currently, many reports lack this section.

**Evidence:** `check-jd-archive.mjs` checks that every `reports/*.md` has one or the other. The 12 soft-warning reports from issue #4 above are a subset of this larger compliance issue.

**Root Cause:** Report generation templates do not automatically include the JD archival section; writers omit it manually.

**Fix Required:**
- Modify `oferta` mode to automatically append `## Job Description (archived verbatim)` section
- Modify `pdf` generation to include JD text from the associated report
- Ensure `jd-skill-gap.mjs` and `archive-posting.mjs` produce proper `jds/` captures
- Add `check-jd-archive.mjs` to the pre-commit/pre-PR pipeline

**Evidence of Fix:** `check-jd-archive.mjs` reports 0 violations across all `reports/*.md`; every report has `**URL:**` header between Score and PDF, and `**Legitimacy:** {tier}` in Block G; every report has `## Job Description (archived verbatim)` or a `jds/` capture reference.

---

## Change Log

| Date | Issue | Status |
|------|-------|--------|
| 2026-12-27 | Initial documentation of all known issues | Open |
| — | Dashboard port 3000→3001 fix | Complete | Scripts updated to default to 3001
| — | Missing scripts creation | Complete | health-check.ps1, recovery.ps1, uninstall-scheduler.ps1 created
| — | Report duplication fix | Complete | Fixed duplicated body in reports/005-unknown-2026-12-27.md
| — | JD archival compliance | Complete | Added JD archival sections to affected reports
| — | Pipeline triage and filtering | In Progress | Narrowing Google query set; marking off-target roles as SKIP
| — | PowerShell syntax fixes | Complete | Fixed Get-CimInstance CommandLine in Status-CareerOps.ps1 and Install-CareerOps-Scheduler.ps1
| — | Task Scheduler admin check | Complete | Admin check added before Register-ScheduledTask

---

**Next Steps:** Fix issues in priority order. Phase 0 completion requires all critical and high-priority items resolved with verified evidence.