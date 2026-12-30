import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/i18n.dart';
import '../core/db.dart';
import '../core/ui.dart';
import 'range_reader.dart';

/// Quran khatam planner: N days for 604 pages, a daily portion
class KhatamScreen extends StatefulWidget {
  const KhatamScreen({super.key});
  @override
  State<KhatamScreen> createState() => _KhatamScreenState();
}

class _KhatamScreenState extends State<KhatamScreen> {
  int _days = 30;

  DocumentReference<Map<String, dynamic>> get _ref =>
      Db.col('plans').doc('khatam');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Khatam planner'))),
      body: AppBg(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _ref.snapshots(),
          builder: (context, s) {
            if (s.hasError) return Center(child: Text('${s.error}'));
            if (!s.hasData) return Center(child: CircularProgressIndicator());
            final m = s.data!.data();
            if (m == null || m['days'] is! num || m['start'] is! String)
              return _setup(context);
            final days = (m['days'] as num).toInt();
            final st = DateTime.parse(m['start'] as String);
            final now = DateTime.now();
            final diff = DateTime(now.year, now.month, now.day)
                    .difference(DateTime(st.year, st.month, st.day))
                    .inDays +
                1;
            final day = diff < 1 ? 1 : (diff > days ? days : diff);
            final ppd = (604 / days).ceil();
            final from = (day - 1) * ppd + 1;
            final to = day * ppd > 604 ? 604 : day * ppd;
            final done = <int>{
              if (m['done'] is List)
                for (final x in m['done'] as List)
                  if (x is num) x.toInt()
            };
            return ListView(padding: EdgeInsets.all(16), children: [
              PageHero(
                  icon: Icons.auto_stories_rounded,
                  title: tr('Khatam planner'),
                  sub: tr('In how many days do you want to finish the Quran?')),
              FadeSlide(
                child: Container(
                  padding: EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(colors: [
                      context.cs.primary.withOpacity(.95),
                      Color.lerp(context.cs.primary, Colors.black, .4)!
                    ]),
                  ),
                  child: Column(children: [
                    Text('${tr('Day')} $day ${tr('of')} $days',
                        style: TextStyle(
                            color: context.cs.onPrimary.withOpacity(.85))),
                    SizedBox(height: 6),
                    Text(
                        from >= 604 || from == to
                            ? 'Page $from'
                            : 'Pages $from – $to',
                        style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: context.cs.onPrimary)),
                    SizedBox(height: 14),
                    Row(children: [
                      Expanded(
                        child: FilledButton.tonal(
                          onPressed: () => Navigator.of(context).push(
                              SirajRoute(
                                  builder: (_) => RangeReader(
                                      type: 'page',
                                      title: tr('Page'),
                                      total: 604,
                                      start: from))),
                          child: Text(tr('Read today')),
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => _ref.set({
                            'done': done.contains(day)
                                ? FieldValue.arrayRemove([day])
                                : FieldValue.arrayUnion([day])
                          }, SetOptions(merge: true)),
                          child: Text(done.contains(day)
                              ? tr('Undo')
                              : tr('Mark done')),
                        ),
                      ),
                    ]),
                  ]),
                ),
              ),
              SizedBox(height: 16),
              FadeSlide(
                index: 1,
                child: SCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            '${done.length}/$days ${tr('days done')}  |  $ppd ${tr('pages per day')}',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                        SizedBox(height: 10),
                        TweenAnimationBuilder<double>(
                          tween:
                              Tween<double>(begin: 0, end: done.length / days),
                          duration: Duration(milliseconds: 600),
                          builder: (_, v, __) => ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                                value: v,
                                minHeight: 10,
                                backgroundColor: context.cs.outline),
                          ),
                        ),
                        SizedBox(height: 14),
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          for (int d = 1; d <= days; d++)
                            Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: done.contains(d)
                                    ? context.cs.primary
                                    : Colors.transparent,
                                border: Border.all(
                                    color: d == day
                                        ? context.cs.primary
                                        : context.cs.outline,
                                    width: d == day ? 2 : 1),
                              ),
                              child: Text('$d',
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: done.contains(d)
                                          ? context.cs.onPrimary
                                          : null)),
                            ),
                        ]),
                      ]),
                ),
              ),
              SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  onPressed: () => _ref.delete(),
                  icon: Icon(Icons.restart_alt),
                  label: Text(tr('Start a new plan')),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }

  Widget _setup(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(24),
        child: FadeSlide(
          child: Column(children: [
            Icon(Icons.auto_stories, size: 64, color: context.cs.primary),
            SizedBox(height: 12),
            Text(tr('In how many days do you want to finish the Quran?'),
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            SizedBox(height: 16),
            Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final d in [7, 15, 30, 60, 90, 180, 365])
                    ChoiceChip(
                        label: Text('$d ${tr('days')}'),
                        selected: _days == d,
                        onSelected: (_) => setState(() => _days = d)),
                ]),
            SizedBox(height: 10),
            Text('${(604 / _days).ceil()} ${tr('pages per day')}',
                style: TextStyle(color: context.muted)),
            SizedBox(height: 20),
            FilledButton(
              onPressed: () => _ref
                  .set({'days': _days, 'start': Db.today(), 'done': <int>[]}),
              child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                  child: Text(tr('Start plan'))),
            ),
          ]),
        ),
      ),
    );
  }
}
