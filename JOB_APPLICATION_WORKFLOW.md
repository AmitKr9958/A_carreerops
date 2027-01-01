# Career-ops Optimal Job Application Workflow

## System Status (as of 2026-12-30)

### Dashboard
- **URL:** http://127.0.0.1:3001
- **Status:** Running (hidden via Windows Task Scheduler)
- **Access:** Double-click `desktop-dashboard-link.bat` on desktop or bookmark the URL

### Scheduled Jobs
| Job | Engine | Frequency | Next Run | Status |
|-----|--------|-----------|----------|--------|
| Scheduled scan | full | Every 1 hour | 2026-12-30 22:26 | Active |
| Gmail Job Ingestion | gmail | Every 5 hours | 2026-12-30 03:26 | Active |

### Portal Health
| Company | Status |
|---------|--------|
| Amazon | Live (100 roles) |
| Google | Live (20 roles) |
| Microsoft, Deloitte, Accenture, etc. | Skipped (provider not configured) |

### Windows Task Scheduler
- `CareerOpsGmailIngestJob` - Registered, hidden, runs every 5 hours
- Dashboard runs as hidden Windows service via `start-dashboard-hidden.vbs`

---

## Maximum Job Applications: Theory & Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    CAREER-OPS APPLICATION PIPELINE                           │
└─────────────────────────────────────────────────────────────────────────────┘

┌──────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   DAILY      │     │   PORTAL        │     │   GMAIL         │
│  AUTOMATED   │────▶│  VERIFICATION   │────▶│   INGESTION     │
│   SCAN       │     │  (Every 5hrs)   │     │  (Every 5hrs)   │
│ (Hourly)     │     └────────┬────────┘     └───────┬─────────┘
└──────┬───────┘                │                      │
       │                        │                      │
       ▼                        │                      │
┌─────────────────┐             │                      │
│   NEW JOBS      │             │                      │
│   DISCOVERED    │             │                      │
│   (from        │◄────────────┘                      │
│    portals +    │                                        │
│    Gmail)       │                                        │
└──────┬──────────┘                                        │
       │                                                   │
       ▼                                                   │
┌─────────────────┐     ┌─────────────────┐              │
│   AUTO-TRIAGE   │     │   LOCATION      │              │
│ FAST FILTER     │────▶│   FILTER        │              │
│ (Power BI,      │     │ (Gurugram,     │              │
│  Data Engineer) │     │  Noida, Delhi)  │              │
└──────┬──────────┘     └────────┬────────┘              │
       │                         │                         │
       ▼                         ▼                         │
┌─────────────────┐     ┌─────────────────┐              │
│   FULL          │     │   SCORE         │              │
│   EVALUATION    │────▶│   THRESHOLD     │              │
│   (AI-powered)  │     │   4.0+          │              │
└──────┬──────────┘     └────────┬────────┘              │
       │                         │                         │
       ▼                         │                         │
┌─────────────────┐              │                         │
│   JD ARCHIVAL   │              │                         │
│ + GENERATE      │              │                         │
│   KIT           │              │                         │
└──────┬──────────┘              │                         │
       │                         │                         │
       ▼                         │                         │
┌─────────────────┐             │                         │
│   DASHBOARD UI  │◄────────────┴─────────────────────────┘
│   (Review &     │
│   Approve)      │
└────────┬────────┘
         │
         ▼
┌─────────────────────────────────────┐
│   APPLY DECISION                    │
│   [USER CONFIRMATION REQUIRED]      │
└────────┬────────────────────────────┘
         │
         ├──────────────────────────────────────┐
         │                                      │
         ▼                                      ▼
┌─────────────────┐               ┌─────────────────┐
│   APPLICATION   │               │   TRACKER       │
│   KIT GENERATED │               │   UPDATED       │
│   (CV + Cover)  │               │   (Status:      │
└─────────────────┘               │    Applied)     │
                                  └────────┬────────┘
                                           │
                                           ▼
                                  ┌─────────────────┐
                                  │   RESPONSE      │
                                  │   ANALYSIS      │
                                  │   (Reply-Watch) │
                                  └────────┬────────┘
                                           │
                                           ▼
                                  ┌─────────────────┐
                                  │   FOLLOW-UP     │
                                  │   NURTURING     │
                                  └─────────────────┘
