import 'ai_chat_screen.dart';
import 'quiz_screen.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/actions.dart';
import '../core/db.dart';
import '../core/duas.dart';
import '../core/i18n.dart';
import '../core/prayer_service.dart';
import '../core/quran.dart';
import '../core/ui.dart';
import '../widgets/app_drawer.dart';
import '../widgets/floating_nav.dart';
import 'asma_screen.dart';
import 'calendar_screen.dart';
import 'duas_screen.dart';
import 'feedback_screen.dart';
import 'notifications_screen.dart';
import 'ramadan_screen.dart';
import 'surah_reader.dart';
import 'zakat_screen.dart';

const _order = ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

String _h12(String hhmm) {
  final p = hhmm.split(':');
  var h = int.tryParse(p[0]) ?? 0;
  final m = p.length > 1 ? p[1] : '00';
  final pm = h >= 12;
  h = h % 12;
  if (h == 0) h = 12;
  return '$h:$m ${pm ? 'PM' : 'AM'}';
}

class HomeTab extends StatelessWidget {
  final void Function(int) goTab;
  final ScrollController? controller;
  const HomeTab({super.key, required this.goTab, this.controller});

  String _greet() {
    final h = DateTime.now().hour;
    if (h < 12) return tr('Good morning');
    if (h < 17) return tr('Good afternoon');
    return tr('Good evening');
  }

  void _open(BuildContext c, Widget w) => openScreen(c, w);

