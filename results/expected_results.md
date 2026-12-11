# Expected results

These are the answers from `sql/03_business_questions.sql` on the default dataset
(`python3 python/generate_data.py`, seed 42: 100,000 patients, 997,375 appointments).
If you run the same steps, you should get the same numbers.

Reminder: the data is synthetic and its patterns were built into the generator on purpose.
These results show that the SQL finds those patterns; they are not facts about a real clinic.

## Q1. Clinic at a glance

| appointments | completed_visits | no_shows | cancellations | no_show_rate_pct | patients_seen | total_billed | total_collected | collection_rate_pct |
|---|---|---|---|---|---|---|---|---|
| 997375 | 787284 | 129701 | 80390 | 14.1 | 100000 | 119332594 | 101458363 | 85.0 |

## Q2. Visits, no-show rate and new patients per month

Note: patients who were already with the clinic in January 2024 count as "new" in their first month in this system, so new-patient numbers before about mid-2024 are too high. Read the new-patient trend from mid-2024 on.

| month | appointments | completed_visits | no_show_rate_pct | new_patients |
|---|---|---|---|---|
| 2024-01 | 5313 | 4105 | 16.0 | 3334 |
| 2024-02 | 14757 | 11604 | 14.6 | 7283 |
| 2024-03 | 23881 | 18837 | 14.5 | 9261 |
| 2024-04 | 29303 | 23130 | 14.3 | 7592 |
| 2024-05 | 29479 | 23212 | 14.0 | 4069 |
| 2024-06 | 24781 | 19753 | 13.4 | 2047 |
| 2024-07 | 27645 | 21359 | 15.9 | 1378 |
| 2024-08 | 25906 | 20611 | 13.7 | 1080 |
| 2024-09 | 24159 | 18968 | 14.2 | 966 |
| 2024-10 | 26159 | 20814 | 13.4 | 1013 |
| 2024-11 | 23817 | 18909 | 13.6 | 1000 |
| 2024-12 | 24606 | 18771 | 17.1 | 1143 |
| 2025-01 | 26083 | 20682 | 13.7 | 1369 |
| 2025-02 | 22259 | 17471 | 14.3 | 1210 |
| 2025-03 | 23716 | 18963 | 13.5 | 1465 |
| 2025-04 | 25170 | 20011 | 13.7 | 1580 |
| 2025-05 | 25707 | 20423 | 13.5 | 1685 |
| 2025-06 | 24700 | 19528 | 13.8 | 1690 |
| 2025-07 | 27624 | 21378 | 15.9 | 1902 |
| 2025-08 | 25884 | 20604 | 13.5 | 1928 |
| 2025-09 | 27569 | 21936 | 13.6 | 2201 |
| 2025-10 | 30058 | 23758 | 13.8 | 2408 |
| 2025-11 | 26760 | 21246 | 13.7 | 2169 |
| 2025-12 | 31538 | 24105 | 17.0 | 2546 |
| 2026-01 | 31102 | 24632 | 14.0 | 2597 |
| 2026-02 | 29205 | 23312 | 13.5 | 2507 |
| 2026-03 | 33478 | 26612 | 13.6 | 2884 |
| 2026-04 | 34303 | 27319 | 13.3 | 3044 |
| 2026-05 | 33771 | 26773 | 13.7 | 2871 |
| 2026-06 | 36556 | 28897 | 14.0 | 3205 |
| 2026-07 | 40149 | 31116 | 15.6 | 3424 |
| 2026-08 | 37222 | 29543 | 13.6 | 3292 |
| 2026-09 | 40656 | 32274 | 13.5 | 3652 |
| 2026-10 | 41953 | 33326 | 13.7 | 4001 |
| 2026-11 | 42106 | 33302 | 13.8 | 3110 |

## Q3. No-show rate by month of the year

| month_num | month_name | kept_or_missed | no_show_rate_pct |
|---|---|---|---|
| 12 | December | 51674 | 17.0 |
| 7 | July | 87706 | 15.8 |
| 2 | February | 60926 | 14.0 |
| 1 | January | 57486 | 14.0 |
| 6 | June | 79070 | 13.8 |
| 3 | March | 74748 | 13.8 |
| 5 | May | 81651 | 13.8 |
| 9 | September | 84792 | 13.7 |
| 11 | November | 85138 | 13.7 |
| 4 | April | 81677 | 13.7 |
| 10 | October | 90234 | 13.7 |
| 8 | August | 81883 | 13.6 |

## Q4. No-show rate by weekday

| weekday_num | weekday | kept_or_missed | no_show_rate_pct |
|---|---|---|---|
| 2 | Monday | 186595 | 16.3 |
| 3 | Tuesday | 182178 | 13.1 |
| 4 | Wednesday | 182949 | 13.0 |
| 5 | Thursday | 182203 | 13.0 |
| 6 | Friday | 183060 | 15.3 |

