-- 03_business_questions.sql
-- Ten business questions a clinic manager would ask, answered with SQL.
-- Expected answers (from the default seed) are in results/expected_results.md.
--
-- Metric definitions (used the same way here and in the Power BI dashboard):
--   No-show rate    = No-Show visits / (Completed + No-Show visits).
--                     Cancelled visits are left out: the patient told the clinic in advance,
--                     so the slot could be given to someone else.
--   Collection rate = amount on Paid bills / total amount billed.
--   "Today"         = 2026-11-30, the last day in the dataset (kept fixed so results repeat).

USE clinic_portfolio;
SET @as_of = DATE('2026-11-30');


-- Q1. Clinic at a glance: how busy is the clinic, and how much of what it bills does it collect?
--     Skills: aggregate functions, CASE inside SUM, scalar subqueries.
SELECT
    COUNT(*)                                              AS appointments,
    SUM(Status = 'Completed')                             AS completed_visits,
    SUM(Status = 'No-Show')                               AS no_shows,
    SUM(Status = 'Cancelled')                             AS cancellations,
    ROUND(100 * SUM(Status = 'No-Show')
          / SUM(Status IN ('Completed', 'No-Show')), 1)   AS no_show_rate_pct,
    COUNT(DISTINCT PatientID)                             AS patients_seen,
    (SELECT ROUND(SUM(BilledAmount)) FROM billing)        AS total_billed,
    (SELECT ROUND(SUM(CASE WHEN PaymentStatus = 'Paid' THEN BilledAmount ELSE 0 END)) FROM billing)
                                                          AS total_collected,
    (SELECT ROUND(100 * SUM(CASE WHEN PaymentStatus = 'Paid' THEN BilledAmount ELSE 0 END)
                  / SUM(BilledAmount), 1) FROM billing)   AS collection_rate_pct
FROM appointments;


-- Q2. Is the clinic growing? Visits, no-show rate and new patients per month.
--     A "new patient" is counted in the month of their first completed visit.
--     Skills: CTE, GROUP BY on a date, LEFT JOIN of two summaries.
WITH monthly AS (
    SELECT DATE_FORMAT(ApptDate, '%Y-%m') AS month,
           COUNT(*)                       AS appointments,
           SUM(Status = 'Completed')      AS completed_visits,
           ROUND(100 * SUM(Status = 'No-Show') / SUM(Status IN ('Completed', 'No-Show')), 1) AS no_show_rate_pct
    FROM appointments
    GROUP BY month
),
first_visit AS (
    SELECT PatientID, MIN(ApptDate) AS first_visit_date
    FROM appointments
    WHERE Status = 'Completed'
    GROUP BY PatientID
),
new_patients AS (
    SELECT DATE_FORMAT(first_visit_date, '%Y-%m') AS month, COUNT(*) AS new_patients
    FROM first_visit
    GROUP BY month
)
SELECT m.month, m.appointments, m.completed_visits, m.no_show_rate_pct,
       COALESCE(n.new_patients, 0) AS new_patients
FROM monthly m
LEFT JOIN new_patients n ON n.month = m.month
ORDER BY m.month;


-- Q3. Which month of the year has the highest no-show rate? (all years together)
--     Skills: GROUP BY with MONTH()/MONTHNAME(), ORDER BY.
SELECT MONTH(ApptDate)     AS month_num,
       MONTHNAME(ApptDate) AS month_name,
       SUM(Status IN ('Completed', 'No-Show')) AS kept_or_missed,
       ROUND(100 * SUM(Status = 'No-Show') / SUM(Status IN ('Completed', 'No-Show')), 1) AS no_show_rate_pct
FROM appointments
GROUP BY month_num, month_name
ORDER BY no_show_rate_pct DESC;


-- Q4. Which weekday has the most no-shows?
--     Skills: DAYOFWEEK()/DAYNAME(), GROUP BY.
SELECT DAYOFWEEK(ApptDate) AS weekday_num,   -- 2 = Monday ... 6 = Friday
       DAYNAME(ApptDate)   AS weekday,
       SUM(Status IN ('Completed', 'No-Show')) AS kept_or_missed,
       ROUND(100 * SUM(Status = 'No-Show') / SUM(Status IN ('Completed', 'No-Show')), 1) AS no_show_rate_pct
