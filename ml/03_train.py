"""3-qadam: 12 oylik suv tanqisligi indeksini (STI-12) 1–6 oy oldinga prognozlash.

Har bir prognoz muddati h (1..6 oy) uchun alohida model o'qitiladi (to'g'ridan-to'g'ri
ko'p qadamli prognoz). Kirish belgilari: t oyidagi holat. Chiqish: t+h oydagi STI-12.
(3 oy va undan uzoq muddatda qisqa STI-3 ni prognozlab bo'lmasligi tajribada
ko'rsatildi; STI-12 esa suv resurslari holatini ifodalaydi va uzoqroq "xotira"ga ega.)

Solishtiriladigan usullar:
  - Persistence: STI12(t+h) = STI12(t)        (eng oddiy asos)
  - Klimatologiya: STI12(t+h) = 0         (ko'p yillik o'rtacha)
  - Chiziqli regressiya
  - Random Forest

Bo'lish: o'qitish — t yili <= 2015, test — 2016..2025 (vaqt bo'yicha).
Natijalar: results/metrics.csv, results/retro_2026.csv, results/forecast_latest.csv, figures/1x_*.png, models/*.joblib
"""
from pathlib import Path

import joblib
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from sklearn.ensemble import RandomForestRegressor
from sklearn.inspection import permutation_importance
from sklearn.linear_model import LinearRegression
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score

ROOT = Path(__file__).parent
FIG, RES, MOD = ROOT / "figures", ROOT / "results", ROOT / "models"
HORIZONS = range(1, 7)
TRAIN_END = 2015         # o'qitish: <= 2015, test: 2016..2025
LAST_TRAIN_YEAR = 2025   # yakuniy modellar shu yilgacha bo'lgan ma'lumotda o'qitiladi
SEED = 42

FEATURES = {
    "sti12": "STI-12 (joriy oy)",
    "sti12_l1": "STI-12 (1 oy oldin)",
    "sti12_l2": "STI-12 (2 oy oldin)",
    "sti3": "STI-3 (joriy oy)",
    "wb": "Suv balansi",
    "precip": "Yog'in",
    "precip3": "Yog'in (3 oy yig'indisi)",
    "t_anom": "Harorat anomaliyasi",
    "humidity": "Nisbiy namlik",
    "wind": "Shamol tezligi",
    "soil_moisture": "Tuproq namligi",
    "tm_sin": "Prognoz oyi (sin)",
    "tm_cos": "Prognoz oyi (cos)",
    "lat": "Kenglik",
    "lon": "Uzunlik",
}


def level(sti):
    return np.where(sti <= -1.5, "kuchli", np.where(sti <= -1.0, "o'rtacha", "normal"))


def build_features(df):
    df = df.sort_values(["region", "year", "month"]).reset_index(drop=True)
    g = df.groupby("region")
    df["sti12_l1"] = g["sti12"].shift(1)
    df["sti12_l2"] = g["sti12"].shift(2)
    df["precip3"] = g["precip"].transform(lambda s: s.rolling(3).sum())
    base = df[(df.year >= 1981) & (df.year <= 2010)]  # WMO bazaviy davri
    norm = base.groupby(["region", "month"])["t_mean"].mean().rename("t_norm")
    df = df.join(norm, on=["region", "month"])
    df["t_anom"] = df["t_mean"] - df["t_norm"]
    for h in HORIZONS:
        df[f"y_{h}"] = g["sti12"].shift(-h)
    return df


def add_target_month(X, month, h):
    tm = (month - 1 + h) % 12 + 1
    X = X.copy()
    X["tm_sin"] = np.sin(2 * np.pi * tm / 12)
    X["tm_cos"] = np.cos(2 * np.pi * tm / 12)
    return X


def make_rf():
    # Giperparametrlar faqat o'qitish davri ichida tanlangan:
    # 1981–2005 da o'qitib, 2006–2015 da tekshirish (test davri ishlatilmagan).
    return RandomForestRegressor(n_estimators=300, min_samples_leaf=20, max_features=0.5,
                                 max_depth=6, n_jobs=-1, random_state=SEED)


def scores(y, p):
    return dict(MAE=mean_absolute_error(y, p),
                RMSE=mean_squared_error(y, p) ** 0.5,
                R2=r2_score(y, p),
                Daraja_aniqligi=(level(y) == level(p)).mean())


