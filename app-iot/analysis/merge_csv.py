# usage : python3 app-iot/analysis/merge_csv.py [dossier_resultats]   (defaut : results)
import glob, sys, pandas as pd
BASE = sys.argv[1] if len(sys.argv) > 1 else "results"

def load(sub, scenarios):
    files = glob.glob(f"{BASE}/{sub}/*.csv")
    df = pd.concat(map(pd.read_csv, files)) if files else pd.DataFrame()
    return df[df["scenario"].isin(scenarios)] if len(df) else df

def tables():
    u = load("urllc", ["S1", "S2", "S3"])
    m = load("mmtc", ["S2", "S3"])
    um = u.groupby(["slicing", "n_mmtc"]).agg(
        lat=("latence_moy_ms", "mean"), lat_sd=("latence_moy_ms", "std"),
        gig=("gigue_ms", "mean"), per=("perte_pct", "mean")).reset_index()
    mm = m.groupby(["slicing", "n_ue"]).agg(
        taux=("taux_reussite_pct", "mean"), debit=("debit_agrege_mbps", "mean"),
        perte=("perte_pct", "mean"), ram=("ram_mo", "mean"), cpu=("cpu_pct", "mean")).reset_index()
    return um, mm

if __name__ == "__main__":
    um, mm = tables()
    p = um.pivot(index="n_mmtc", columns="slicing", values=["lat", "gig", "per"])
    p.columns = [f"{a}_{'avec' if b == 'on' else 'sans'}_slicing" for a, b in p.columns]
    q = mm.pivot(index="n_ue", columns="slicing", values=["taux", "debit", "perte", "ram", "cpu"])
    q.columns = [f"{a}_{'avec' if b == 'on' else 'sans'}_slicing" for a, b in q.columns]
    print("== URLLC (moyennes par palier)"); print(p.round(3).to_string())
    print("== mMTC (moyennes par palier)"); print(q.round(3).to_string())