## Q5. No-show rate by booking lead time

| lead_bucket | kept_or_missed | no_show_rate_pct |
|---|---|---|
| 1) 0-6 days | 381139 | 11.1 |
| 2) 7-13 days | 222901 | 13.4 |
| 3) 14-27 days | 217285 | 16.8 |
| 4) 28+ days | 95660 | 21.9 |

## Q6. No-show rate by age group and insurance

| age_group | InsuranceType | kept_or_missed | no_show_rate_pct |
|---|---|---|---|
| 18-29 | Self-pay | 13447 | 24.1 |
| 18-29 | Medicaid | 31801 | 20.8 |
| 45-64 | Self-pay | 37426 | 18.9 |
| 30-44 | Self-pay | 25953 | 18.7 |
| 18-29 | Medicare | 29879 | 17.9 |
| 18-29 | Commercial | 61474 | 17.7 |
| 65+ | Self-pay | 3719 | 17.1 |
| 30-44 | Medicaid | 60193 | 15.9 |
| 45-64 | Medicaid | 87685 | 15.6 |
| 65+ | Medicaid | 8199 | 13.0 |
| 30-44 | Commercial | 120307 | 12.6 |
| 30-44 | Medicare | 57824 | 12.5 |
| 45-64 | Commercial | 167901 | 12.4 |
| 45-64 | Medicare | 82894 | 12.4 |
| 65+ | Commercial | 16325 | 10.4 |
| 65+ | Medicare | 111958 | 10.3 |

## Q7. Frequent no-show patients

| patients_5plus_visits | frequent_no_show_patients | pct_of_patients | share_of_all_no_shows_pct |
|---|---|---|---|
| 63737 | 6710 | 10.5 | 23.9 |

## Q8. 3 busiest providers at each location (last 12 months)

| LocationName | rank_in_location | provider | Specialty | completed_visits | no_show_rate_pct |
|---|---|---|---|---|---|
| Central Clinic | 1 | Fatima Jones | Pain Management | 6062 | 13.7 |
| Central Clinic | 2 | Sarah Thibodeaux | Internal Medicine | 5852 | 13.5 |
| Central Clinic | 3 | Ashley Harris | Internal Medicine | 5834 | 13.9 |
| East Clinic | 1 | Ashley Wright | Pain Management | 6034 | 13.0 |
| East Clinic | 2 | Aisha Arceneaux | Pain Management | 5934 | 14.2 |
| East Clinic | 3 | Robert Campbell | Behavioral Health | 5904 | 13.3 |
| North Clinic | 1 | Mary Mitchell | Internal Medicine | 6110 | 14.0 |
| North Clinic | 2 | Charles Garcia | Behavioral Health | 6035 | 15.1 |
| North Clinic | 3 | Sarah Martinez | Behavioral Health | 5873 | 14.7 |
| South Clinic | 1 | Anthony Miller | Behavioral Health | 5843 | 13.6 |
| South Clinic | 2 | Brian Garcia | Behavioral Health | 5824 | 14.3 |
| South Clinic | 3 | Matthew Hebert | Pain Management | 5814 | 13.3 |
| West Clinic | 1 | Aisha Wright | Behavioral Health | 5837 | 13.6 |
| West Clinic | 2 | Imani Green | Pain Management | 5748 | 14.1 |
| West Clinic | 3 | Michelle Jackson | Behavioral Health | 5731 | 13.2 |

## Q9a. Billed and collected by insurance type

| InsuranceType | bills | billed | collected | collection_rate_pct | pct_of_all_billing |
|---|---|---|---|---|---|
| Commercial | 317390 | 50085027 | 43962629 | 87.8 | 42.0 |
| Medicare | 248162 | 39238064 | 35061178 | 89.4 | 32.9 |
| Medicaid | 157000 | 19805728 | 16457939 | 83.1 | 16.6 |
| Self-pay | 64732 | 10203776 | 5976617 | 58.6 | 8.6 |

## Q9b. Unpaid bills by age on 2026-11-30

| age_bucket | unpaid_bills | amount_owed |
|---|---|---|
| 1) 0-30 days | 22744 | 3390446 |
| 2) 31-60 days | 12628 | 1921268 |
| 3) 61-90 days | 3823 | 579878 |
| 4) 90+ days | 56835 | 8589962 |

## Q10. First vs latest assessment score (patients with 3+ scores)

| FormType | patients | avg_first_score | avg_latest_score | pct_improved |
|---|---|---|---|---|
| GAD-7 | 6518 | 15.0 | 10.1 | 84.7 |
| PEG | 14256 | 7.0 | 5.6 | 69.8 |
| PHQ-9 | 13702 | 12.2 | 8.7 | 72.7 |
