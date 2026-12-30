import 'dart:async';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import 'package:flutter/services.dart';
import '../core/actions.dart';
import '../core/ai.dart';
import '../core/db.dart';
import '../core/i18n.dart';
import '../core/quiz_bank.dart';
import '../core/ui.dart';
import '../widgets/ai_fab.dart';
import '../widgets/donut.dart';
import 'ai_chat_screen.dart';
import 'auth_screen.dart';

/// Timed Islamic quiz. Questions come from the AI (with references) or from the offline bank.
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

enum _Phase { setup, loading, play, result }

class _QuizScreenState extends State<QuizScreen> {
  static const int perQ = 25; // seconds for one question
  final _rnd = math.Random();
  _Phase _phase = _Phase.setup;
  String _topic = 'mixed';
  int _count = 10;
  bool _useAi = true;
  bool _fromAi = false;

  List<QuizQ> _qs = [];
  final List<int?> _picks = [];
  int _i = 0;
  int? _picked;
  int _score = 0;
  int _left = perQ;
  int _elapsed = 0;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _useAi = Ai.configured;
    _requireLogin();
  }

  /// The quiz needs an account (results are saved): ask to sign in, go back if the person does not.
  void _requireLogin() {
    if (!Db.isGuest) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final ok = await ensureLogin(context);
      if (!ok && mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  String get _topicTitle =>
      tr(kQuizTopics.firstWhere((e) => e.id == _topic).title);

  Future<void> _start() async {
    setState(() => _phase = _Phase.loading);
    var qs = <QuizQ>[];
    _fromAi = false;
    if (_useAi && Ai.configured) {
      try {
        final topic = kQuizTopics.firstWhere((e) => e.id == _topic).aiTopic;
        final list = await Ai.quiz(topic, _count);
        qs = [for (final q in list) q.shuffled(_rnd)];
        _fromAi = true;
      } catch (_) {
        if (mounted)
          context.toast(tr(
              'AI is not available right now, so offline questions are used.'));
      }
    }
    if (qs.isEmpty) qs = offlineQuiz(_topic, _count, _rnd);
    if (!mounted) return;
    _tick?.cancel();
    setState(() {
      _qs = qs;
      _picks
        ..clear()
        ..addAll(List<int?>.filled(qs.length, null));
      _i = 0;
      _picked = null;
      _score = 0;
      _left = perQ;
      _elapsed = 0;
      _phase = _Phase.play;
    });
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _phase != _Phase.play) return;
      var timeUp = false;
      setState(() {
        _elapsed++;
        if (_picked == null) {
          _left--;
          if (_left <= 0) timeUp = true;
        }
      });
      if (timeUp) _answer(-1);
    });
  }

  void _answer(int idx) {
    if (_picked != null) return;
    final ok = idx == _qs[_i].answer;
    HapticFeedback.lightImpact();
    setState(() {
      _picked = idx;
      _picks[_i] = idx;
      if (ok) _score++;
    });
  }

  void _next() {
    if (_i + 1 >= _qs.length) {
      _finish();
      return;
    }
    setState(() {
      _i++;
      _picked = null;
      _left = perQ;
    });
  }

  Future<void> _finish() async {
    _tick?.cancel();
    setState(() => _phase = _Phase.result);
    if (Db.isGuest) return;
    try {
      await Db.col('quizResults').add({
        'topic': _topic,
        'score': _score,
        'total': _qs.length,
        'seconds': _elapsed,
        'ai': _fromAi,
        'at': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  String _mmss(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Quiz'))),
      body: AppBg(
        child: SafeArea(
          top: false,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: KeyedSubtree(key: ValueKey(_phase), child: _body(context)),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    switch (_phase) {
      case _Phase.setup:
        return _setup(context);
      case _Phase.loading:
        return _loading(context);
      case _Phase.play:
        return _play(context);
      case _Phase.result:
        return _result(context);
    }
  }

  // ---------------------------------------------------------------- setup
  Widget _setup(BuildContext context) {
    final t = context.th;
    return ListView(padding: const EdgeInsets.all(16), children: [
      PageHero(
          icon: Icons.n_trophy,
          title: tr('Islamic Quiz'),
          sub: tr('Test your knowledge. The clock runs, so answer fast.')),
      FadeSlide(
          index: 1,
          child: Text(tr('Topic'),
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
      const SizedBox(height: 10),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final e in kQuizTopics)
          SquashStretch(
            onTap: () => setState(() => _topic = e.id),
            child: AnimatedContainer(
              duration: Mo.quick,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                color: _topic == e.id ? t.accent : t.accent.withOpacity(.12),
                border: Border.all(color: t.accent.withOpacity(.5)),
              ),
              child: Text(tr(e.title),
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _topic == e.id ? t.onAccent : t.text)),
            ),
          ),
      ]),
      const SizedBox(height: 22),
      FadeSlide(
          index: 2,
          child: Text(tr('Number of questions'),
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
      const SizedBox(height: 10),
      SegmentedButton<int>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment<int>(value: 5, label: Text('5')),
          ButtonSegment<int>(value: 10, label: Text('10')),
          ButtonSegment<int>(value: 15, label: Text('15')),
        ],
        selected: {_count},
        onSelectionChanged: (v) => setState(() => _count = v.first),
      ),
      const SizedBox(height: 18),
      FadeSlide(
        index: 3,
        child: SCard(
          child: Row(children: [
            const AiOrb(size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('New questions by AI'),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      Ai.configured
                          ? tr(
                              'Fresh questions every time, each with a reference.')
                          : tr(
                              'Add the API key to turn this on. Offline questions are used for now.'),
                      style: TextStyle(
                          color: context.muted, fontSize: 12, height: 1.35),
                    ),
                  ]),
            ),
            Switch(
                value: _useAi && Ai.configured,
                onChanged:
                    Ai.configured ? (v) => setState(() => _useAi = v) : null),
          ]),
        ),
      ),
      const SizedBox(height: 22),
      FadeSlide(
          index: 4,
          child: GradientButton(
              label: tr('Start quiz'), icon: Icons.n_play, onTap: _start)),
      const SizedBox(height: 12),
      Center(
          child: Text('${_count} x $perQ ${tr('seconds')}',
              style: TextStyle(color: context.muted, fontSize: 12))),
    ]);
  }

  Widget _loading(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const AiOrb(size: 92),
          const SizedBox(height: 22),
          Text(tr('Preparing your questions...'),
              style: TextStyle(color: context.muted, fontSize: 15)),
        ]),
      );

  // ---------------------------------------------------------------- play
  Widget _play(BuildContext context) {
    final t = context.th;
    final q = _qs[_i];
    final answered = _picked != null;
    final last = _i + 1 >= _qs.length;
    final urgent = _left <= 5 && !answered;
    return ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          // top: running clock, question number, score
          Glass(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              SizedBox(
                width: 58,
                height: 58,
                child: Stack(alignment: Alignment.center, children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: _left / perQ),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.linear,
                    builder: (_, v, __) => SizedBox(
                      width: 58,
                      height: 58,
                      child: CircularProgressIndicator(
                        value: v.clamp(0.0, 1.0),
                        strokeWidth: 5,
                        backgroundColor: t.muted.withOpacity(.2),
                        color: urgent ? Colors.redAccent : t.accentBright,
                      ),
                    ),
                  ),
                  AnimatedDefaultTextStyle(
                    duration: Mo.quick,
                    style: TextStyle(
                        fontSize: urgent ? 21 : 18,
                        fontWeight: FontWeight.w800,
                        color:
                            urgent ? Colors.redAccent : context.cs.onSurface),
                    child: Text('${_left < 0 ? 0 : _left}'),
                  ),
                ]),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${tr('Question')} ${_i + 1} / ${_qs.length}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 3),
                      Row(children: [
                        Icon(Icons.n_clock, size: 15, color: context.muted),
                        const SizedBox(width: 5),
                        Text(_mmss(_elapsed),
                            style: TextStyle(
                                color: context.muted,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ])),
                        const SizedBox(width: 12),
                        Text(_topicTitle,
                            style:
                                TextStyle(color: context.muted, fontSize: 12)),
                      ]),
                    ]),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    color: t.accent.withOpacity(.16),
                    border: Border.all(color: t.accent.withOpacity(.4))),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.n_star_solid, size: 16, color: t.accentBright),
                  const SizedBox(width: 5),
                  Text('$_score',
                      style: TextStyle(
                          fontWeight: FontWeight.w800, color: t.accentBright)),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(
                  begin: 0, end: (_i + (answered ? 1 : 0)) / _qs.length),
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => LinearProgressIndicator(
                  value: v,
                  minHeight: 7,
                  backgroundColor: t.muted.withOpacity(.2),
                  color: t.accentBright),
            ),
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 380),
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                  position: Tween<Offset>(
                          begin: const Offset(.12, 0), end: Offset.zero)
                      .animate(a),
                  child: c),
            ),
            child: Column(
                key: ValueKey(_i),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Glass(
                    radius: 24,
                    padding: const EdgeInsets.all(20),
                    child: Text(q.q,
                        style: const TextStyle(
                            fontSize: 20,
                            height: 1.4,
                            fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 14),
                  for (int j = 0; j < q.options.length; j++)
                    FadeSlide(index: j, child: _option(context, q, j)),
                ]),
          ),
          AnimatedSize(
            duration: Mo.medium,
            curve: Mo.ease,
            child: !answered
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Glass(
                      radius: 20,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Icon(
                                  _picked == q.answer
                                      ? Icons.check_circle_rounded
                                      : Icons.n_close_circle,
                                  size: 22,
                                  color: _picked == q.answer
                                      ? Colors.green
                                      : Colors.redAccent),
                              const SizedBox(width: 8),
                              Text(
                                _picked == -1
                                    ? tr('Time is up')
                                    : (_picked == q.answer
                                        ? tr('Correct')
                                        : tr('Not quite')),
                                style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                    color: _picked == q.answer
                                        ? Colors.green
                                        : Colors.redAccent),
                              ),
                            ]),
                            if (q.explanation.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(q.explanation,
                                  style: const TextStyle(height: 1.45)),
                            ],
                            if (q.ref.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(Icons.n_book,
                                        size: 16, color: t.accentBright),
                                    const SizedBox(width: 6),
                                    Expanded(
                                        child: Text(
                                            '${tr('Reference')}: ${q.ref}',
                                            style: TextStyle(
                                                color: t.accentBright,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13))),
                                  ]),
                            ],
                            const SizedBox(height: 14),
                            Row(children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => openScreen(
                                      context, AiChatScreen(ask: _askAbout(q))),
                                  icon: const Icon(Icons.n_sparkles, size: 18),
                                  label: Text(tr('Ask AI')),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                  child: GradientButton(
                                      label: last ? tr('Finish') : tr('Next'),
                                      compact: true,
                                      onTap: _next)),
                            ]),
                          ]),
                    ),
                  ),
          ),
        ]);
  }

  String _askAbout(QuizQ q) =>
      '${q.q}\n${tr('Correct answer')}: ${q.options[q.answer]}.\n${tr('Please explain this with references.')}';

  Widget _option(BuildContext context, QuizQ q, int j) {
    final t = context.th;
    final answered = _picked != null;
    final isAns = j == q.answer;
    final isPick = j == _picked;
    Color border = t.accent.withOpacity(.35);
    Color fill = t.surface.withOpacity(t.dark ? .70 : .85);
    Widget? trail;
    if (answered && isAns) {
      border = Colors.green;
      fill = Colors.green.withOpacity(.20);
      trail = const Icon(Icons.check_circle_rounded, color: Colors.green);
    } else if (answered && isPick) {
      border = Colors.redAccent;
      fill = Colors.redAccent.withOpacity(.18);
      trail = const Icon(Icons.n_close_circle, color: Colors.redAccent);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SquashStretch(
        amount: .05,
        onTap: answered ? null : () => _answer(j),
        child: AnimatedContainer(
          duration: Mo.quick,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: fill,
              border: Border.all(
                  color: border, width: answered && (isAns || isPick) ? 2 : 1)),
          child: Row(children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: t.accent.withOpacity(.16)),
              child: Text(String.fromCharCode(65 + j),
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: t.accentBright)),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Text(q.options[j],
                    style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        height: 1.3))),
            if (trail != null) trail,
          ]),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- result
  Widget _result(BuildContext context) {
    final t = context.th;
    final total = _qs.length;
    final pct = total == 0 ? 0.0 : _score / total;
    final headline = pct >= .8
        ? tr('Excellent! MashaAllah')
        : (pct >= .5 ? tr('Good effort') : tr('Keep learning'));
    return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          FadeSlide(
            child: Glass(
              radius: 28,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
              child: Column(children: [
                Text(headline,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: 26,
                        color: t.accentBright)),
                const SizedBox(height: 18),
                Donut(
                    value: pct, size: 170, stroke: 17, sub: '$_score / $total'),
                const SizedBox(height: 18),
                Row(children: [
                  _chip(context, Icons.n_clock, _mmss(_elapsed), tr('Time')),
                  const SizedBox(width: 10),
                  _chip(context, Icons.n_book, _topicTitle, tr('Topic')),
                  const SizedBox(width: 10),
                  _chip(context, _fromAi ? Icons.n_sparkles : Icons.n_database,
                      _fromAi ? 'AI' : tr('Offline'), tr('Source')),
                ]),
                if (Db.isGuest) ...[
                  const SizedBox(height: 14),
                  Text(tr('Log in to save your quiz results.'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.muted, fontSize: 12.5)),
                ],
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: GradientButton(
                label: tr('Play again'),
                icon: Icons.n_refresh,
                compact: true,
                onTap: () => setState(() => _phase = _Phase.setup),
              ),
            ),
          ]),
          const SizedBox(height: 22),
          Text(tr('Review'),
              style:
                  const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          for (int i = 0; i < _qs.length; i++) _review(context, i),
        ]);
  }

  Widget _chip(BuildContext c, IconData i, String v, String l) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: c.th.accent.withOpacity(.12),
              border: Border.all(color: c.th.accent.withOpacity(.3))),
          child: Column(children: [
            Icon(i, size: 18, color: c.bright),
            const SizedBox(height: 4),
            Text(v,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            Text(l, style: TextStyle(fontSize: 10.5, color: c.muted)),
          ]),
        ),
      );

  Widget _review(BuildContext context, int i) {
    final q = _qs[i];
    final p = _picks[i];
    final ok = p == q.answer;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(ok ? Icons.check_circle_rounded : Icons.n_close_circle,
                size: 22, color: ok ? Colors.green : Colors.redAccent),
            const SizedBox(width: 10),
            Expanded(
                child: Text('${i + 1}. ${q.q}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, height: 1.35))),
          ]),
          const SizedBox(height: 8),
          Text('${tr('Correct answer')}: ${q.options[q.answer]}',
              style: const TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.w700,
                  fontSize: 13)),
          if (!ok)
            Text(
                p == null || p < 0
                    ? tr('No answer (time is up)')
                    : '${tr('Your answer')}: ${q.options[p]}',
                style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
          if (q.ref.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('${tr('Reference')}: ${q.ref}',
                style: TextStyle(color: context.bright, fontSize: 12.5)),
          ],
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () => openScreen(context, AiChatScreen(ask: _askAbout(q))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.n_sparkles, size: 15, color: context.bright),
              const SizedBox(width: 5),
              Text(tr('Ask AI'),
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: context.bright)),
            ]),
          ),
        ]),
      ),
    );
  }
}
