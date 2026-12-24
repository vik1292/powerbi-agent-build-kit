# Tasks

Status: `todo`, `in progress`, `blocked`, `done`. A task is done only when its evidence is filled in.

| ID | Phase | Task | Owner | Needs | Acceptance test | Status | Evidence |
|---|---|---|---|---|---|---|---|
| T-001 | 0 | Record compliance answers | main | - | All six answered, and written approval recorded, in DECISIONS.md | todo | |
| T-002 | 0 | Create blank PBIP in Desktop | user | - | Project opens | todo | |
| T-003 | 1 | Write requirements | pbi-researcher | T-001 | Each page answers a named question | todo | |
| T-004 | 1 | Define metrics | pbi-researcher | T-003 | Every field filled except source columns and approval | todo | |
| T-005 | 1 | Map sources | pbi-researcher | T-004 | Every metric traces to columns, in SOURCES.md and METRICS.md | todo | |
| T-006 | 1 | Get metrics signed | user | T-005 | Business owner approved every metric | todo | |
| T-007 | 1 | Create synthetic data matching source columns | main | T-002, T-006 | Loads in Desktop; contains no real values | todo | |
| T-008 | 2 | Write reconciliation SQL, before any measure exists | pbi-validator | T-006 | One SQL query per metric | todo | |
| T-009 | 2 | Build tables and relationships | pbi-model-builder | T-007 | Opens and refreshes | todo | |
| T-010 | 2 | Build measures | pbi-model-builder | T-008, T-009 | One measure per approved metric | todo | |
| T-011 | 3 | Write matching DAX queries | pbi-validator | T-010 | One DAX query per SQL query, same grain and filters; `checks.dax` for the model | todo | |
| T-012 | 3 | Run queries, save aggregates | user | T-011 | Two result files per metric, plus the model checks; leak scan clean | todo | |
| T-013 | 3 | Compare results | pbi-validator | T-012 | Every metric within tolerance; every model check is 0 | todo | |
| T-014 | 4 | Build template page by hand | user | T-013 | Page saved in the project | todo | |
| T-015 | 4 | Build report pages | pbi-report-builder | T-014 | Opens; user approves each page | todo | |
| T-016 | 5 | Final checks | pbi-validator | T-015 | Test log complete | todo | |
| T-017 | 5 | Security, speed and user acceptance | user | T-016 | Results in test log | todo | |
| T-018 | 6 | Runbook and release notes | main | T-017 | Someone else can refresh and fix it | todo | |
| T-019 | 6 | Publish and reconcile production | user | T-018 | Production totals match | todo | |
