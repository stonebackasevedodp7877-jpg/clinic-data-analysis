#!/usr/bin/env bash
# =============================================================================
# Clinic data analysis - one-command runner
#
#   STEP 1  generate the synthetic clinic data (Python, standard library only)
#   STEP 2  create the MySQL database and load about 1 million appointments
#   STEP 3  answer 10 business questions in SQL  -> results/business_questions_output.txt
#   STEP 4  time 4 slow queries, add indexes, time them again
#                                                  -> results/benchmark_summary.md
#   STEP 5  build the dashboard view, export it, draw the dashboard
#                                                  -> data/dashboard_appointments.csv, dashboard/dashboard.png
#
# Works on macOS (bash 3.2) and Linux. Needs: python3, MySQL 8.0.18+ server and
# the mysql command-line client.
#
# One-time setup (stores your MySQL password in an encrypted login file,
# so it never appears in this project):
#     mysql_config_editor set --login-path=local --host=localhost --user=root --password
#
# Usage:  bash run_project.sh
#         MYSQL_CMD="mysql -u root -p" bash run_project.sh     (asks for the password many times)
# =============================================================================
set -euo pipefail

cd "$(dirname "$0")"
# MySQL's macOS installer puts the client here, which is often not on PATH.
[ -d /usr/local/mysql/bin ] && export PATH="/usr/local/mysql/bin:$PATH"
export MYSQL_CMD="${MYSQL_CMD:-mysql --login-path=local}"
mkdir -p results data

step() { printf '\n========== %s ==========\n' "$1"; }

step "STEP 1  Generate synthetic data"
python3 python/generate_data.py

step "STEP 2  Create the database and load the data"
$MYSQL_CMD -e "SET GLOBAL local_infile = 1;" || {
    echo "Could not turn on local_infile. Log in as root (see the setup line at the top)."; exit 1; }
$MYSQL_CMD < sql/01_schema.sql
$MYSQL_CMD --local-infile=1 --table clinic_portfolio < sql/02_load_data.sql

step "STEP 3  Business questions"
$MYSQL_CMD --table clinic_portfolio < sql/03_business_questions.sql > results/business_questions_output.txt
echo "Saved to results/business_questions_output.txt"

step "STEP 4  Slow queries: before and after indexes"
python3 python/benchmark.py before sql/04_slow_queries_before.sql
$MYSQL_CMD --batch clinic_portfolio < sql/04_slow_queries_before.sql > results/.answers_before.txt
$MYSQL_CMD clinic_portfolio < sql/05_add_indexes.sql > /dev/null
python3 python/benchmark.py after sql/06_slow_queries_after.sql
$MYSQL_CMD --batch clinic_portfolio < sql/06_slow_queries_after.sql > results/.answers_after.txt
if diff -q results/.answers_before.txt results/.answers_after.txt > /dev/null; then
    echo "Check passed: the 4 queries return exactly the same answers before and after."
else
    echo "WARNING: answers differ before and after. Compare results/.answers_*.txt"; exit 1
fi

step "STEP 5  Dashboard"
$MYSQL_CMD clinic_portfolio < sql/08_dashboard_view.sql > /dev/null
python3 python/export_for_powerbi.py
if python3 -c "import matplotlib" 2>/dev/null; then
    python3 python/build_dashboard.py
else
    echo "Skipped dashboard/dashboard.png: run 'python3 -m pip install matplotlib', then 'python3 python/build_dashboard.py'."
fi

step "Done"
echo "Your timings are in results/benchmark_summary.md."
echo "For the Power BI version of the dashboard, see dashboard/POWER_BI_BUILD.md."
