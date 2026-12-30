import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/db.dart';
import '../core/i18n.dart';
import '../core/quran.dart';
import '../core/ui.dart';
import 'surah_reader.dart';

class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key});
  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  String _folder = 'All';

  Future<void> _move(
      DocumentSnapshot<Map<String, dynamic>> d, List<String> folders) async {
    final c = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cs.surface,
        title: Text(tr('Move to folder')),
        content: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(spacing: 8, children: [
                  for (final f in folders)
                    ActionChip(
                        label: Text(f), onPressed: () => Navigator.pop(ctx, f)),
                  ActionChip(
                      label: Text(tr('No folder')),
                      onPressed: () => Navigator.pop(ctx, '')),
                ]),
                SizedBox(height: 14),
                TextField(
                    controller: c,
                    decoration: InputDecoration(
                        hintText: tr('Or create a new folder'))),
              ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(tr('Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: Text(tr('Save'))),
        ],
      ),
    );
    if (res != null) await d.reference.update({'folder': res});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Bookmarks'))),
      body: AppBg(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Db.col('bookmarks')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, s) {
            if (s.hasError) return Center(child: Text('${s.error}'));
            if (!s.hasData) return Center(child: CircularProgressIndicator());
            final all = s.data!.docs;
            if (all.isEmpty) {
              return EmptyState(
                  icon: Icons.bookmark_border,
                  text: tr(
                      'No bookmarks yet. Tap an ayah in the Quran to save it.'));
            }
            final folders = <String>{
              for (final d in all)
                if ('${d.data()['folder'] ?? ''}'.isNotEmpty)
                  '${d.data()['folder']}'
            }.toList()
              ..sort();
            final cur = (_folder == 'All' || folders.contains(_folder))
                ? _folder
                : 'All';
            final docs = cur == 'All'
                ? all
                : all.where((d) => d.data()['folder'] == cur).toList();
            return Column(children: [
              Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: PageHero(
                      icon: Icons.bookmark_border_rounded,
                      title: tr('Bookmarks'),
                      sub: '${docs.length}')),
              if (folders.isNotEmpty)
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      for (final f in ['All', ...folders])
                        Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                              label: Text(tr(f)),
                              selected: cur == f,
                              onSelected: (_) => setState(() => _folder = f)),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final d = docs[i];
                    final m = d.data();
                    final sn = (m['surah'] as num?)?.toInt() ?? 1;
                    final an = (m['ayah'] as num?)?.toInt() ?? 1;
                    final folder = '${m['folder'] ?? ''}';
                    return FadeSlide(
                      index: i,
                      child: Dismissible(
                        key: ValueKey(d.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          margin: EdgeInsets.only(bottom: 10),
                          alignment: Alignment.centerRight,
                          padding: EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                              color: Colors.red.withOpacity(.85),
                              borderRadius: BorderRadius.circular(18)),
                          child: Icon(Icons.delete, color: Colors.white),
                        ),
                        onDismissed: (_) => d.reference.delete(),
                        child: SCard(
                          margin: EdgeInsets.only(bottom: 10),
                          onTap: () => Navigator.of(context).push(SirajRoute(
                              builder: (_) =>
                                  SurahReader(surah: sn, ayah: an))),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(children: [
                                  Expanded(
                                    child: Text(
                                        '${Quran.name(sn)}  |  ${tr('Ayah')} $an',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: context.cs.primary)),
                                  ),
                                  if (folder.isNotEmpty)
                                    Chip(
                                        label: Text(folder,
                                            style: TextStyle(fontSize: 11)),
                                        visualDensity: VisualDensity.compact),
                                  IconButton(
                                    icon: Icon(Icons.folder_open, size: 20),
                                    onPressed: () => _move(d, folders),
                                  ),
                                ]),
                                SizedBox(height: 4),
                                Text('${m['text'] ?? ''}',
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    textDirection: TextDirection.rtl,
                                    textAlign: TextAlign.right,
                                    style:
                                        TextStyle(fontSize: 22, height: 1.9)),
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
  }
}
