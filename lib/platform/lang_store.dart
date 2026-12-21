/// Tanlangan tilni brauzerda saqlash (boshqa platformalarda hech narsa qilmaydi).
library;

export 'lang_store_stub.dart'
    if (dart.library.js_interop) 'lang_store_web.dart';
