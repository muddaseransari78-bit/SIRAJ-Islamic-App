import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/actions.dart';
import '../core/db.dart';
import '../core/i18n.dart';
import '../core/ui.dart';
import '../widgets/donut.dart';
import 'ai_chat_screen.dart';
import 'quiz_screen.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});
  static const _pr = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
  static const _n = 84; // 12 weeks

  Stream<QuerySnapshot<Map<String, dynamic>>> _s(String col, String start) =>
      Db.col(col)
          .where(FieldPath.documentId, isGreaterThanOrEqualTo: start)
          .snapshots();

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final t0 = DateTime(now.year, now.month, now.day);
    final days = [
      for (int i = _n - 1; i >= 0; i--) t0.subtract(Duration(days: i))
    ];
    final start = Db.key(days.first);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Progress'))),
      body: AppBg(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _s('prayerLogs', start),
          builder: (context, ps) =>
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _s('tasbeeh', start),
            builder: (context, ts) =>
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _s('activity', start),
              builder: (context, rs) {
                if (ps.hasError || ts.hasError || rs.hasError) {
                  return Center(
                      child: Text('${ps.error ?? ts.error ?? rs.error}'));
                }
                if (!ps.hasData || !ts.hasData || !rs.hasData) {
                  return Center(child: CircularProgressIndicator());
                }
                final pm = <String, int>{
                  for (final d in ps.data!.docs)
                    d.id: _pr.where((k) => d.data()[k] == true).length
                };
                final tm = <String, int>{
                  for (final d in ts.data!.docs)
                    d.id: ((d.data()['count'] ?? 0) as num).toInt()
                };
                final rm = <String, int>{
                  for (final d in rs.data!.docs)
                    d.id: ((d.data()['reads'] ?? 0) as num).toInt()
                };
                int streak = 0;
                for (int i = _n - 1; i >= 0; i--) {
                  if ((pm[Db.key(days[i])] ?? 0) == 5) {
                    streak++;
                  } else if (i == _n - 1) {
                    continue;
                  } else {
                    break;
                  }
                }
                final last7 = days.sublist(_n - 7);
                final labels = [
                  for (final d in last7)
                    ['M', 'T', 'W', 'T', 'F', 'S', 'S'][d.weekday - 1]
                ];
                final pv = [
                  for (final d in last7) (pm[Db.key(d)] ?? 0).toDouble()
                ];
                final tv = [
                  for (final d in last7) (tm[Db.key(d)] ?? 0).toDouble()
                ];
                final rv = [
                  for (final d in last7) (rm[Db.key(d)] ?? 0).toDouble()
                ];
                double mx(List<double> l, double min) =>
                    l.fold<double>(min, (a, b) => b > a ? b : a);
                // heatmap level: namaz (0-5) + tasbeeh + reading
                int level(DateTime d) {
                  final k = Db.key(d);
                  return (pm[k] ?? 0) +
                      ((tm[k] ?? 0) > 0 ? 1 : 0) +
                      ((rm[k] ?? 0) > 0 ? 1 : 0);
                }

                return ListView(padding: EdgeInsets.all(16), children: [
                  PageHero(
                      icon: Icons.insights_rounded,
                      title: tr('Learning Progress'),
                      sub: tr('Prayer, tasbeeh, Quran reading and quizzes')),
                  FadeSlide(
                    child: _Learning(
                      prayer: (pv.fold<double>(0, (a, b) => a + b) / 35)
                          .clamp(0.0, 1.0),
                      tasbeeh:
                          (tv.where((e) => e > 0).length / 7).clamp(0.0, 1.0),
                      reading:
                          (rv.where((e) => e > 0).length / 7).clamp(0.0, 1.0),
                      labels: labels,
                      bars: [for (final d in last7) level(d).toDouble()],
                      points: days.fold<int>(0, (a, d) => a + level(d)),
                    ),
                  ),
                  SizedBox(height: 16),
                  FadeSlide(
                    child: Row(children: [
                      Expanded(
                          child: _big(context, '$streak',
                              tr('Day streak (5/5 prayers)'))),
                      SizedBox(width: 12),
                      Expanded(
                          child: _big(
                              context,
                              '${pv.fold<double>(0, (a, b) => a + b).toInt()}/35',
                              'Prayers this week')),
                    ]),
                  ),
                  SizedBox(height: 16),
                  FadeSlide(index: 1, child: _heat(context, days, level)),
                  SizedBox(height: 12),
                  FadeSlide(
                      index: 2,
                      child: _chart(
                          context, 'Prayers (last 7 days)', labels, pv, 5)),
                  SizedBox(height: 12),
                  FadeSlide(
                      index: 3,
                      child: _chart(context, 'Tasbeeh (last 7 days)', labels,
                          tv, mx(tv, 100))),
                  SizedBox(height: 12),
                  FadeSlide(
                      index: 4,
                      child: _chart(context, 'Quran ayahs read (last 7 days)',
                          labels, rv, mx(rv, 10))),
                ]);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _heat(
      BuildContext c, List<DateTime> days, int Function(DateTime) level) {
    final weeks = <List<DateTime>>[];
    for (int i = 0; i < days.length; i += 7) {
      weeks.add(days.sublist(i, i + 7 > days.length ? days.length : i + 7));
    }
    return SCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Activity heatmap (12 weeks)'),
            style: TextStyle(fontWeight: FontWeight.w800)),
        SizedBox(height: 4),
        Text(tr('Prayer, tasbeeh and Quran reading'),
            style: TextStyle(color: c.muted, fontSize: 11)),
        SizedBox(height: 12),
        Row(children: [
          for (final w in weeks)
            Expanded(
              child: Column(children: [
                for (final d in w)
                  Container(
                    height: 14,
                    margin: EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: level(d) == 0
                          ? c.cs.outline.withOpacity(.35)
                          : c.cs.primary.withOpacity(
                              (.2 + level(d) * .11).clamp(.2, 1.0)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ]),
            ),
        ]),
      ]),
    );
  }

  Widget _big(BuildContext c, String v, String l) => SCard(
        child: Column(children: [
          Text(v,
              style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: c.cs.primary)),
          SizedBox(height: 4),
          Text(l,
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted, fontSize: 12)),
        ]),
      );

  Widget _chart(BuildContext c, String title, List<String> labels,
          List<double> v, double max) =>
      SCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.w800)),
          SizedBox(height: 12),
          SizedBox(
            height: 172,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (int i = 0; i < v.length; i++)
                Expanded(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(v[i].toInt().toString(),
                            style: TextStyle(fontSize: 11, color: c.muted)),
                        SizedBox(height: 4),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                              begin: 0, end: (v[i] / max).clamp(0.0, 1.0)),
                          duration: Duration(milliseconds: 700),
                          curve: Curves.easeOutCubic,
                          builder: (_, f, __) => Container(
                            height: 100 * f + 4,
                            margin: EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                                color: c.cs.primary
                                    .withOpacity(v[i] > 0 ? 1 : .25),
                                borderRadius: BorderRadius.circular(6)),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(labels[i],
                            style: TextStyle(fontSize: 12, color: c.muted)),
                      ]),
                ),
            ]),
          ),
        ]),
      );
}

