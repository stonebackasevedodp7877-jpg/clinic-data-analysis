-- 01_schema.sql
-- Creates the clinic_portfolio database and its 6 tables.
-- Every table has a primary key, and every foreign-key column has its own named index
-- (MySQL needs one for each foreign key; naming it ourselves keeps it stable).
-- This is the "reasonably designed" starting point. Extra indexes are added later in 05_add_indexes.sql.

DROP DATABASE IF EXISTS clinic_portfolio;
CREATE DATABASE clinic_portfolio;
USE clinic_portfolio;

CREATE TABLE locations (
    LocationID   INT PRIMARY KEY,
    LocationName VARCHAR(50) NOT NULL
);

CREATE TABLE providers (
    ProviderID INT PRIMARY KEY,
    FirstName  VARCHAR(50) NOT NULL,
    LastName   VARCHAR(50) NOT NULL,
    Specialty  VARCHAR(50) NOT NULL,
    LocationID INT NOT NULL,
    INDEX idx_providers_location (LocationID),
    FOREIGN KEY (LocationID) REFERENCES locations (LocationID)
);

CREATE TABLE patients (
    PatientID      INT PRIMARY KEY,
    FirstName      VARCHAR(50) NOT NULL,
    LastName       VARCHAR(50) NOT NULL,
    DOB            DATE NOT NULL,
    Sex            CHAR(1) NOT NULL,
    ZipCode        CHAR(5) NOT NULL,
    InsuranceType  VARCHAR(20) NOT NULL,   -- Commercial, Medicare, Medicaid, Self-pay
    RegisteredDate DATE NOT NULL
);

CREATE TABLE appointments (
    AppointmentID INT PRIMARY KEY,
    PatientID     INT NOT NULL,
    ProviderID    INT NOT NULL,
    LocationID    INT NOT NULL,
    BookedDate    DATE NOT NULL,          -- the day the appointment was made
    ApptDate      DATE NOT NULL,          -- the day of the visit
    ApptTime      TIME NOT NULL,
    VisitType     VARCHAR(20) NOT NULL,   -- New Patient, Follow-up, Annual Physical, Telehealth
    Status        VARCHAR(10) NOT NULL,   -- Completed, No-Show, Cancelled
    INDEX idx_appt_patient (PatientID),
    INDEX idx_appt_provider (ProviderID),
    INDEX idx_appt_location (LocationID),
    FOREIGN KEY (PatientID)  REFERENCES patients (PatientID),
    FOREIGN KEY (ProviderID) REFERENCES providers (ProviderID),
    FOREIGN KEY (LocationID) REFERENCES locations (LocationID)
);

CREATE TABLE assessments (
    AssessmentID  INT PRIMARY KEY,
    AppointmentID INT NOT NULL,
    PatientID     INT NOT NULL,
    FormType      VARCHAR(10) NOT NULL,   -- PHQ-9 (depression), GAD-7 (anxiety), PEG (pain)
    Score         TINYINT NOT NULL,       -- lower is better on all three forms
    AssessDate    DATE NOT NULL,
    INDEX idx_assess_appointment (AppointmentID),
    INDEX idx_assess_patient (PatientID),
    FOREIGN KEY (AppointmentID) REFERENCES appointments (AppointmentID),
    FOREIGN KEY (PatientID)     REFERENCES patients (PatientID)
);

CREATE TABLE billing (
    BillID        INT PRIMARY KEY,
    AppointmentID INT NOT NULL UNIQUE,    -- one bill per completed visit
    PatientID     INT NOT NULL,
    BilledAmount  DECIMAL(8,2) NOT NULL,
    BillDate      DATE NOT NULL,
    PaymentStatus VARCHAR(10) NOT NULL,   -- Paid, Unpaid, Denied
    PaidDate      DATE NULL,
    INDEX idx_billing_patient (PatientID),
    FOREIGN KEY (AppointmentID) REFERENCES appointments (AppointmentID),
    FOREIGN KEY (PatientID)     REFERENCES patients (PatientID)
);
