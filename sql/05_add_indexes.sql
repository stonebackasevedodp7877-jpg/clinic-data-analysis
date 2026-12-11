-- 05_add_indexes.sql
-- The fix: four indexes, each made for one of the slow queries in 04.
-- Rule used: columns compared with = go first, then the range or ORDER BY column.
-- A "covering" index holds every column the query needs, so MySQL never has to open the table rows.

USE clinic_portfolio;

-- P1: look up by last name, then date of birth.
CREATE INDEX idx_patients_lastname_dob ON patients (LastName, DOB);

-- P2: covering index for date-range reports (the query is also rewritten, see 06).
CREATE INDEX idx_appt_date_status ON appointments (ApptDate, Status);

-- P3: provider + day, and rows come out already sorted by time (no extra sort step).
CREATE INDEX idx_appt_provider_date_time ON appointments (ProviderID, ApptDate, ApptTime);

-- P4: covering index for the unpaid-bills report.
CREATE INDEX idx_billing_status_date_amount ON billing (PaymentStatus, BillDate, BilledAmount);

ANALYZE TABLE patients, appointments, billing;   -- refresh the statistics the optimizer uses
