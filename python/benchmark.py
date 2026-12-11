"""
Time the slow queries before or after adding indexes.

How it works: for each query in the SQL file, it runs EXPLAIN ANALYZE several times.
EXPLAIN ANALYZE really runs the query and reports how long MySQL itself spent
(the "actual time" on the top line, in milliseconds). We keep the middle value
(the median) so one unlucky run doesn't skew the result.

Usage (from the project folder):
    python3 python/benchmark.py before sql/04_slow_queries_before.sql
    python3 python/benchmark.py after  sql/06_slow_queries_after.sql

It uses the mysql command-line client. By default it runs
    mysql --login-path=local clinic_portfolio
Set the MYSQL_CMD environment variable to use something else.
Standard library only. No passwords are stored in this file.
"""

import csv
import os
import re
import shlex
import statistics
import subprocess
import sys

RUNS = 5
MYSQL_CMD = shlex.split(os.environ.get("MYSQL_CMD", "mysql --login-path=local"))
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
RESULTS = os.path.join(ROOT, "results")


def read_queries(sql_path):
    """Return [(label, description, sql)] for every statement that has a '-- P<n>:' line."""
    text = open(sql_path, encoding="utf-8").read()
    queries = []
    for chunk in text.split(";"):
        m = re.search(r"--\s*(P\d+):\s*(.*)", chunk)
        if not m:
            continue
        sql = "\n".join(line for line in chunk.splitlines() if not line.strip().startswith("--")).strip()
        queries.append((m.group(1), m.group(2).strip(), sql))
    return queries


def explain_analyze(sql):
    out = subprocess.run(MYSQL_CMD + ["--batch", "--raw", "--skip-column-names", "clinic_portfolio",
                                      "-e", "EXPLAIN ANALYZE " + sql],
                         capture_output=True, text=True)
    if out.returncode != 0:
        sys.exit("mysql error:\n" + out.stderr)
    plan = out.stdout.strip()
    m = re.search(r"actual time=([\d.]+)\.\.([\d.]+)", plan)
    if not m:
        sys.exit("Could not find 'actual time' in the plan. Is this MySQL 8.0.18 or newer?\n" + plan)
    return float(m.group(2)), plan


def how_rows_are_read(plan):
    """Pick the line of the plan that says how MySQL reads the real table
    (e.g. 'Table scan on appointments' = reads every row). Lines about
    <temporary> work tables are skipped."""
    for line in plan.splitlines():
        m = re.search(r"-> ((?:Covering index|Index|Table|Single-row index)[\w ]*? (?:scan|lookup) on (?!<)[^(]*)", line)
        if m:
            return re.sub(r" over$", "", m.group(1).strip())
    return "?"


def fmt(ms):
    return f"{ms:.2f}" if ms < 1 else f"{ms:.0f}"


def main():
    if len(sys.argv) != 3 or sys.argv[1] not in ("before", "after"):
        sys.exit(__doc__)
    label, sql_path = sys.argv[1], sys.argv[2]
    os.makedirs(RESULTS, exist_ok=True)

    rows = []
    plans = []
    for qid, desc, sql in read_queries(sql_path):
        explain_analyze(sql)                       # warm-up run (loads data into memory)
        times = []
        for _ in range(RUNS):
            ms, plan = explain_analyze(sql)
            times.append(ms)
        median = statistics.median(times)
        access = how_rows_are_read(plan)
        rows.append([qid, desc, f"{median:.2f}", " ".join(f"{t:.2f}" for t in times), access])
        plans.append(f"===== {qid}: {desc}\n{plan}\n")
        print(f"{qid} {label:6} median {median:10.2f} ms   {access}")

    with open(os.path.join(RESULTS, f"benchmark_{label}.csv"), "w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["query", "description", "median_ms", "all_runs_ms", "how_rows_are_read"])
        w.writerows(rows)
    with open(os.path.join(RESULTS, f"explain_{label}.txt"), "w") as f:
        f.write("\n".join(plans))

    before = os.path.join(RESULTS, "benchmark_before.csv")
    after = os.path.join(RESULTS, "benchmark_after.csv")
    if os.path.exists(before) and os.path.exists(after):
        b = {r["query"]: r for r in csv.DictReader(open(before))}
        a = {r["query"]: r for r in csv.DictReader(open(after))}
        lines = ["| Query | What it does | Before (ms) | After (ms) | Times faster | How rows are read: before → after |",
                 "|---|---|---:|---:|---:|---|"]
        for q in b:
            if q in a:
                tb, ta = float(b[q]["median_ms"]), float(a[q]["median_ms"])
                speed = tb / max(ta, 0.001)
                speed_text = f"{speed:.1f}x" if speed < 10 else f"{speed:.0f}x"
                lines.append(f"| {q} | {b[q]['description']} | {fmt(tb)} | {fmt(ta)} | {speed_text} "
                             f"| {b[q]['how_rows_are_read']} → {a[q]['how_rows_are_read']} |")
        with open(os.path.join(RESULTS, "benchmark_summary.md"), "w") as f:
            f.write("\n".join(lines) + "\n")
        print("\n" + "\n".join(lines))


if __name__ == "__main__":
    main()