FROM appointments
GROUP BY weekday_num, weekday
ORDER BY weekday_num;


-- Q5. Does booking far ahead lead to more no-shows?
--     Lead time = days between the day the visit was booked and the visit itself.
--     Skills: DATEDIFF, CASE to make buckets, derived table.
SELECT lead_bucket,
       COUNT(*) AS kept_or_missed,
       ROUND(100 * SUM(Status = 'No-Show') / COUNT(*), 1) AS no_show_rate_pct
FROM (
    SELECT Status,
           CASE
               WHEN DATEDIFF(ApptDate, BookedDate) <= 6  THEN '1) 0-6 days'
               WHEN DATEDIFF(ApptDate, BookedDate) <= 13 THEN '2) 7-13 days'
               WHEN DATEDIFF(ApptDate, BookedDate) <= 27 THEN '3) 14-27 days'
               ELSE '4) 28+ days'
           END AS lead_bucket
    FROM appointments
    WHERE Status IN ('Completed', 'No-Show')
) t
GROUP BY lead_bucket
ORDER BY lead_bucket;


-- Q6. Which patient groups miss the most visits? (age group x insurance)
--     Age is the patient's age on the visit date.
--     Skills: JOIN, TIMESTAMPDIFF, CASE, GROUP BY two columns.
SELECT CASE
           WHEN TIMESTAMPDIFF(YEAR, p.DOB, a.ApptDate) < 30 THEN '18-29'
           WHEN TIMESTAMPDIFF(YEAR, p.DOB, a.ApptDate) < 45 THEN '30-44'
           WHEN TIMESTAMPDIFF(YEAR, p.DOB, a.ApptDate) < 65 THEN '45-64'
           ELSE '65+'
       END AS age_group,
       p.InsuranceType,
       COUNT(*) AS kept_or_missed,
       ROUND(100 * SUM(a.Status = 'No-Show') / COUNT(*), 1) AS no_show_rate_pct
FROM appointments a
JOIN patients p ON p.PatientID = a.PatientID
WHERE a.Status IN ('Completed', 'No-Show')
GROUP BY age_group, p.InsuranceType
ORDER BY no_show_rate_pct DESC;


-- Q7. Are no-shows spread out, or caused mostly by a small group of patients?
--     Looks at patients with at least 5 kept-or-missed visits. A "frequent no-show"
--     patient misses 30% or more of their visits.
--     Skills: two-level aggregation (GROUP BY in a CTE, then summarize the CTE), WHERE on a summary.
WITH per_patient AS (
    SELECT PatientID,
           COUNT(*)                AS kept_or_missed,
           SUM(Status = 'No-Show') AS no_shows
    FROM appointments
    WHERE Status IN ('Completed', 'No-Show')
    GROUP BY PatientID
)
SELECT
    COUNT(*)                                                         AS patients_5plus_visits,
    SUM(no_shows / kept_or_missed >= 0.30)                           AS frequent_no_show_patients,
    ROUND(100 * SUM(no_shows / kept_or_missed >= 0.30) / COUNT(*), 1) AS pct_of_patients,
    ROUND(100 * SUM(CASE WHEN no_shows / kept_or_missed >= 0.30 THEN no_shows ELSE 0 END)
          / SUM(no_shows), 1)                                        AS share_of_all_no_shows_pct
FROM per_patient
WHERE kept_or_missed >= 5;


