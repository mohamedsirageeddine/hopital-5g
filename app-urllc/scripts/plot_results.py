#!/usr/bin/env python3

import csv
from pathlib import Path
from statistics import mean

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = Path(__file__).resolve().parents[2]
RESULTS = ROOT / "results" / "urllc"
OUTPUT = ROOT / "app-urllc" / "figures"

OUTPUT.mkdir(parents=True, exist_ok=True)

data = []

for path in sorted(RESULTS.glob("*.csv")):
    with path.open() as f:
        rows = list(csv.DictReader(f))

    if not rows:
        continue

    data.append({
        "scenario": rows[0]["scenario"],
        "mode": rows[0]["slicing"],
        "n": int(rows[0]["n_mmtc"]),
        "runs": len(rows),
        "rtt": mean(float(r["latence_moy_ms"]) for r in rows),
        "rtt_max": max(float(r["latence_max_ms"]) for r in rows),
        "jitter": mean(float(r["gigue_ms"]) for r in rows),
        "loss": mean(float(r["perte_pct"]) for r in rows),
        "rate": mean(float(r["debit_mbps"]) for r in rows)
    })

metrics = [
    ("rtt", "RTT moyen (ms)", "latence.png", 10),
    ("jitter", "Gigue moyenne (ms)", "gigue.png", 2),
    ("loss", "Perte UDP moyenne (%)", "pertes.png", 0.001),
    ("rate", "Debit robot emetteur (Mbps)", "debit.png", None)
]

for key, ylabel, filename, threshold in metrics:

    fig, ax = plt.subplots(figsize=(10, 6))

    for scenario, mode, style in [
        ("S2", "on", "o-"),
        ("S3", "off", "s--")
    ]:
        points = sorted(
            [r for r in data
             if r["scenario"] == scenario and r["mode"] == mode],
            key=lambda r: r["n"]
        )

        if points:
            ax.plot(
                [r["n"] for r in points],
                [r[key] for r in points],
                style,
                linewidth=2,
                label=f"{scenario} - Slicing {mode.upper()}"
            )

    if threshold is not None:
        ax.axhline(
            threshold,
            color="red",
            linestyle=":",
            label=f"Objectif {threshold}"
        )

    ax.set_xlabel("Nombre UE mMTC")
    ax.set_ylabel(ylabel)
    ax.set_title(f"Comparaison URLLC ON/OFF - {ylabel}")
    ax.set_xticks([10, 50, 100, 200, 500])
    ax.grid(alpha=0.25)
    ax.legend()

    fig.tight_layout()
    fig.savefig(OUTPUT / filename, dpi=180)
    plt.close(fig)

    print("OK :", OUTPUT / filename)


# Comparaison S4 : forte charge IoT à 500 UE
s4 = [
    r for r in data
    if r["scenario"] == "S4" and r["n"] == 500
]

for key, ylabel, filename, threshold in metrics:

    points = [
        r for mode in ("on", "off")
        for r in s4 if r["mode"] == mode
    ]

    if len(points) != 2:
        continue

    fig, ax = plt.subplots(figsize=(8, 6))

    labels = ["Slicing " + r["mode"].upper() for r in points]
    values = [r[key] for r in points]

    bars = ax.bar(
        labels,
        values,
        color=["#2563eb", "#ef4444"],
        width=0.5
    )

    for bar, value in zip(bars, values):
        ax.annotate(
            f"{value:.6f}".rstrip("0").rstrip("."),
            (bar.get_x() + bar.get_width() / 2, value),
            xytext=(0, 5),
            textcoords="offset points",
            ha="center"
        )

    if threshold is not None:
        ax.axhline(
            threshold,
            color="black",
            linestyle=":",
            label=f"Objectif {threshold}"
        )
        ax.legend()

    ax.set_ylabel(ylabel)
    ax.set_title("S4 - Forte charge IoT - 500 UE")
    ax.grid(axis="y", alpha=0.25)
    ax.set_ylim(0, max(values + [threshold or 0]) * 1.2 or 1)

    fig.text(
        0.5, 0.01,
        "Mesures ON et OFF realisees a des dates et versions differentes.",
        ha="center",
        fontsize=8
    )

    fig.tight_layout(rect=(0, 0.04, 1, 1))
    fig.savefig(OUTPUT / ("s4_" + filename), dpi=180)
    plt.close(fig)

    print("OK :", OUTPUT / ("s4_" + filename))


print("Graphiques generes avec succes.")
