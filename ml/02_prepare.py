"""2-qadam: ma'lumotlarni tayyorlash va suv tanqisligi indeksini hisoblash.

1) Oylik yog'in (mm/oy) hisoblanadi.
2) Potensial bug'lanish (PET) Tornthveyt (Thornthwaite) usulida hisoblanadi.
3) Suv balansi: WB = yog'in - PET  (mm/oy).
4) Suv tanqisligi indekslari (SPEI g'oyasiga o'xshash z-ball): k oylik yig'ma WB ning shu
   hudud va shu oy uchun me'yordan standart chetlanishi. Me'yor — WMO tavsiya etgan
   1981–2010 bazaviy davr bo'yicha.
     sti3  — 3 oylik (qishloq xo'jaligi qurg'oqchiligi)
     sti12 — 12 oylik (gidrologik qurg'oqchilik, suv resurslari tanqisligi) — ASOSIY
5) Tanqislik darajasi (sti12 bo'yicha): > -1 normal, -1 .. -1.5 o'rtacha, <= -1.5 kuchli
   (McKee va boshq., 1993 SPI tasnifi asosida).

Natija: data/prepared.csv va figures/ papkasidagi grafiklar.
"""
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

ROOT = Path(__file__).parent
FIG = ROOT / "figures"
BASE_START, BASE_END = 1981, 2010  # WMO bazaviy davri
MID_MONTH_DOY =np.array([15, 46, 74, 105, 135, 166, 196, 227, 258, 288, 319, 349])


def daylight_hours(lat_deg, doy):
    """Kun uzunligi (soat), FAO-56 formulasi."""
    lat = np.radians(lat_deg)
    decl = 0.409 * np.sin(2 * np.pi * doy / 365 - 1.39)
    ws = np.arccos(np.clip(-np.tan(lat) * np.tan(decl), -1, 1))
    return 24 / np.pi * ws


def heat_index(g):
    """Hudud uchun Tornthveyt koeffitsiyentlari (I, a) — bazaviy davr bo'yicha."""
    b = g[(g.year >= BASE_START) & (g.year <= BASE_END)]
    clim = b.groupby("month")["t_mean"].mean().clip(lower=0)
    I = ((clim / 5) ** 1.514).sum()                       # yillik issiqlik indeksi
    a = 6.75e-7 * I**3 - 7.71e-5 * I**2 + 1.792e-2 * I + 0.49239
    return I, a


def pet_month(t_mean, lat, month, days, I, a):
    """Tornthveyt formulasi: oylik potensial bug'lanish, mm/oy."""
    t = np.clip(np.asarray(t_mean, dtype=float), 0, None)
    L = daylight_hours(np.asarray(lat), MID_MONTH_DOY[np.asarray(month) - 1])
    base = np.where(t < 26.5,
                    16 * (10 * t / I) ** a,
                    -415.85 + 32.24 * t - 0.43 * t**2)   # yuqori harorat uchun
    return base * (L / 12) * (np.asarray(days) / 30)


def thornthwaite_pet(df):
    """Tornthveyt usulida oylik potensial bug'lanish, mm/oy."""
    pet = np.zeros(len(df))
    for rid, g in df.groupby("region"):
        I, a = heat_index(g)
        pet[g.index] = pet_month(g["t_mean"], g["lat"], g["month"], g["days"], I, a)
    return pet


def level(sti):
    if sti <= -1.5:
        return "kuchli"
    if sti <= -1.0:
        return "o'rtacha"
    return "normal"


def main():
    df = pd.read_csv(ROOT / "data" / "climate_monthly.csv")
    df = df.sort_values(["region", "year", "month"]).reset_index(drop=True)
    df["days"] = pd.to_datetime(dict(year=df.year, month=df.month, day=1)).dt.days_in_month
    df["precip"] = df["precip_mm_day"] * df["days"]
    df["pet"] = thornthwaite_pet(df)
    df["wb"] = df["precip"] - df["pet"]

    base = (df["year"] >= BASE_START) & (df["year"] <= BASE_END)
    for k in (3, 12):
        df[f"wb{k}"] = df.groupby("region")["wb"].transform(lambda s: s.rolling(k).sum())
        norm = (df[base].groupby(["region", "month"])[f"wb{k}"].agg(["mean", "std"])
                .rename(columns=lambda c: f"{c}_{k}"))
        df = df.join(norm, on=["region", "month"])
        df[f"sti{k}"] = (df[f"wb{k}"] - df[f"mean_{k}"]) / df[f"std_{k}"]
    df = df.dropna(subset=["sti12"]).reset_index(drop=True)
    df["level"] = df["sti12"].apply(level)

    cols = ["region", "region_name", "lat", "lon", "year", "month", "precip", "pet", "wb",
            "wb3", "wb12", "sti3", "sti12", "level", "t_mean", "t_max", "t_min", "humidity",
            "wind", "soil_moisture"]
    df[cols].round(3).to_csv(ROOT / "data" / "prepared.csv", index=False, encoding="utf-8")
    print(f"Saqlandi: data/prepared.csv ({len(df)} qator)")
    print("\nDarajalar ulushi (%):")
    print((df["level"].value_counts(normalize=True) * 100).round(1).to_string())
    make_figures(df[df.year <= 2025])  # grafiklar faqat to'liq yillar uchun