-- Q8. The 3 busiest providers at each location in the last 12 months.
--     Skills: JOIN, CONCAT, window function RANK() OVER (PARTITION BY ...), filtering on a rank.
WITH provider_year AS (
    SELECT l.LocationName,
           CONCAT(pr.FirstName, ' ', pr.LastName) AS provider,
           pr.Specialty,
           SUM(a.Status = 'Completed') AS completed_visits,
           ROUND(100 * SUM(a.Status = 'No-Show') / SUM(a.Status IN ('Completed', 'No-Show')), 1) AS no_show_rate_pct
    FROM appointments a
    JOIN providers pr ON pr.ProviderID = a.ProviderID
    JOIN locations l  ON l.LocationID  = pr.LocationID
    WHERE a.ApptDate >  DATE_SUB(@as_of, INTERVAL 12 MONTH)
      AND a.ApptDate <= @as_of
    GROUP BY l.LocationName, pr.ProviderID, pr.FirstName, pr.LastName, pr.Specialty
),
ranked AS (
    SELECT *, RANK() OVER (PARTITION BY LocationName ORDER BY completed_visits DESC) AS rank_in_location
    FROM provider_year
)
SELECT LocationName, rank_in_location, provider, Specialty, completed_visits, no_show_rate_pct
FROM ranked
WHERE rank_in_location <= 3
ORDER BY LocationName, rank_in_location;


-- Q9a. Money: how much is billed and collected for each insurance type?
--      Skills: JOIN, conditional SUM, percentage of total with a window function.
SELECT p.InsuranceType,
       COUNT(*)                                                       AS bills,
       ROUND(SUM(b.BilledAmount))                                     AS billed,
       ROUND(SUM(CASE WHEN b.PaymentStatus = 'Paid' THEN b.BilledAmount ELSE 0 END)) AS collected,
       ROUND(100 * SUM(CASE WHEN b.PaymentStatus = 'Paid' THEN b.BilledAmount ELSE 0 END)
             / SUM(b.BilledAmount), 1)                                AS collection_rate_pct,
       ROUND(100 * SUM(b.BilledAmount) / SUM(SUM(b.BilledAmount)) OVER (), 1) AS pct_of_all_billing
FROM billing b
JOIN patients p ON p.PatientID = b.PatientID
GROUP BY p.InsuranceType
ORDER BY billed DESC;

-- Q9b. Money still owed: unpaid bills by age (accounts receivable aging) on 2026-11-30.
SELECT CASE
           WHEN DATEDIFF(@as_of, BillDate) <= 30 THEN '1) 0-30 days'
           WHEN DATEDIFF(@as_of, BillDate) <= 60 THEN '2) 31-60 days'
           WHEN DATEDIFF(@as_of, BillDate) <= 90 THEN '3) 61-90 days'
           ELSE '4) 90+ days'
       END AS age_bucket,
       COUNT(*)                 AS unpaid_bills,
       ROUND(SUM(BilledAmount)) AS amount_owed
FROM billing
WHERE PaymentStatus = 'Unpaid'
GROUP BY age_bucket
ORDER BY age_bucket;


-- Q10. Do patients in care get better? First vs latest score on each form,
--      for patients with at least 3 scores on that form. Lower score = better.
--      Skills: window functions ROW_NUMBER() and COUNT() OVER, CTE, self-comparison.
WITH ordered AS (
    SELECT PatientID, FormType, Score,
           ROW_NUMBER() OVER (PARTITION BY PatientID, FormType ORDER BY AssessDate, AssessmentID)      AS first_to_last,
           ROW_NUMBER() OVER (PARTITION BY PatientID, FormType ORDER BY AssessDate DESC, AssessmentID DESC) AS last_to_first,
           COUNT(*)     OVER (PARTITION BY PatientID, FormType)                                        AS n_scores
    FROM assessments
),
first_last AS (
    SELECT PatientID, FormType,
           MAX(CASE WHEN first_to_last = 1 THEN Score END) AS first_score,
           MAX(CASE WHEN last_to_first = 1 THEN Score END) AS latest_score
    FROM ordered
    WHERE n_scores >= 3
    GROUP BY PatientID, FormType
)
SELECT FormType,
       COUNT(*)                                       AS patients,
       ROUND(AVG(first_score), 1)                     AS avg_first_score,
       ROUND(AVG(latest_score), 1)                    AS avg_latest_score,
       ROUND(100 * AVG(latest_score < first_score), 1) AS pct_improved
FROM first_last
GROUP BY FormType
ORDER BY FormType;
