-- 08_dashboard_view.sql
-- One flat table for the Power BI dashboard: one row per appointment, with the
-- patient, provider, location and billing facts already joined in.
-- python/export_for_powerbi.py saves this view to data/dashboard_appointments.csv.
-- Power BI then only needs simple sums; the joins and definitions stay in SQL,
-- so the dashboard and the SQL answers use exactly the same rules.

USE clinic_portfolio;

CREATE OR REPLACE VIEW vw_dashboard_appointments AS
SELECT
    a.AppointmentID,
    a.ApptDate,
    DATE_FORMAT(a.ApptDate, '%Y-%m-01')                         AS ApptMonth,
    DAYNAME(a.ApptDate)                                         AS Weekday,
    DAYOFWEEK(a.ApptDate) - 1                                   AS WeekdayNum,   -- 1 = Monday
    DATEDIFF(a.ApptDate, a.BookedDate)                          AS LeadDays,
    CASE
        WHEN DATEDIFF(a.ApptDate, a.BookedDate) <= 6  THEN '0-6 days'
        WHEN DATEDIFF(a.ApptDate, a.BookedDate) <= 13 THEN '7-13 days'
        WHEN DATEDIFF(a.ApptDate, a.BookedDate) <= 27 THEN '14-27 days'
        ELSE '28+ days'
    END                                                         AS LeadBucket,
    CASE
        WHEN DATEDIFF(a.ApptDate, a.BookedDate) <= 6  THEN 1
        WHEN DATEDIFF(a.ApptDate, a.BookedDate) <= 13 THEN 2
        WHEN DATEDIFF(a.ApptDate, a.BookedDate) <= 27 THEN 3
        ELSE 4
    END                                                         AS LeadBucketOrder,  -- for sorting in Power BI
    a.VisitType,
    a.Status,
    (a.Status = 'No-Show')                                      AS IsNoShow,
    (a.Status IN ('Completed', 'No-Show'))                      AS IsKeptOrMissed,
    (a.Status = 'Completed')                                    AS IsCompleted,
    COALESCE(a.AppointmentID = fv.FirstVisitID, 0)              AS IsFirstVisit,
    a.PatientID,
    CASE
        WHEN TIMESTAMPDIFF(YEAR, p.DOB, a.ApptDate) < 30 THEN '18-29'
        WHEN TIMESTAMPDIFF(YEAR, p.DOB, a.ApptDate) < 45 THEN '30-44'
        WHEN TIMESTAMPDIFF(YEAR, p.DOB, a.ApptDate) < 65 THEN '45-64'
        ELSE '65+'
    END                                                         AS AgeGroup,
    p.InsuranceType,
    CONCAT(pr.FirstName, ' ', pr.LastName)                      AS ProviderName,
    pr.Specialty,
    l.LocationName,
    COALESCE(b.BilledAmount, 0)                                 AS BilledAmount,
    CASE WHEN b.PaymentStatus = 'Paid' THEN b.BilledAmount ELSE 0 END AS CollectedAmount
FROM appointments a
JOIN patients  p  ON p.PatientID   = a.PatientID
JOIN providers pr ON pr.ProviderID = a.ProviderID
JOIN locations l  ON l.LocationID  = pr.LocationID
LEFT JOIN billing b ON b.AppointmentID = a.AppointmentID
LEFT JOIN (
    -- each patient's first completed visit (IDs grow with time for each patient)
    SELECT PatientID, MIN(AppointmentID) AS FirstVisitID
    FROM appointments
    WHERE Status = 'Completed'
    GROUP BY PatientID
) fv ON fv.PatientID = a.PatientID;

-- Quick check: should show 10 rows.
SELECT * FROM vw_dashboard_appointments LIMIT 10;
