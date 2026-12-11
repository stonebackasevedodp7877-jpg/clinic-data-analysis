# Query timings

Measured on a Linux cloud test machine (4 vCPUs, 16 GB RAM), MySQL 8.0.46, December 11, 2026,
on the default dataset (seed 42, 997,375 appointments).

Method: `python/benchmark.py` runs `EXPLAIN ANALYZE` 5 times per query after a warm-up and keeps
the middle value. I repeated the whole before/after cycle 3 times (drop indexes, time, add indexes,
time) and report the middle of those 3 values. All times are in milliseconds.

| Query | What it does | Before (ms) | After (ms) | Times faster | How rows are read: before → after |
|---|---|---:|---:|---:|---|
| P1 | Front desk looks up a patient by last name and date of birth. | 37.5 | 0.04 | about 900x | Table scan on patients → Index lookup using idx_patients_lastname_dob |
| P2 | Monthly visit and no-show counts for 2026. | 397 | 259 | 1.5x | Table scan on appointments → Covering index range scan using idx_appt_date_status |
| P3 | One provider's schedule for one day, in time order. | 57.4 | 0.19 | about 300x | Index lookup using idx_appt_provider, then sort → Index lookup using idx_appt_provider_date_time, already sorted |
| P4 | Unpaid bills grouped by how old they are (accounts receivable aging). | 320 | 96 | 3.3x | Table scan on billing → Covering index lookup using idx_billing_status_date_amount |

Each round's middle value (before / after):

| Query | Round 1 | Round 2 | Round 3 |
|---|---|---|---|
| P1 | 37.5 / 0.04 | 46.6 / 0.03 | 32.8 / 0.04 |
| P2 | 489 / 259 | 397 / 227 | 381 / 262 |
| P3 | 142 / 0.19 | 57.4 / 0.17 | 46.8 / 0.23 |
| P4 | 320 / 94.2 | 307 / 95.9 | 336 / 108 |

In every round the 4 queries returned exactly the same rows before and after the indexes.
Times on another computer will be different; the plans (table scan → index) should be the same.
Full plans from round 3: [explain_before.txt](explain_before.txt), [explain_after.txt](explain_after.txt).
