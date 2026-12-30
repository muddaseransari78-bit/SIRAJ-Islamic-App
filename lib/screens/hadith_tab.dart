import 'package:flutter/material.dart' hide Icon, Icons;
import 'package:flutter/services.dart';
import '../core/actions.dart';
import '../core/hadith_api.dart';
import '../core/i18n.dart';
import '../core/ui.dart';
import '../widgets/floating_nav.dart';

String _gradeText(String g) => tr(g);

/// Bottom tab: the hadith books. Book -> sections -> hadith (Arabic + translation of the app language).
class HadithTab extends StatelessWidget {
  const HadithTab({super.key});

  Widget _row(BuildContext context, int k, HadithBook b) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: FadeSlide(
        index: k < 8 ? k : 0,
        child: SquashStretch(
          amount: .05,
          onTap: () => openScreen(context, HadithBookScreen(book: b)),
          child: Glass(
            radius: 20,
            blur: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: context.cs.primary.withOpacity(.15),
                    borderRadius: BorderRadius.circular(14)),
                child: Icon(Icons.description_outlined, color: context.bright),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.name,
                          style: const TextStyle(
                              fontSize: 16.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(b.by,
                          style:
                              TextStyle(color: context.muted, fontSize: 12.5)),
                    ]),
              ),
              Icon(Icons.chevron_right_rounded, color: context.muted),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _group(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
        child: Text(title,
            style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                letterSpacing: .3,
                color: context.bright)),
      );

  @override
  Widget build(BuildContext context) {
    final six = [
      for (final b in kHadithBooks)
        if (b.six) b
    ];
    final other = [
      for (final b in kHadithBooks)
        if (!b.six) b
    ];
    return ListView(
      padding: EdgeInsets.fromLTRB(18, 12, 18, FloatingNav.reserve(context)),
      children: [
        PageHero(
          icon: Icons.description_outlined,
          title: tr('Hadith collections'),
          sub: tr(
              'Read the hadith books with the Arabic text and a translation in your language.'),
        ),
        _group(context, tr('The Six Books (Kutub al-Sittah)')),
        for (int i = 0; i < six.length; i++) _row(context, i, six[i]),
        _group(context, tr('Other collections')),
        for (int i = 0; i < other.length; i++) _row(context, i, other[i]),
        if (langId.value == 'ur')
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
            child: Text(
                tr(
                    'Urdu translation is not available for this collection yet, so English is shown.'),
                style:
                    TextStyle(color: context.muted, fontSize: 12, height: 1.4)),
          ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
              tr('The Arabic text and the translation are loaded from the internet the first time, then saved on your phone.'),
              style: TextStyle(color: context.muted, fontSize: 12, height: 1.4)),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
              tr('Source: Free Hadith API (fawazahmed0/hadith-api), open data.'),
              style: TextStyle(color: context.muted, fontSize: 12, height: 1.4)),
        ),
      ],
    );
  }
}

Widget _loadError(BuildContext context, Object? e, VoidCallback retry) {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.cloud_off_rounded, size: 44, color: context.muted),
        const SizedBox(height: 12),
        Text('${e ?? ''}'.replaceFirst('Exception: ', ''),
            textAlign: TextAlign.center,
            style: TextStyle(color: context.muted, height: 1.4)),
        const SizedBox(height: 14),
        ElevatedButton(onPressed: retry, child: Text(tr('Retry'))),
      ]),
    ),
  );
}

Widget _searchField(
    BuildContext context, String hint, ValueChanged<String> onChanged) {
  return Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
    child: TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(Icons.search_rounded, color: context.muted),
          isDense: true),
    ),
  );
}

/// The sections (chapters) of one book.
class HadithBookScreen extends StatefulWidget {
  final HadithBook book;
  const HadithBookScreen({super.key, required this.book});
  @override
  State<HadithBookScreen> createState() => _HadithBookScreenState();
}

class _HadithBookScreenState extends State<HadithBookScreen> {
  String _lang = '';
  Future<List<HadithSection>>? _f;
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: langId,
      builder: (context, lang, _) {
        if (_lang != lang) {
          _lang = lang;
          _f = HadithApi.sections(widget.book, lang);
        }
        return Scaffold(
          appBar: AppBar(title: Text(widget.book.name)),
          body: AppBg(
            child: FutureBuilder<List<HadithSection>>(
              future: _f,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done)
                  return const Center(child: CircularProgressIndicator());
                if (snap.hasError)
                  return _loadError(
                      context,
                      snap.error,
                      () => setState(() {
                            _f = HadithApi.sections(widget.book, lang);
                          }));
                final all = snap.data ?? <HadithSection>[];
                final q = _q.trim().toLowerCase();
                final list = [
                  for (final s in all)
                    if (q.isEmpty ||
                        s.name.toLowerCase().contains(q) ||
                        '${s.no}' == q)
                      s
                ];
                return Column(children: [
                  _searchField(context, tr('Search in this book...'),
                      (v) => setState(() => _q = v)),
                  Expanded(
                    child: list.isEmpty
                        ? EmptyState(
                            icon: Icons.search_off_rounded,
                            text: tr('No section found.'))
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                            itemCount: list.length,
                            itemBuilder: (context, i) {
                              final s = list[i];
                              final title = s.name.isEmpty
                                  ? '${tr('Book')} ${s.no}'
                                  : s.name;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: SquashStretch(
                                  amount: .04,
                                  onTap: () => openScreen(
                                      context,
                                      HadithReaderScreen(
                                          book: widget.book, section: s)),
                                  child: Glass(
                                    radius: 18,
                                    blur: 0,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 11),
                                    child: Row(children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                            color: context.cs.primary
                                                .withOpacity(.15),
                                            borderRadius:
                                                BorderRadius.circular(13)),
                                        child: Text('${s.no}',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                color: context.bright)),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(title,
                                                  style: const TextStyle(
                                                      fontSize: 15.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      height: 1.3)),
                                              if (s.last > 0) ...[
                                                const SizedBox(height: 2),
                                                Text(
                                                    '${tr('Hadith')} ${s.first}\u2013${s.last}',
                                                    style: TextStyle(
                                                        color: context.muted,
                                                        fontSize: 12.5)),
                                              ],
                                            ]),
                                      ),
                                      Icon(Icons.chevron_right_rounded,
                                          color: context.muted),
                                    ]),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ]);
              },
            ),
          ),
        );
      },
    );
  }
}

