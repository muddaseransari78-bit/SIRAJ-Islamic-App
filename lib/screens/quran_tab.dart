import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/actions.dart';
import '../core/db.dart';
import '../core/i18n.dart';
import '../core/quran.dart';
import '../core/ui.dart';
import '../widgets/floating_nav.dart';
import 'range_reader.dart';
import 'search_screen.dart';
import 'surah_reader.dart';

const _juzPages = [
  1,
  22,
  42,
  62,
  82,
  102,
  121,
  142,
  162,
  182,
  201,
  222,
  242,
  262,
  282,
  302,
  322,
  342,
  362,
  382,
  402,
  422,
  442,
  462,
  482,
  502,
  522,
  542,
  562,
  582
];

class QuranTab extends StatefulWidget {
  const QuranTab({super.key});
  @override
  State<QuranTab> createState() => _QuranTabState();
}

class _QuranTabState extends State<QuranTab>
    with SingleTickerProviderStateMixin {
  late final TabController _tc = TabController(
      length: 7, vsync: this, initialIndex: NavBus.quranTab.value.clamp(0, 6));
  String _q = '';

  @override
  void initState() {
    super.initState();
    NavBus.quranTab.addListener(_sync);
    _tc.addListener(() {
      if (!_tc.indexIsChanging && mounted) setState(() {});
    });
  }

  void _sync() {
    final i = NavBus.quranTab.value.clamp(0, 6);
    if (mounted && _tc.index != i) _tc.animateTo(i);
  }

  @override
  void dispose() {
    NavBus.quranTab.removeListener(_sync);
    _tc.dispose();
    super.dispose();
  }

  void _push(Widget w) => openScreen(context, w);

  List<String> get _names => [
        tr('Surah'),
        tr('Juz'),
        tr('Page'),
        tr('Hizb'),
        tr('Ruku'),
        tr('Mushaf'),
        tr('Audio')
      ];

  Widget _row(int k, String num, String title, String sub, VoidCallback onTap,
      {double? progress, bool focus = false, bool anyFocus = false}) {
    return StageFocus(
      focused: focus,
      anyFocus: anyFocus,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: FadeSlide(
          index: k < 8 ? k : 0,
          child: SquashStretch(
            amount: .05,
            onTap: onTap,
            child: Glass(
              radius: 20,
              blur: 0,
              tint: focus ? context.cs.primary : null,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: focus
                        ? context.cs.primary
                        : context.cs.primary.withOpacity(.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(num,
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color:
                              focus ? context.cs.onPrimary : context.bright)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: const TextStyle(
                                fontSize: 16.5, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(sub,
                            style: TextStyle(
                                color: context.muted, fontSize: 12.5)),
                        if (progress != null && progress > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                  value: progress.clamp(0.0, 1.0),
                                  minHeight: 5,
                                  backgroundColor:
                                      context.cs.outline.withOpacity(.4)),
                            ),
                          ),
                      ]),
                ),
                Icon(
                    focus
                        ? Icons.play_circle_fill_rounded
                        : Icons.chevron_right_rounded,
                    color: focus ? context.bright : context.muted),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _grid(String type, String title, int total) {
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(18, 8, 18, FloatingNav.reserve(context)),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 5,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: fitRatio(context, 1.0)),
      itemCount: total,
      itemBuilder: (_, i) => SquashStretch(
        onTap: () => _push(
            RangeReader(type: type, title: title, total: total, start: i + 1)),
        child: Glass(
          radius: 14,
          blur: 0,
          padding: EdgeInsets.zero,
          child: Center(
              child: Text('${i + 1}',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: context.bright))),
        ),
      ),
    );
  }

  Widget _lastRead() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: Db.userStream(),
      builder: (context, s) {
        final lr = s.data?.data()?['lastRead'];
        final has = lr is Map && lr['surah'] is int;
        final sn = has ? lr['surah'] as int : 1;
        final an = has && lr['ayah'] is int ? lr['ayah'] as int : 1;
        return TiltCard(
          child: SquashStretch(
            amount: .04,
            onTap: () => _push(SurahReader(surah: sn, ayah: an)),
            child: Container(
              constraints: const BoxConstraints(minHeight: 118),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [context.th.accentBright, context.th.accent]),
                boxShadow: [
                  BoxShadow(
                      color: context.th.accent.withOpacity(.4),
                      blurRadius: 22,
                      offset: const Offset(0, 10))
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Stack(children: [
                  PositionedDirectional(
                    end: -6,
                    bottom: -10,
                    child: Icon(Icons.mosque_outlined,
                        size: 128, color: context.th.onAccent.withOpacity(.16)),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(has ? tr('Last Read') : tr('Start reading'),
                              style: TextStyle(
                                  color: context.th.onAccent.withOpacity(.8),
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text(Quran.name(sn),
                              style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: context.th.onAccent)),
                          Text('${tr('Ayah')} $an',
                              style: TextStyle(
                                  color: context.th.onAccent.withOpacity(.85))),
                        ]),
                  ),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase().replaceAll('-', '');
    final items = <int>[
      for (int i = 1; i <= 114; i++)
        if (q.isEmpty ||
            (Quran.name(i).toLowerCase().replaceAll('-', '').contains(q) ||
                Quran.enName(i)
                    .toLowerCase()
                    .replaceAll('-', '')
                    .contains(q)) ||
            '$i' == q)
          i,
    ];
    final bottom = FloatingNav.reserve(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 8, 0),
        child: Row(children: [
          Expanded(
              child: Text(tr('Holy Quran'),
                  style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 28,
                      color: context.bright))),
          IconButton(
              tooltip: tr('Search'),
              icon: const Icon(Icons.manage_search_rounded),
              onPressed: () => _push(const SearchScreen())),
        ]),
      ),
      Padding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 8), child: _lastRead()),
      TabBar(
        controller: _tc,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        indicatorSize: TabBarIndicatorSize.label,
        labelColor: context.bright,
        unselectedLabelColor: context.muted,
        indicatorColor: context.cs.primary,
        dividerColor: Colors.transparent,
        labelStyle: const TextStyle(fontWeight: FontWeight.w800),
        tabs: [for (final n in _names) Tab(text: n)],
      ),
      Expanded(
        child: TabBarView(controller: _tc, children: [
          // Surah
          Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
              child: TextField(
                onChanged: (v) => setState(() => _q = v),
                decoration: InputDecoration(
                    hintText: tr('Search surah name or number'),
                    prefixIcon: const Icon(Icons.search_rounded)),
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off_rounded,
                      text: tr('No surah found'))
                  : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: Db.userStream(),
                      builder: (context, us) {
                        final lr = us.data?.data()?['lastRead'];
                        final cur = lr is Map && lr['surah'] is int
                            ? lr['surah'] as int
                            : 0;
                        return StreamBuilder<
                            QuerySnapshot<Map<String, dynamic>>>(
                          stream: Db.isGuest
                              ? const Stream<
                                  QuerySnapshot<Map<String, dynamic>>>.empty()
                              : Db.col('readProgress').snapshots(),
                          builder: (context, ps) {
                            final pm = <int, int>{
                              for (final d in ps.data?.docs ??
                                  <QueryDocumentSnapshot<
                                      Map<String, dynamic>>>[])
                                int.tryParse(d.id) ?? 0:
                                    ((d.data()['ayah'] as num?) ?? 0).toInt()
                            };
                            return ListView.builder(
                              padding: EdgeInsets.fromLTRB(18, 4, 18, bottom),
                              itemCount: items.length,
                              itemBuilder: (_, k) {
                                final n = items[k];
                                return _row(
                                    k,
                                    '$n',
                                    Quran.name(n),
                                    '${Quran.count(n)} ${tr('Ayahs')}',
                                    () => _push(SurahReader(surah: n)),
                                    progress: (pm[n] ?? 0) / Quran.count(n),
                                    focus: n == cur,
                                    anyFocus: cur != 0 && q.isEmpty);
                              },
                            );
                          },
                        );
                      },
                    ),
            ),
          ]),
          // Juz
          ListView.builder(
            padding: EdgeInsets.fromLTRB(18, 8, 18, bottom),
            itemCount: 30,
            itemBuilder: (_, k) {
              final s = Quran.juzStarts[k];
              return _row(
                  k,
                  '${k + 1}',
                  '${tr('Juz')} ${k + 1}',
                  '${tr('Starts')}: ${Quran.name(s[0])} ${s[0]}:${s[1]}',
                  () => _push(SurahReader(surah: s[0], ayah: s[1])));
            },
          ),
          _grid('page', tr('Page'), 604),
          _grid('hizbQuarter', tr('Hizb'), 240),
          _grid('ruku', tr('Ruku'), 556),
          // Mushaf
          ListView(
            padding: EdgeInsets.fromLTRB(18, 8, 18, bottom),
            children: [
              GradientButton(
                label: tr('Open Mushaf'),
                icon: Icons.auto_stories_rounded,
                onTap: () => _push(RangeReader(
                    type: 'page', title: tr('Mushaf'), total: 604, start: 1)),
              ),
              const SizedBox(height: 14),
              Text(
                  tr('Continuous Arabic text with Ayah-end marks. Start from any Juz:'),
                  style: TextStyle(color: context.muted)),
              const SizedBox(height: 12),
              for (int k = 0; k < 30; k++)
                _row(
                    k,
                    '${k + 1}',
                    '${tr('Juz')} ${k + 1}',
                    '${tr('Page')} ${_juzPages[k]}',
                    () => _push(RangeReader(
                        type: 'page',
                        title: tr('Mushaf'),
                        total: 604,
                        start: _juzPages[k]))),
            ],
          ),
          // Audio
          ListView.builder(
            padding: EdgeInsets.fromLTRB(18, 8, 18, bottom),
            itemCount: 114,
            itemBuilder: (_, k) => _row(
                k,
                '${k + 1}',
                Quran.name(k + 1),
                tr('Tap to listen'),
                () => _push(SurahReader(surah: k + 1, autoPlay: true))),
          ),
        ]),
      ),
    ]);
  }
}
