"""
Generate a synthetic dataset for a fictional multi-site outpatient clinic.

All data is fake. No real patient information is used.
Only the Python standard library is needed (no pip install).

Usage:
    python3 python/generate_data.py                  # full size (~1M appointments)
    python3 python/generate_data.py --patients 5000  # small, fast test run

Output: CSV files in data/ (one per table), ready for MySQL LOAD DATA.

The same --seed always produces exactly the same files, so anyone who runs
this script gets the same numbers as the README.

Patterns built into the data on purpose (so the analysis has something
to find). The SQL analysis does not know these rules; it has to discover them:
  * No-shows are more likely when the visit is booked far ahead,
    on Mondays and Fridays, in December, for patients aged 18-29,
    for self-pay and Medicaid patients, and for a small group of
    "repeat no-show" patients.
  * Telehealth visits have fewer no-shows.
  * Self-pay bills are paid less often.
  * Patients in a depression/anxiety or chronic-pain care track
    tend to score a little better (lower) on each follow-up assessment.
"""

import argparse
import csv
import math
import os
import random
from datetime import date, timedelta

# ----------------------------------------------------------------------
# Fixed settings
# ----------------------------------------------------------------------
START = date(2024, 1, 1)      # first day of data
AS_OF = date(2026, 11, 30)    # "today" for this dataset (last day of data)

LOCATIONS = [
    (1, "North Clinic"),
    (2, "South Clinic"),
    (3, "East Clinic"),
    (4, "West Clinic"),
    (5, "Central Clinic"),
]

SPECIALTIES = ["Family Medicine", "Internal Medicine", "Behavioral Health", "Pain Management"]

FIRST_NAMES = [
    "James", "Mary", "Robert", "Patricia", "John", "Jennifer", "Michael", "Linda",
    "David", "Elizabeth", "William", "Barbara", "Richard", "Susan", "Joseph", "Jessica",
    "Thomas", "Sarah", "Charles", "Karen", "Daniel", "Lisa", "Matthew", "Nancy",
    "Anthony", "Betty", "Mark", "Sandra", "Steven", "Ashley", "Andrew", "Emily",
    "Kevin", "Donna", "Brian", "Michelle", "Jose", "Carol", "Luis", "Amanda",
    "Wei", "Mei", "Minh", "Linh", "Aisha", "Fatima", "Andre", "Keisha",
    "Carlos", "Maria", "Juan", "Ana", "Tyrone", "Imani", "Jamal", "Tanya",
]
LAST_NAMES = [
    "Smith", "Johnson", "Williams", "Brown", "Jones", "Garcia", "Miller", "Davis",
    "Rodriguez", "Martinez", "Hernandez", "Lopez", "Gonzalez", "Wilson", "Anderson",
    "Thomas", "Taylor", "Moore", "Jackson", "Martin", "Lee", "Perez", "Thompson",
    "White", "Harris", "Sanchez", "Clark", "Ramirez", "Lewis", "Robinson", "Walker",
    "Young", "Allen", "King", "Wright", "Scott", "Torres", "Nguyen", "Hill", "Flores",
    "Green", "Adams", "Nelson", "Baker", "Hall", "Rivera", "Campbell", "Mitchell",
    "Carter", "Roberts", "Boudreaux", "Thibodeaux", "Landry", "Broussard", "Hebert",
    "Fontenot", "Guidry", "Richard", "Comeaux", "Arceneaux", "Chen", "Wang", "Tran",
]
ZIP_CODES = ["70123", "70121", "70001", "70002", "70003", "70005", "70006",
             "70062", "70065", "70115", "70118", "70119", "70122", "70125"]

INSURANCE = [("Commercial", 0.45), ("Medicare", 0.22), ("Medicaid", 0.23), ("Self-pay", 0.10)]
TRACKS = [("None", 0.50), ("Mood", 0.25), ("Pain", 0.25)]  # which forms a patient fills in

VISIT_PRICE = {"New Patient": 250, "Follow-up": 150, "Annual Physical": 200, "Telehealth": 110}
APPT_TIMES = [f"{h:02d}:{m:02d}:00" for h in range(8, 17) for m in (0, 30)]


def weighted(rng, pairs):
    """Pick one value from [(value, weight), ...]."""
    r = rng.random() * sum(w for _, w in pairs)
    for value, w in pairs:
        r -= w
        if r <= 0:
            return value
    return pairs[-1][0]


def to_weekday(rng, d):
    """Clinic is closed on weekends: move a Saturday/Sunday visit to a random
    weekday of the next week (so no weekday gets extra visits)."""
    if d.weekday() >= 5:
        d += timedelta(days=(7 - d.weekday()) + rng.randint(0, 4))
    return d


