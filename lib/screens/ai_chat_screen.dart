import 'auth_screen.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart' hide Icon, Icons;
import 'package:flutter/services.dart';
import '../core/ai.dart';
import '../core/db.dart';
import '../core/i18n.dart';
import '../core/ui.dart';
import '../widgets/ai_fab.dart';

/// SIRAJ AI: Islamic questions and answers, always with Quran / Hadith references.
class AiChatScreen extends StatefulWidget {
  final String? ask;
  const AiChatScreen({super.key, this.ask});
  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _msgs = <AiMsg>[];
  final _in = TextEditingController();
  final _scroll = ScrollController();
  bool _busy = false;

  static const _ideas = <String>[
    'How do I perform wudu?',
    'What is the meaning of Ayat al-Kursi?',
    'Explain the five pillars of Islam',
    'Dua for leaving the house',
  ];

  @override
  void initState() {
    super.initState();
    if (Db.isGuest) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final ok = await ensureLogin(context);
        if (!ok && mounted) Navigator.of(context).maybePop();
      });
    }
    final a = widget.ask;
    if (a != null && a.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _send(a));
    }
  }

  @override
  void dispose() {
    _in.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _down() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent + 200,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic);
    });
  }

  Future<void> _send([String? text]) async {
    final q = (text ?? _in.text).trim();
    if (q.isEmpty || _busy) return;
    _in.clear();
    setState(() {
      _msgs.add(AiMsg(true, q));
      _busy = true;
    });
    _down();
    try {
      final a = await Ai.chat(_msgs);
      if (mounted) setState(() => _msgs.add(AiMsg(false, a)));
    } on AiException catch (e) {
      if (mounted)
        setState(() => _msgs.add(AiMsg(false, e.message, error: true)));
    } finally {
      if (mounted) setState(() => _busy = false);
      _down();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          const AiOrb(size: 34),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('SIRAJ AI'),
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            Text(tr('Shows the reference of every answer'),
                style: TextStyle(
                    fontSize: 11,
                    color: context.muted,
                    fontWeight: FontWeight.w500)),
          ]),
        ]),
        actions: [
          if (_msgs.isNotEmpty)
            IconButton(
              tooltip: tr('New chat'),
              onPressed: _busy ? null : () => setState(_msgs.clear),
              icon: const Icon(Icons.n_refresh),
            ),
        ],
      ),
      body: AppBg(
        child: Column(children: [
          if (!Ai.configured)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
              child: Glass(
                radius: 16,
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Icon(Icons.n_alert, size: 20, color: t.accentBright),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(
                          tr('The AI assistant is not set up yet. Add the API key in lib/core/ai_config.dart.'),
                          style: const TextStyle(fontSize: 12.5, height: 1.4))),
                ]),
              ),
            ),
          Expanded(child: _msgs.isEmpty ? _empty(context) : _list(context)),
          _composer(context),
        ]),
      ),
    );
  }

  Widget _empty(BuildContext context) {
    final t = context.th;
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
        children: [
          FadeSlide(child: Center(child: const AiOrb(size: 96))),
          const SizedBox(height: 20),
          FadeSlide(
            index: 1,
            child: Text(tr('Ask me anything'),
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'serif', fontSize: 26, color: t.accentBright)),
          ),
          const SizedBox(height: 8),
          FadeSlide(
            index: 2,
            child: Text(
                tr('Every answer shows its reference, or tells you when no reference is available.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: context.muted, height: 1.45)),
          ),
          const SizedBox(height: 22),
          for (int i = 0; i < _ideas.length; i++)
            FadeSlide(
              index: 3 + i,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SCard(
                  onTap: () => _send(tr(_ideas[i])),
                  child: Row(children: [
                    Icon(Icons.n_sparkles, size: 20, color: t.accentBright),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(tr(_ideas[i]),
                            style:
                                const TextStyle(fontWeight: FontWeight.w600))),
                    Icon(Icons.chevron_right_rounded, color: context.muted),
                  ]),
                ),
              ),
            ),
        ]);
  }

  Widget _list(BuildContext context) {
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      itemCount: _msgs.length + (_busy ? 1 : 0),
      itemBuilder: (_, i) {
        if (i == _msgs.length) return const _Typing();
        return _Bubble(msg: _msgs[i]);
      },
    );
  }

  Widget _composer(BuildContext context) {
    final t = context.th;
    return Container(
      padding: EdgeInsets.fromLTRB(
          12, 8, 12, 8 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: t.surface.withOpacity(t.dark ? .92 : .96),
        border: Border(top: BorderSide(color: t.border.withOpacity(.5))),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: TextField(
              controller: _in,
              minLines: 1,
              maxLines: 5,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: tr('Ask about anything...'),
                filled: true,
                fillColor: t.accent.withOpacity(.10),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(26),
                    borderSide: BorderSide(color: t.accent.withOpacity(.35))),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(26),
                    borderSide: BorderSide(color: t.accent.withOpacity(.35))),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(26),
                    borderSide: BorderSide(color: t.accentBright, width: 1.6)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SquashStretch(
            amount: .12,
            onTap: _busy ? null : _send,
            child: AnimatedContainer(
              duration: Mo.quick,
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _busy ? t.accent.withOpacity(.4) : t.accent,
                boxShadow: [
                  BoxShadow(color: t.accent.withOpacity(.4), blurRadius: 12)
                ],
              ),
              alignment: Alignment.center,
              child: _busy
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.4, color: t.onAccent))
                  : Icon(Icons.n_send, size: 22, color: t.onAccent),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        Text(tr('AI can make mistakes. For rulings ask a qualified scholar.'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10.5, color: context.muted)),
      ]),
    );
  }
}

