import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/db.dart';
import '../core/i18n.dart';
import '../core/quran.dart';
import '../core/ui.dart';
import 'bookmarks_screen.dart';
import 'goals_screen.dart';
import 'notes_screen.dart';
import 'notifications_screen.dart';
import 'progress_screen.dart';
import 'surah_reader.dart';

/// Web ke Dashboard jaisa: Overview / Saved / Notes / Reading / Tasbeeh / Prayer
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 6,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('Dashboard')),
          bottom: TabBar(isScrollable: true, tabs: [
            Tab(text: tr('Overview')),
            Tab(text: tr('Saved')),
            Tab(text: tr('Notes')),
            Tab(text: tr('Reading')),
            Tab(text: tr('Tasbeeh')),
            Tab(text: tr('Prayer')),
          ]),
        ),
        body: AppBg(
          child: TabBarView(children: [
            _Overview(),
            _Saved(),
            _NotesTab(),
            _ReadingTab(),
            _TasbeehTab(),
            _PrayerTab()
          ]),
        ),
      ),
    );
  }
}

Widget _loading() => Center(child: CircularProgressIndicator());

String _fmtDate(String id) {
  final p = id.split('-');
  if (p.length != 3) return id;
  const m = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  final mi = int.tryParse(p[1]) ?? 1;
  return '${p[2]} ${m[(mi - 1).clamp(0, 11)]} ${p[0]}';
}

class _Overview extends StatelessWidget {
  const _Overview();

  Widget _stat(BuildContext c, String label, IconData i, Stream<String> s) =>
      SCard(
        padding: EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, color: c.cs.primary),
          SizedBox(height: 8),
          StreamBuilder<String>(
              stream: s,
              builder: (_, x) => Text(x.data ?? '–',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
          Text(label, style: TextStyle(color: c.muted, fontSize: 12)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    void go(Widget w) =>
        Navigator.of(context).push(SirajRoute(builder: (_) => w));
    return ListView(padding: EdgeInsets.all(16), children: [
      PageHero(
          icon: Icons.dashboard_outlined,
          title: tr('Dashboard'),
          sub: tr('Prayer, tasbeeh and Quran reading')),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: fitRatio(context, 1.3),
        children: [
          _stat(context, tr('Bookmarks'), Icons.bookmark,
              Db.col('bookmarks').snapshots().map((s) => '${s.size}')),
          _stat(context, tr('Notes'), Icons.edit_note,
              Db.col('notes').snapshots().map((s) => '${s.size}')),
          _stat(
              context,
              tr('Goals done'),
              Icons.flag,
              Db.col('goals').snapshots().map((s) =>
                  '${s.docs.where((d) => d.data()['done'] == true).length}/${s.size}')),
          _stat(
              context,
              tr('Tasbeeh today'),
              Icons.radio_button_checked,
              Db.col('tasbeeh')
                  .doc(Db.today())
                  .snapshots()
                  .map((d) => '${d.data()?['count'] ?? 0}')),
        ],
      ),
      SizedBox(height: 14),
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: Db.user.snapshots(),
        builder: (context, s) {
          final lr = s.data?.data()?['lastRead'];
          if (lr is! Map || lr['surah'] is! int) return SizedBox.shrink();
          final sn = lr['surah'] as int,
              an = (lr['ayah'] as num?)?.toInt() ?? 1;
          return SCard(
            onTap: () => go(SurahReader(surah: sn, ayah: an)),
            child: Row(children: [
              Icon(Icons.menu_book, color: context.cs.primary),
              SizedBox(width: 12),
              Expanded(
                  child: Text(
                      '${tr('Continue reading')}: ${Quran.name(sn)} | $an')),
              Icon(Icons.chevron_right),
            ]),
          );
        },
      ),
      SizedBox(height: 10),
      for (final e in <MapEntry<String, MapEntry<IconData, Widget>>>[
        MapEntry(tr('Progress'), MapEntry(Icons.insights, ProgressScreen())),
        MapEntry(tr('Goals'), MapEntry(Icons.flag, GoalsScreen())),
        MapEntry(tr('Notifications'),
            MapEntry(Icons.notifications, NotificationsScreen())),
        MapEntry(tr('Bookmarks'), MapEntry(Icons.bookmark, BookmarksScreen())),
      ])
        Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: SCard(
            onTap: () => go(e.value.value),
            child: Row(children: [
              Icon(e.value.key, color: context.cs.primary),
              SizedBox(width: 12),
              Expanded(child: Text(e.key)),
              Icon(Icons.chevron_right),
            ]),
          ),
        ),
    ]);
  }
}

class _Saved extends StatelessWidget {
  const _Saved();
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Db.col('bookmarks')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, s) {
        if (!s.hasData) return _loading();
        final docs = s.data!.docs;
        if (docs.isEmpty)
          return EmptyState(
              icon: Icons.bookmark_border, text: tr('No bookmarks yet'));
        return ListView.builder(
          padding: EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final m = docs[i].data();
            final sn = (m['surah'] as num?)?.toInt() ?? 1,
                an = (m['ayah'] as num?)?.toInt() ?? 1;
            return SCard(
              margin: EdgeInsets.only(bottom: 8),
              onTap: () => Navigator.of(context).push(
                  SirajRoute(builder: (_) => SurahReader(surah: sn, ayah: an))),
              child: Row(children: [
                Icon(Icons.bookmark, color: context.cs.primary),
                SizedBox(width: 12),
                Expanded(
                    child: Text(
                        '${Quran.name(sn)} | ${tr('Ayah')} $an${'${m['folder'] ?? ''}'.isEmpty ? '' : '  [${m['folder']}]'}')),
              ]),
            );
          },
        );
      },
    );
  }
}

