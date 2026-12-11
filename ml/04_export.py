"""4-qadam: ssenariy tahlili va ilova uchun ma'lumotlarni JSON ga eksport qilish.

Ssenariy tahlili (fizik suv balansi formulasi asosida, ML emas):
  2016–2025 yillardagi haqiqiy oylik ma'lumotlarga harorat o'zgarishi (dT) va yog'in
  o'zgarishi (dP, %) qo'shiladi, PET Tornthveyt formulasi bilan qayta hisoblanadi va
  STI-12 bazaviy davr (1981–2010) me'yori bo'yicha topiladi. Natija: shu iqlim sharoitida
  tanqislik oylari ulushi va o'rtacha STI-12.

Natija: ../assets/data/app_data.json (Flutter ilovasi shu faylni o'qiydi).
"""
import importlib
import json
from datetime import date
from pathlib import Path

import numpy as np
import pandas as pd

prep = importlib.import_module("02_prepare")

ROOT = Path(__file__).parent
RES = ROOT / "results"
OUT = ROOT.parent / "assets" / "data" / "app_data.json"

SCEN_YEARS = (2016, 2025)
D_T = [0.0, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0]          # °C
D_P = [-30, -20, -10, 0, 10, 20]                   # %
MODEL_NAMES = {"Persistence": "persistence", "Klimatologiya": "climatology",
               "Chiziqli regressiya": "linear", "Random Forest": "rf"}


def r2(x):
    return None if pd.isna(x) else round(float(x), 2)


def scenarios(raw, prepared):
    """Har bir hudud va (dT, dP) juftligi uchun ssenariy natijalari."""
    raw = raw.copy()
    raw["days"] = pd.to_datetime(dict(year=raw.year, month=raw.month, day=1)).dt.days_in_month
    raw["precip"] = raw["precip_mm_day"] * raw["days"]
    base = prepared[(prepared.year >= prep.BASE_START) & (prepared.year <= prep.BASE_END)]
    norm = base.groupby(["region", "month"])["wb12"].agg(["mean", "std"])

    out = {}
    for rid, g in raw.groupby("region"):
        I, a = prep.heat_index(g)
        # 12 oylik yig'indi uchun bir yil oldindan boshlanadi
        w = g[(g.year >= SCEN_YEARS[0] - 1) & (g.year <= SCEN_YEARS[1])].reset_index(drop=True)
        keep = (w.year >= SCEN_YEARS[0]).to_numpy()
        nm = norm.loc[rid].reindex(w.month)
        grid = []
        for dt in D_T:
            pet = prep.pet_month(w.t_mean + dt, w.lat, w.month, w.days, I, a)
            for dp in D_P:
                p = w.precip.to_numpy() * (1 + dp / 100)
                wb12 = pd.Series(p - pet).rolling(12).sum().to_numpy()
                sti = ((wb12 - nm["mean"].to_numpy()) / nm["std"].to_numpy())[keep]
                n_years = SCEN_YEARS[1] - SCEN_YEARS[0] + 1
                grid.append(dict(
                    dt=dt, dp=dp,
                    sti=r2(np.mean(sti)),
                    deficit_share=r2((sti <= -1.0).mean() * 100),   # o'rtacha + kuchli, %
                    severe_share=r2((sti <= -1.5).mean() * 100),    # kuchli, %
                    precip=round(float(p[keep].sum() / n_years)),     # mm/yil
                    pet=round(float(pet[keep].sum() / n_years)),      # mm/yil
                ))
        out[rid] = grid
    return out


def main():
    raw = pd.read_csv(ROOT / "data" / "climate_monthly.csv")
    df = pd.read_csv(ROOT / "data" / "prepared.csv")
    metrics = pd.read_csv(RES / "metrics.csv")
    retro = pd.read_csv(RES / "retro_2026.csv")
    fc = pd.read_csv(RES / "forecast_latest.csv")
    imp = pd.read_csv(RES / "importance.csv")
    scen = scenarios(raw, df)

    last = df.sort_values(["year", "month"]).iloc[-1]
    regions = []
    for rid, g in df.groupby("region", sort=False):
        g = g.sort_values(["year", "month"])
        first = g.iloc[0]
        full_years = g[g.year <= 2025].groupby("year").agg(
            precip=("precip", "sum"), pet=("pet", "sum"), t=("t_mean", "mean"))
        cur = g.iloc[-1]
        f = fc[fc.region == rid].sort_values("h")
        rt = retro[retro.region == rid].sort_values("h")
        regions.append(dict(
            id=rid, name=first.region_name, lat=first.lat, lon=first.lon,
            current=dict(year=int(cur.year), month=int(cur.month), sti=r2(cur.sti12),
                         level=cur.level),
            history=dict(start_year=int(first.year), start_month=int(first.month),
                         sti=[r2(v) for v in g.sti12]),
            annual=[dict(year=int(y), precip=round(r.precip), pet=round(r.pet), t=r2(r.t))
                    for y, r in full_years.iterrows()],
            forecast=[dict(h=int(r.h), year=int(r.year), month=int(r.month), sti=r2(r.sti),
                           p10=r2(r.sti_p10), p90=r2(r.sti_p90), level=r.level,
                           reliable=bool(r.h <= 3))
                      for _, r in f.iterrows()],
            retro=[dict(month=int(r.month), pred=r2(r.sti), p10=r2(r.sti_p10),
                        p90=r2(r.sti_p90), actual=r2(r.actual))
                   for _, r in rt.iterrows()],
            scenarios=scen[rid],
        ))

    feat_names = importlib.import_module("03_train").FEATURES
    data = dict(
        meta=dict(
            generated=date.today().isoformat(),
            source="NASA POWER (MERRA-2), oylik ma'lumotlar",
            data_from="1981-01",
            data_to=f"{int(last.year)}-{int(last.month):02d}",
            base_period="1981–2010",
            index="STI-12 — 12 oylik suv tanqisligi indeksi",
            thresholds=dict(moderate=-1.0, severe=-1.5),
            test_period="2016–2025",
            scenario_period=f"{SCEN_YEARS[0]}–{SCEN_YEARS[1]}",
            scenario_dt=D_T, scenario_dp=D_P,
        ),
        metrics=[dict(h=int(r.h), model=MODEL_NAMES[r.model], r2=r2(r.R2), mae=r2(r.MAE),
                      level_acc=r2(r.Daraja_aniqligi * 100))
                 for _, r in metrics.iterrows()],
        retro_summary=dict(
            mae_rf=r2((retro.actual - retro.sti).abs().mean()),
            mae_persistence=r2((retro.actual - retro.persistence).abs().mean()),
            coverage=r2(((retro.actual >= retro.sti_p10) & (retro.actual <= retro.sti_p90))
                        .mean() * 100),
        ),
        importance=[dict(feature=r.feature, name=feat_names[r.feature],
                         value=round(float(r.importance), 4))
                    for _, r in imp.sort_values("importance", ascending=False).iterrows()],
        regions=regions,
    )

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")),
                   encoding="utf-8")
    print(f"Saqlandi: {OUT} ({OUT.stat().st_size / 1024:.0f} KB)")

    # Qisqa tekshiruv: ssenariylar bo'yicha butun mamlakat o'rtachasi
    print("\nSsenariylar (14 hudud o'rtachasi): tanqislik oylari ulushi, %")
    rows = [dict(dt=s["dt"], dp=s["dp"], v=s["deficit_share"])
            for r in regions for s in r["scenarios"]]
    t = pd.DataFrame(rows).groupby(["dt", "dp"])["v"].mean().unstack().round(1)
    print(t.to_string())


if __name__ == "__main__":
    main()
