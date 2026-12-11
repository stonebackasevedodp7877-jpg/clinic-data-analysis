"""
Draw the one-page clinic dashboard as a PNG with Python (matplotlib).

Usage (from the project folder, after run_project.sh has made the data):
    python3 -m pip install matplotlib      # once
    python3 python/build_dashboard.py

Input:  data/dashboard_appointments.csv  (the export of sql/08_dashboard_view.sql)
Output: dashboard/dashboard.png

It uses the same metric definitions as the SQL and the Power BI guide:
  no-show rate    = no-shows / (completed + no-shows); cancellations are left out
  collection rate = collected / billed
"""

import csv
import os
from collections import defaultdict

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter, MaxNLocator

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
CSV_PATH = os.path.join(ROOT, "data", "dashboard_appointments.csv")
OUT = os.path.join(ROOT, "dashboard", "dashboard.png")

# Colors: one blue for the data, grays for text and grid.
BLUE = "#257de0"
LIGHT_BLUE = "#a9cbf2"
TEXT = "#191919"
TEXT_2 = "#666666"
GRID = "#e6e6e6"
SURFACE = "#ffffff"
TILE = "#f5f7fa"

INSURANCE_ORDER = ["Medicare", "Commercial", "Medicaid", "Self-pay"]


def read_data():
    """Add up everything the dashboard needs in one pass over the CSV."""
    t = {"appointments": 0, "completed": 0, "no_shows": 0, "kept_or_missed": 0,
         "billed": 0.0, "collected": 0.0}
    month_visits = defaultdict(int)
    lead = defaultdict(lambda: [0, 0, 0])      # bucket -> [order, no-shows, kept or missed]
    weekday = defaultdict(lambda: [0, 0, 0])   # name -> [number, no-shows, kept or missed]
    insurance = defaultdict(lambda: [0.0, 0.0])  # type -> [billed, collected]

    with open(CSV_PATH, newline="") as f:
        for r in csv.DictReader(f):
            no_show = int(r["IsNoShow"])
            kept = int(r["IsKeptOrMissed"])
            done = int(r["IsCompleted"])
            billed = float(r["BilledAmount"]) if r["BilledAmount"] not in ("", "\\N", "NULL") else 0.0
            paid = float(r["CollectedAmount"]) if r["CollectedAmount"] not in ("", "\\N", "NULL") else 0.0

            t["appointments"] += 1
            t["completed"] += done
            t["no_shows"] += no_show
            t["kept_or_missed"] += kept
            t["billed"] += billed
            t["collected"] += paid

            month_visits[r["ApptMonth"][:7]] += done
            b = lead[r["LeadBucket"]]
            b[0], b[1], b[2] = int(r["LeadBucketOrder"]), b[1] + no_show, b[2] + kept
            w = weekday[r["Weekday"]]
            w[0], w[1], w[2] = int(r["WeekdayNum"]), w[1] + no_show, w[2] + kept
            i = insurance[r["InsuranceType"]]
            i[0], i[1] = i[0] + billed, i[1] + paid
    return t, month_visits, lead, weekday, insurance


def style_axis(ax, title):
    ax.set_title(title, loc="left", fontsize=13, color=TEXT, pad=10, fontweight="bold")
    ax.set_facecolor(SURFACE)
    for side in ("top", "right", "left"):
        ax.spines[side].set_visible(False)
    ax.spines["bottom"].set_color(GRID)
    ax.tick_params(colors=TEXT_2, labelsize=10, length=0)
    ax.yaxis.grid(True, color=GRID, linewidth=0.8)
    ax.set_axisbelow(True)


def bar_chart(ax, labels, values, title, highlight=None, pct=True):
    colors = [BLUE if (highlight is None or i == highlight) else LIGHT_BLUE for i in range(len(values))]
    bars = ax.bar(labels, values, color=colors, width=0.6, edgecolor=SURFACE, linewidth=2)
    style_axis(ax, title)
    top = max(values) * 1.18
    ax.set_ylim(0, top)
    ax.yaxis.set_major_locator(MaxNLocator(nbins=5, steps=[1, 2, 5, 10]))
    fmt = (lambda v: f"{v:.1f}%") if pct else (lambda v: f"{v:,.0f}")
    ax.yaxis.set_major_formatter(FuncFormatter(lambda v, _: f"{v:.0f}%" if pct else f"{v:,.0f}"))
    for bar, v in zip(bars, values):
        ax.text(bar.get_x() + bar.get_width() / 2, v + top * 0.015, fmt(v),
                ha="center", va="bottom", fontsize=10, color=TEXT)


