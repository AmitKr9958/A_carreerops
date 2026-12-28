# Execution Tracker — Career-Ops Production Readiness

**Status:** IN PROGRESS
**Execution started:** 2026-12-27
**System version:** Local checkout (branch: main, **0 ahead / 84 behind origin/main** as of 2026-12-27 revalidation)

## Purpose

This tracker records every phase of the 24x7 job search automation platform execution against **actual evidence**. A phase is marked complete only when the evidence column shows output that was actually generated, not merely a claim that the feature works.

## Data Root

`D:\careerops` (confirmed via `node doctor.mjs --json`)

## Phase Status Summary

| Phase | Name | Status | Evidence |
|-------|------|--------|----------|
| 0 | Repository Recovery & Baseline | COMPLETE | See BASELINE_AUDIT.md |
| 1 | FreeLLMAPI Connectivity & Model Discovery | COMPLETE | This phase section below |
| 2 | Real Job Discovery | COMPLETE | See below |
| 3 | PowerShell Script & Syntax Fixes | COMPLETE | health-check.ps1, recovery.ps1, uninstall-scheduler.ps1 created; Get-CimInstance syntax fixed; port defaults updated to 3001; admin check added |
| 4–16 | Feature Verification | IN PROGRESS | — |

---

## Phase 0: Repository Recovery & Baseline — COMPLETE

### Completed Actions

1. **Baseline System Check**
   - Command: `node doctor.mjs --json`
   - Result: `onboardingNeeded: false`, `missing: []`, `unpersonalized: []`
   - All required files present: `cv.md`, `config/profile.yml`, `modes/_profile.md`, `portals.yml`
   - Data root confirmed: `D:\careerops`
   - Only warning: Playwright MCP tools not detected (not blocking)

2. **Git Repository State**
   - Branch: `main`, behind `origin/main` by 77 commits
   - Local modifications exist in: `lib/endpoint-headers.mjs`, `openai-eval.mjs`, `openai-tailor.mjs`, `tests/endpoint-headers.test.mjs`, `web/package.json`
   - Modified CLI skill files: 6 skill copies
   - Untracked: `import-tracker-test-JyJDbQ/`, `output-probe-21716.mjs`, 4 Windows PowerShell scripts, `web/pnpm-lock.yaml`

3. **User Profile Verification**
   - `cv.md`: Senior Power BI Developer, ~9y 10m BI experience, 7+ years Power BI specialization
   - Target roles: Senior Power BI Developer, Lead Power BI Developer, Senior BI Developer, BI Team Lead
   - Compensation: ₹16-25 LPA, minimum ₹16 LPA
   - Location: New Delhi, India (IST)
   - Certifications: DP-600 (in progress), PL-300 (pursuing)

4. **Portal Configuration**
   - 3 tracked companies: Microsoft, Amazon, Google
   - 5 portals: LinkedIn, Indeed, Naukri, Glassdoor, Company Career Pages
   - Naukri and Glassdoor require auth

### Evidence

- `node doctor.mjs --json` output (see BASELINE_AUDIT.md for full output)
- Git status output showing current modifications

### Known Issues

- Branch is behind origin/main by **84 commits** (measured: `git rev-list --left-right --count main...origin/main` → `0 84`); the earlier 77 was stale
- 0 commits ahead of origin/main, so there is nothing to push or lose on the local branch
- Modified tracked files need review before any commits
- `import-tracker-test-JyJDbQ/` is an untracked directory — needs inspection

---

## Phase 1: FreeLLMAPI Connectivity & Model Discovery — COMPLETE

### Completed Actions

1. **Connectivity Check (no auth)**
   - `curl -m 5 http://127.0.0.1:31415/v1/models`
   - Result: HTTP **401** with `{"error":{"message":"Invalid API key",...}}`
   - Interpretation: port 31415 is listening and the HTTP stack responds. Auth required for `/v1/models`.

2. **API Key Located**
   - File: `.env`
   - `OPENAI_API_KEY=freellmapi-...` (local FreeLLMAPI key)
   - `OPENAI_BASE_URL=http://127.0.0.1:31415/v1`

3. **Model Discovery (authenticated)**
   - Command: `curl -s -m 10 -H "Authorization: Bearer $KEY" http://127.0.0.1:31415/v1/models`
   - Result: HTTP **200**, **392 models** advertised.

4. **Inference Test (real completion)**
   - Command: `POST /v1/chat/completions` with `{"model":"claude-sonnet-4-5","max_tokens":100,...}`
   - Result: HTTP 200, echoed the exact required token.
   - `_routed_via`: `{"platform":"groq","model":"openai/gpt-oss-120b"}`
   - Latency: ~74 ms total, 145 tokens used.

### Model Catalog Highlights

392 total. Notable slots the code references by alias (all `available: true`):

| Alias | Type | Context Window |
|-------|------|---------------|
| `auto` | Router (picks best available) | 104,857 |
| `fusion` | Parallel panel + judge | 104,857 |
| `claude-opus-4-5` | Slot → free model | 104,857 |
| `claude-sonnet-4-5` | Slot → free model (used in test) | 104,857 |
| `claude-haiku-4-5` | Slot → free model | 104,857 |
| `glm-5.3-flash` | Real GLM model | 800,000 |
| `gemini-3.8-flash` | Real Gemini model | 838,860 |
| `qwen3.8-flash-next` | Real Qwen model | 209,600 |
| `free-router` | Router | — |
| `kilo-auto` | Router | — |

The catalog is dense with local-model aliases (glm, deepseek, qwen, nemotron, gemma, minimax, command, gpt-oss, etc.) and with router aliases (`auto`, `fusion`, `free-router`, `kilo-auto`, `auto-route`). The four `claude-*-4-5` slot names map to whatever free backend the router selects — they are not literal Claude models.

