"""Draw the rpm and current against duty chart for the IES report and slides.

Measured on Thu 3 Dec 2026: Feedback 33-100 rig, bench supply 15 V, magnetic brake off.
Duty is the motor duty (field 8) read from the dashboard log, as a percentage of 255.
rpm is the handheld tachometer; current is the bench supply display.
(An earlier 10 V run that day gave readings that seemed unreliable; it is described in the report text.)
To change or add a point, edit the lists below (None = not measured) and run:

    python3 fill_rpm.py

It writes rpm_chart.png next to this file.
"""
import os
import sys
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

DUTY_PCT = [25, 50, 76, 96]    # duty 59-69, 121-131, 192-202, 243-246 out of 255 (from the dashboard log)
LABELS = ["25%", "50%", "75%", "full"]  # where the stick was held
RPM = [125, 760, 1200, 1600]   # handheld tachometer
CURRENT_MA = [60, 130, 200, 240]  # bench supply current

out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "rpm_chart.png")
plt.rcParams.update({"font.family": "Arial", "font.size": 12})
RUST, INK, MUTED = "#B5441B", "#1F2328", "#5B6470"
fig, ax = plt.subplots(figsize=(8, 4.6))
pts = [(d, r, c) for d, r, c in zip(DUTY_PCT, RPM, CURRENT_MA) if r is not None]
xs = [p[0] for p in pts]; ys = [p[1] for p in pts]
ax.plot(xs, ys, color=RUST, lw=2.4, marker="o", ms=8)
for x, y, c in pts:  # label each point with its speed and current
    txt = f"{y:,.0f} rpm" + (f"\n{c} mA" if c is not None else "")
    ax.annotate(txt, (x, y), textcoords="offset points", xytext=(-10, 8), ha="right", va="bottom", fontsize=11, color=INK, linespacing=1.2)
ax.set_ylim(0, max(ys) * 1.25)
ax.set_xlim(0, 100)
ax.set_xticks([0, 25, 50, 75, 100])
ax.set_xticklabels(["0%", "25%", "50%", "75%", "100%"])
ax.set_xlabel("Motor duty (field 8 as % of 255)")
ax.set_ylabel("Motor speed (rpm, handheld tachometer)")
ax.grid(axis="y", color="#E3E5E8", lw=1)
for side in ("top", "right"):
    ax.spines[side].set_visible(False)
ax.set_title("Rig motor at 15 V, 3 Dec (magnetic brake off). Labels: speed and supply current", loc="left", fontsize=12, color=INK)
fig.savefig(out, dpi=200, bbox_inches="tight")
print("wrote", out)