/// Top of the Learning Progress page: overall ring, weekly bars, level and the AI / quiz buttons.
class _Learning extends StatelessWidget {
  final double prayer, tasbeeh, reading;
  final List<String> labels;
  final List<double> bars;
  final int points;
  const _Learning(
      {required this.prayer,
      required this.tasbeeh,
      required this.reading,
      required this.labels,
      required this.bars,
      required this.points});

  String _title(int level) {
    if (level >= 10) return tr('Guardian of Light');
    if (level >= 5) return tr('Devoted Student');
    if (level >= 2) return tr('Seeker of Knowledge');
    return tr('Islamic Learner');
  }

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Db.col('quizResults')
          .orderBy('at', descending: true)
          .limit(30)
          .snapshots(),
      builder: (context, s) {
        int attempts = 0, best = 0, quizXp = 0;
        double avg = 0;
        if (s.hasData) {
          final docs = s.data!.docs;
          attempts = docs.length;
          double sum = 0;
          for (final d in docs) {
            final sc = ((d.data()['score'] ?? 0) as num).toDouble();
            final tot = ((d.data()['total'] ?? 1) as num).toDouble();
            final p = tot == 0 ? 0.0 : sc / tot;
            sum += p;
            if ((p * 100).round() > best) best = (p * 100).round();
            quizXp += sc.toInt() * 2;
          }
          avg = attempts == 0 ? 0 : sum / attempts;
        }
        final overall =
            (prayer * .40 + tasbeeh * .15 + reading * .25 + avg * .20)
                .clamp(0.0, 1.0);
        final xp = points + quizXp;
        final level = 1 + xp ~/ 60;
        final into = (xp % 60) / 60;
        final mx = bars.fold<double>(1, (a, b) => b > a ? b : a);
        Widget mini(String l, double v, IconData i) => Expanded(
              child: Column(children: [
                Icon(i, size: 18, color: t.accentBright),
                const SizedBox(height: 4),
                Text('${(v * 100).round()}%',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 14)),
                Text(l,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: context.muted)),
              ]),
            );
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Glass(
                radius: 26,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Column(children: [
                  Row(children: [
                    Icon(Icons.n_pie, size: 20, color: t.accentBright),
                    const SizedBox(width: 8),
                    Text(tr('Overall progress'),
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16)),
                  ]),
                  const SizedBox(height: 14),
                  Row(children: [
                    Donut(
                        value: overall,
                        size: 132,
                        stroke: 15,
                        sub: tr('this week')),
                    const SizedBox(width: 18),
                    Expanded(
                      child: SizedBox(
                        height: 156,
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (int i = 0; i < bars.length; i++)
                                Expanded(
                                  child: Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        TweenAnimationBuilder<double>(
                                          tween: Tween<double>(
                                              begin: 0, end: bars[i] / mx),
                                          duration: Duration(
                                              milliseconds: 600 + i * 90),
                                          curve: Curves.easeOutBack,
                                          builder: (_, f, __) => Container(
                                            height: 96 * f.clamp(0.0, 1.2) + 5,
                                            margin: const EdgeInsets.symmetric(
                                                horizontal: 3),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              gradient: LinearGradient(
                                                  begin: Alignment.bottomCenter,
                                                  end: Alignment.topCenter,
                                                  colors: [
                                                    t.accent,
                                                    t.accentBright
                                                  ]),
                                              color: t.accent,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(labels[i],
                                            style: TextStyle(
                                                fontSize: 11,
                                                color: context.muted)),
                                      ]),
                                ),
                            ]),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  Row(children: [
                    mini(tr('Prayer'), prayer, Icons.schedule_rounded),
                    mini(tr('Tasbeeh'), tasbeeh, Icons.favorite_border_rounded),
                    mini(tr('Reading'), reading, Icons.menu_book_outlined),
                    mini(tr('Quiz'), avg, Icons.n_trophy),
                  ]),
                ]),
              ),
              const SizedBox(height: 12),
              Glass(
                radius: 24,
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Aura(
                    color: t.accent,
                    blur: 20,
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [t.accentBright, t.accent])),
                      child: Icon(Icons.n_award_solid,
                          color: t.onAccent, size: 30),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr('Achievements'),
                              style: TextStyle(
                                  color: context.muted, fontSize: 12)),
                          Text(_title(level),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 17)),
                          Text('${tr('Level')} $level',
                              style: TextStyle(
                                  color: context.bright,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13)),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0, end: into),
                              duration: const Duration(milliseconds: 900),
                              curve: Curves.easeOutCubic,
                              builder: (_, v, __) => LinearProgressIndicator(
                                  value: v,
                                  minHeight: 7,
                                  backgroundColor: t.muted.withOpacity(.2),
                                  color: t.accentBright),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text('${xp % 60} / 60 XP',
                              style: TextStyle(
                                  fontSize: 11, color: context.muted)),
                        ]),
                  ),
                ]),
              ),
              if (attempts > 0) ...[
                const SizedBox(height: 10),
                Text(
                    '${tr('Quiz')}: $attempts ${tr('attempts')}  |  ${tr('Average')} ${(avg * 100).round()}%  |  ${tr('Best')} $best%',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.muted, fontSize: 12.5)),
              ],
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: SquashStretch(
                    onTap: () => openScreen(context, const AiChatScreen()),
                    child: Glass(
                      radius: 22,
                      padding: const EdgeInsets.all(14),
                      child: Column(children: [
                        Aura(
                            color: t.accent,
                            blur: 18,
                            child: IconTile(Icons.n_sparkles, size: 46)),
                        const SizedBox(height: 8),
                        Text(tr('SIRAJ AI'),
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(tr('Ask with references'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: context.muted, fontSize: 11.5)),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SquashStretch(
                    onTap: () => openScreen(context, const QuizScreen()),
                    child: Glass(
                      radius: 22,
                      padding: const EdgeInsets.all(14),
                      child: Column(children: [
                        Aura(
                            color: t.accent,
                            blur: 18,
                            child: IconTile(Icons.n_trophy, size: 46)),
                        const SizedBox(height: 8),
                        Text(tr('Quiz'),
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(tr('Timed questions'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: context.muted, fontSize: 11.5)),
                      ]),
                    ),
                  ),
                ),
              ]),
            ]);
      },
    );
  }
}