  @override
  Widget build(BuildContext context) {
    final u = FirebaseAuth.instance.currentUser;
    final name = (u?.displayName ?? '').trim();
    final t = context.th;

    final quick = <_Q>[
      _Q(tr('Quran'), Icons.menu_book_outlined, () => NavBus.openQuran(0)),
      _Q(tr('Mushaf'), Icons.auto_stories_outlined, () => NavBus.openQuran(5)),
      _Q(tr('Audio'), Icons.headphones_outlined, () => NavBus.openQuran(6)),
      _Q(tr('Prayer'), Icons.schedule_rounded, () => goTab(3)),
      _Q(tr('Qibla'), Icons.explore_outlined, () => goTab(4)),
      _Q(tr('Tasbeeh'), Icons.favorite_border_rounded,
          () => _open(context, const TasbeehPage())),
      _Q(tr('Calendar'), Icons.calendar_month_outlined,
          () => _open(context, const CalendarScreen())),
      _Q(tr('Duas'), Icons.volunteer_activism_outlined,
          () => _open(context, const DuasScreen())),
      _Q(tr('SIRAJ AI'), Icons.n_sparkles,
          () => openLocked(context, const AiChatScreen())),
      _Q(tr('Quiz'), Icons.n_trophy,
          () => openLocked(context, const QuizScreen())),
    ];

    final explore = <_E>[
      _E(
          Icons.nightlight_outlined,
          tr('Ramadan'),
          tr('Sehri and Iftar times, fasting tracker and Ramadan plans.'),
          () => openRamadan(context, const RamadanScreen())),
      _E(
          Icons.calendar_month_outlined,
          tr('Calendar'),
          tr('Hijri and Gregorian dates with important Islamic days.'),
          () => _open(context, const CalendarScreen())),
      _E(
          Icons.auto_stories_outlined,
          tr('Mushaf-style text'),
          tr('Continuous Arabic text with Ayah-end marks, in every Surah, Juz and Page.'),
          () => NavBus.openQuran(5)),
      _E(
          Icons.headphones_outlined,
          tr('Quran audio'),
          tr('Listen Ayah by Ayah in every Surah, Juz and Page, with reciters, speed and repeat.'),
          () => NavBus.openQuran(6)),
      _E(
          Icons.auto_awesome_outlined,
          tr('Allah Names'),
          tr('The 99 beautiful names with their meanings.'),
          () => _open(context, const AsmaScreen())),
      _E(
          Icons.calculate_outlined,
          tr('Zakat'),
          tr('Work out your Zakat in a few taps.'),
          () => _open(context, const ZakatScreen())),
      _E(
          Icons.chat_bubble_outline_rounded,
          tr('Feedback'),
          tr('Tell us what works and what to improve (login required).'),
          () => openLocked(context, const FeedbackScreen())),
    ];

    return ListView(
      controller: controller,
      padding:
          EdgeInsets.fromLTRB(18, 16, 18, FloatingNav.reserve(context) + 90),
      children: [
        // greeting
        FadeSlide(
          child: Row(children: [
            Aura(
                color: t.accent,
                blur: 26,
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: const AppLogo(size: 54, small: false))),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '${tr('Assalamu Alaikum')}${name.isEmpty ? '' : ', $name'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontFamily: 'serif',
                            fontSize: 22,
                            color: t.accentBright)),
                    FutureBuilder<PrayerData>(
                      future: PrayerService.load(),
                      builder: (_, s) => Text(
                          s.hasData
                              ? '${_greet()}  |  ${s.data!.hijri}'
                              : _greet(),
                          style: TextStyle(color: context.muted, fontSize: 13)),
                    ),
                  ]),
            ),
            const _Bell(),
          ]),
        ),
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: Db.fs.collection('settings').doc('app').snapshots(),
          builder: (context, s) {
            final n = '${s.data?.data()?['siteNotice'] ?? ''}'.trim();
            if (n.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Glass(
                radius: 18,
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Icon(Icons.info_outline_rounded, color: context.bright),
                  const SizedBox(width: 10),
                  Expanded(child: Text(n)),
                ]),
              ),
            );
          },
        ),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Db.fs
              .collection('announcements')
              .orderBy('createdAt', descending: true)
              .limit(1)
              .snapshots(),
          builder: (context, s) {
            final docs = s.data?.docs ?? [];
            if (docs.isEmpty || docs.first.data()['active'] != true)
              return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Glass(
                radius: 18,
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  Icon(Icons.campaign_outlined, color: context.bright),
                  const SizedBox(width: 10),
                  Expanded(child: Text('${docs.first.data()['text'] ?? ''}')),
                ]),
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        Reveal(child: _TodayCard(goPrayer: () => goTab(3))),
        const SizedBox(height: 16),
        Reveal(
            from: RevealFrom.left,
            child: _ContinueCard(
                open: (s, a) =>
                    _open(context, SurahReader(surah: s, ayah: a)))),
        const SizedBox(height: 16),
        Reveal(
          from: RevealFrom.right,
          child: Glass(
            onTap: () => _open(context, const DuasScreen()),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Icon(Icons.volunteer_activism_outlined,
                        size: 18, color: context.bright),
                    const SizedBox(width: 8),
                    Text(tr('Dua of the day').toUpperCase(),
                        style: TextStyle(
                            fontSize: 12,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w800,
                            color: context.bright)),
                  ]),
                  const SizedBox(height: 12),
                  Text(Duas.today().ar,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 24, height: 2)),
                  const SizedBox(height: 8),
                  Text(tr(Duas.today().en),
                      style: TextStyle(
                          color: context.muted, fontSize: 13, height: 1.5)),
                ]),
          ),
        ),
        const SizedBox(height: 26),
        const Reveal(child: _Stats()),
        const SizedBox(height: 28),
        Reveal(child: SectionTitle(tr('Quick Access'))),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: fitRatio(context, 1.1),
          children: [
            for (int i = 0; i < quick.length; i++)
              Reveal(
                from: i.isEven ? RevealFrom.left : RevealFrom.right,
                delay: Duration(milliseconds: 40 * (i % 2)),
                child: SquashStretch(
                  onTap: quick[i].go,
                  child: Glass(
                    radius: 22,
                    padding: const EdgeInsets.all(12),
                    child: Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        IconTile(quick[i].icon, size: 52),
                        const SizedBox(height: 10),
                        Text(quick[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 30),
        Reveal(
            child: SectionTitle(tr('Everything you need, beautifully together'),
                sub: tr('Keep scrolling and see what SIRAJ can do for you.'))),
        const SizedBox(height: 16),
        Reveal(
            from: RevealFrom.zoom,
            child: _QuranSpot(
                open: () => _open(context,
                    const SurahReader(surah: 1, ayah: 2, autoPlay: true)),
                openQuran: () => NavBus.openQuran(0))),
        const SizedBox(height: 16),
        Reveal(from: RevealFrom.zoom, child: _PrayerSpot(open: () => goTab(3))),
        const SizedBox(height: 30),
        Reveal(child: SectionTitle(tr('Three simple steps'))),
        const SizedBox(height: 14),
        for (int i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Reveal(
              from: i.isEven ? RevealFrom.left : RevealFrom.right,
              child: _Step(
                n: i + 1,
                icon: [
                  Icons.touch_app_outlined,
                  Icons.headphones_outlined,
                  Icons.trending_up_rounded
                ][i],
                title: [
                  tr('Choose what you need'),
                  tr('Read and listen'),
                  tr('Grow every day')
                ][i],
                body: [
                  tr('Quran, duas, prayer times: one tap from the home page.'),
                  tr('Use audio, bookmarks and notes to learn at your own pace.'),
                  tr('Set goals and track your progress with a free account.'),
                ][i],
              ),
            ),
          ),
        const SizedBox(height: 18),
        Reveal(
            child: SectionTitle(tr('More to explore'),
                sub: tr(
                    'Every part of SIRAJ in one place. Tap a card to open it.'))),
        const SizedBox(height: 14),
        for (int i = 0; i < explore.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Reveal(
              from: i.isEven ? RevealFrom.right : RevealFrom.left,
              child: SquashStretch(
                amount: .05,
                onTap: explore[i].go,
                child: Glass(
                  radius: 22,
                  child: Row(children: [
                    IconTile(explore[i].icon, size: 52),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(explore[i].title,
                                style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text(explore[i].body,
                                style: TextStyle(
                                    color: context.muted,
                                    fontSize: 12.5,
                                    height: 1.4)),
                          ]),
                    ),
                    Icon(Icons.chevron_right_rounded, color: context.muted),
                  ]),
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(tr('footer.madeFor'),
              textAlign: TextAlign.center,
              style: TextStyle(color: context.muted, fontSize: 11)),
        ),
      ],
    );
  }
}

class _Q {
  final String label;
  final IconData icon;
  final VoidCallback go;
  _Q(this.label, this.icon, this.go);
}

class _E {
  final IconData icon;
  final String title, body;
  final VoidCallback go;
  _E(this.icon, this.title, this.body, this.go);
}

// ---------------------------------------------------------------- today / next prayer
class _TodayCard extends StatefulWidget {
  final VoidCallback goPrayer;
  const _TodayCard({required this.goPrayer});
  @override
  State<_TodayCard> createState() => _TodayCardState();
}

class _TodayCardState extends State<_TodayCard> {
  late final Future<PrayerData> _f = PrayerService.load();
  Timer? _tick;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  DateTime _at(String hhmm, int addDays) {
    final p = hhmm.split(':');
    return DateTime(_now.year, _now.month, _now.day + addDays, int.parse(p[0]),
        int.parse(p[1]));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PrayerData>(
      future: _f,
      builder: (context, s) {
        final d = s.data;
        String next = '';
        Duration left = Duration.zero;
        if (d != null) {
          for (final k in ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']) {
            final at = _at(d.times[k]!, 0);
            if (at.isAfter(_now)) {
              next = k;
              left = at.difference(_now);
              break;
            }
          }
          if (next.isEmpty) {
            next = 'Fajr';
            left = _at(d.times['Fajr']!, 1).difference(_now);
          }
        }
        String two(int n) => n.toString().padLeft(2, '0');
        return Glass(
          onTap: widget.goPrayer,
          child: Column(children: [
            Row(children: [
              Text(tr('Today').toUpperCase(),
                  style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w800,
                      color: context.muted)),
              const Spacer(),
              if (d != null)
                Flexible(
                    child: Text(d.hijri,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: context.bright))),
            ]),
            const SizedBox(height: 14),
            if (d == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: s.hasError
                    ? Text(tr('Prayer times are not available right now.'),
                        style: TextStyle(color: context.muted))
                    : const SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(strokeWidth: 2.5)),
              )
            else ...[
              Text(tr('Next prayer'),
                  style: TextStyle(color: context.muted, fontSize: 13)),
              const SizedBox(height: 2),
              Text(tr('prayerName.$next'),
                  style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 30,
                      color: context.bright)),
              const SizedBox(height: 2),
              Text(
                  '${two(left.inHours)}:${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}',
                  style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.5,
                      fontFeatures: [FontFeature.tabularFigures()])),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                runSpacing: 12,
                children: [
                  for (final k in _order)
                    SizedBox(
                      width:
                          (MediaQuery.of(context).size.width - 36 - 36 - 8) / 3,
                      child: Column(children: [
                        Text(tr('prayerName.$k'),
                            style: TextStyle(
                                fontSize: 12,
                                color: k == next
                                    ? context.bright
                                    : context.muted)),
                        const SizedBox(height: 3),
                        Text(_h12(d.times[k]!),
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: k == next ? context.bright : null)),
                      ]),
                    ),
                ],
              ),
            ],
          ]),
        );
      },
    );
  }
}