```

---

## Dashboard Usage Guide

### Access Methods
1. **Desktop Shortcut:** Double-click `C:\Users\amitk\Desktop\desktop-dashboard-link.bat`
2. **Bookmark:** Save `http://127.0.0.1:3001` in your browser
3. **Browser:** Navigate directly to `http://127.0.0.1:3001`

### Dashboard Functions

| Button/Feature | Function | Usage |
|----------------|----------|-------|
| **Scan** | Find new jobs | Click "Run Scheduled Scan" or wait for hourly auto-scan |
| **Verify Portals** | Check if company job boards are live | Uses `/api/portals/verify` endpoint |
| **Run Gmail Ingest** | Pull job alerts from Gmail | Use API or wait for 5-hour scheduled run |
| **Generate CV** | Create tailored CV | CLI: `node scan.mjs cv` or `/api/cv-pdf?company=X` |
| **Generate Cover** | Create cover letter | CLI: `node scan.mjs cover` or `/api/cover-pdf?company=X` |
| **Portal Health** | Check which companies need configuration | Live status shows Amazon, Google |

### Power BI Role Keywords (Configured)
The following 10 roles are configured for scanning:
- Lead Power BI Developer
- Power BI Technical Lead  
- Senior Data Engineer
- BI Solution Architect
- Power BI Analyst
- Data Analytics Engineer
- Microsoft Fabric Developer
- Business Intelligence Developer
- Data Visualization Specialist
- Analytics Engineer

---

## Scoring Criteria (4.0+ Threshold)

| Criterion | Weight | Notes |
|-----------|--------|-------|
| Technology Fit | High | Python/SQL/Azure/Fabric experience |
| Location | High | Gurugram, Noida, Delhi (India) |
| Experience Level | Medium | Mid to Senior level roles |
| Company | Medium | Prefer tech-forward companies |
| Compensation | Medium | Match target from profile |

---

## Windows Task Scheduler Configuration

### CareerOpsGmailIngestJob
- **Trigger:** Every 5 hours
- **Action:** VBScript launcher (hidden window)
- **Script:** `scheduled-job-gmail-hidden.vbs` → `plugins.mjs run gmail`
- **Repeat:** 8760 hours (1 year), 3 retry attempts
- **Status:** Hidden, Disabled (needs user login)

### Dashboard Service
- **Trigger:** At logontime for amitk
- **Action:** `start-dashboard-hidden.vbs` → Next.js dev server
- **Status:** Running, hidden

---

## Automation Flow

```
GMAIL ALERT ↓                    PORTAL SCAN ↓
[Label: Job Leads]               [Keywords: Power BI roles]
      │                                │
      ▼                                ▼
┌────────────────────────────────────────────┐
│  scheduled-jobs-runner.mjs                 │
│  - Runs every 5hrs (Gmail) / Hourly (Full)│
│  - Parses applications.md.lock              │
└───────────────────┬────────────────────────┘
                    │
                    ▼
┌────────────────────────────────────────────┐
│  scan.mjs / plugins.mjs run gmail          │
│  - Extracts JD from emails                 │
│  - Evaluates with mode/oferta.mjs          │
│  - Generates reports/*.md                  │
└───────────────────┬────────────────────────┘
                    │
                    ▼
┌────────────────────────────────────────────┐
│  merge-tracker.mjs                         │
│  - Consolidates to applications.md         │
│  - Updates nextRunAt, rolesFoundCount      │
└───────────────────┬────────────────────────┘
                    │
                    ▼
┌────────────────────────────────────────────┐
│  Dashboard (3001) displays new jobs       │
│  - User reviews and decides to apply       │
└────────────────────────────────────────────┘
```

---

## Next Actions for User

1. **Check Gmail labels:** Verify "Job Leads" label exists in Gmail settings
2. **Run manual scan:** Use `/api/scheduled-jobs/[id]/run` to trigger immediately
3. **Add more portal providers:** Configure Microsoft, Deloitte, Accenture in `portals.yml`
4. **Monitor applications.md:** Located at `D:\careerops\data\applications.md`