def main():
    for d in (FIG, RES, MOD):
        d.mkdir(exist_ok=True)
    full = build_features(pd.read_csv(ROOT / "data" / "prepared.csv"))
    # O'qitish/test uchun faqat 2025-yil oxirigacha bo'lgan ma'lumotlar ishlatiladi.
    # 2026-yil ma'lumotlari model uchun "ko'rilmagan" — ular retro-tekshiruvda ishlatiladi.
    df = full[full.year <= LAST_TRAIN_YEAR].copy()
    t_idx = df.year * 12 + df.month - 1
    for h in HORIZONS:
        df.loc[t_idx + h > LAST_TRAIN_YEAR * 12 + 11, f"y_{h}"] = np.nan
    base_cols = [c for c in FEATURES if c not in ("tm_sin", "tm_cos")]

    rows, intervals, preds_h1, importance = [], [], None, None
    for h in HORIZONS:
        d = df.dropna(subset=base_cols + [f"y_{h}"])
        X = add_target_month(d[base_cols], d["month"], h)[list(FEATURES)]
        y = d[f"y_{h}"]
        tr, te = d["year"] <= TRAIN_END, d["year"] > TRAIN_END

        # Modellar STI-12 ning o'zgarishini o'rganadi: dy = STI12(t+h) - STI12(t).
        # Prognoz = joriy qiymat + bashorat qilingan o'zgarish. Bu Random Forest'ning
        # o'qitish diapazonidan tashqariga chiqa olmaslik muammosini yumshatadi.
        now = X["sti12"]
        dy = y - now
        lr = LinearRegression().fit(X[tr], dy[tr])
        rf = make_rf().fit(X[tr], dy[tr])
        p = {
            "Persistence": now[te].to_numpy(),
            "Klimatologiya": np.zeros(te.sum()),
            "Chiziqli regressiya": now[te].to_numpy() + lr.predict(X[te]),
            "Random Forest": now[te].to_numpy() + rf.predict(X[te]),
        }
        for name, pr in p.items():
            rows.append(dict(h=h, model=name, **scores(y[te].to_numpy(), pr)))
        # Prognoz oralig'i: test davridagi haqiqiy xatolarning 10 va 90 foizli kvantillari
        resid = y[te].to_numpy() - p["Random Forest"]
        intervals.append(dict(h=h, q10=np.percentile(resid, 10), q90=np.percentile(resid, 90)))
        print(f"h={h:2d}  RF R2={r2_score(y[te], p['Random Forest']):.3f}  "
              f"LR R2={r2_score(y[te], p['Chiziqli regressiya']):.3f}  "
              f"Persistence R2={r2_score(y[te], p['Persistence']):.3f}")

        if h == 1:
            preds_h1 = d[te].assign(pred_rf=p["Random Forest"], pred_lr=p["Chiziqli regressiya"])
        if h == 3:
            imp = permutation_importance(rf, X[te], dy[te], n_repeats=5, random_state=SEED,
                                         n_jobs=-1)
            importance = pd.Series(imp.importances_mean, index=X.columns).sort_values()

        # Yakuniy model: barcha ma'lumotlarda qayta o'qitiladi va saqlanadi
        joblib.dump(make_rf().fit(X, dy), MOD / f"rf_h{h}.joblib", compress=3)

    m = pd.DataFrame(rows)
    m.round(4).to_csv(RES / "metrics.csv", index=False)
    pd.DataFrame(intervals).round(4).to_csv(RES / "intervals.csv", index=False)
    print("\nTest natijalari (2016–2025), tanlangan muddatlar:")
    print(m[m.h.isin([1, 2, 3, 6])].pivot(index="model", columns="h", values="R2").round(3))

    retro_check(full, base_cols)
    latest_forecast(full, base_cols)
    plot_metrics(m)
    plot_example(preds_h1)
    plot_importance(importance)
    importance.rename("importance").rename_axis("feature").round(5).to_csv(
        RES / "importance.csv")


def predict_from(state, base_cols):
    """Berilgan oy holatidan h = 1..6 oy oldinga prognoz.

    10–90% oraliq test davridagi haqiqiy xatolar kvantillaridan olinadi (split-conformal).
    """
    iv = pd.read_csv(RES / "intervals.csv").set_index("h")
    out = []
    for h in HORIZONS:
        rf = joblib.load(MOD / f"rf_h{h}.joblib")
        X = add_target_month(state[base_cols], state["month"], h)[list(FEATURES)]
        pred = X["sti12"].to_numpy() + rf.predict(X)  # joriy qiymat + o'zgarish
        for i, (_, r) in enumerate(state.iterrows()):
            k = r.year * 12 + r.month - 1 + h
            out.append(dict(region=r.region, region_name=r.region_name, h=h,
                            year=k // 12, month=k % 12 + 1,
                            sti=pred[i],
                            sti_p10=pred[i] + iv.loc[h, "q10"],
                            sti_p90=pred[i] + iv.loc[h, "q90"]))
    f = pd.DataFrame(out)
    f["level"] = level(f["sti"].to_numpy())
    return f


def retro_check(full, base_cols):
    """2025-yil dekabr holatidan 2026-yil yanvar–iyun prognozi va haqiqiy qiymatlar."""
    origin = full[(full.year == LAST_TRAIN_YEAR) & (full.month == 12)]
    f = predict_from(origin, base_cols)
    actual = full[["region", "year", "month", "sti12"]].rename(columns={"sti12": "actual"})
    f = f.merge(actual, on=["region", "year", "month"], how="left").dropna(subset=["actual"])
    f["actual_level"] = level(f["actual"].to_numpy())
    f["persistence"] = f["region"].map(origin.set_index("region")["sti12"])
    f.round(3).to_csv(RES / "retro_2026.csv", index=False, encoding="utf-8")

    inside = ((f.actual >= f.sti_p10) & (f.actual <= f.sti_p90)).mean()
    print("\nRetro-tekshiruv: 2026 yanvar–iyun (model 2026 ma'lumotini ko'rmagan)")
    print(f"  Random Forest:  MAE={mean_absolute_error(f.actual, f.sti):.3f}  "
          f"daraja aniqligi={(f.level == f.actual_level).mean():.1%}")
    print(f"  Persistence:    MAE={mean_absolute_error(f.actual, f.persistence):.3f}  "
          f"daraja aniqligi={(level(f.persistence.to_numpy()) == f.actual_level).mean():.1%}")
    print(f"  Haqiqiy qiymat 10–90% oraliqqa tushgan: {inside:.1%}")
    plot_retro(f)


