import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import 'models.dart';

/// Har oy GitHub Actions tomonidan yangilanadigan ma'lumotlar manzili (GitHub Pages).
const dataUrl =
    'https://nuriddinbozorov.github.io/terdu_bmi/data/app_data.json';

enum DataSource { online, bundled }

class LoadedData {
  LoadedData(this.data, this.source);

  final AppData data;
  final DataSource source;
}

/// Avval onlayn ma'lumot olinadi; internet bo'lmasa yoki xato bo'lsa — ilova ichidagi nusxa.
Future<LoadedData> loadAppData({http.Client? client}) async {
  final c = client ?? http.Client();
  try {
    final uri = Uri.parse(
      '$dataUrl?t=${DateTime.now().millisecondsSinceEpoch ~/ 3600000}',
    );
    final r = await c.get(uri).timeout(const Duration(seconds: 8));
    if (r.statusCode == 200) {
      final json = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      return LoadedData(AppData.fromJson(json), DataSource.online);
    }
  } catch (e) {
    debugPrint("Onlayn ma'lumot olinmadi, ichki nusxa ishlatiladi: $e");
  } finally {
    if (client == null) c.close();
  }
  return LoadedData(await loadBundledData(), DataSource.bundled);
}

Future<AppData> loadBundledData() async {
  final text = await rootBundle.loadString('assets/data/app_data.json');
  return AppData.fromJson(jsonDecode(text) as Map<String, dynamic>);
}