def poisson(rng, lam):
    """Random whole number with average lam (Knuth's method, fine for small lam)."""
    if lam > 30:  # normal approximation for large averages
        return max(0, int(round(rng.gauss(lam, math.sqrt(lam)))))
    limit, k, p = math.exp(-lam), 0, 1.0
    while True:
        p *= rng.random()
        if p <= limit:
            return k
        k += 1


def age_on(dob, day):
    return day.year - dob.year - ((day.month, day.day) < (dob.month, dob.day))


def no_show_chance(lead_days, appt_date, age, insurance, visit_type, repeat_no_show):
    """The hidden rule for no-shows (the analysis has to rediscover it)."""
    p = 0.07
    if lead_days >= 28:
        p += 0.10
    elif lead_days >= 14:
        p += 0.05
    elif lead_days >= 7:
        p += 0.02
    if appt_date.weekday() == 0:      # Monday
        p += 0.03
    elif appt_date.weekday() == 4:    # Friday
        p += 0.02
    if appt_date.month == 12:
        p += 0.03
    elif appt_date.month == 7:
        p += 0.02
    if 18 <= age <= 29:
        p += 0.05
    elif age >= 65:
        p -= 0.02
    if insurance == "Self-pay":
        p += 0.06
    elif insurance == "Medicaid":
        p += 0.03
    if visit_type == "Telehealth":
        p -= 0.04
    elif visit_type == "New Patient":
        p += 0.02
    if repeat_no_show:
        p += 0.20
    return max(0.01, p)


