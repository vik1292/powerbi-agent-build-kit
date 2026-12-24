# Source metadata (invented, for the pilot)

The real source would be SQL Server, schema `sched`, refreshed nightly. For the pilot, the same tables are CSV files in `data/`, with the same column names. They hold invented data and can be used as the synthetic data for T-007.

- `visit`: visit_key int (key), person_key int, clinic_key int, visit_date date, status varchar, cancelled_at datetime, empty unless cancelled
- `status` is Completed, NoShow or Cancelled. A cancellation is always recorded as Cancelled, however late.
- `clinic`: clinic_key int (key), clinic_name varchar, region varchar
- One row per visit, January to June 2026.