/// The hadith of one section: Arabic text, then the translation in the app language.
class HadithReaderScreen extends StatefulWidget {
  final HadithBook book;
  final HadithSection section;
  const HadithReaderScreen(
      {super.key, required this.book, required this.section});
  @override
  State<HadithReaderScreen> createState() => _HadithReaderScreenState();
}

class _HadithReaderScreenState extends State<HadithReaderScreen> {
  String _lang = '';
  Future<HadithPage>? _f;
  String _q = '';

  Widget _note(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Glass(
            radius: 16,
            blur: 0,
            padding: const EdgeInsets.all(12),
            child: Text(text,
                style: TextStyle(
                    color: context.muted, fontSize: 12.5, height: 1.4))),
      );

  Widget _card(BuildContext context, HadithItem h, HadithPage p, String lang) {
    final trRtl = lang == 'ur' && !p.fallback;
    final shown = <String>{};
    final grades = <Widget>[];
    for (final g in h.grades) {
      final parts = g.split('|');
      final who = parts.first;
      final val = parts.length > 1 ? parts[1] : parts.first;
      final label = who.isEmpty ? _gradeText(val) : '$who: ${_gradeText(val)}';
      if (shown.add(label) && grades.length < 2) grades.add(Pill(label));
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Glass(
        radius: 20,
        blur: 0,
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Pill('#${h.no}'),
            const Spacer(),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: tr('Copy'),
              icon: Icon(Icons.copy_rounded, size: 20, color: context.muted),
              onPressed: () async {
                final text =
                    '${h.ar}\n\n${h.tr}\n\n\u2014 ${widget.book.name} ${h.no}'
                        .replaceAll('\n\n\n\n', '\n\n');
                await Clipboard.setData(ClipboardData(text: text));
                if (context.mounted) context.toast(tr('Copied'));
              },
            ),
          ]),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: SizedBox(
                  width: double.infinity,
                  child: Text(h.ar,
                      textAlign: TextAlign.start,
                      style: const TextStyle(fontSize: 22, height: 2.0))),
            ),
          ),
          if (h.tr.isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(color: context.cs.outline.withOpacity(.5), height: 1),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Directionality(
                textDirection: trRtl ? TextDirection.rtl : TextDirection.ltr,
                child: SizedBox(
                    width: double.infinity,
                    child: Text(h.tr,
                        textAlign: TextAlign.start,
                        style: TextStyle(
                            fontSize: trRtl ? 18 : 15.5,
                            height: trRtl ? 2.0 : 1.65,
                            color: context.cs.onSurface.withOpacity(.92)))),
              ),
            ),
          ],
          if (grades.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 6, children: grades),
          ],
          const SizedBox(height: 8),
          Text('${widget.book.name} \u00b7 ${h.no}',
              style: TextStyle(color: context.muted, fontSize: 12)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.section;
    final title = s.name.isEmpty ? '${tr('Book')} ${s.no}' : s.name;
    return ValueListenableBuilder<String>(
      valueListenable: langId,
      builder: (context, lang, _) {
        if (_lang != lang) {
          _lang = lang;
          _f = HadithApi.hadiths(widget.book, s.no, lang);
        }
        return Scaffold(
          appBar: AppBar(
              title: Text(title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17))),
          body: AppBg(
            child: FutureBuilder<HadithPage>(
              future: _f,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done)
                  return const Center(child: CircularProgressIndicator());
                if (snap.hasError)
                  return _loadError(
                      context,
                      snap.error,
                      () => setState(() {
                            _f = HadithApi.hadiths(widget.book, s.no, lang);
                          }));
                final p = snap.data!;
                final q = _q.trim().toLowerCase();
                final items = [
                  for (final h in p.items)
                    if (q.isEmpty ||
                        h.no == q ||
                        h.ar.contains(_q.trim()) ||
                        h.tr.toLowerCase().contains(q))
                      h
                ];
                final notes = <String>[
                  if (p.fallback)
                    tr('Urdu translation is not available for this collection yet, so English is shown.'),
                  if (p.trFailed)
                    tr('The translation could not be loaded. Only the Arabic text is shown.'),
                ];
                return Column(children: [
                  _searchField(context, tr('Search in this section...'),
                      (v) => setState(() => _q = v)),
                  Expanded(
                    child: items.isEmpty
                        ? EmptyState(
                            icon: Icons.search_off_rounded,
                            text: tr('No hadith found.'))
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                            itemCount: items.length + (notes.isEmpty ? 0 : 1),
                            itemBuilder: (context, i) {
                              if (notes.isNotEmpty && i == 0)
                                return _note(context, notes.join('\n'));
                              final h = items[i - (notes.isEmpty ? 0 : 1)];
                              return _card(context, h, p, lang);
                            },
                          ),
                  ),
                ]);
              },
            ),
          ),
        );
      },
    );
  }
}
