import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/actions.dart';
import '../core/asma.dart';
import '../core/duas.dart';
import '../core/i18n.dart';
import '../core/prefs.dart';
import '../core/quran.dart';
import '../core/ui.dart';
import '../widgets/app_drawer.dart';
import 'asma_screen.dart';
import 'calendar_screen.dart';
import 'duas_screen.dart';
import 'ramadan_screen.dart';
import 'surah_reader.dart';
import 'zakat_screen.dart';

class _Feature {
  final String label;
  final IconData icon;
  final List<String> words;
  final void Function(BuildContext) go;
  const _Feature(this.label, this.icon, this.words, this.go);
}

/// One search for everything: pages, Surahs, Duas, the 99 Names and the text of the Quran.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _c = TextEditingController();
  String _q = '';
  List<String> _recent = Prefs.getList('recent_search');

  late final List<_Feature> _features = [
    _Feature('Quran', Icons.menu_book_outlined, ['quran', 'surah', 'read'],
        (c) => _tab(c, () => NavBus.openQuran(0))),
    _Feature('Juz', Icons.layers_outlined, ['juz', 'para', 'sipara'],
        (c) => _tab(c, () => NavBus.openQuran(1))),
    _Feature('Page', Icons.description_outlined, ['page', 'mushaf'],
        (c) => _tab(c, () => NavBus.openQuran(2))),
    _Feature('Hizb', Icons.grid_view_rounded, ['hizb'],
        (c) => _tab(c, () => NavBus.openQuran(3))),
    _Feature('Ruku', Icons.format_list_numbered_rounded, ['ruku'],
        (c) => _tab(c, () => NavBus.openQuran(4))),
    _Feature('Mushaf', Icons.auto_stories_outlined, ['mushaf', 'text'],
        (c) => _tab(c, () => NavBus.openQuran(5))),
    _Feature(
        'Audio',
        Icons.headphones_outlined,
        ['audio', 'listen', 'recitation', 'reciter'],
        (c) => _tab(c, () => NavBus.openQuran(6))),
    _Feature(
        'Prayer',
        Icons.schedule_rounded,
        [
          'prayer',
          'salah',
          'namaz',
          'times',
          'fajr',
          'dhuhr',
          'asr',
          'maghrib',
          'isha'
        ],
        (c) => _tab(c, () => NavBus.goTab?.call(3))),
    _Feature('Qibla', Icons.explore_outlined, ['qibla', 'compass', 'kaaba'],
        (c) => _tab(c, () => NavBus.goTab?.call(4))),
    _Feature(
        'Tasbeeh',
        Icons.radio_button_checked_rounded,
        ['tasbeeh', 'dhikr', 'counter'],
        (c) => openScreen(c, const TasbeehPage())),
    _Feature(
        'Ramadan',
        Icons.nightlight_outlined,
        ['ramadan', 'sehri', 'iftar', 'fasting', 'roza'],
        (c) => openRamadan(c, const RamadanScreen())),
    _Feature(
        'Calendar',
        Icons.calendar_month_outlined,
        ['calendar', 'hijri', 'date'],
        (c) => openScreen(c, const CalendarScreen())),
    _Feature(
        'Duas',
        Icons.volunteer_activism_outlined,
        ['dua', 'duas', 'supplication'],
        (c) => openScreen(c, const DuasScreen())),
    _Feature(
        'Allah Names',
        Icons.auto_awesome_outlined,
        ['names', 'asma', 'allah', '99'],
        (c) => openScreen(c, const AsmaScreen())),
    _Feature('Zakat', Icons.calculate_outlined, ['zakat', 'charity'],
        (c) => openScreen(c, const ZakatScreen())),
    _Feature(
        'Profile',
        Icons.person_outline_rounded,
        ['profile', 'account', 'login', 'theme', 'language'],
        (c) => _tab(c, () => NavBus.goTab?.call(5))),
  ];

  void _tab(BuildContext c, VoidCallback go) {
    Navigator.of(c).pop();
    go();
  }

  void _remember(String q) {
    final s = q.trim();
    if (s.length < 2) return;
    _recent = [s, ..._recent.where((e) => e != s)].take(8).toList();
    Prefs.setList('recent_search', _recent);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final raw = _q.trim();
    final q = raw.toLowerCase().replaceAll('-', '');
    final feats = q.isEmpty
        ? <_Feature>[]
        : _features
            .where((f) =>
                tr(f.label).toLowerCase().contains(q) ||
                f.label.toLowerCase().contains(q) ||
                f.words.any((w) => w.contains(q)))
            .toList();
    final surahs = q.isEmpty
        ? <int>[]
        : [
            for (int i = 1; i <= 114; i++)
              if ((Quran.name(i)
                          .toLowerCase()
                          .replaceAll('-', '')
                          .contains(q) ||
                      Quran.enName(i)
                          .toLowerCase()
                          .replaceAll('-', '')
                          .contains(q)) ||
                  '$i' == q)
                i
          ];
    final duas = q.length < 2
        ? <Dua>[]
        : Duas.all
            .where((d) =>
                d.title.toLowerCase().contains(q) ||
                d.en.toLowerCase().contains(q) ||
                d.cat.toLowerCase().contains(q))
            .toList();
    final names = q.length < 2
        ? <List<String>>[]
        : asmaUlHusna
            .where((a) =>
                a[1].toLowerCase().replaceAll('-', '').contains(q) ||
                a[2].toLowerCase().contains(q))
            .toList();
    final verses =
        raw.length < 2 ? <List<int>>[] : Quran.search(raw, limit: 40);
    final nothing = q.length >= 2 &&
        feats.isEmpty &&
        surahs.isEmpty &&
        duas.isEmpty &&
        names.isEmpty &&
        verses.isEmpty;

    Widget head(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
          child: Text(t.toUpperCase(),
              style: TextStyle(
                  fontSize: 11.5,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w800,
                  color: context.cs.primary)),
        );

    Widget tile(IconData icon, String title, String sub, VoidCallback onTap) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SquashStretch(
            amount: .05,
            onTap: () {
              _remember(raw);
              onTap();
            },
            child: Glass(
              radius: 18,
              blur: 0,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(children: [
                IconTile(icon, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        if (sub.isNotEmpty)
                          Text(sub,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: context.muted, fontSize: 12.5)),
                      ]),
                ),
                Icon(Icons.chevron_right_rounded, color: context.muted),
              ]),
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(tr('Search'))),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: TextField(
              controller: _c,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: (v) => setState(() => _q = v),
              onSubmitted: _remember,
              decoration: InputDecoration(
                hintText: tr('Search pages, surahs, duas, names or Quran text'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _q.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _c.clear();
                          setState(() => _q = '');
                        },
                      ),
              ),
            ),
          ),
          Expanded(
            child: q.isEmpty
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                        if (_recent.isNotEmpty) ...[
                          Row(children: [
                            Expanded(child: head(tr('Recent searches'))),
                            TextButton(
                              onPressed: () {
                                setState(() => _recent = []);
                                Prefs.setList('recent_search', []);
                              },
                              child: Text(tr('Clear')),
                            ),
                          ]),
                          Wrap(spacing: 8, runSpacing: 8, children: [
                            for (final r in _recent)
                              ActionChip(
                                label: Text(r),
                                onPressed: () {
                                  _c.text = r;
                                  setState(() => _q = r);
                                },
                              ),
                          ]),
                        ],
                        head(tr('Go to')),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final f in _features.take(10))
                            ActionChip(
                                avatar: Icon(f.icon, size: 16),
                                label: Text(tr(f.label)),
                                onPressed: () => f.go(context)),
                        ]),
                      ])
                : nothing
                    ? EmptyState(
                        icon: Icons.search_off_rounded,
                        text: tr('Nothing found. Try another word.'))
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        children: [
                            if (feats.isNotEmpty) head(tr('Pages')),
                            for (final f in feats)
                              tile(
                                  f.icon, tr(f.label), '', () => f.go(context)),
                            if (surahs.isNotEmpty) head(tr('Surah')),
                            for (final n in surahs.take(20))
                              tile(
                                  Icons.menu_book_outlined,
                                  '$n. ${Quran.name(n)}',
                                  '${Quran.count(n)} ${tr('Ayahs')}',
                                  () => openScreen(
                                      context, SurahReader(surah: n))),
                            if (duas.isNotEmpty) head(tr('Duas')),
                            for (final d in duas.take(10))
                              tile(
                                  Icons.volunteer_activism_outlined,
                                  tr(d.title),
                                  tr(d.en),
                                  () =>
                                      openScreen(context, const DuasScreen())),
                            if (names.isNotEmpty) head(tr('Allah Names')),
                            for (final a in names.take(10))
                              tile(
                                  Icons.auto_awesome_outlined,
                                  '${a[1]}  |  ${a[0]}',
                                  a[2],
                                  () =>
                                      openScreen(context, const AsmaScreen())),
                            if (verses.isNotEmpty)
                              head('${tr('Quran')} (${verses.length})'),
                            for (final v in verses)
                              tile(
                                  Icons.format_quote_rounded,
                                  '${Quran.name(v[0])}  ${v[0]}:${v[1]}',
                                  Quran.ayahs(v[0])[v[1] - 1],
                                  () => openScreen(context,
                                      SurahReader(surah: v[0], ayah: v[1]))),
                          ]),
          ),
        ]),
      ),
    );
  }
}
