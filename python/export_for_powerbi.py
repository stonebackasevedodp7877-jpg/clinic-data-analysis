"""
Save the dashboard view (sql/08_dashboard_view.sql) to a CSV file for Power BI.

Usage (from the project folder):
    python3 python/export_for_powerbi.py

Output: data/dashboard_appointments.csv (about 1 million rows, about 160 MB).
It uses the mysql command-line client: by default `mysql --login-path=local`;
set MYSQL_CMD to use something else. Standard library only.
"""

import csv
import os
import shlex
import subprocess
import sys

MYSQL_CMD = shlex.split(os.environ.get("MYSQL_CMD", "mysql --login-path=local"))
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "data", "dashboard_appointments.csv")


def main():
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    # --batch prints tab-separated rows; --quick streams them instead of
    # holding a million rows in memory.
    proc = subprocess.Popen(MYSQL_CMD + ["--batch", "--raw", "--quick", "clinic_portfolio",
                                         "-e", "SELECT * FROM vw_dashboard_appointments ORDER BY AppointmentID"],
                            stdout=subprocess.PIPE, text=True)
    rows = 0
    with open(OUT, "w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        for line in proc.stdout:
            w.writerow(line.rstrip("\n").split("\t"))
            rows += 1
    if proc.wait() != 0:
        sys.exit("mysql failed; is the view created? Run sql/08_dashboard_view.sql first.")
    print(f"Wrote {rows - 1:,} rows to {os.path.abspath(OUT)}")


if __name__ == "__main__":
    main()
