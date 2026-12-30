import 'auth_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import 'package:flutter/services.dart';
import '../core/db.dart';
import '../core/duas.dart';
import '../core/i18n.dart';
import '../core/ui.dart';

class DuasScreen extends StatefulWidget {
  const DuasScreen({super.key});
  @override
  State<DuasScreen> createState() => _DuasScreenState();
}

class _Item {
  final String key, cat, title, ar, meaning;
  const _Item(this.key, this.cat, this.title, this.ar, this.meaning);
}

class _DuasScreenState extends State<DuasScreen> {
  String _cat = 'All';

  Future<void> _fav(String key, bool on) async {
    if (!await ensureLogin(context)) return;
    final ref = Db.col('favDuas').doc(key);
    if (on) {
      await ref.delete();
    } else {
      await ref.set({'key': key, 'createdAt': FieldValue.serverTimestamp()});
    }
  }

  /// built-in duas + the duas the admin added (Firestore: duas), in the app language
  List<_Item> _items(List<QueryDocumentSnapshot<Map<String, dynamic>>> custom) {
    final l = langId.value;
    String pick(Map<String, dynamic> d, String base) {
      for (final k in [
        '${base}_$l',
        '${base}_en',
        '${base}_ur',
        '${base}_ar'
      ]) {
        final v = '${d[k] ?? ''}'.trim();
        if (v.isNotEmpty) return v;
      }
      return '';
    }

    return [
      for (int i = 0; i < Duas.all.length; i++)
        _Item('$i', Duas.all[i].cat, tr(Duas.all[i].title), Duas.all[i].ar,
            tr(Duas.all[i].en)),
      for (final c in custom)
        if (c.data()['active'] != false)
          _Item(
              'c_${c.id}',
              '${c.data()['cat'] ?? 'General'}',
              pick(c.data(), 'title'),
              '${c.data()['ar'] ?? ''}',
              pick(c.data(), 'meaning')),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Duas'))),
      body: AppBg(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Db.fs.collection('duas').snapshots(),
          builder: (context, cs) {
            final all = _items(cs.data?.docs ??
                <QueryDocumentSnapshot<Map<String, dynamic>>>[]);
            final cats = <String>[
              'All',
              'Favorites',
              ...{for (final d in all) d.cat}
            ];
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: Db.isGuest
                  ? const Stream<QuerySnapshot<Map<String, dynamic>>>.empty()
                  : Db.col('favDuas').snapshots(),
              builder: (context, fs) {
                final favs = <String>{
                  for (final d in fs.data?.docs ??
                      <QueryDocumentSnapshot<Map<String, dynamic>>>[])
                    d.id
                };
                final show = [
                  for (final d in all)
                    if (_cat == 'All' ||
                        (_cat == 'Favorites'
                            ? favs.contains(d.key)
                            : d.cat == _cat))
                      d
                ];
                return Column(children: [
                  Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                      child: PageHero(
                          icon: Icons.volunteer_activism_outlined,
                          title: tr('Duas'),
                          sub: '${show.length}')),
                  SizedBox(
                    height: 46,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: cats.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => ChoiceChip(
                        label: Text(tr(cats[i])),
                        selected: _cat == cats[i],
                        onSelected: (_) => setState(() => _cat = cats[i]),
                      ),
                    ),
                  ),
                  Expanded(
                    child: show.isEmpty
                        ? EmptyState(
                            icon: Icons.favorite_border,
                            text: tr(
                                'No duas here. Mark favourites with the heart icon.'))
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: show.length,
                            itemBuilder: (_, k) {
                              final d = show[k];
                              final on = favs.contains(d.key);
                              return FadeSlide(
                                index: k,
                                child: SCard(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Row(children: [
                                          Expanded(
                                              child: Text(d.title,
                                                  style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color:
                                                          context.cs.primary))),
                                          IconButton(
                                            icon: AnimatedSwitcher(
                                              duration: const Duration(
                                                  milliseconds: 250),
                                              transitionBuilder: (c, a) =>
                                                  ScaleTransition(
                                                      scale: a, child: c),
                                              child: Icon(
                                                  on
                                                      ? Icons.favorite
                                                      : Icons.favorite_border,
                                                  key: ValueKey(on),
                                                  color: on
                                                      ? Colors.redAccent
                                                      : null),
                                            ),
                                            onPressed: () => _fav(d.key, on),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.copy,
                                                size: 20),
                                            onPressed: () async {
                                              await Clipboard.setData(ClipboardData(
                                                  text:
                                                      '${d.ar}\n${d.meaning}'));
                                              if (context.mounted)
                                                context.toast(tr('Copied'));
                                            },
                                          ),
                                        ]),
                                        const SizedBox(height: 6),
                                        Text(d.ar,
                                            textDirection: TextDirection.rtl,
                                            textAlign: TextAlign.right,
                                            style: const TextStyle(
                                                fontSize: 24, height: 2)),
                                        if (d.meaning.isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          Text(d.meaning,
                                              style: TextStyle(
                                                  color: context.muted)),
                                        ],
                                      ]),
                                ),
                              );
                            },
                          ),
                  ),
                ]);
              },
            );
          },
        ),
      ),
    );
  }
}