bool _rtl(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s);

class _Bubble extends StatelessWidget {
  final AiMsg msg;
  const _Bubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    final user = msg.user;
    final bubble = Container(
      constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * (user ? .78 : .86)),
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
      decoration: BoxDecoration(
        color: user
            ? t.accent
            : (msg.error
                ? Colors.red.withOpacity(.14)
                : t.surface.withOpacity(t.dark ? .90 : .95)),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(20),
          topRight: const Radius.circular(20),
          bottomLeft: Radius.circular(user ? 20 : 5),
          bottomRight: Radius.circular(user ? 5 : 20),
        ),
        border: user
            ? null
            : Border.all(
                color: (msg.error ? Colors.red : t.accent).withOpacity(.30)),
      ),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            user
                ? Directionality(
                    textDirection:
                        _rtl(msg.text) ? TextDirection.rtl : TextDirection.ltr,
                    child: Text(msg.text,
                        style: TextStyle(
                            color: t.onAccent, height: 1.45, fontSize: 15)),
                  )
                : _Rich(msg.text, color: t.text),
            if (!user && !msg.error)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: msg.text));
                    context.toast(tr('Copied'));
                  },
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.n_copy, size: 14, color: context.muted),
                    const SizedBox(width: 5),
                    Text(tr('Copy'),
                        style: TextStyle(fontSize: 11.5, color: context.muted)),
                  ]),
                ),
              ),
          ]),
    );
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration:
          liteMode.value ? Duration.zero : const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (_, v, ch) => Opacity(
          opacity: v,
          child:
              Transform.translate(offset: Offset(0, 18 * (1 - v)), child: ch)),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          mainAxisAlignment:
              user ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!user) ...[const AiOrb(size: 28), const SizedBox(width: 8)],
            Flexible(child: bubble),
          ],
        ),
      ),
    );
  }
}

/// Very small markdown reader: **bold**, bullets and # headings. Arabic / Urdu lines turn right-to-left.
class _Rich extends StatelessWidget {
  final String text;
  final Color color;
  const _Rich(this.text, {required this.color});

  List<InlineSpan> _spans(String line, TextStyle base) {
    final out = <InlineSpan>[];
    final parts = line.split('**');
    for (int i = 0; i < parts.length; i++) {
      if (parts[i].isEmpty) continue;
      out.add(TextSpan(
          text: parts[i],
          style: i.isOdd ? base.copyWith(fontWeight: FontWeight.w800) : base));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(color: color, height: 1.5, fontSize: 15);
    final rows = <Widget>[];
    for (final raw in text.split('\n')) {
      var line = raw.trimRight();
      if (line.trim().isEmpty) {
        rows.add(const SizedBox(height: 6));
        continue;
      }
      var bullet = false;
      var style = base;
      final tl = line.trimLeft();
      if (tl.startsWith('- ') || tl.startsWith('* ') || tl.startsWith('• ')) {
        bullet = true;
        line = tl.substring(2);
      } else if (tl.startsWith('#')) {
        line = tl.replaceFirst(RegExp(r'^#+\s*'), '');
        style = base.copyWith(
            fontWeight: FontWeight.w800, fontSize: 16.5, color: context.bright);
      }
      final rtl = _rtl(line);
      final arabicHeavy = rtl && RegExp(r'[\u064B-\u0652]').hasMatch(line);
      if (arabicHeavy) style = style.copyWith(fontSize: 21, height: 1.9);
      final body = RichText(
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        textAlign: rtl ? TextAlign.right : TextAlign.left,
        text: TextSpan(children: _spans(line, style), style: style),
      );
      rows.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 1.5),
        child: bullet
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                    padding: const EdgeInsets.only(top: 8, right: 8, left: 2),
                    child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle, color: context.bright))),
                Expanded(child: body),
              ])
            : SizedBox(width: double.infinity, child: body),
      ));
    }
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: rows);
  }
}

class _Typing extends StatefulWidget {
  const _Typing();
  @override
  State<_Typing> createState() => _TypingState();
}

class _TypingState extends State<_Typing> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        const AiOrb(size: 28),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: t.surface.withOpacity(.92),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: t.accent.withOpacity(.3)),
          ),
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
              for (int i = 0; i < 3; i++)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  transform: Matrix4.translationValues(
                      0,
                      -5 *
                          math.max(
                              0, math.sin((_c.value * 2 - i * .3) * math.pi)),
                      0),
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: t.accentBright.withOpacity(.85)),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}
