# usage : python3 app-iot/analysis/plots.py [dossier_resultats]
import os, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from merge_csv import tables, BASE

um, mm = tables()
os.makedirs(f"{BASE}/figures", exist_ok=True)
nom = lambda mode: "avec slicing" if mode == "on" else "sans slicing"

def courbe(df, x, col, sd, titre, unite, fichier, xlabel, seuil=None):
    plt.figure(figsize=(6, 3.6))
    for mode, g in df.groupby("slicing"):
        plt.errorbar(g[x], g[col], yerr=g[sd] if sd else None, marker="o", capsize=3, label=nom(mode))
    if seuil is not None:
        plt.axhline(seuil, color="red", ls="--", label=f"cible {seuil} {unite}")
    plt.xlabel(xlabel); plt.ylabel(f"{titre} ({unite})"); plt.legend(); plt.grid(alpha=.3)
    plt.tight_layout(); plt.savefig(f"{BASE}/figures/{fichier}", dpi=150); plt.close()

X1 = "Nombre de terminaux mMTC"
courbe(um, "n_mmtc", "lat", "lat_sd", "Latence URLLC", "ms", "urllc_latence.png", X1, 10)
courbe(um, "n_mmtc", "gig", None, "Gigue URLLC", "ms", "urllc_gigue.png", X1, 2)
courbe(um, "n_mmtc", "per", None, "Pertes URLLC", "%", "urllc_pertes.png", X1, 0.001)
for col, titre, unite, f in [("taux", "Taux d'enregistrement", "%", "mmtc_enregistrement.png"),
                             ("debit", "Debit agrege", "Mb/s", "mmtc_debit.png"),
                             ("perte", "Pertes mMTC", "%", "mmtc_pertes.png"),
                             ("ram", "RAM", "Mo", "mmtc_ram.png"),
                             ("cpu", "CPU", "%", "mmtc_cpu.png")]:
    courbe(mm, "n_ue", col, None, titre, unite, f, "Nombre d'UE mMTC")

p = um.pivot(index="n_mmtc", columns="slicing", values="lat").dropna()
if {"on", "off"} <= set(p.columns) and len(p) and ((p["on"] - p["off"]).abs() < 0.1 * p.max().max()).all():
    print("ATTENTION : courbes quasi identiques avec et sans slicing")
print("figures ecrites dans", f"{BASE}/figures")