def main():
    t, month_visits, lead, weekday, insurance = read_data()
    no_show_rate = 100 * t["no_shows"] / t["kept_or_missed"]
    collection_rate = 100 * t["collected"] / t["billed"]

    fig = plt.figure(figsize=(16, 10), dpi=100, facecolor=SURFACE)
    grid = fig.add_gridspec(3, 4, height_ratios=[0.55, 1, 1], hspace=0.55, wspace=0.35,
                            left=0.05, right=0.97, top=0.86, bottom=0.08)

    fig.text(0.05, 0.945, "Clinic Operations Dashboard", fontsize=22, fontweight="bold", color=TEXT)
    months = sorted(month_visits)
    fig.text(0.05, 0.91, f"5 locations · 60 providers · {months[0]} to {months[-1]} · synthetic data",
             fontsize=12, color=TEXT_2)

    tiles = [
        ("Completed visits", f"{t['completed']:,}", f"of {t['appointments']:,} appointments"),
        ("No-show rate", f"{no_show_rate:.1f}%", "no-shows / (completed + no-shows)"),
        ("Collected", f"${t['collected'] / 1e6:,.1f}M", f"of ${t['billed'] / 1e6:,.1f}M billed"),
        ("Collection rate", f"{collection_rate:.1f}%", "collected / billed"),
    ]
    for k, (label, value, note) in enumerate(tiles):
        ax = fig.add_subplot(grid[0, k])
        ax.set_axis_off()
        ax.add_patch(plt.Rectangle((0, 0), 1, 1, transform=ax.transAxes, color=TILE, zorder=0))
        ax.text(0.06, 0.74, label, fontsize=12, color=TEXT_2, transform=ax.transAxes)
        ax.text(0.06, 0.36, value, fontsize=26, fontweight="bold", color=TEXT, transform=ax.transAxes)
        ax.text(0.06, 0.12, note, fontsize=10, color=TEXT_2, transform=ax.transAxes)

    # Monthly completed visits (line).
    ax = fig.add_subplot(grid[1, :2])
    x = list(range(len(months)))
    y = [month_visits[m] for m in months]
    ax.plot(x, y, color=BLUE, linewidth=2)
    style_axis(ax, "Completed visits per month")
    ax.set_ylim(0, max(y) * 1.15)
    ax.yaxis.set_major_formatter(FuncFormatter(lambda v, _: f"{v / 1000:.0f}k"))
    ticks = [i for i, m in enumerate(months) if m.endswith("-01") or m.endswith("-07")]
    ax.set_xticks(ticks)
    ax.set_xticklabels([months[i] for i in ticks])
    ax.annotate(f"{y[-1]:,}", (x[-1], y[-1]), xytext=(-4, 8), textcoords="offset points",
                ha="right", fontsize=10, color=TEXT)

    # No-show rate by lead time.
    ax = fig.add_subplot(grid[1, 2:])
    items = sorted(lead.items(), key=lambda kv: kv[1][0])
    vals = [100 * v[1] / v[2] for _, v in items]
    bar_chart(ax, [k for k, _ in items], vals, "No-show rate by how far ahead the visit was booked",
              highlight=len(vals) - 1)

    # No-show rate by weekday.
    ax = fig.add_subplot(grid[2, :2])
    items = sorted(weekday.items(), key=lambda kv: kv[1][0])
    vals = [100 * v[1] / v[2] for _, v in items]
    bar_chart(ax, [k for k, _ in items], vals, "No-show rate by weekday",
              highlight=vals.index(max(vals)))

    # Collection rate by insurance.
    ax = fig.add_subplot(grid[2, 2:])
    names = [n for n in INSURANCE_ORDER if n in insurance] + sorted(set(insurance) - set(INSURANCE_ORDER))
    vals = [100 * insurance[n][1] / insurance[n][0] for n in names]
    bar_chart(ax, names, vals, "Share of billed amount collected, by insurance",
              highlight=vals.index(min(vals)))

    fig.text(0.05, 0.025, "Data: synthetic, made by python/generate_data.py. Built with Python (matplotlib) "
             "from the SQL view sql/08_dashboard_view.sql.", fontsize=10, color=TEXT_2)

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    fig.savefig(OUT, facecolor=SURFACE)
    print(f"Saved {os.path.relpath(OUT, ROOT)}")
    print(f"Check: completed {t['completed']:,}, no-show rate {no_show_rate:.1f}%, "
          f"collected ${t['collected']:,.0f}, collection rate {collection_rate:.1f}%")


if __name__ == "__main__":
    main()
