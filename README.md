# Suv tanqisligi monitoringi

Bitiruv malakaviy ishi: **«O'zbekistonda suv tanqisligi muammosini mashinali o'qitish orqali
tahlil qilish va prognozlash»**.

Veb-sayt va Android ilova (Flutter) O'zbekistonning 14 hududi bo'yicha suv tanqisligi
indeksini (STI-12) ko'rsatadi va Random Forest modeli bilan 6 oy oldinga prognoz qiladi.

## Imkoniyatlar

- **Monitoring** — xarita, 1981-yildan bugungacha "vaqt mashinasi", jonli ob-havo
  (so'nggi 30 kunlik yog'in va bug'lanish), eng quruq hududlar, o'n yillik o'zgarish.
- **Ob-havo** — har bir hudud uchun jonli holat, 24 soatlik va 16 kunlik prognoz (Open-Meteo),
  yog'in − bug'lanish balansi (30 kun ortga + 16 kun oldinga), tuproq namligi, hududlar xaritasi.
- **AI tahlil** — loyiha ma'lumotlari va jonli ob-havo asosida savollarga javob (Gemini, bepul tarif);
  foydalanuvchilar uchun savollar qo'llanmasi: `docs/AI_savollar.md`.
- **Hududlar** — 14 hudud kartasi, 4 tagacha hududni solishtirish, har bir hudud sahifasi:
  tarix va prognoz grafigi, qurg'oqchilik kalendari, suv balansi, 2026-yil retro-tekshiruvi.
- **Ssenariylar** — harorat (+0…3 °C) va yog'in (−30…+20 %) o'zgarishining ta'siri xaritada.
- **Metodika** — formulalar, modellarni baholash (R², MAE), omillar ahamiyati, cheklovlar.

## Tuzilma

| Papka | Mazmuni |
|---|---|
| `ml/` | Python: ma'lumot yuklash (NASA POWER), STI hisoblash, model o'qitish, eksport |
| `assets/data/app_data.json` | Ilova uchun tayyor natijalar |
| `lib/` | Flutter ilova (veb + Android) |
| `docs/` | BMI rejasi |

## Ishga tushirish

```bash
# Ma'lumot va model (Python 3.11+)
cd ml && pip install -r requirements.txt
python 01_fetch_data.py && python 02_prepare.py && python 03_train.py && python 04_export.py

# Ilova
flutter pub get
flutter run -d chrome        # veb
flutter build apk --release  # Android
flutter test
```

## Ma'lumot manbalari (bepul)

- NASA POWER (MERRA-2) — oylik iqlim ma'lumotlari, 1981-yildan
- Open-Meteo — jonli kunlik yog'in va bug'lanish (ET0), ob-havo prognozi
- geoBoundaries — hudud chegaralari, © OpenStreetMap contributors, ODbL 1.0

## Avtomatik yangilanish (server)

Alohida server yo'q — hammasi bepul GitHub xizmatlarida ishlaydi:

- `.github/workflows/update.yml` har oyning 12-kuni NASA POWER'dan yangi ma'lumotni oladi,
  STI-12 ni va 6 oylik prognozni qayta hisoblaydi, natijani repozitoriyga commit qiladi.
- So'ng veb-ilova yig'ilib, GitHub Pages'ga joylanadi:
  https://nuriddinbozorov.github.io/terdu_bmi/
- Veb va Android ilova ochilganda eng yangi `data/app_data.json` ni shu saytdan yuklaydi
  (internet bo'lmasa — ilova ichidagi nusxa), jonli ob-havoni esa Open-Meteo'dan oladi.