// ---------------------------------------------------------------- continue reading
class _ContinueCard extends StatelessWidget {
  final void Function(int, int) open;
  const _ContinueCard({required this.open});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: Db.userStream(),
      builder: (context, s) {
        final lr = s.data?.data()?['lastRead'];
        final has = lr is Map && lr['surah'] is int;
        final sn = has ? lr['surah'] as int : 1;
        final an = has && lr['ayah'] is int ? lr['ayah'] as int : 1;
        return TiltCard(
          child: Glass(
            onTap: () => open(sn, an),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('Continue reading').toUpperCase(),
                          style: TextStyle(
                              fontSize: 12,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w800,
                              color: context.muted)),
                      const SizedBox(height: 8),
                      Text(
                          has
                              ? '${Quran.name(sn)}  |  ${tr('Ayah')} $an'
                              : tr('Start reading the Quran'),
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 14),
                      Pill(has ? tr('Resume') : tr('Open Quran'),
                          icon: Icons.arrow_forward_rounded),
                    ]),
              ),
              Icon(Icons.menu_book_rounded,
                  size: 44, color: context.bright.withOpacity(.8)),
            ]),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------- stats
class _Stats extends StatelessWidget {
  const _Stats();

  @override
  Widget build(BuildContext context) {
    final items = <List<Object>>[
      [Icons.menu_book_outlined, 114, tr('Surahs')],
      [Icons.format_list_numbered_rounded, 6236, tr('Ayahs')],
      [Icons.translate_rounded, 3, tr('Languages')],
      [Icons.palette_outlined, 9, tr('Themes')],
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: fitRatio(context, 1.1),
      children: [
        for (final it in items)
          Glass(
            radius: 22,
            padding: const EdgeInsets.all(12),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconTile(it[0] as IconData, size: 40),
              const SizedBox(height: 8),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: (it[1] as int).toDouble()),
                duration: const Duration(milliseconds: 1400),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) {
                  final n = v.round().toString();
                  final f = n.length > 3
                      ? '${n.substring(0, n.length - 3)},${n.substring(n.length - 3)}'
                      : n;
                  return Text(f,
                      style:
                          const TextStyle(fontFamily: 'serif', fontSize: 28));
                },
              ),
              Text(it[2] as String,
                  style: TextStyle(color: context.muted, fontSize: 12)),
            ]),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------- spotlight cards
