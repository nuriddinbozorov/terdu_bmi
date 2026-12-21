import 'package:flutter/material.dart';

import '../data/ai_client.dart';
import '../data/app_state.dart';
import '../i18n/i18n.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import '../widgets/brand.dart';
import '../widgets/common.dart';
import '../widgets/icons.dart';

/// AI tahlilchi: foydalanuvchi savoliga loyiha ma'lumotlari asosida javob (Gemini, Worker orqali).
class AiScreen extends StatefulWidget {
  const AiScreen({super.key});

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  final _messages = <ChatMessage>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();
  bool _busy = false;

  static List<(Duo, Color, String, List<String>)> get _suggestions => [
    (
      Ico.drop,
      Palette.water,
      t('Suv tanqisligi', 'Дефицит воды', 'Water scarcity'),
      [
        t(
          'Hozir qaysi hududlarda suv tanqisligi eng kuchli?',
          'В каких регионах сейчас самый сильный дефицит воды?',
          'Which regions currently have the most severe water scarcity?',
        ),
        t(
          "Qaysi viloyatlarda 1990-yillarga nisbatan vaziyat yomonlashgan?",
          'В каких областях ситуация ухудшилась по сравнению с 1990-ми годами?',
          'In which regions has the situation worsened compared to the 1990s?',
        ),
      ],
    ),
    (
      Ico.weather,
      Palette.amber,
      t('Ob-havo', 'Погода', 'Weather'),
      [
        t(
          "Ertaga Samarqandda yog'in bo'ladimi?",
          'Будут ли завтра осадки в Самарканде?',
          'Will there be rain in Samarkand tomorrow?',
        ),
        t(
          "Keyingi 2 haftada Xorazmda suv balansi qanday bo'ladi?",
          'Каким будет водный баланс в Хорезме в ближайшие 2 недели?',
          'What will the water balance in Khorezm be over the next 2 weeks?',
        ),
      ],
    ),
    (
      Ico.chart,
      Palette.forecast,
      t('Prognoz va ssenariy', 'Прогноз и сценарии', 'Forecast and scenarios'),
      [
        t(
          "Namangan viloyatida keyingi 3 oyda vaziyat qanday bo'ladi?",
          'Какой будет ситуация в Наманганской области в ближайшие 3 месяца?',
          'What will the situation in Namangan Region be over the next 3 months?',
        ),
        t(
          "Harorat 2°C ko'tarilsa Farg'ona vodiysida nima o'zgaradi?",
          'Что изменится в Ферганской долине, если температура повысится на 2 °C?',
          'What would change in the Fergana Valley if the temperature rose by 2 °C?',
        ),
      ],
    ),
    (
      Ico.method,
      Palette.sage,
      t('Metodika', 'Методика', 'Methodology'),
      [
        t(
          'STI-12 indeksi qanday hisoblanadi?',
          'Как рассчитывается индекс STI-12?',
          'How is the STI-12 index calculated?',
        ),
        t(
          'Model prognozlari qanchalik ishonchli?',
          'Насколько надёжны прогнозы модели?',
          'How reliable are the model forecasts?',
        ),
      ],
    ),
  ];

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _busy) return;
    final st = AppScope.of(context);
    setState(() {
      _messages.add(ChatMessage(true, text));
      _busy = true;
      _input.clear();
    });
    _toBottom();
    try {
      final reply = await askAi(
        _messages,
        liveSummary(st.data.regions, st.live),
      );
      if (!mounted) return;
      setState(
        () => _messages.add(
          ChatMessage(false, reply.text, offTopic: reply.offTopic),
        ),
      );
    } on AiException catch (e) {
      if (!mounted) return;
      setState(() => _messages.add(ChatMessage(false, e.message, error: true)));
    } finally {
      if (mounted) setState(() => _busy = false);
      _toBottom();
      _focus.requestFocus();
    }
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.only(top: 28, bottom: 16),
            children: [
              Centered(
                maxWidth: 820,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PageBanner(
                      image: 'assets/images/ai.jpg',
                      alignment: const Alignment(0, -0.1),
                      icon: Ico.ai,
                      eyebrow: t(
                        'AI tahlilchi · Gemini',
                        'AI-аналитик · Gemini',
                        'AI analyst · Gemini',
                      ),
                      title: t(
                        "Ma'lumotlardan so'rang",
                        'Спросите у данных',
                        'Ask the data',
                      ),
                      subtitle: t(
                        "Savolingizga sun'iy intellekt loyiha natijalari (STI-12, prognozlar, "
                            "ssenariylar) va jonli ob-havo asosida javob beradi.",
                        'Искусственный интеллект ответит на ваш вопрос на основе результатов '
                            'проекта (STI-12, прогнозы, сценарии) и текущей погоды.',
                        'AI answers your question based on the project results (STI-12, '
                            'forecasts, scenarios) and live weather.',
                      ),
                      trailing: _messages.isEmpty
                          ? null
                          : TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                              ),
                              onPressed: _busy
                                  ? null
                                  : () => setState(_messages.clear),
                              icon: const DuoIcon(Ico.refresh, size: 18),
                              label: Text(
                                t('Yangi suhbat', 'Новый диалог', 'New chat'),
                              ),
                            ),
                    ),
                    const SizedBox(height: 18),
                    if (_messages.isEmpty) _Intro(onPick: _send),
                    for (final m in _messages) _Bubble(message: m),
                    if (_busy) const _Typing(),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            color: Palette.surface,
            border: Border(top: BorderSide(color: Palette.line)),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Centered(
            maxWidth: 820,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    focusNode: _focus,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: 1000,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: t(
                        'Savolingizni yozing…',
                        'Введите ваш вопрос…',
                        'Type your question…',
                      ),
                      counterText: '',
                      filled: true,
                      fillColor: Palette.paper,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  onPressed: _busy ? null : _send,
                  style: IconButton.styleFrom(
                    backgroundColor: Palette.ink,
                    fixedSize: const Size(48, 48),
                  ),
                  icon: const DuoIcon(Ico.send, color: Colors.white),
                  tooltip: t('Yuborish', 'Отправить', 'Send'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppLogo(size: 42),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  t(
                    "Men 14 hudud bo'yicha 1981-yildan beri hisoblangan suv tanqisligi indeksi, Random "
                        "Forest prognozlari, iqlim ssenariylari hamda har bir hududning jonli ob-havosi va 16 kunlik "
                        "prognozini bilaman. Raqamlarni faqat shu ma'lumotlardan olaman.",
                    'Мне известны индекс дефицита воды, рассчитанный для 14 регионов с 1981 года, '
                        'прогнозы Random Forest, климатические сценарии, а также текущая погода и '
                        '16-дневный прогноз для каждого региона. Цифры я беру только из этих данных.',
                    'I know the water scarcity index computed for 14 regions since 1981, Random '
                        'Forest forecasts, climate scenarios, and the live weather and 16-day '
                        'forecast for each region. I take numbers only from this data.',
                  ),
                  style: const TextStyle(height: 1.5),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Eyebrow(t('Masalan', 'Например', 'For example')),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 760 ? 2 : 1;
            final w = (c.maxWidth - (cols - 1) * 12) / cols;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final g in _AiScreenState._suggestions)
                  SizedBox(
                    width: w,
                    child: Panel(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              IconTile(g.$1, size: 34, color: g.$2, soft: true),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  g.$3,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          for (final q in g.$4)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Material(
                                color: Palette.paper,
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => onPick(q),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            q,
                                            style: const TextStyle(
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        DuoIcon(
                                          Ico.arrowRight,
                                          size: 16,
                                          color: g.$2,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    if (message.offTopic) return _OffTopicNotice(message.text);
    final user = message.fromUser;
    final bg = user
        ? Palette.ink
        : (message.error
              ? Palette.terracotta.withValues(alpha: 0.08)
              : Palette.surface);
    final fg = user
        ? Colors.white
        : (message.error ? Palette.terracotta : Palette.text);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Align(
        alignment: user ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(user ? 16 : 4),
                bottomRight: Radius.circular(user ? 4 : 16),
              ),
              border: user ? null : Border.all(color: Palette.line),
            ),
            child: user
                ? Text(message.text, style: TextStyle(color: fg, height: 1.45))
                : SelectionArea(child: _RichAnswer(message.text, color: fg)),
          ),
        ),
      ),
    );
  }
}

