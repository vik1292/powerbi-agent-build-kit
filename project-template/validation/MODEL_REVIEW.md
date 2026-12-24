# Model review

`pbi-validator` writes this before the user runs any query. `pbi-model-builder` makes the fixes. The checklist is in `docs/guide/modeling.md`.

Don't read this file before writing reconciliation SQL: it quotes the DAX.

High = wrong numbers or exposed data; fix before testing. Medium = will cause mistakes later. Low = tidiness. The user decides on medium and low.

| # | Severity | Object | Problem | Why it matters here | Proposed fix | Decision | Fixed in |
|---|---|---|---|---|---|---|---|

**Not reviewed:**