def main():
    parser = argparse.ArgumentParser(description="Generate synthetic clinic data.")
    parser.add_argument("--patients", type=int, default=100_000)
    parser.add_argument("--providers", type=int, default=60)
    parser.add_argument("--visits-per-month", type=float, default=0.86,
                        help="average visits per patient per month")
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--out", default=os.path.join(os.path.dirname(__file__), "..", "data"))
    args = parser.parse_args()

    rng = random.Random(args.seed)
    os.makedirs(args.out, exist_ok=True)
    path = lambda name: os.path.join(args.out, name)
    total_days = (AS_OF - START).days

    # ---------------- locations ----------------
    with open(path("locations.csv"), "w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["LocationID", "LocationName"])
        w.writerows(LOCATIONS)

    # ---------------- providers ----------------
    providers = []
    with open(path("providers.csv"), "w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["ProviderID", "FirstName", "LastName", "Specialty", "LocationID"])
        for pid in range(1, args.providers + 1):
            specialty = SPECIALTIES[(pid - 1) % len(SPECIALTIES)]
            location = ((pid - 1) // len(SPECIALTIES)) % len(LOCATIONS) + 1
            providers.append((pid, specialty, location))
            w.writerow([pid, rng.choice(FIRST_NAMES), rng.choice(LAST_NAMES), specialty, location])
    by_specialty = {s: [p for p in providers if p[1] == s] for s in SPECIALTIES}

    # Open the big files once and stream rows into them.
    f_pat = open(path("patients.csv"), "w", newline="")
    f_app = open(path("appointments.csv"), "w", newline="")
    f_ass = open(path("assessments.csv"), "w", newline="")
    f_bil = open(path("billing.csv"), "w", newline="")
    w_pat, w_app, w_ass, w_bil = (csv.writer(x, lineterminator="\n") for x in (f_pat, f_app, f_ass, f_bil))
    w_pat.writerow(["PatientID", "FirstName", "LastName", "DOB", "Sex", "ZipCode",
                    "InsuranceType", "RegisteredDate"])
    w_app.writerow(["AppointmentID", "PatientID", "ProviderID", "LocationID", "BookedDate",
                    "ApptDate", "ApptTime", "VisitType", "Status"])
    w_ass.writerow(["AssessmentID", "AppointmentID", "PatientID", "FormType", "Score", "AssessDate"])
    w_bil.writerow(["BillID", "AppointmentID", "PatientID", "BilledAmount", "BillDate",
                    "PaymentStatus", "PaidDate"])

    appt_id = ass_id = bill_id = 0

    for patient_id in range(1, args.patients + 1):
        # --- the patient ---
        # The clinic moved to this system in January 2024: 35% of patients were already
        # patients then (registered in the first 3 months); the rest join over time,
        # leaning later, so the clinic grows.
        if rng.random() < 0.35:
            reg = START + timedelta(days=rng.randint(0, 89))
        else:
            reg = START + timedelta(days=int(total_days * math.sqrt(rng.random()) * 0.97))
        age_at_start = int(min(90, max(18, rng.gauss(46, 17))))
        dob = START - timedelta(days=age_at_start * 365 + rng.randint(0, 364))
        insurance = weighted(rng, INSURANCE)
        if age_on(dob, reg) >= 65 and rng.random() < 0.8:
            insurance = "Medicare"
        track = weighted(rng, TRACKS)
        repeat_no_show = rng.random() < 0.05
        w_pat.writerow([patient_id, rng.choice(FIRST_NAMES), rng.choice(LAST_NAMES),
                        dob.isoformat(), rng.choice("FM"), rng.choice(ZIP_CODES),
                        insurance, reg.isoformat()])

        # main provider: matches the care track when there is one
        if track == "Mood":
            main_provider = rng.choice(by_specialty["Behavioral Health"])
        elif track == "Pain":
            main_provider = rng.choice(by_specialty["Pain Management"])
        else:
            main_provider = rng.choice(by_specialty[rng.choice(["Family Medicine", "Internal Medicine"])])

        # --- the patient's appointments ---
        # Patients don't stay forever: each one stays about 20 months on average.
        days_active = min((AS_OF - reg).days, int(rng.expovariate(1 / 600)) + 30)
        months_active = days_active / 30.4
        n_visits = max(1, poisson(rng, args.visits_per_month * months_active))
        visit_days = sorted(rng.randint(0, days_active) for _ in range(n_visits))

        baseline = {"Mood": rng.randint(10, 22), "Pain": rng.randint(5, 9)}.get(track)
        scored_visits = 0

        for i, offset in enumerate(visit_days):
            appt_date = to_weekday(rng, reg + timedelta(days=offset))
            if appt_date > AS_OF:          # pushed past the last day: use the last weekday instead
                appt_date = AS_OF
                while appt_date.weekday() >= 5:
                    appt_date -= timedelta(days=1)
            if i == 0:
                visit_type = "New Patient"
            else:
                visit_type = weighted(rng, [("Follow-up", 0.62), ("Telehealth", 0.23),
                                            ("Annual Physical", 0.15)])
            lead = min(int(rng.expovariate(1 / 13)), 90)
            if visit_type == "New Patient":
                lead = min(lead, 21)
            booked = appt_date - timedelta(days=lead)

            provider = main_provider if rng.random() < 0.88 else rng.choice(providers)
            location = provider[2]

            age = age_on(dob, appt_date)
            p_ns = no_show_chance(lead, appt_date, age, insurance, visit_type, repeat_no_show)
            r = rng.random()
            if r < p_ns:
                status = "No-Show"
            elif r < p_ns + 0.08:
                status = "Cancelled"
            else:
                status = "Completed"

            appt_id += 1
            w_app.writerow([appt_id, patient_id, provider[0], location, booked.isoformat(),
                            appt_date.isoformat(), rng.choice(APPT_TIMES), visit_type, status])

            if status != "Completed":
                continue

            # --- a bill for every completed visit ---
            amount = round(VISIT_PRICE[visit_type] * rng.uniform(0.85, 1.15), 2)
            if insurance == "Medicaid":
                amount = round(amount * 0.8, 2)
            pay_rate = {"Commercial": 0.93, "Medicare": 0.95, "Medicaid": 0.88, "Self-pay": 0.62}[insurance]
            paid_date = appt_date + timedelta(days=rng.randint(7, 75))
            if rng.random() < pay_rate and paid_date <= AS_OF:
                pay_status, paid = "Paid", paid_date.isoformat()
            elif insurance != "Self-pay" and rng.random() < 0.25:
                pay_status, paid = "Denied", r"\N"
            else:
                pay_status, paid = "Unpaid", r"\N"
            bill_id += 1
            w_bil.writerow([bill_id, appt_id, patient_id, f"{amount:.2f}", appt_date.isoformat(),
                            pay_status, paid])

            # --- an assessment form at some completed visits ---
            if track != "None" and rng.random() < 0.55:
                if track == "Mood":
                    form = "PHQ-9" if rng.random() < 0.6 else "GAD-7"
                    top = 27 if form == "PHQ-9" else 21
                    score = baseline - 0.8 * scored_visits + rng.gauss(0, 2.5)
                else:
                    form, top = "PEG", 10
                    score = baseline - 0.25 * scored_visits + rng.gauss(0, 1.0)
                score = int(round(min(top, max(0, score))))
                scored_visits += 1
                ass_id += 1
                w_ass.writerow([ass_id, appt_id, patient_id, form, score, appt_date.isoformat()])
            elif track == "None" and visit_type == "Annual Physical" and rng.random() < 0.7:
                ass_id += 1
                w_ass.writerow([ass_id, appt_id, patient_id, "PHQ-9",
                                int(min(27, max(0, round(rng.gauss(3, 2.5))))), appt_date.isoformat()])

    for f in (f_pat, f_app, f_ass, f_bil):
        f.close()

    print(f"patients:     {args.patients:>9,}")
    print(f"providers:    {args.providers:>9,}")
    print(f"appointments: {appt_id:>9,}")
    print(f"billing:      {bill_id:>9,}")
    print(f"assessments:  {ass_id:>9,}")
    print(f"CSV files written to {os.path.abspath(args.out)}")


if __name__ == "__main__":
    main()