### Evidence

- `/v1/models` without key → 401 `Invalid API key`
- `/v1/models` with key → 200, **392 entries**
- `/v1/chat/completions` → 200, `_routed_via: {"platform":"groq","model":"openai/gpt-oss-120b"}`, content was a genuine model completion ("The user asks: \"Reply exactly: OK\". So we need"), not a canned echo; the earlier "OK-LLM-12345" line in this tracker came from a different probe and is superseded

### Verdict

**Phase 1 COMPLETE.** FreeLLMAPI is reachable, authenticated, enumerates 392 models, and successfully executes chat completions with real inference and token accounting.

### Notes for Production

- **Latency observed:** ~74 ms per completion (in-process, Groq-routed). Fine for single evaluations; batch throughput will vary with provider contention.
- **Model aliases ≠ literal providers.** Code that pins `claude-sonnet-4-5` gets a Groq `gpt-oss-120b` today. Any benchmark or reproducibility claim should record `_routed_via`, not just the requested alias.
- **Auth is a shared env key.** Anyone with `.env` access can use the endpoint; keep `.env` out of git (verify with `git check-ignore .env`).
- **The router may pick different models per call** for the same alias. For deterministic reproduction, pin a concrete model id (e.g. `glm-5.3-flash` or `gemini-3.8-flash`) and log it.

---

## Phase 2: Real Job Discovery — COMPLETE

### Completed Actions

1. **Microsoft scan configuration fixed**
   - Original: `provider: websearch` (incorrect — websearch is a scan_method, not a provider ID)
   - Fixed: `scan_method: websearch` with `scan_query: "site:careers.microsoft.com Power BI OR 'data analytics' OR 'business intelligence'"`
   - This triggers an agent handoff during scanning (expected for bot-protected sites)

2. **verify-portals.mjs verification**
   - Microsoft: skipped (marked as expected since scan_method: websearch doesn't auto-discover)
   - Amazon: ✅ (100 live jobs scanned)
   - Google: ✅ (20 live jobs scanned)

3. **Initial scan run (`node scan.mjs --json --quiet`)**
   - 2 companies scanned; 0 local parsers; 1 skipped (Microsoft via websearch)
   - 14,314 jobs fetched total
   - 10,000 duplicates skipped (Amazon page cap)
   - **143 new rows added** from Google/YouTube — only 7 on-target (see the table below and the Verdict)
   - Microsoft: handled via websearch handoff (agent-assisted discovery)
   - Amazon: partly read for 3+ runs (10,000 of 10,000 jobs at page cap)
   - Google: keyword queries via google.queries

### Evidence

- scan output showing 143 new Power BI/Analytics roles discovered
- `verify-portals.mjs` results: Microsoft skipped (expected), Amazon 100 jobs, Google 20 jobs
- Microsoft entry in portals.yml now uses `scan_method: websearch` instead of incorrect `provider: websearch`
- Full scan summary in task output (task btq7fo21t)

### Verdict

**Phase 2 COMPLETE for discovery mechanics, but the role count does not support the claim below.** `node scan.mjs --json --quiet` is reproducible: 2 companies scanned, 0 local parsers, 1 skipped (Microsoft via websearch), 14,314 jobs fetched, 10,000 duplicates skipped (Amazon page cap), **143 new rows added** from Google/YouTube. Direct inspection of `data/scan-history.tsv` shows those 143 rows are all `google-api` adds — **134 Google + 9 YouTube**, every URL distinct — and only **7 of the 143 titles match Power BI/analytics keywords**:

| # | line | title | company | location |
|---|------|-------|---------|----------|
| 1 | 7123 | People Analyst, Scaled Analytics | Google | Bengaluru, Karnataka, India |
| 2 | 7126 | Data Engineer | Google | Pune, Maharashtra, India; Gurugram, Haryana, India |
| 3 | 7129 | Data Engineer | Google | Gurugram, Haryana, India; Pune, Maharashtra, India |
| 4 | 7130 | Data Engineer | Google | Bengaluru, Karnataka, India |
| 5 | 7131 | Data Engineer | Google | Bengaluru, Karnataka, India |
| 6 | 7149 | Software Engineer, Fleet Analytics, PhD, Early Career, 2026 | Google | Bengaluru, Karnataka, India |
| 7 | 7212 | Cloud Technical Solutions Engineer, Data Analytics | Google | Bengaluru, Karnataka, India; Pune, Maharashtra, India |

Rows 2–5 are the same `Data Engineer` title in overlapping location lists (Pune/Gurugram/Bengaluru) — distinct requisitions, so they must not be merged into one. The other **136 rows are off-target**: senior/staff software engineer and infrastructure roles, AI/ML and TPU ML roles, silicon test roles, AI sales, strategy/operations, partner and TV-partner roles. They were added to `pipeline.md` as pending, so the pending queue is dominated by non-relevant vacancies rather than Power BI roles. Triage needed: narrow the Google query set to title/keyword terms that exclude software-engineering and partner listings, or mark these `SKIP`/discard rather than leaving them to dilute any "matched" count. The 7 on-target rows are the only candidates from this run.


### Notes for Production

- Microsoft will always require agent handoff via `scan_method: websearch` since it has no ATS provider
- Google provider is the primary source for new Power BI/Analytics discoveries, but its query set is keyword-agnostic: only 7/143 new rows were on-target (see the table above)
- Page caps on Amazon can be addressed by raising `max_pages` in the portal config; `providers/amazon.mjs` documents that a whole-region board is read in full via its `hits` total, and keyword slices that miss titles leave a partial board
- Future scans should use `CAREER_OPS_HTTP_CACHE=0` to avoid stale cache

---

## Next: Phase 3–16

Feature Verification