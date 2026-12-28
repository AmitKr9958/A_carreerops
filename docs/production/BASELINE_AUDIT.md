# Baseline Audit — Career-Ops Production Readiness

**Audit date:** 2026-12-27
**System:** Career-Ops (open-source AI job search agent)
**Data root:** `D:\careerops`

---

## 1. System Health

### Doctor Output

```json
{
  "onboardingNeeded": false,
  "data_root": "D:\\careerops",
  "project_root": "D:\\careerops",
  "missing": [],
  "unpersonalized": [],
  "warnings": [
    "Playwright MCP tools not detected (active CLI: claude)\n→ No project-level MCP config, no server in .claude.json (~/.claude.json, or $CLAUDE_CONFIG_DIR/.claude.json when set), and no enabled plugin providing one, was detected for claude.\n  Add the Playwright MCP server to your claude config, or install a plugin that provides one (e.g. /plugin install playwright@claude-plugins-official)."
  ],
  "autoCopied": [],
  "plugins": [
    {"id": "apify", "hooks": ["provider"], "enabled": false, "missingEnv": ["APIFY_TOKEN"]},
    {"id": "gmail", "hooks": ["ingest"], "enabled": false, "missingEnv": ["GMAIL_CLIENT_ID", "GMAIL_CLIENT_SECRET", "GMAIL_REFRESH_TOKEN"]},
    {"id": "h1b-sponsor", "hooks": ["ingest"], "enabled": false, "missingEnv": []},
    {"id": "notion", "hooks": ["export", "search"], "enabled": false, "missingEnv": ["NOTION_ACCESS_TOKEN", "NOTION_PARENT_TOKEN"]}
  ],
  "playwright_mcp": {"claude": false},
  "active_cli": "claude",
  "cli_source": ".env"
}
```

### Interpretation

| Check | Status | Notes |
|-------|--------|-------|
| Onboarding required | NO | Profile is complete |
| Missing files | NONE | All prerequisites present |
| Unpersonalized files | NONE | No template content remaining |
| Playwright MCP | WARNING | Detected as active CLI but MCP not configured. PDF generation may still work via direct Playwright |
| Gmail plugin | DISABLED | Requires env vars (GMAIL_CLIENT_ID, GMAIL_CLIENT_SECRET, GMAIL_REFRESH_TOKEN) |
| Apify plugin | DISABLED | Requires APIFY_TOKEN |
| Notion plugin | DISABLED | Requires NOTION_ACCESS_TOKEN, NOTION_PARENT_TOKEN |
| h1b-sponsor plugin | DISABLED | No env vars required, just disabled |

**Assessment:** System is configured and ready for use. Playwright MCP warning is informational — the `apply` mode can use Playwright directly via the script, not necessarily via MCP.

---

## 2. User Profile Summary

### CV Facts (from cv.md)

- **Name:** Amit Kumar
- **Role:** Senior Power BI Developer / BI Team Leader
- **Experience:** ~9 years 10 months BI, 7+ years Power BI
- **Team:** 4 direct reports
- **Key Clients:** Bright speed, Virgin Media
- **Output:** 40+ production dashboards
- **Certifications:** DP-600 (in progress), PL-300 (pursuing)

### Compensation Target

- **Range:** ₹16-25 LPA
- **Minimum:** ₹16 LPA
- **Currency:** INR

### Location

- **City:** New Delhi, India
- **Timezone:** IST
- **Visa:** No sponsorship needed (Indian citizen)

---

## 3. Portal Configuration

### Tracked Companies

| Company | Scan Method | Enabled |
|---------|------------|---------|
| Microsoft | web | Yes |
| Amazon | web | Yes |
| Google | web | Yes |

### Job Portals

| Portal | Auth Required | Enabled |
|--------|--------------|---------|
| LinkedIn | No | Yes |
| Indeed | No | Yes |
| Naukri | Yes | Yes |
| Glassdoor | Yes | Yes |
| Company Career Pages | No | No (placeholder) |

### Scoring Preferences

- Default triage threshold: 3.5
- Location weight: 0.3
- Compensation weight: 0.4
- Archetype weight: 0.3

---

## 4. Data Layer State

### Data Layer State (revalidated this session)

