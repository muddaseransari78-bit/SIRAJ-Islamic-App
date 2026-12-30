import 'auth_screen.dart';
import '../core/i18n.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/db.dart';
import '../core/prayer_service.dart';
import '../core/ui.dart';

class RamadanScreen extends StatefulWidget {
  const RamadanScreen({super.key});
  @override
  State<RamadanScreen> createState() => _RamadanScreenState();
}

class _RamadanScreenState extends State<RamadanScreen> {
  late final Future<PrayerData> _f = PrayerService.load();
  final ValueNotifier<DateTime> _now = ValueNotifier<DateTime>(DateTime.now());
  Timer? _t;
  late final String _docId = 'fasting_${DateTime.now().year}';

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(
        Duration(seconds: 1), (_) => _now.value = DateTime.now());
  }

  @override
  void dispose() {
    _t?.cancel();
    _now.dispose();
    super.dispose();
  }

  DateTime _at(String hhmm, DateTime base) {
    final p = hhmm.split(':');
    return DateTime(
        base.year, base.month, base.day, int.parse(p[0]), int.parse(p[1]));
  }

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  Future<void> _toggle(int day, bool on) async {
    if (!await ensureLogin(context)) return;
    await Db.col('ramadan').doc(_docId).set({
      'days': on ? FieldValue.arrayRemove([day]) : FieldValue.arrayUnion([day]),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Widget _dua(BuildContext context, String title, String ar) => SCard(
        margin: EdgeInsets.only(bottom: 10),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title,
              style: TextStyle(
                  fontWeight: FontWeight.w800, color: context.cs.primary)),
          SizedBox(height: 6),
          Text(ar,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 22, height: 2)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Ramadan'))),
      body: AppBg(
        child: FutureBuilder<PrayerData>(
          future: _f,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(
                  child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                          '${snap.error}'.replaceFirst('Exception: ', ''),
                          textAlign: TextAlign.center)));
            }
            final d = snap.data!;
            return ListView(padding: EdgeInsets.all(16), children: [
              PageHero(
                  icon: Icons.nightlight_outlined,
                  title: tr('Ramadan'),
                  sub: tr(
                      'Sehri and Iftar times, fasting tracker and Ramadan plans.')),
              FadeSlide(
                child: ValueListenableBuilder<DateTime>(
                  valueListenable: _now,
                  builder: (_, now, __) {
                    final iftar = _at(d.times['Maghrib']!, now);
                    final sehriToday = _at(d.times['Fajr']!, now);
                    final beforeIftar = now.isBefore(iftar);
                    final target = beforeIftar
                        ? iftar
                        : (now.isBefore(sehriToday)
                            ? sehriToday
                            : sehriToday.add(Duration(days: 1)));
                    final label = beforeIftar ? 'Iftar in' : 'Sehri ends in';
                    return Container(
                      padding: EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        gradient: LinearGradient(colors: [
                          context.cs.primary.withOpacity(.95),
                          Color.lerp(context.cs.primary, Colors.black, .4)!
                        ]),
                      ),
                      child: Column(children: [
                        Text(label,
                            style: TextStyle(
                                color: context.cs.onPrimary.withOpacity(.85))),
                        SizedBox(height: 4),
                        Text(_fmt(target.difference(now)),
                            style: TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w800,
                                color: context.cs.onPrimary,
                                fontFeatures: [FontFeature.tabularFigures()])),
                        SizedBox(height: 8),
                        Text(
                            '${tr('Sehri')} (${tr('prayerName.Fajr')}) ${d.times['Fajr']}   |   ${tr('Iftar')} (${tr('prayerName.Maghrib')}) ${d.times['Maghrib']}',
                            style: TextStyle(
                                color: context.cs.onPrimary.withOpacity(.9))),
                      ]),
                    );
                  },
                ),
              ),
              SizedBox(height: 18),
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: Db.isGuest
                    ? const Stream<
                        DocumentSnapshot<Map<String, dynamic>>>.empty()
                    : Db.col('ramadan').doc(_docId).snapshots(),
                builder: (context, s) {
                  final raw = s.data?.data()?['days'];
                  final done = <int>{
                    if (raw is List)
                      for (final x in raw)
                        if (x is num) x.toInt()
                  };
                  return FadeSlide(
                    index: 1,
                    child: SCard(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                '${tr('Fasting tracker')}  |  ${done.length}/30',
                                style: TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 16)),
                            SizedBox(height: 4),
                            Text(tr('Tap the days you fasted'),
                                style: TextStyle(
                                    color: context.muted, fontSize: 12)),
                            SizedBox(height: 12),
                            GridView.count(
                              crossAxisCount: 6,
                              shrinkWrap: true,
                              physics: NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 8,
                              crossAxisSpacing: 8,
                              children: [
                                for (int i = 1; i <= 30; i++)
                                  Press(
                                    onTap: () => _toggle(i, done.contains(i)),
                                    child: AnimatedContainer(
                                      duration: Duration(milliseconds: 250),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: done.contains(i)
                                            ? context.cs.primary
                                            : Colors.transparent,
                                        border: Border.all(
                                            color: context.cs.primary
                                                .withOpacity(.6)),
                                      ),
                                      child: Text('$i',
                                          style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: done.contains(i)
                                                  ? context.cs.onPrimary
                                                  : null)),
                                    ),
                                  ),
                              ],
                            ),
                          ]),
                    ),
                  );
                },
              ),
              SizedBox(height: 18),
              FadeSlide(
                index: 2,
                child: _dua(context, 'Sehri intention (niyyat)',
                    'وَبِصَوْمِ غَدٍ نَّوَيْتُ مِنْ شَهْرِ رَمَضَانَ'),
              ),
              FadeSlide(
                index: 3,
                child: _dua(context, 'Iftar dua',
                    'ٱللَّهُمَّ لَكَ صُمْتُ وَعَلَىٰ رِزْقِكَ أَفْطَرْتُ'),
              ),
            ]);
          },
        ),
      ),
    );
  }
}