def make_figures(df):
    FIG.mkdir(exist_ok=True)
    plt.rcParams.update({"font.size": 11, "figure.dpi": 150})

    # 1. Yillik o'rtacha harorat tendensiyasi
    full = df.groupby("year")["month"].transform("nunique") == 12  # faqat to'liq yillar
    y = df[full].groupby("year")["t_mean"].mean()
    fig, ax = plt.subplots(figsize=(8, 4))
    ax.plot(y.index, y.values, marker="o", ms=3)
    k, b = np.polyfit(y.index, y.values, 1)
    ax.plot(y.index, k * y.index + b, "--", label=f"Tendensiya: {k*10:+.2f} °C / 10 yil")
    ax.set(title="O'zbekiston bo'yicha o'rtacha yillik harorat", xlabel="Yil", ylabel="°C")
    ax.legend(); ax.grid(alpha=.3); fig.tight_layout()
    fig.savefig(FIG / "01_harorat_tendensiyasi.png"); plt.close(fig)

    # 2. Hududlar bo'yicha yillik yog'in va bug'lanish
    a = df.groupby("region_name")[["precip", "pet"]].sum() / df["year"].nunique()
    a = a.sort_values("precip")
    fig, ax = plt.subplots(figsize=(8, 5))
    yy = np.arange(len(a))
    ax.barh(yy - .2, a["precip"], .4, label="Yog'in")
    ax.barh(yy + .2, a["pet"], .4, label="Potensial bug'lanish")
    ax.set_yticks(yy, a.index); ax.set_xlabel("mm / yil")
    ax.set_title("Hududlar bo'yicha o'rtacha yillik yog'in va bug'lanish")
    ax.legend(); ax.grid(axis="x", alpha=.3); fig.tight_layout()
    fig.savefig(FIG / "02_hududlar_yogin_bugalanish.png"); plt.close(fig)

    # 3. Mavsumiylik (Qoraqalpog'iston misolida)
    g = df[df.region == "qoraqalpogiston"].groupby("month")[["precip", "pet"]].mean()
    fig, ax = plt.subplots(figsize=(8, 4))
    ax.bar(g.index - .2, g["precip"], .4, label="Yog'in")
    ax.bar(g.index + .2, g["pet"], .4, label="Potensial bug'lanish")
    ax.set(title="Qoraqalpog'iston: oylik yog'in va bug'lanish", xlabel="Oy", ylabel="mm / oy")
    ax.set_xticks(range(1, 13)); ax.legend(); ax.grid(axis="y", alpha=.3); fig.tight_layout()
    fig.savefig(FIG / "03_mavsumiylik.png"); plt.close(fig)

    # 4. Suv tanqisligi indeksi (Qoraqalpog'iston)
    g = df[df.region == "qoraqalpogiston"]
    t = pd.to_datetime(dict(year=g.year, month=g.month, day=1))
    fig, ax = plt.subplots(figsize=(9, 4))
    ax.fill_between(t, g["sti12"], 0, where=g["sti12"] < 0, color="tab:red", alpha=.6, label="Tanqislik")
    ax.fill_between(t, g["sti12"], 0, where=g["sti12"] >= 0, color="tab:blue", alpha=.6, label="Me'yor / ortiqcha")
    ax.axhline(-1, ls="--", c="orange", lw=1); ax.axhline(-1.5, ls="--", c="red", lw=1)
    ax.set(title="Qoraqalpog'iston: 12 oylik suv tanqisligi indeksi (STI-12)", xlabel="Yil", ylabel="STI-12")
    ax.legend(loc="upper left"); ax.grid(alpha=.3); fig.tight_layout()
    fig.savefig(FIG / "04_tanqislik_indeksi.png"); plt.close(fig)

    # 5. Yillar bo'yicha kuchli tanqislik oylari ulushi
    s = df.assign(k=df.level == "kuchli").groupby("year")["k"].mean() * 100
    fig, ax = plt.subplots(figsize=(8, 4))
    ax.bar(s.index, s.values, color="tab:red")
    ax.set(title="Kuchli suv tanqisligi kuzatilgan oylar ulushi (barcha hududlar)",
           xlabel="Yil", ylabel="%")
    ax.grid(axis="y", alpha=.3); fig.tight_layout()
    fig.savefig(FIG / "05_kuchli_tanqislik_ulushi.png"); plt.close(fig)
    print(f"Grafiklar: {FIG}")


if __name__ == "__main__":
    main()
