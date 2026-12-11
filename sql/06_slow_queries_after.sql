-- 06_slow_queries_after.sql
-- The same four queries after 05_add_indexes.sql.
-- Only P2 is rewritten: YEAR(ApptDate) = 2026 hides the column inside a function,
-- so no index can be used. A date range asks for exactly the same rows and can use the index.
-- Results are identical to 04 (run_project.sh checks this).

USE clinic_portfolio;

-- P1: Front desk looks up a patient by last name and date of birth.
SELECT PatientID, FirstName, LastName, DOB, InsuranceType
FROM patients
WHERE LastName = 'Landry' AND DOB = '1989-04-19';

-- P2: Monthly visit and no-show counts for 2026 (rewritten as a date range).
SELECT MONTH(ApptDate) AS month_num,
       COUNT(*) AS appointments,
       SUM(Status = 'No-Show') AS no_shows
FROM appointments
WHERE ApptDate >= '2026-01-01' AND ApptDate < '2027-01-01'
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
