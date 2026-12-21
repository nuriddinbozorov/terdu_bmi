import 'dart:convert';

import 'package:http/http.dart' as http;

import '../i18n/i18n.dart';
import 'live_weather.dart';
import 'models.dart';

/// Cloudflare Worker manzili (worker/ papkasi). Gemini kaliti faqat Worker'da saqlanadi.
const aiUrl = 'https://terdu-bmi-ai.nuriddinbozorov.workers.dev';

class ChatMessage {
  ChatMessage(
    this.fromUser,
    this.text, {
    this.error = false,
    this.offTopic = false,
  });

  final bool fromUser;
  final String text;
  final bool error;

  /// Savol BMI mavzusidan tashqari — AI javob bermadi, ogohlantirish ko'rsatiladi.
  final bool offTopic;

  Map<String, String> toJson() => {
    'role': fromUser ? 'user' : 'model',
    'text': text,
  };
}

/// Jonli ob-havoni AI uchun qisqa matnga aylantiradi (so'nggi 30 kun va 7 kunlik prognoz).
String liveSummary(List<Region> regions, LiveWeather? live) {
  if (live == null) return '';
  final b = StringBuffer(
    'Olingan vaqt: ${live.fetchedAt.toIso8601String().substring(0, 16)}\n',
  );
  for (final r in regions) {
    final w = live.byRegion[r.id];
    if (w == null) continue;
    b.writeln(
      '${r.name}: hozir ${w.temp.toStringAsFixed(0)}°C, namlik '
      '${w.humidity.toStringAsFixed(0)}%; 30 kunda yog\'in ${w.precip30.toStringAsFixed(0)} mm, '
      'bug\'lanish (ET0) ${w.et030.toStringAsFixed(0)} mm, balans '
      '${w.balance30.toStringAsFixed(0)} mm; keyingi 7 kunda yog\'in '
      '${w.precipNext.toStringAsFixed(0)} mm',
    );
  }
  return b.toString();
}

class AiException implements Exception {
  AiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AiReply {
  AiReply(this.text, {this.offTopic = false});
  final String text;
  final bool offTopic;
}

Future<AiReply> askAi(
  List<ChatMessage> history,
  String live, {
  http.Client? client,
}) async {
  final c = client ?? http.Client();
  try {
    final res = await c
        .post(
          Uri.parse(aiUrl),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'messages': [
              for (final m in history.where((m) => !m.error && !m.offTopic))
                m.toJson(),
            ],
            'live': live,
            'lang': lang.name,
          }),
        )
        .timeout(const Duration(seconds: 60));
    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw AiException(
        body['error'] as String? ??
            '${t('Xatolik', 'Ошибка', 'Error')} (${res.statusCode})',
      );
    }
    return AiReply(
      body['answer'] as String,
      offTopic: body['offTopic'] == true,
    );
  } on AiException {
    rethrow;
  } catch (_) {
    throw AiException(
      t(
        "AI xizmatiga ulanib bo'lmadi. Internet aloqasini tekshiring.",
        'Не удалось подключиться к AI-сервису. Проверьте интернет-соединение.',
        'Could not reach the AI service. Check your internet connection.',
      ),
    );
  } finally {
    if (client == null) c.close();
  }
}
