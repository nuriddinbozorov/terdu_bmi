import 'package:flutter/material.dart';

import '../data/ai_client.dart';
import '../data/app_state.dart';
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

  static const _suggestions = <(Duo, Color, String, List<String>)>[
    (
      Ico.drop,
      Palette.water,
      'Suv tanqisligi',
      [
        'Hozir qaysi hududlarda suv tanqisligi eng kuchli?',
        "Qaysi viloyatlarda 1990-yillarga nisbatan vaziyat yomonlashgan?",
      ],
    ),
    (
      Ico.weather,
      Palette.amber,
      'Ob-havo',
      [
        "Ertaga Samarqandda yog'in bo'ladimi?",
        "Keyingi 2 haftada Xorazmda suv balansi qanday bo'ladi?",
      ],
    ),
    (
      Ico.chart,
      Palette.forecast,
      'Prognoz va ssenariy',
      [
        "Namangan viloyatida keyingi 3 oyda vaziyat qanday bo'ladi?",
        "Harorat 2°C ko'tarilsa Farg'ona vodiysida nima o'zgaradi?",
      ],
    ),
    (
      Ico.method,
      Palette.sage,
      'Metodika',
      [
        'STI-12 indeksi qanday hisoblanadi?',
        'Model prognozlari qanchalik ishonchli?',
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
                      eyebrow: 'AI tahlilchi · Gemini',
                      title: "Ma'lumotlardan so'rang",
                      subtitle:
                          "Savolingizga sun'iy intellekt loyiha natijalari (STI-12, prognozlar, "
                          "ssenariylar) va jonli ob-havo asosida javob beradi.",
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
                              label: const Text('Yangi suhbat'),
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
                      hintText: 'Savolingizni yozing…',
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
                  tooltip: 'Yuborish',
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
              const Expanded(
                child: Text(
                  "Men 14 hudud bo'yicha 1981-yildan beri hisoblangan suv tanqisligi indeksi, Random "
                  "Forest prognozlari, iqlim ssenariylari hamda har bir hududning jonli ob-havosi va 16 kunlik "
                  "prognozini bilaman. Raqamlarni faqat shu ma'lumotlardan olaman.",
                  style: TextStyle(height: 1.5),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Eyebrow('Masalan'),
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
                              Text(
                                g.$3,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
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
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 14),
    child: Row(
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        SizedBox(width: 10),
        Text(
          "Ma'lumotlar tahlil qilinmoqda…",
          style: TextStyle(color: Palette.muted, fontFamily: sans),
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
                    const Text(
                      'Savol loyiha mavzusidan tashqarida',
                      style: TextStyle(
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
