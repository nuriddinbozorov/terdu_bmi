"""1-qadam: NASA POWER'dan hududlar bo'yicha oylik iqlim ma'lumotlarini yuklab olish.

Natija: data/climate_monthly.csv (har qator: hudud, yil, oy va ko'rsatkichlar).
Ishga tushirish:  python 01_fetch_data.py            (keshdan foydalanadi)
                  python 01_fetch_data.py --refresh  (hammasini qayta yuklaydi — har oylik
                                                      avtomatik yangilanishda shu ishlatiladi)
"""
import json
import sys
import time
from datetime import date
from pathlib import Path

import pandas as pd
import requests

from regions import REGIONS

START_YEAR = 1981
END_YEAR = date.today().year  # joriy yilning e'lon qilingan oylari ham olinadi
PARAMS = {
    "PRECTOTCORR": "precip_mm_day",   # yog'in, mm/kun (oylik o'rtacha)
    "T2M": "t_mean",                  # o'rtacha harorat, °C
    "T2M_MAX": "t_max",               # maksimal harorat, °C
    "T2M_MIN": "t_min",               # minimal harorat, °C
    "RH2M": "humidity",               # nisbiy namlik, %
    "WS2M": "wind",                   # shamol tezligi, m/s
    "GWETROOT": "soil_moisture",      # ildiz qatlami tuproq namligi, 0..1
}
URL = "https://power.larc.nasa.gov/api/temporal/monthly/point"

ROOT = Path(__file__).parent
RAW = ROOT / "data" / "raw"


def fetch(lat, lon):
    # Yil boshida joriy yil uchun hali ma'lumot bo'lmasligi mumkin — unda bir yil oldingacha
    for end in (END_YEAR, END_YEAR - 1):
        for attempt in range(3):
            try:
                r = requests.get(URL, params={
                    "parameters": ",".join(PARAMS),
                    "community": "AG",
                    "latitude": lat, "longitude": lon,
                    "start": START_YEAR, "end": end,
                    "format": "JSON",
                }, timeout=120)
            except requests.RequestException:
                time.sleep(10 * (attempt + 1))
                continue
            if r.status_code == 422:  # so'ralgan davr mavjud emas
                break
            if r.status_code >= 500:
                time.sleep(10 * (attempt + 1))
                continue
            r.raise_for_status()
            return r.json()
    raise RuntimeError(f"NASA POWER javob bermadi: {lat}, {lon}")


def main():
    RAW.mkdir(parents=True, exist_ok=True)
    refresh = "--refresh" in sys.argv
    rows = []
    for rid, name, lat, lon in REGIONS:
        cache = RAW / f"{rid}.json"
        if cache.exists() and not refresh:
            data = json.loads(cache.read_text(encoding="utf-8"))
        else:
            print(f"Yuklanmoqda: {name} ...")
            data = fetch(lat, lon)
            cache.write_text(json.dumps(data), encoding="utf-8")
            time.sleep(1)  # API'ga ortiqcha yuk bermaslik uchun

        p = data["properties"]["parameter"]
        for key in p["T2M"]:
            year, month = int(key[:4]), int(key[4:])
            if month == 13:  # 13 = yillik o'rtacha, kerak emas
                continue
            row = {"region": rid, "region_name": name, "lat": lat, "lon": lon,
                   "year": year, "month": month}
            for api_name, col in PARAMS.items():
                v = p[api_name].get(key)
                row[col] = None if v is None or v == -999 else v
            if all(row[c] is None for c in PARAMS.values()):
                continue  # hali e'lon qilinmagan oylar
            rows.append(row)

    df = pd.DataFrame(rows).sort_values(["region", "year", "month"])
    out = ROOT / "data" / "climate_monthly.csv"
    df.to_csv(out, index=False, encoding="utf-8")
    print(f"Saqlandi: {out}  ({len(df)} qator, {df.region.nunique()} hudud)")
    print("Bo'sh qiymatlar:\n", df.isna().sum()[df.isna().sum() > 0].to_string() or "yo'q")


if __name__ == "__main__":
    main()
