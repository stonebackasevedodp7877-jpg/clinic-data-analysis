-- 04_slow_queries_before.sql
-- Four everyday clinic queries, written the way a beginner often writes them,
-- run on the starting schema (primary keys + foreign-key indexes only).
-- python/benchmark.py times each one with EXPLAIN ANALYZE.
-- To look at a plan yourself in MySQL Workbench, put EXPLAIN ANALYZE in front of a query.
-- Each query starts with a "-- P<n>:" line; benchmark.py uses that line as its name.

USE clinic_portfolio;

-- P1: Front desk looks up a patient by last name and date of birth.
SELECT PatientID, FirstName, LastName, DOB, InsuranceType
FROM patients
WHERE LastName = 'Landry' AND DOB = '1989-04-19';

-- P2: Monthly visit and no-show counts for 2026.
SELECT MONTH(ApptDate) AS month_num,
       COUNT(*) AS appointments,
       SUM(Status = 'No-Show') AS no_shows
FROM appointments
WHERE YEAR(ApptDate) = 2026
GROUP BY month_num
ORDER BY month_num;

-- P3: One provider's schedule for one day, in time order.
SELECT AppointmentID, PatientID, ApptTime, VisitType, Status
FROM appointments
WHERE ProviderID = 14 AND ApptDate = '2026-11-02'
ORDER BY ApptTime, AppointmentID;

-- P4: Unpaid bills grouped by how old they are (accounts receivable aging).
SELECT CASE
           WHEN DATEDIFF('2026-11-30', BillDate) <= 30 THEN '0-30'
           WHEN DATEDIFF('2026-11-30', BillDate) <= 60 THEN '31-60'
           WHEN DATEDIFF('2026-11-30', BillDate) <= 90 THEN '61-90'
           ELSE '90+'
       END AS age_bucket,
       COUNT(*) AS unpaid_bills,
       SUM(BilledAmount) AS amount_owed
FROM billing
WHERE PaymentStatus = 'Unpaid'
GROUP BY age_bucket
ORDER BY age_bucket;
