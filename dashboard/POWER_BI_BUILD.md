# Building the dashboard

The dashboard is one page built from `data/dashboard_appointments.csv`, which `python/export_for_powerbi.py` exports from the SQL view `vw_dashboard_appointments` (about 1 million rows, one per appointment).

## 1. Load the data

1. Power BI Desktop → **Get data** → **Text/CSV** → `dashboard_appointments.csv` → **Transform Data**.
2. Check the column types: `ApptDate` and `ApptMonth` = Date; `IsNoShow`, `IsKeptOrMissed`, `IsCompleted`, `IsFirstVisit`, `LeadDays`, `LeadBucketOrder`, `WeekdayNum` = Whole number; `BilledAmount`, `CollectedAmount` = Decimal number. **Close & Apply**.
3. Rename the table to `Visits`.
4. Sort columns so charts read in order: select `Weekday` → **Sort by column** → `WeekdayNum`; select `LeadBucket` → **Sort by column** → `LeadBucketOrder`.

## 2. Measures (DAX)

Same definitions as the SQL (see README, "Metric definitions"). New measure → paste each line:

```DAX
Appointments = COUNTROWS(Visits)
Completed Visits = SUM(Visits[IsCompleted])
No-Shows = SUM(Visits[IsNoShow])
No-Show Rate = DIVIDE([No-Shows], SUM(Visits[IsKeptOrMissed]))
New Patients = SUM(Visits[IsFirstVisit])
Billed = SUM(Visits[BilledAmount])
Collected = SUM(Visits[CollectedAmount])
Collection Rate = DIVIDE([Collected], [Billed])
```

Format `No-Show Rate` and `Collection Rate` as Percentage (1 decimal), `Billed` and `Collected` as Currency (0 decimals).

## 3. Layout (canvas 1280 × 720)

| Area | Visual | Fields |
|---|---|---|
| Left strip | 4 slicers | `LocationName`, `Specialty`, `InsuranceType` (dropdowns), `ApptDate` (between) |
| Top row | 4 cards | `Completed Visits`, `No-Show Rate`, `Collected`, `New Patients` |
| Middle left | Line and clustered column chart | X: `ApptMonth`; columns: `Appointments`; line: `No-Show Rate` |
| Middle right | Bar chart | Y: `LeadBucket`; X: `No-Show Rate` |
| Bottom left | Column chart | X: `Weekday`; Y: `No-Show Rate` |
| Bottom right | Table | `ProviderName`, `LocationName`, `Completed Visits`, `No-Show Rate` (conditional formatting: background color scale on `No-Show Rate`) |

Design rules:
- One main color for every bar; one highlight color only for the bar the title talks about (for example, the 28+ days bar).
- Titles state the finding, not the field name: "No-shows double when visits are booked 4+ weeks ahead", not "No-Show Rate by LeadBucket".
- Leave white space between areas; line up edges (**Format → Align**).

## 4. Check against the SQL

With no filters set, the cards must match `results/expected_results.md`:

| Card | Expected |
|---|---|
| Completed Visits | 787,284 |
| No-Show Rate | 14.1% |
| Collected | $101,458,363 |
| Collection Rate (if shown) | 85.0% |

The 28+ days bar should read 21.9% and Monday 16.3%. If a number is off, check the column types in step 1.

## 5. Save

- Save as `dashboard/clinic_dashboard.pbix`.
- Take a screenshot of the page and save it as `dashboard/dashboard.png` (the README shows it).