/// Oddiy formatlash: "- " ro'yxat qatorlari va **qalin** matn.
class _RichAnswer extends StatelessWidget {
  const _RichAnswer(this.text, {required this.color});

  final String text;
  final Color color;

  List<TextSpan> _spans(String line) {
    final out = <TextSpan>[];
    final parts = line.split('**');
    for (var i = 0; i < parts.length; i++) {
      if (parts[i].isEmpty) continue;
      out.add(
        TextSpan(
          text: parts[i],
          style: i.isOdd
              ? const TextStyle(fontWeight: FontWeight.w700, color: Palette.ink)
              : null,
        ),
      );
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(color: color, height: 1.5, fontSize: 14.5);
    final lines = text.replaceAll('\r', '').split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final raw in lines)
          if (raw.trim().isEmpty)
            const SizedBox(height: 6)
          else if (RegExp(r'^\s*[-*•]\s+').hasMatch(raw))
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 9, right: 9),
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: Palette.water,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: style,
                        children: _spans(
                          raw.replaceFirst(RegExp(r'^\s*[-*•]\s+'), ''),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Text.rich(
              TextSpan(
                style: style,
                children: _spans(raw.replaceAll(RegExp(r'^#+\s*'), '')),
              ),
            ),
      ],
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Row(
      children: [
        const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 10),
        Text(
          t(
            "Ma'lumotlar tahlil qilinmoqda…",
            'Анализ данных…',
            'Analysing the data…',
          ),
          style: const TextStyle(color: Palette.muted, fontFamily: sans),
        ),
      ],
    ),
  );
}

/// Mavzudan tashqari savolga javob: alohida ogohlantirish kartasi.
class _OffTopicNotice extends StatelessWidget {
  const _OffTopicNotice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Palette.amber.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Palette.amber.withValues(alpha: 0.45)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DuoIcon(Ico.shield, size: 20, color: Palette.ochre),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t(
                        'Savol loyiha mavzusidan tashqarida',
                        'Вопрос выходит за рамки темы проекта',
                        "The question is outside the project's scope",
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Palette.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      text,
                      style: const TextStyle(height: 1.5, color: Palette.text),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
