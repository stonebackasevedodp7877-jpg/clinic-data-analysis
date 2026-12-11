-- 07_remove_indexes.sql
-- Undo 05_add_indexes.sql, to measure the "before" numbers again.

USE clinic_portfolio;
DROP INDEX idx_patients_lastname_dob       ON patients;
DROP INDEX idx_appt_date_status            ON appointments;
DROP INDEX idx_appt_provider_date_time     ON appointments;
DROP INDEX idx_billing_status_date_amount  ON billing;
