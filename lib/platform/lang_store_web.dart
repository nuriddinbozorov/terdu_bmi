import 'dart:js_interop';

/// web/index.html dagi yordamchi funksiyalar (localStorage va `html lang`).
@JS('appLangGet')
external JSString? _get();

@JS('appLangSet')
external void _set(JSString code);

String? loadLang() {
  try {
    return _get()?.toDart;
  } catch (_) {
    return null;
  }
}

void saveLang(String code) {
  try {
    _set(code.toJS);
  } catch (_) {
    // localStorage yopiq bo'lsa (maxfiy rejim) — tanlov faqat shu seansda
  }
}

/// Til saqlangan bo'lsa, appLangSet `html lang` va sarlavhani ham yangilaydi.
void setLangDocument(String code) => saveLang(code);
