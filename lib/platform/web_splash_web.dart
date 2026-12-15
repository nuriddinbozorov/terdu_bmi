import 'dart:js_interop';

/// web/index.html dagi `window.hideSplash()` funksiyasi.
@JS('hideSplash')
external void _hideSplash();

const bool hasWebSplash = true;

void hideWebSplash() {
  try {
    _hideSplash();
  } catch (_) {
    // funksiya topilmasa — oyna allaqachon yopilgan
  }
}