| File | Size | Rows / Contents | Last modified |
|------|------|-----------------|---------------|
| `data/applications.md` | 801 B | 2 data rows — both `Evaluated`, one score `N/A`, one with an empty URL | Dec 27 09:38 |
| `data/pipeline.md` | ~1.7 MB | 7,224 pending `- [ ] {url}` entries (dominated by Amazon 2026-12-18…25 postings) | Dec 27 05:06 |
| `data/scan-history.tsv` | ~2.2 MB | 7,224 data rows (header + rows); 143 rows have `portal=google-api` and `status=added`, all distinct URLs (134 Google + 9 YouTube) | Dec 27 05:06 |
| `data/portal-health.tsv` | 185 B | 3 provider entries | Dec 27 06:42 |
| `data/scan-runs.tsv` | ~839 B | 9 data rows; last run `2026-12-27T15:51:01.929Z completed 2 0 10143 0 0 0 0 0 0 0 10000 143 …` | Dec 27 06:42 |
| `data/offers/` | — | empty (0 files) | — |

**Important:** the 143 `google-api` additions are **not 143 Power BI roles**. Only **7** of the 143 titles match Power BI/analytics keywords: rows 7123, 7126, 7129, 7130, 7131, 7149, 7212 (see the Phase 2 table in `EXECUTION_TRACKER.md`). The other 136 are senior/staff software engineer, AI sales, strategy/operations and partner listings. The pending queue is therefore dominated by off-target vacancies until triage runs. See Phase 2 and `KNOWN_ISSUES.md`.

### Note: Backup Files Exist

- `data/applications.md.bak` — Backup of applications tracker
- `data/pipeline.md.backup` — Backup of pipeline inbox

These backups suggest recent data modifications were made. Recommend verification before production use.

---

## 5. Code Layer State

### Modified Files (Uncommitted)

| File | Purpose (inferred) |
|------|-------------------|
| `lib/endpoint-headers.mjs` | OpenAI-compatible endpoint header handling |
| `openai-eval.mjs` | OpenAI evaluation script |
| `openai-tailor.mjs` | OpenAI CV tailoring script |
| `tests/endpoint-headers.test.mjs` | Tests for endpoint headers |
| `web/package.json` | Web UI package configuration |

### Untracked Files

| Item | Type |
|------|------|
| `.claude/launch.json` | Dev server launch config |
| `import-tracker-test-JyJDbQ/` | Test directory (needs inspection) |
| `output-probe-21716.mjs` | Probe script |
| `scripts/Install-CareerOps-Scheduler.ps1` | Windows Task Scheduler installer |
| `scripts/Start-CareerOps.ps1` | Start script |
| `scripts/Status-CareerOps.ps1` | Status script |
| `scripts/Stop-CareerOps.ps1` | Stop script |
| `web/pnpm-lock.yaml` | Package lock (maybe should be pnpm or yarn) |

### Git State

- Branch: `main`
- **0 commits ahead, 84 commits behind `origin/main`** (measured: `git rev-list --left-right --count main...origin/main` → `0 84`). The earlier 77 was stale.
- Working tree has uncommitted modifications
- Uncommitted: 5 tracked files modified (`lib/endpoint-headers.mjs`, `openai-eval.mjs`, `openai-tailor.mjs`, `tests/endpoint-headers.test.mjs`, `web/package.json`) and 9 untracked items (`.claude/launch.json`, `import-tracker-test-JyJDbQ/`, `output-probe-21716.mjs`, four `scripts/*.ps1`, `web/pnpm-lock.yaml`, `docs/production/`, six skill copies under `.antigravitycli`/`.claude`/`.grok`/`.kimi`/`.opencode`/`.qwen`)

---

## 6. Known Issues

1. **Branch behind origin/main by 84 commits** — Need to decide: merge remote, rebase, or continue with local
2. **Modified tracked files** — Need review to understand changes before committing
3. **Untracked test directory** — `import-tracker-test-JyJDbQ/` needs inspection
4. **Backup files in data/** — Suggests recent data modifications
5. **Playwright MCP not configured** — May affect `apply` mode if it relies on MCP
6. **Disabled plugins** — Gmail, Apify, Notion, h1b-sponsor all disabled
7. **`data/pipeline.md` has 7,224 pending entries, only 7 of the newest Google/YouTube additions are on-target** — triage needed before these counts as the opportunity queue
8. **`data/offers/` is empty** — no offers recorded
9. **`data/applications.md` has 2 rows, both `Evaluated`, neither advanced** — no Applied/Responded/Interview/Offer evidence exists
10. **`docs/production/BASELINE_AUDIT.md` itself was stale** (77 behind, "7 models" claims); corrected in this edit

---

## 7. Recommended Next Steps

1. Review uncommitted changes in modified files
2. Inspect `import-tracker-test-JyJDbQ/` directory
3. Decide on git sync strategy (merge 77 remote commits)
4. Verify FreeLLMAPI connectivity (Phase 1)
5. Run first real scan to validate job discovery (Phase 2)

---

**Audit completed by:** Automated execution workflow
**Date:** 2026-12-27
**Evidence:** This document contains actual command outputs from the system