class _QuranSpot extends StatefulWidget {
  final VoidCallback open, openQuran;
  const _QuranSpot({required this.open, required this.openQuran});
  @override
  State<_QuranSpot> createState() => _QuranSpotState();
}

class _QuranSpotState extends State<_QuranSpot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ar = Quran.ayahs(1).length > 1 ? Quran.ayahs(1)[1] : '';
    return Column(children: [
      Glass(
        padding: const EdgeInsets.all(22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Pill(tr('Quran'), icon: Icons.menu_book_outlined),
          const SizedBox(height: 14),
          Text(tr('Read and listen, Ayah by Ayah'),
              style: const TextStyle(
                  fontFamily: 'serif', fontSize: 28, height: 1.15)),
          const SizedBox(height: 10),
          Text(
              tr('Clear Arabic text in Mushaf style, with a choice of reciters, speed control and repeat. Pick up exactly where you stopped.'),
              style: TextStyle(color: context.muted, height: 1.5)),
          const SizedBox(height: 16),
          GradientButton(
              label: tr('Open Quran'), compact: true, onTap: widget.openQuran),
        ]),
      ),
      const SizedBox(height: 14),
      Glass(
        onTap: widget.open,
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Row(children: [
            Text(Quran.name(1),
                style: TextStyle(
                    color: context.bright, fontWeight: FontWeight.w700)),
            const Spacer(),
            Text('1 : 2',
                style: TextStyle(color: context.muted, letterSpacing: 2)),
          ]),
          const SizedBox(height: 14),
          Text(ar,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28, height: 1.9)),
          const SizedBox(height: 14),
          Row(children: [
            Aura(
              color: context.cs.primary,
              blur: 18,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                    shape: BoxShape.circle, color: context.cs.primary),
                child: Icon(Icons.play_arrow_rounded,
                    color: context.cs.onPrimary, size: 28),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: SizedBox(
                height: 34,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, __) => Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      for (int i = 0; i < 24; i++)
                        Expanded(
                          child: Center(
                            child: Container(
                              width: 4,
                              height: 6 +
                                  24 *
                                      (.5 +
                                              .5 *
                                                  math.sin(_c.value *
                                                          2 *
                                                          math.pi *
                                                          (liteMode.value
                                                              ? 0
                                                              : 1) +
                                                      i * .7))
                                          .abs(),
                              decoration: BoxDecoration(
                                  color: context.cs.primary
                                      .withOpacity(.55 + .4 * (i / 24)),
                                  borderRadius: BorderRadius.circular(3)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ]),
        ]),
      ),
    ]);
  }
}

class _PrayerSpot extends StatefulWidget {
  final VoidCallback open;
  const _PrayerSpot({required this.open});
  @override
  State<_PrayerSpot> createState() => _PrayerSpotState();
}

