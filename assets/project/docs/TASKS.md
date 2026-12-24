# Tasks

Status: `todo`, `in progress`, `blocked`, `done`. A task is done only when its evidence is filled in.

| ID | Phase | Task | Owner | Needs | Acceptance test | Status | Evidence |
|---|---|---|---|---|---|---|---|
| T-001 | 0 | Record compliance answers | main | - | All six answered in DECISIONS.md | todo | |
| T-002 | 0 | Create blank PBIP in Desktop | user | - | Project opens | todo | |
| T-004 | 1 | Write requirements | pbi-researcher | T-001 | Each page answers a named question | todo | |
| T-005 | 1 | Define metrics | pbi-researcher | T-004 | Every field filled; owner signs | todo | |
| T-006 | 1 | Map sources | pbi-researcher | T-005 | Every metric traces to columns | todo | |
| T-003 | 1 | Create synthetic data matching source columns | main | T-006 | Loads in Desktop; contains no real values | todo | |
| T-007 | 2 | Build tables and relationships | pbi-model-builder | T-003, T-006 | Opens and refreshes | todo | |
| T-008 | 2 | Build measures | pbi-model-builder | T-007 | One measure per approved metric | todo | |
| T-009 | 3 | Write reconciliation queries | pbi-validator | T-006 | SQL and DAX pair per metric | todo | |
| T-010 | 3 | Run queries, save aggregates | user | T-008, T-009 | Two result files per metric | todo | |
| T-011 | 3 | Compare results | pbi-validator | T-010 | Every metric within tolerance | todo | |
| T-012 | 4 | Build template page by hand | user | T-011 | Page saved in the project | todo | |
| T-013 | 4 | Build report pages | pbi-report-builder | T-012 | Opens; user approves each page | todo | |
| T-014 | 5 | Final checks | pbi-validator | T-013 | Test log complete | todo | |
| T-015 | 5 | Security, speed and user acceptance | user | T-014 | Results in test log | todo | |
| T-016 | 6 | Runbook and release notes | main | T-015 | Someone else can refresh and fix it | todo | |
| T-017 | 6 | Publish and reconcile production | user | T-016 | Production totals match | todo | |
