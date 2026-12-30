import '../core/i18n.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/db.dart';
import '../core/ui.dart';
import 'auth_screen.dart';

/// Feedback form with many questions (needs an account). Answers are saved with the rating and message.
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});
  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  static const _features = <String>[
    'Quran reader',
    'Prayer times',
    'Prayer notifications',
    'Qibla compass',
    'Tasbeeh',
    'Quiz',
    'SIRAJ AI',
    'Look and design',
    'Speed of the app',
  ];
  static const _freq = [
    'Every day',
    'A few times a week',
    'Rarely',
    'First time'
  ];
  static const _speed = ['Fast', 'Okay', 'Sometimes slow', 'Very slow'];
  static const _problems = [
    'App hangs or is slow',
    'Audio',
    'Qibla compass',
    'Notifications',
    'SIRAJ AI',
    'Login',
    'Text overflow / pixels',
    'Other'
  ];
  static const _recommend = ['Definitely', 'Maybe', 'No'];

  final _next = TextEditingController();
  final _c = TextEditingController();
  final _problemText = TextEditingController();
  int _r = 0;
  final Map<String, int> _fr = {};
  String? _f, _sp, _rec;
  bool? _hadProblem;
  final Set<String> _most = {};
  final Set<String> _prob = {};
  bool _busy = false, _sent = false;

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
  }

  @override
  void dispose() {
    _next.dispose();
    _c.dispose();
    _problemText.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_r == 0) {
      context.toast(tr('Please give a rating first'));
      return;
    }
    setState(() => _busy = true);
    try {
      await Db.fs.collection('feedback').add({
        'uid': Db.uid,
        'email': Db.me?.email ?? '',
        'name': Db.me?.displayName ?? '',
        'rating': _r,
        'message': _c.text.trim(),
        'answers': {
          'featureRatings': _fr,
          'frequency': _f,
          'mostUsed': _most.toList(),
          'speed': _sp,
          'hadProblem': _hadProblem,
          'problems': _prob.toList(),
          'problemText': _problemText.text.trim(),
          'recommend': _rec,
          'wishList': _next.text.trim(),
        },
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) setState(() => _sent = true);
    } catch (e) {
      if (mounted) context.toast('${tr('Could not send')}: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _q(int n, String title, Widget body) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: FadeSlide(
          index: n < 6 ? n : 0,
          child: Glass(
            radius: 22,
            blur: 0,
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$n. ${tr(title)}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800, height: 1.3)),
              const SizedBox(height: 12),
              body,
            ]),
          ),
        ),
      );

  Widget _single(List<String> opts, String? cur, void Function(String) on) =>
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final o in opts)
          ChoiceChip(
              label: Text(tr(o)),
              selected: cur == o,
              onSelected: (_) => setState(() => on(o))),
      ]);

  Widget _multi(List<String> opts, Set<String> cur) =>
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final o in opts)
          FilterChip(
            label: Text(tr(o)),
            selected: cur.contains(o),
            onSelected: (v) => setState(() => v ? cur.add(o) : cur.remove(o)),
          ),
      ]);

  Widget _stars(int value, void Function(int) on, {double size = 40}) =>
      Wrap(alignment: WrapAlignment.center, children: [
        for (int i = 1; i <= 5; i++)
          Press(
            onTap: () => setState(() => on(i)),
            child: AnimatedScale(
              scale: value >= i ? 1.12 : 1,
              duration: const Duration(milliseconds: 200),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Icon(value >= i ? Icons.star : Icons.star_border,
                    size: size,
                    color: value >= i ? Colors.amber : context.muted),
              ),
            ),
          ),
      ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Feedback'))),
      body: AppBg(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          child: _sent
              ? EmptyState(
                  key: const ValueKey('done'),
                  icon: Icons.favorite,
                  text: tr('Thank you! We received your feedback.'))
              : ListView(
                  key: const ValueKey('form'),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  children: [
                      PageHero(
                          icon: Icons.chat_bubble_outline_rounded,
                          title: tr('Feedback'),
                          sub: tr(
                              'Tell us what works and what to improve (login required).')),
                      _q(1, 'How do you like SIRAJ overall?',
                          _stars(_r, (v) => _r = v, size: 44)),
                      _q(
                        2,
                        'Rate each part of the app (optional)',
                        Column(children: [
                          for (final f in _features)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(children: [
                                Expanded(
                                    flex: 5,
                                    child: Text(tr(f),
                                        style: const TextStyle(fontSize: 14))),
                                Expanded(
                                  flex: 6,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: _stars(
                                        _fr[f] ?? 0, (v) => _fr[f] = v,
                                        size: 26),
                                  ),
                                ),
                              ]),
                            ),
                        ]),
                      ),
                      _q(3, 'How often do you use SIRAJ?',
                          _single(_freq, _f, (o) => _f = o)),
                      _q(4, 'Which parts do you use the most?',
                          _multi(_features.take(7).toList(), _most)),
                      _q(5, 'How is the speed of the app on your phone?',
                          _single(_speed, _sp, (o) => _sp = o)),
                      _q(
                        6,
                        'Did you face any problem?',
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(spacing: 8, children: [
                                ChoiceChip(
                                    label: Text(tr('Yes')),
                                    selected: _hadProblem == true,
                                    onSelected: (_) =>
                                        setState(() => _hadProblem = true)),
                                ChoiceChip(
                                    label: Text(tr('No')),
                                    selected: _hadProblem == false,
                                    onSelected: (_) =>
                                        setState(() => _hadProblem = false)),
                              ]),
                              if (_hadProblem == true) ...[
                                const SizedBox(height: 12),
                                _multi(_problems, _prob),
                                const SizedBox(height: 12),
                                TextField(
                                    controller: _problemText,
                                    minLines: 2,
                                    maxLines: 5,
                                    decoration: InputDecoration(
                                        hintText:
                                            tr('Describe the problem...'))),
                              ],
                            ]),
                      ),
                      _q(7, 'Would you recommend SIRAJ to your friends?',
                          _single(_recommend, _rec, (o) => _rec = o)),
                      _q(
                          8,
                          'Which feature should we add next?',
                          TextField(
                              controller: _next,
                              minLines: 2,
                              maxLines: 4,
                              decoration: InputDecoration(
                                  hintText: tr('Your idea...')))),
                      _q(
                          9,
                          'Anything else you want to tell us?',
                          TextField(
                              controller: _c,
                              minLines: 3,
                              maxLines: 8,
                              decoration: InputDecoration(
                                  hintText: tr(
                                      'Write your feedback or suggestion...')))),
                      FadeSlide(
                        child: SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: _busy ? null : _send,
                            child: _busy
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2.5))
                                : Text(tr('Submit'),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16)),
                          ),
                        ),
                      ),
                    ]),
        ),
      ),
    );
  }
}
