# ML qismi: suv tanqisligini tahlil qilish va prognozlash

Barcha skriptlar bepul vositalarda ishlaydi (lokal Python yoki Google Colab).

```
pip install -r requirements.txt
python 01_fetch_data.py   # NASA POWER'dan 14 hudud, 1981–2026 (okt.) oylik iqlim ma'lumotlari
python 02_prepare.py      # PET (Tornthveyt), suv balansi, tanqislik indekslari, grafiklar
python 03_train.py        # Random Forest va solishtirish modellari, 2026 retro-tekshiruv, prognoz
python 04_export.py       # ssenariy tahlili + ilova uchun ../assets/data/app_data.json
```

| Fayl | Mazmuni |
|---|---|
| `data/climate_monthly.csv` | Xom oylik ma'lumotlar (7700 qator) |
| `data/prepared.csv` | Tayyorlangan ma'lumotlar + STI va tanqislik darajasi |
| `figures/0*.png` | Ma'lumotlar tahlili grafiklari (II bob, 2.1) |
| `figures/1*.png` | Model natijalari grafiklari (III bob, 3.2) |
| `results/metrics.csv` | Test davri (2016–2025) ko'rsatkichlari: MAE, RMSE, R², daraja aniqligi |
| `results/retro_2026.csv` | Dekabr 2025 dan qilingan prognoz va haqiqiy 2026 qiymatlari |
| `results/forecast_latest.csv` | Oxirgi mavjud oydan keyingi 6 oy prognozi (ilova uchun) |
| `models/rf_h*.joblib` | Har bir prognoz muddati (1–6 oy) uchun Random Forest modellari |

**Tanqislik indeksi (STI-12):** 12 oylik yig'ma suv balansi (yog'in − PET) ning shu hudud va
oy uchun me'yordan (1981–2010, WMO bazaviy davri) standartlashtirilgan chetlanishi.
Darajalar: STI > −1 normal, −1…−1.5 o'rtacha, ≤ −1.5 kuchli (McKee va boshq., 1993).

**Nega STI-12:** 3 oylik indeks (STI-3) ob-havo anomaliyasiga yaqin va 3 oydan uzoq muddatda
hech qaysi model uni ko'p yillik o'rtachadan yaxshi prognoz qila olmadi (R² < 0).
STI-12 suv resurslari (gidrologik) tanqisligini ifodalaydi va uzoqroq "xotira"ga ega.

**Model:** Random Forest STI-12 ning h oydan keyingi o'zgarishini prognoz qiladi
(h = 1..6, har biri uchun alohida model). Giperparametrlar 1981–2005 / 2006–2015 bo'linishida
tanlangan; test davri (2016–2025) faqat yakuniy baholash uchun ishlatilgan. Prognoz oralig'i
test davridagi xatolar kvantillaridan olinadi.

**Asosiy natijalar (test 2016–2025, R²):**

| Muddat | Persistence | Chiziqli regressiya | Random Forest |
|---|---|---|---|
| 1 oy | 0.880 | 0.886 | 0.886 |
| 2 oy | 0.745 | 0.779 | 0.770 |
| 3 oy | 0.583 | 0.672 | 0.631 |
| 6 oy | 0.008 | 0.334 | 0.196 |

Retro-tekshiruv (2026 yanvar–iyun, model ko'rmagan): RF MAE 0.66, persistence MAE 0.88;
haqiqiy qiymatlarning 71% i 10–90% oraliqqa tushdi.

**Cheklovlar (ishda yozib o'tish kerak):** ma'lumotlar hudud markazidagi bitta nuqta uchun
olingan; satellit/reanaliz yog'ini meteostansiyalardan farq qilishi mumkin; Tornthveyt usuli
quruq iqlimda bug'lanishni kamroq baholaydi; quruq hududlarda yog'in normal taqsimotga
bo'ysunmagani uchun seryog'in davrlarda STI juda katta musbat qiymat olishi mumkin
(masalan, Qoraqalpog'iston 2022: ≈7.7); 3 oydan uzoq muddatda chiziqli regressiya Random
Forest'dan biroz yaxshiroq natija berdi — jarayon asosan chiziqli inersiyaga ega;
Tornthveyt formulasi haroratga juda sezgir, shuning uchun ssenariylarda isish ta'siri
oshirib ko'rsatilishi mumkin.

**Ssenariy tahlili** ML emas, fizik suv balansi formulasi: 2016–2025 ma'lumotlariga dT
(0…+3 °C) va dP (−30…+20 %) qo'shilib, PET va STI-12 qayta hisoblanadi.
