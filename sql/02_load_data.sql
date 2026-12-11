-- 02_load_data.sql
-- Loads the CSV files made by python/generate_data.py.
-- Run it from the project folder with the mysql command-line client, so the
-- relative paths 'data/...' point at the CSV files:
--     mysql --login-path=local --local-infile=1 clinic_portfolio < sql/02_load_data.sql
-- (run_project.sh does this for you.)
-- \N in a CSV file means NULL (used for PaidDate on unpaid bills).

USE clinic_portfolio;
SET FOREIGN_KEY_CHECKS = 0;   -- faster bulk load; turned back on at the end

LOAD DATA LOCAL INFILE 'data/locations.csv'    INTO TABLE locations
    FIELDS TERMINATED BY ',' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'data/providers.csv'    INTO TABLE providers
    FIELDS TERMINATED BY ',' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'data/patients.csv'     INTO TABLE patients
    FIELDS TERMINATED BY ',' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'data/appointments.csv' INTO TABLE appointments
    FIELDS TERMINATED BY ',' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'data/assessments.csv'  INTO TABLE assessments
    FIELDS TERMINATED BY ',' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'data/billing.csv'      INTO TABLE billing
    FIELDS TERMINATED BY ',' LINES TERMINATED BY '\n' IGNORE 1 LINES;

SET FOREIGN_KEY_CHECKS = 1;

-- Check: these counts should match what generate_data.py printed.
SELECT 'locations' AS table_name, COUNT(*) AS row_count FROM locations
UNION ALL SELECT 'providers',    COUNT(*) FROM providers
UNION ALL SELECT 'patients',     COUNT(*) FROM patients
UNION ALL SELECT 'appointments', COUNT(*) FROM appointments
UNION ALL SELECT 'assessments',  COUNT(*) FROM assessments
UNION ALL SELECT 'billing',      COUNT(*) FROM billing;

-- Check: no orphan rows (every appointment points at a real patient). Expect 0.
SELECT COUNT(*) AS orphan_appointments
FROM appointments a
LEFT JOIN patients p ON p.PatientID = a.PatientID
WHERE p.PatientID IS NULL;