class _NotesTab extends StatelessWidget {
  const _NotesTab();
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream:
          Db.col('notes').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, s) {
        if (!s.hasData) return _loading();
        final docs = s.data!.docs;
        return ListView(padding: EdgeInsets.all(16), children: [
          SCard(
            onTap: () => Navigator.of(context)
                .push(SirajRoute(builder: (_) => NotesScreen())),
            child: Row(children: [
              Icon(Icons.edit_note, color: context.cs.primary),
              SizedBox(width: 12),
              Expanded(child: Text('${tr('Notes')} (${docs.length})')),
              Icon(Icons.chevron_right),
            ]),
          ),
          SizedBox(height: 10),
          for (final d in docs.take(30))
            SCard(
              margin: EdgeInsets.only(bottom: 8),
              child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text('${d.data()['text'] ?? ''}',
                      maxLines: 3, overflow: TextOverflow.ellipsis)),
            ),
        ]);
      },
    );
  }
}

class _ReadingTab extends StatelessWidget {
  const _ReadingTab();
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Db.col('readProgress').snapshots(),
      builder: (context, s) {
        if (!s.hasData) return _loading();
        final docs = [...s.data!.docs]..sort((a, b) =>
            (int.tryParse(a.id) ?? 0).compareTo(int.tryParse(b.id) ?? 0));
        if (docs.isEmpty) {
          return EmptyState(
              icon: Icons.auto_stories,
              text: tr(
                  'No reading recorded yet. Use "Mark as last read" on an ayah.'));
        }
        return ListView.builder(
          padding: EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final sn = int.tryParse(docs[i].id) ?? 1;
            final a = ((docs[i].data()['ayah'] as num?) ?? 0).toInt();
            final total = Quran.count(sn);
            final done = docs[i].data()['completed'] == true || a >= total;
            return SCard(
              margin: EdgeInsets.only(bottom: 8),
              onTap: () => Navigator.of(context).push(SirajRoute(
                  builder: (_) => SurahReader(surah: sn, ayah: a < 1 ? 1 : a))),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text('$sn. ${Quran.name(sn)}',
                              style: TextStyle(fontWeight: FontWeight.w700))),
                      if (done)
                        Icon(Icons.check_circle, color: Colors.green, size: 20),
                      Text('  $a/$total',
                          style: TextStyle(color: context.muted)),
                    ]),
                    SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                          value: (a / total).clamp(0.0, 1.0),
                          minHeight: 6,
                          backgroundColor: context.cs.outline),
                    ),
                  ]),
            );
          },
        );
      },
    );
  }
}

class _TasbeehTab extends StatelessWidget {
  const _TasbeehTab();
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Db.col('tasbeeh')
          .orderBy(FieldPath.documentId, descending: true)
          .limit(30)
          .snapshots(),
      builder: (context, s) {
        if (!s.hasData) return _loading();
        final docs = s.data!.docs;
        if (docs.isEmpty)
          return EmptyState(
              icon: Icons.radio_button_unchecked,
              text: tr('No tasbeeh recorded yet'));
        return ListView.builder(
          padding: EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final m = docs[i].data();
            final by = m['byDhikr'] is Map
                ? Map<String, dynamic>.from(m['byDhikr'] as Map)
                : <String, dynamic>{};
            return SCard(
              margin: EdgeInsets.only(bottom: 8),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(_fmtDate(docs[i].id),
                              style: TextStyle(fontWeight: FontWeight.w700))),
                      Text('${m['count'] ?? 0}',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: context.cs.primary)),
                    ]),
                    if (by.isNotEmpty)
                      Text(
                          by.entries
                              .map((e) => '${e.key}: ${e.value}')
                              .join('  |  '),
                          style: TextStyle(color: context.muted, fontSize: 12)),
                  ]),
            );
          },
        );
      },
    );
  }
}

class _PrayerTab extends StatelessWidget {
  const _PrayerTab();
  static const _names = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Db.col('prayerLogs')
          .orderBy(FieldPath.documentId, descending: true)
          .limit(30)
          .snapshots(),
      builder: (context, s) {
        if (!s.hasData) return _loading();
        final docs = s.data!.docs;
        if (docs.isEmpty)
          return EmptyState(
              icon: Icons.access_time, text: tr('No prayers recorded yet'));
        return ListView.builder(
          padding: EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final m = docs[i].data();
            final n = _names.where((k) => m[k] == true).length;
            return SCard(
              margin: EdgeInsets.only(bottom: 8),
              padding: EdgeInsets.all(12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(_fmtDate(docs[i].id),
                              style: TextStyle(fontWeight: FontWeight.w700))),
                      Text('$n/5',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: n == 5 ? Colors.green : context.muted)),
                    ]),
                    SizedBox(height: 6),
                    Row(children: [
                      for (final k in _names)
                        Expanded(
                          child: Column(children: [
                            Icon(
                                m[k] == true
                                    ? Icons.check_circle
                                    : Icons.circle_outlined,
                                size: 20,
                                color: m[k] == true
                                    ? Colors.green
                                    : context.muted),
                            Text(tr(k),
                                style: TextStyle(
                                    fontSize: 10, color: context.muted)),
                          ]),
                        ),
                    ]),
                  ]),
            );
          },
        );
      },
    );
  }
}
