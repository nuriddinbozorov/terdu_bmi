/// Veb sahifadagi HTML kirish oynasini yopish (boshqa platformalarda hech narsa qilmaydi).
library;

export 'web_splash_stub.dart'
    if (dart.library.js_interop) 'web_splash_web.dart';