class _PrayerSpotState extends State<_PrayerSpot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Glass(
        padding: const EdgeInsets.all(22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Pill(tr('Prayer'), icon: Icons.explore_outlined),
          const SizedBox(height: 14),
          Text(tr('Prayer times and Qibla, wherever you are'),
              style: const TextStyle(
                  fontFamily: 'serif', fontSize: 28, height: 1.15)),
          const SizedBox(height: 10),
          Text(
              tr('Times for your location, a live compass for the Qibla, and a Tasbeeh counter in your pocket.'),
              style: TextStyle(color: context.muted, height: 1.5)),
          const SizedBox(height: 16),
          GradientButton(
              label: tr('Open prayer times'),
              compact: true,
              onTap: widget.open),
        ]),
      ),
      const SizedBox(height: 14),
      Glass(
        padding: const EdgeInsets.symmetric(vertical: 22),
        child: Center(
          child: SizedBox(
            width: 170,
            height: 170,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) {
                final sway = liteMode.value
                    ? 0.0
                    : math.sin(_c.value * 2 * math.pi) * .45 - .35;
                return CustomPaint(
                    painter: _MiniCompass(context.cs.primary, context.bright,
                        context.muted, sway));
              },
            ),
          ),
        ),
      ),
    ]);
  }
}

class _MiniCompass extends CustomPainter {
  final Color a, b, m;
  final double ang;
  _MiniCompass(this.a, this.b, this.m, this.ang);

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2 - 6;
    canvas.drawCircle(c, r, Paint()..color = a.withOpacity(.12));
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = a.withOpacity(.6));
    for (int i = 0; i < 60; i++) {
      final th = i * math.pi / 30;
      final len = i % 5 == 0 ? 9.0 : 4.0;
      canvas.drawLine(
          c + Offset(math.cos(th), math.sin(th)) * (r - len),
          c + Offset(math.cos(th), math.sin(th)) * r,
          Paint()
            ..color = m.withOpacity(.6)
            ..strokeWidth = 1);
    }
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(ang);
    final n = Path()
      ..moveTo(0, -r + 18)
      ..lineTo(9, 0)
      ..lineTo(-9, 0)
      ..close();
    final so = Path()
      ..moveTo(0, r - 18)
      ..lineTo(9, 0)
      ..lineTo(-9, 0)
      ..close();
    canvas.drawPath(n, Paint()..color = b);
    canvas.drawPath(so, Paint()..color = m.withOpacity(.6));
    canvas.drawCircle(Offset.zero, 6, Paint()..color = Colors.black);
    canvas.drawCircle(Offset.zero, 3, Paint()..color = b);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MiniCompass o) => o.ang != ang;
}

class _Step extends StatelessWidget {
  final int n;
  final IconData icon;
  final String title, body;
  const _Step(
      {required this.n,
      required this.icon,
      required this.title,
      required this.body});

  @override
  Widget build(BuildContext context) {
    return Glass(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(children: [
        Stack(clipBehavior: Clip.none, children: [
          IconTile(icon, size: 60),
          Positioned(
            top: -6,
            right: -8,
            child: PopIn(
              delay: const Duration(milliseconds: 300),
              child: Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    shape: BoxShape.circle, color: context.bright),
                child: Text('$n',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: context.th.onAccent)),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontFamily: 'serif', fontSize: 20)),
        const SizedBox(height: 6),
        Text(body,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.muted, height: 1.45)),
      ]),
    );
  }
}

class _Bell extends StatelessWidget {
  const _Bell();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Db.fs
          .collection('announcements')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .snapshots(),
      builder: (context, a) =>
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: Db.userStream(),
        builder: (context, u) {
          final latest = a.data?.docs.isNotEmpty == true
              ? a.data!.docs.first.data()
              : null;
          final created = latest?['createdAt'];
          final seen = u.data?.data()?['seenAt'];
          final unread = latest != null &&
              latest['active'] == true &&
              created is Timestamp &&
              (seen is! Timestamp || created.compareTo(seen) > 0);
          return IconButton(
            tooltip: tr('Notifications'),
            onPressed: () => openScreen(context, const NotificationsScreen()),
            icon: Stack(clipBehavior: Clip.none, children: [
              const Icon(Icons.notifications_none_rounded, size: 28),
              if (unread)
                Positioned(
                  right: -1,
                  top: -1,
                  child: PopIn(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                          border: Border.all(color: context.bg, width: 1.5)),
                    ),
                  ),
                ),
            ]),
          );
        },
      ),
    );
  }
}
