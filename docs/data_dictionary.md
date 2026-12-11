# Data dictionary

All data is synthetic (made by `python/generate_data.py`). Dates run from 2024-01-01 to 2026-11-30.

## locations (5 rows)
| Column | Type | Meaning |
|---|---|---|
| LocationID | INT, PK | clinic site id |
| LocationName | VARCHAR(50) | North / South / East / West / Central Clinic |

## providers (60 rows)
| Column | Type | Meaning |
|---|---|---|
| ProviderID | INT, PK | provider id |
| FirstName, LastName | VARCHAR(50) | fake names |
| Specialty | VARCHAR(50) | Family Medicine, Internal Medicine, Behavioral Health, Pain Management |
| LocationID | INT, FK → locations | the site the provider works at |

## patients (100,000 rows)
| Column | Type | Meaning |
|---|---|---|
| PatientID | INT, PK | patient id |
| FirstName, LastName | VARCHAR(50) | fake names |
| DOB | DATE | date of birth (adults only) |
| Sex | CHAR(1) | F or M |
| ZipCode | CHAR(5) | a New Orleans-area zip code |
| InsuranceType | VARCHAR(20) | Commercial, Medicare, Medicaid, Self-pay |
| RegisteredDate | DATE | when the patient joined the clinic's records |

## appointments (997,375 rows)
| Column | Type | Meaning |
|---|---|---|
| AppointmentID | INT, PK | appointment id (grows with time for each patient) |
| PatientID | INT, FK → patients | who the visit is for |
| ProviderID | INT, FK → providers | who sees the patient |
| LocationID | INT, FK → locations | where |
| BookedDate | DATE | the day the appointment was made |
| ApptDate | DATE | the day of the visit (weekdays only) |
| ApptTime | TIME | 08:00 to 16:30, every 30 minutes |
| VisitType | VARCHAR(20) | New Patient, Follow-up, Annual Physical, Telehealth |
| Status | VARCHAR(10) | Completed, No-Show, Cancelled |

## billing (787,284 rows, one per completed visit)
| Column | Type | Meaning |
|---|---|---|
| BillID | INT, PK | bill id |
| AppointmentID | INT, FK → appointments, UNIQUE | the visit billed |
| PatientID | INT, FK → patients | who owes |
| BilledAmount | DECIMAL(8,2) | amount billed in US dollars |
| BillDate | DATE | same as the visit date |
| PaymentStatus | VARCHAR(10) | Paid, Unpaid, Denied |
| PaidDate | DATE, NULL | when it was paid (NULL if not paid) |

## assessments (253,550 rows)
| Column | Type | Meaning |
|---|---|---|
| AssessmentID | INT, PK | assessment id |
| AppointmentID | INT, FK → appointments | the visit where the form was filled in |
| PatientID | INT, FK → patients | who filled it in |
| FormType | VARCHAR(10) | PHQ-9 (depression, 0-27), GAD-7 (anxiety, 0-21), PEG (pain, 0-10) |
| Score | TINYINT | lower is better on all three forms |
| AssessDate | DATE | same as the visit date |

## vw_dashboard_appointments (view, one row per appointment)
Built in `sql/08_dashboard_view.sql` for Power BI. Adds: ApptMonth, Weekday, WeekdayNum (1 = Monday), LeadDays, LeadBucket, LeadBucketOrder, the 0/1 flags IsNoShow, IsKeptOrMissed, IsCompleted, IsFirstVisit, AgeGroup, InsuranceType, ProviderName, Specialty, LocationName, BilledAmount, CollectedAmount.
