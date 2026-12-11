import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'models.dart';

/// Ma'lumotlar ilova ichiga joylangan JSON fayldan o'qiladi: server talab qilinmaydi,
/// ilova internetsiz ham ishlaydi.
Future<AppData> loadAppData() async {
  final text = await rootBundle.loadString('assets/data/app_data.json');
  return AppData.fromJson(jsonDecode(text) as Map<String, dynamic>);
}