def latest_forecast(full, base_cols):
    """Eng oxirgi mavjud oy holatidan keyingi 6 oy prognozi (ilova uchun)."""
    last_k = (full.year * 12 + full.month - 1).max()
    origin = full[full.year * 12 + full.month - 1 == last_k]
    f = predict_from(origin, base_cols)
    f.round(3).to_csv(RES / "forecast_latest.csv", index=False, encoding="utf-8")
    y, m = divmod(int(last_k), 12)
    print(f"\nOxirgi holat: {y}-{m + 1:02d}. Keyingi 6 oy prognozi (o'rtacha STI-12):")
    print(f.groupby("region_name")["sti"].mean().round(2).sort_values().to_string())


def plot_retro(f):
    regs = ["qoraqalpogiston", "buxoro", "fargona", "toshkent_sh"]
    fig, axes = plt.subplots(1, len(regs), figsize=(14, 3.6), sharey=True)
    for ax, rid in zip(axes, regs):
        g = f[f.region == rid].sort_values("month")
        ax.fill_between(g.month, g.sti_p10, g.sti_p90, alpha=.25, label="10–90% oraliq")
        ax.plot(g.month, g.sti, marker="o", ms=4, label="Prognoz (dekabr 2025 dan)")
        ax.plot(g.month, g.actual, marker="s", ms=4, c="k", label="Haqiqiy 2026")
        ax.set_title(g.region_name.iloc[0], fontsize=10); ax.set_xticks(range(1, 7))
        ax.set_xlabel("2026-yil oyi"); ax.grid(alpha=.3)
    axes[0].set_ylabel("STI-12"); axes[0].legend(fontsize=8)
    fig.suptitle("Retro-tekshiruv: model ko'rmagan 2026-yil ma'lumotlari bilan solishtirish")
    fig.tight_layout(); fig.savefig(FIG / "14_retro_2026.png", dpi=150); plt.close(fig)


def plot_metrics(m):
    fig, axes = plt.subplots(1, 2, figsize=(11, 4))
    for name, g in m.groupby("model", sort=False):
        axes[0].plot(g.h, g.R2, marker="o", ms=4, label=name)
        axes[1].plot(g.h, g.MAE, marker="o", ms=4, label=name)
    axes[0].set(title="Determinatsiya koeffitsiyenti (R²)", xlabel="Prognoz muddati, oy",
                ylabel="R²")
    axes[1].set(title="O'rtacha absolyut xato (MAE)", xlabel="Prognoz muddati, oy",
                ylabel="MAE")
    for ax in axes:
        ax.grid(alpha=.3); ax.set_xticks(list(HORIZONS))
    axes[0].legend(fontsize=9)
    fig.suptitle("Modellarni test davrida (2016–2025) solishtirish")
    fig.tight_layout(); fig.savefig(FIG / "11_modellar_solishtirish.png", dpi=150); plt.close(fig)


def plot_example(p):
    g = p[p.region == "qoraqalpogiston"].copy()
    # y_1 — keyingi oy qiymati, shuning uchun sana 1 oyga suriladi
    t = pd.to_datetime(dict(year=g.year, month=g.month, day=1)) + pd.DateOffset(months=1)
    fig, ax = plt.subplots(figsize=(10, 4))
    ax.plot(t, g["y_1"], label="Haqiqiy STI-12", lw=1.6)
    ax.plot(t, g["pred_rf"], label="Random Forest prognozi", lw=1.2)
    ax.axhline(-1, ls="--", c="orange", lw=1); ax.axhline(-1.5, ls="--", c="red", lw=1)
    ax.set(title="Qoraqalpog'iston: 1 oy oldinga prognoz va haqiqiy qiymat (test davri)",
           xlabel="Sana", ylabel="STI-12")
    ax.legend(); ax.grid(alpha=.3); fig.tight_layout()
    fig.savefig(FIG / "12_prognoz_vs_haqiqiy.png", dpi=150); plt.close(fig)


def plot_importance(imp):
    fig, ax = plt.subplots(figsize=(8, 5))
    ax.barh([FEATURES[c] for c in imp.index], imp.values)
    ax.set(title="Belgilarning ahamiyati (Random Forest, 3 oylik prognoz)",
           xlabel="R² ning pasayishi (permutatsiya usuli)")
    ax.grid(axis="x", alpha=.3); fig.tight_layout()
    fig.savefig(FIG / "13_belgilar_ahamiyati.png", dpi=150); plt.close(fig)


if __name__ == "__main__":
    main()
