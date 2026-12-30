import '../core/i18n.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/db.dart';
import '../core/logger.dart';
import '../core/ui.dart';
import '../widgets/top_bar.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tabs = <List<Object>>[
      [Icons.space_dashboard_outlined, 'Overview'],
      [Icons.rate_review_outlined, 'Feedback'],
      [Icons.people_outline_rounded, 'Users'],
      [Icons.campaign_outlined, 'Announce'],
      [Icons.volunteer_activism_outlined, 'Duas'],
      [Icons.lightbulb_outline_rounded, 'Reminders'],
      [Icons.tune_rounded, 'Settings'],
      [Icons.bar_chart_rounded, 'Reports'],
      [Icons.receipt_long_outlined, 'Logs'],
    ];
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('Admin panel')),
          actions: [
            const ThemeButton(),
            const LangButton(),
            IconButton(
              tooltip: tr('Sign out'),
              icon: const Icon(Icons.logout_rounded),
              onPressed: () async {
                AppLog.audit('admin.logout');
                await FirebaseAuth.instance.signOut();
                if (context.mounted)
                  Navigator.of(context).popUntil((r) => r.isFirst);
              },
            ),
            const SizedBox(width: 4),
          ],
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(58),
            child: Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    color: context.cs.primary),
                labelColor: context.th.onAccent,
                unselectedLabelColor: context.muted,
                labelPadding: EdgeInsets.symmetric(horizontal: 6),
                padding: EdgeInsets.symmetric(horizontal: 10),
                tabs: [
                  for (final t in tabs)
                    Tab(
                      height: 42,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(t[0] as IconData, size: 18),
                          SizedBox(width: 6),
                          Text(tr(t[1] as String),
                              style: TextStyle(fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        body: AppBg(
          child: TabBarView(children: [
            _Overview(),
            _FeedbackList(),
            _UsersList(),
            _Announce(),
            _DuasAdmin(),
            _Reminders(),
            _Settings(),
            _Reports(),
            _Logs()
          ]),
        ),
      ),
    );
  }
}

Widget _del(BuildContext c) => Container(
      margin: EdgeInsets.only(bottom: 10),
      alignment: Alignment.centerRight,
      padding: EdgeInsets.only(right: 20),
      decoration: BoxDecoration(
          color: Colors.red.withOpacity(.85),
          borderRadius: BorderRadius.circular(18)),
      child: Icon(Icons.delete, color: Colors.white),
    );

class _Overview extends StatefulWidget {
  const _Overview();
  @override
  State<_Overview> createState() => _OverviewState();
}

class _OverviewState extends State<_Overview> {
  late Future<Map<String, dynamic>> _f = _load();

  Future<Map<String, dynamic>> _load() async {
    final r = await Future.wait<dynamic>([
      Db.fs.collection('users').count().get(),
      Db.fs.collection('feedback').count().get(),
      Db.fs.collection('announcements').count().get(),
      Db.fs.collection('admins').count().get(),
      Db.fs
          .collection('feedback')
          .orderBy('createdAt', descending: true)
          .limit(30)
          .get(),
      Db.fs
          .collection('users')
          .orderBy('createdAt', descending: true)
          .limit(5)
          .get(),
    ]);
    final fb = (r[4] as QuerySnapshot<Map<String, dynamic>>).docs;
    final rated = [
      for (final d in fb) ((d.data()['rating'] ?? 0) as num).toDouble()
    ];
    return <String, dynamic>{
      'users': (r[0] as AggregateQuerySnapshot).count ?? 0,
      'feedback': (r[1] as AggregateQuerySnapshot).count ?? 0,
      'announcements': (r[2] as AggregateQuerySnapshot).count ?? 0,
      'admins': (r[3] as AggregateQuerySnapshot).count ?? 0,
      'avg': rated.isEmpty
          ? 0.0
          : rated.fold<double>(0, (a, b) => a + b) / rated.length,
      'recentFeedback': fb.take(4).toList(),
      'recentUsers': (r[5] as QuerySnapshot<Map<String, dynamic>>).docs,
    };
  }

  String _ago(Timestamp? ts) {
    if (ts == null) return '';
    final d = DateTime.now().difference(ts.toDate());
    if (d.inMinutes < 1) return tr('just now');
    if (d.inHours < 1) return '${d.inMinutes} ${tr('min ago')}';
    if (d.inDays < 1) return '${d.inHours} ${tr('h ago')}';
    return '${d.inDays} ${tr('d ago')}';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.th;
    return FutureBuilder<Map<String, dynamic>>(
      future: _f,
      builder: (context, s) {
        if (s.hasError)
          return Center(
              child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('${s.error}', textAlign: TextAlign.center)));
        if (!s.hasData) return Center(child: CircularProgressIndicator());
        final v = s.data!;
        final stats = <List<Object>>[
          [
            Icons.people_outline_rounded,
            tr('Registered users'),
            v['users'] as int
          ],
          [
            Icons.rate_review_outlined,
            tr('Feedback received'),
            v['feedback'] as int
          ],
          [
            Icons.campaign_outlined,
            tr('Announcements'),
            v['announcements'] as int
          ],
          [
            Icons.admin_panel_settings_outlined,
            tr('Admins'),
            v['admins'] as int
          ],
        ];
        final actions = <List<Object>>[
          [Icons.rate_review_outlined, tr('Feedback'), 1],
          [Icons.people_outline_rounded, tr('Users'), 2],
          [Icons.campaign_outlined, tr('Announce'), 3],
          [Icons.tune_rounded, tr('Settings'), 6],
        ];
        final fb = (v['recentFeedback'] as List)
            .cast<QueryDocumentSnapshot<Map<String, dynamic>>>();
        final us = (v['recentUsers'] as List)
            .cast<QueryDocumentSnapshot<Map<String, dynamic>>>();
        final avg = v['avg'] as double;
        return RefreshIndicator(
          onRefresh: () async {
            setState(() => _f = _load());
            await _f;
          },
          child: ListView(
              physics: AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(16, 14, 16, 30),
              children: [
                // hero
                FadeSlide(
                  child: Container(
                    padding: EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [t.accent, t.accentBright.withOpacity(.8)]),
                      boxShadow: [
                        BoxShadow(
                            color: t.accent.withOpacity(.35),
                            blurRadius: 24,
                            offset: Offset(0, 10))
                      ],
                    ),
                    child: Row(children: [
                      Container(
                        padding: EdgeInsets.all(6),
                        decoration: BoxDecoration(
                            color: Colors.white.withOpacity(.22),
                            borderRadius: BorderRadius.circular(18)),
                        child: AppLogo(size: 50),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(tr('Admin panel'),
                                  style: TextStyle(
                                      fontFamily: 'serif',
                                      fontSize: 24,
                                      color: t.onAccent,
                                      fontWeight: FontWeight.w600)),
                              SizedBox(height: 2),
                              Text(tr('Manage users, feedback and the app.'),
                                  style: TextStyle(
                                      color: t.onAccent.withOpacity(.8),
                                      fontSize: 12.5)),
                            ]),
                      ),
                      Column(children: [
                        Icon(Icons.n_star_solid, color: t.onAccent, size: 20),
                        SizedBox(height: 2),
                        Text(avg.toStringAsFixed(1),
                            style: TextStyle(
                                color: t.onAccent,
                                fontWeight: FontWeight.w800,
                                fontSize: 18)),
                        Text(tr('rating'),
                            style: TextStyle(
                                color: t.onAccent.withOpacity(.75),
                                fontSize: 10.5)),
                      ]),
                    ]),
                  ),
                ),
                SizedBox(height: 16),
                // stat cards
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: fitRatio(context, 1.1),
                  children: [
                    for (int i = 0; i < stats.length; i++)
                      FadeSlide(
                        index: i + 1,
                        child: Glass(
                          radius: 22,
                          padding: EdgeInsets.all(14),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      IconTile(stats[i][0] as IconData,
                                          size: 42),
                                      Icon(Icons.n_trending,
                                          size: 18, color: context.muted),
                                    ]),
                                Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      TweenAnimationBuilder<double>(
                                        tween: Tween<double>(
                                            begin: 0,
                                            end: (stats[i][2] as int)
                                                .toDouble()),
                                        duration: Duration(milliseconds: 900),
                                        curve: Curves.easeOutCubic,
                                        builder: (_, n, __) => Text(
                                            '${n.round()}',
                                            style: TextStyle(
                                                fontFamily: 'serif',
                                                fontSize: 32,
                                                height: 1.05)),
                                      ),
                                      Text(stats[i][1] as String,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              color: context.muted,
                                              fontSize: 12)),
                                    ]),
                              ]),
                        ),
                      ),
                  ],
                ),
                SizedBox(height: 20),
                // quick actions
                Reveal(
                    child: Text(tr('Quick actions'),
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800))),
                SizedBox(height: 10),
                Row(children: [
                  for (int i = 0; i < actions.length; i++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: Reveal(
                          from: RevealFrom.zoom,
                          delay: Duration(milliseconds: 60 * i),
                          child: SquashStretch(
                            onTap: () => DefaultTabController.of(context)
                                .animateTo(actions[i][2] as int),
                            child: Glass(
                              radius: 20,
                              padding: EdgeInsets.symmetric(
                                  vertical: 14, horizontal: 4),
                              child: Column(children: [
                                Icon(actions[i][0] as IconData,
                                    color: context.bright, size: 24),
                                SizedBox(height: 6),
                                Text(actions[i][1] as String,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700)),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ),
                ]),
                SizedBox(height: 22),
                // recent feedback
                Reveal(
                    child: Text(tr('Latest feedback'),
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800))),
                SizedBox(height: 10),
                if (fb.isEmpty)
                  SCard(
                      child: Text(tr('No feedback yet'),
                          style: TextStyle(color: context.muted)))
                else
                  for (final d in fb)
                    Reveal(
                      child: SCard(
                        margin: EdgeInsets.only(bottom: 10),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                for (int i = 1; i <= 5; i++)
                                  Icon(
                                      i <= ((d.data()['rating'] ?? 0) as num)
                                          ? Icons.star
                                          : Icons.star_border,
                                      size: 16,
                                      color: Colors.amber),
                                Spacer(),
                                Text(_ago(d.data()['createdAt'] as Timestamp?),
                                    style: TextStyle(
                                        color: context.muted, fontSize: 11.5)),
                              ]),
                              if ('${d.data()['message'] ?? ''}'
                                  .isNotEmpty) ...[
                                SizedBox(height: 6),
                                Text('${d.data()['message']}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(height: 1.35)),
                              ],
                            ]),
                      ),
                    ),
                SizedBox(height: 14),
                // newest users
                Reveal(
                    child: Text(tr('New users'),
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800))),
                SizedBox(height: 10),
                for (final d in us)
                  Reveal(
                    child: SCard(
                      margin: EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: t.accent,
                          child: Text(
                              ('${d.data()['name'] ?? ''}'.trim().isNotEmpty
                                      ? '${d.data()['name']}'.trim()[0]
                                      : (('${d.data()['email'] ?? '?'}')
                                              .isNotEmpty
                                          ? '${d.data()['email'] ?? '?'}'[0]
                                          : '?'))
                                  .toUpperCase(),
                              style: TextStyle(
                                  color: t.onAccent,
                                  fontWeight: FontWeight.w800)),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    '${d.data()['name'] ?? ''}'.trim().isEmpty
                                        ? tr('(no name)')
                                        : '${d.data()['name']}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700)),
                                Text('${d.data()['email'] ?? ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: context.muted, fontSize: 12)),
                              ]),
                        ),
                        Text(_ago(d.data()['createdAt'] as Timestamp?),
                            style: TextStyle(
                                color: context.muted, fontSize: 11.5)),
                      ]),
                    ),
                  ),
              ]),
        );
      },
    );
  }
}

class _FeedbackList extends StatelessWidget {
  const _FeedbackList();
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Db.fs
          .collection('feedback')
          .orderBy('createdAt', descending: true)
          .limit(100)
          .snapshots(),
      builder: (context, s) {
        if (s.hasError) return Center(child: Text('${s.error}'));
        if (!s.hasData) return Center(child: CircularProgressIndicator());
        final docs = s.data!.docs;
        if (docs.isEmpty)
          return EmptyState(icon: Icons.inbox, text: tr('No feedback yet'));
        final rated = docs
            .map((d) => ((d.data()['rating'] ?? 0) as num).toDouble())
            .toList();
        final avg = rated.fold<double>(0, (a, b) => a + b) / rated.length;
        return ListView(padding: EdgeInsets.all(16), children: [
          Text(
              '${tr('Average rating')}: ${avg.toStringAsFixed(1)} / 5  (${docs.length})',
              style: TextStyle(
                  fontWeight: FontWeight.w800, color: context.cs.primary)),
          SizedBox(height: 10),
          for (final d in docs)
            Dismissible(
              key: ValueKey(d.id),
              direction: DismissDirection.endToStart,
              background: _del(context),
              onDismissed: (_) {
                AppLog.audit('feedback.delete', d.id);
                d.reference.delete();
              },
              child: SCard(
                margin: EdgeInsets.only(bottom: 10),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        for (int i = 1; i <= 5; i++)
                          Icon(
                              i <= ((d.data()['rating'] ?? 0) as num)
                                  ? Icons.star
                                  : Icons.star_border,
                              size: 18,
                              color: Colors.amber),
                        Spacer(),
                        PopupMenuButton<String>(
                          tooltip: tr('Status'),
                          onSelected: (v) {
                            AppLog.audit('feedback.status', '${d.id} -> $v');
                            d.reference.update({'status': v});
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(value: 'new', child: Text(tr('new'))),
                            PopupMenuItem(
                                value: 'reviewed', child: Text(tr('reviewed'))),
                            PopupMenuItem(
                                value: 'resolved', child: Text(tr('resolved'))),
                          ],
                          child: Chip(
                              label: Text(tr('${d.data()['status'] ?? 'new'}'),
                                  style: TextStyle(fontSize: 11)),
                              visualDensity: VisualDensity.compact),
                        ),
                        Flexible(
                            child: Text('${d.data()['email'] ?? ''}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: context.muted, fontSize: 12))),
                      ]),
                      if ('${d.data()['message'] ?? ''}'.isNotEmpty) ...[
                        SizedBox(height: 6),
                        Text('${d.data()['message']}'),
                      ],
                    ]),
              ),
            ),
        ]);
      },
    );
  }
}

class _UsersList extends StatelessWidget {
  const _UsersList();
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Db.fs.collection('admins').snapshots(),
      builder: (context, as) {
        final admins = <String, String>{
          for (final d in as.data?.docs ??
              <QueryDocumentSnapshot<Map<String, dynamic>>>[])
            d.id: '${d.data()['role'] ?? 'admin'}'
        };
        final iAmSuper = admins[Db.uid] == 'super';
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Db.fs
              .collection('users')
              .orderBy('createdAt', descending: true)
              .limit(100)
              .snapshots(),
          builder: (context, s) {
            if (s.hasError) return Center(child: Text('${s.error}'));
            if (!s.hasData) return Center(child: CircularProgressIndicator());
            final docs = s.data!.docs;
            return ListView.builder(
              padding: EdgeInsets.all(16),
              itemCount: docs.length,
              itemBuilder: (_, i) {
                final id = docs[i].id;
                final m = docs[i].data();
                final name = '${m['name'] ?? ''}'.trim();
                final role = admins[id];
                final me = id == Db.uid;
                return SCard(
                  margin: EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    CircleAvatar(
                        backgroundColor:
                            role != null ? Colors.amber : context.cs.primary,
                        child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                            style: TextStyle(color: context.cs.onPrimary))),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                '${name.isEmpty ? tr('(no name)') : name}${role == null ? '' : '  |  $role'}',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                            Text('${m['email'] ?? ''}',
                                style: TextStyle(
                                    color: context.muted, fontSize: 12)),
                            Text('${m['city'] ?? ''}, ${m['country'] ?? ''}',
                                style: TextStyle(
                                    color: context.muted, fontSize: 12)),
                          ]),
                    ),
                    Column(children: [
                      Switch(
                        value: m['active'] != false,
                        onChanged: me
                            ? null
                            : (v) {
                                AppLog.audit(
                                    v ? 'user.activate' : 'user.deactivate',
                                    '${m['email'] ?? id}');
                                docs[i].reference.update({'active': v});
                              },
                      ),
                      if (iAmSuper && !me && role != 'super')
                        InkWell(
                          onTap: () {
                            final ref = Db.fs.collection('admins').doc(id);
                            if (role == null) {
                              AppLog.audit('role.grant', '${m['email'] ?? id}');
                              ref.set({'role': 'admin'});
                            } else {
                              AppLog.audit(
                                  'role.revoke', '${m['email'] ?? id}');
                              ref.delete();
                            }
                          },
                          child: Text(
                              role == null ? 'Make admin' : 'Remove admin',
                              style: TextStyle(
                                  fontSize: 11, color: context.cs.primary)),
                        ),
                    ]),
                  ]),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _Announce extends StatefulWidget {
  const _Announce();
  @override
  State<_Announce> createState() => _AnnounceState();
}

class _AnnounceState extends State<_Announce> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    _c.clear();
    await Db.fs.collection('announcements').add({
      'text': t,
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
    AppLog.audit('announcement.post', t);
    if (mounted)
      context.toast(tr('Announcement posted. All users will see it on Home.'));
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: EdgeInsets.all(16),
        child: Row(children: [
          Expanded(
              child: TextField(
                  controller: _c,
                  decoration: InputDecoration(
                      hintText: tr('Write an announcement for all users')))),
          SizedBox(width: 10),
          IconButton.filled(onPressed: _post, icon: Icon(Icons.send)),
        ]),
      ),
      Expanded(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Db.fs
              .collection('announcements')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, s) {
            if (s.hasError) return Center(child: Text('${s.error}'));
            if (!s.hasData) return Center(child: CircularProgressIndicator());
            final docs = s.data!.docs;
            return ListView.builder(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: docs.length,
              itemBuilder: (_, i) => Dismissible(
                key: ValueKey(docs[i].id),
                direction: DismissDirection.endToStart,
                background: _del(context),
                onDismissed: (_) => docs[i].reference.delete(),
                child: SCard(
                  margin: EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    Expanded(child: Text('${docs[i].data()['text'] ?? ''}')),
                    Switch(
                      value: docs[i].data()['active'] == true,
                      onChanged: (v) => docs[i].reference.update({'active': v}),
                    ),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

class _Reminders extends StatefulWidget {
  const _Reminders();
  @override
  State<_Reminders> createState() => _RemindersState();
}

class _RemindersState extends State<_Reminders> {
  final _t = TextEditingController(), _s = TextEditingController();

  @override
  void dispose() {
    _t.dispose();
    _s.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_t.text.trim().isEmpty || _s.text.trim().isEmpty) {
      context.toast(tr('Enter both the text and the source'));
      return;
    }
    await Db.fs.collection('reminders').add({
      'text': _t.text.trim(),
      'source': _s.text.trim(),
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
    AppLog.audit('reminder.add', _t.text.trim());
    _t.clear();
    _s.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: EdgeInsets.all(16),
        child: Column(children: [
          TextField(
              controller: _t,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                  hintText: tr('Daily reminder (shown on Home)'))),
          SizedBox(height: 8),
          Row(children: [
            Expanded(
                child: TextField(
                    controller: _s,
                    decoration: InputDecoration(
                        hintText: tr('Source (e.g. Quran 2:286)')))),
            SizedBox(width: 10),
            IconButton.filled(onPressed: _add, icon: Icon(Icons.add)),
          ]),
        ]),
      ),
      Expanded(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Db.fs
              .collection('reminders')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, s) {
            if (s.hasError) return Center(child: Text('${s.error}'));
            if (!s.hasData) return Center(child: CircularProgressIndicator());
            final docs = s.data!.docs;
            return ListView.builder(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: docs.length,
              itemBuilder: (_, i) => Dismissible(
                key: ValueKey(docs[i].id),
                direction: DismissDirection.endToStart,
                background: _del(context),
                onDismissed: (_) => docs[i].reference.delete(),
                child: SCard(
                  margin: EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${docs[i].data()['text'] ?? ''}'),
                            Text('- ${docs[i].data()['source'] ?? ''}',
                                style: TextStyle(
                                    color: context.muted, fontSize: 12)),
                          ]),
                    ),
                    Switch(
                      value: docs[i].data()['active'] == true,
                      onChanged: (v) => docs[i].reference.update({'active': v}),
                    ),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

/// Duas for the customers: whatever is added here appears in the Duas page of the app (Firestore: duas).
class _DuasAdmin extends StatelessWidget {
  const _DuasAdmin();

  Future<void> _add(BuildContext context) async {
    final cat = TextEditingController(),
        tEn = TextEditingController(),
        tUr = TextEditingController(),
        tAr = TextEditingController();
    final ar = TextEditingController(),
        mEn = TextEditingController(),
        mUr = TextEditingController(),
        mAr = TextEditingController();
    Widget f(TextEditingController c, String label,
            {bool rtl = false, int lines = 1}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            controller: c,
            minLines: lines,
            maxLines: lines + 3,
            textDirection: rtl ? TextDirection.rtl : null,
            decoration: InputDecoration(labelText: label),
          ),
        );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cs.surface,
        title: Text(tr('Add dua')),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              f(cat, tr('Category')),
              f(tEn, tr('Title (English)')),
              f(tUr, tr('Title (Urdu)'), rtl: true),
              f(tAr, tr('Title (Arabic)'), rtl: true),
              f(ar, tr('Dua text (Arabic)'), rtl: true, lines: 2),
              f(mEn, tr('Meaning (English)'), lines: 2),
              f(mUr, tr('Meaning (Urdu)'), rtl: true, lines: 2),
              f(mAr, tr('Meaning (Arabic)'), rtl: true, lines: 2),
            ]),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('Save'))),
        ],
      ),
    );
    if (ok != true) return;
    final title = tEn.text.trim().isNotEmpty
        ? tEn.text.trim()
        : (tUr.text.trim().isNotEmpty ? tUr.text.trim() : tAr.text.trim());
    if (cat.text.trim().isEmpty || title.isEmpty || ar.text.trim().isEmpty) {
      if (context.mounted)
        context.toast(tr('Enter the category, a title and the Arabic text'));
      return;
    }
    await Db.fs.collection('duas').add({
      'cat': cat.text.trim(),
      'title_en': tEn.text.trim(),
      'title_ur': tUr.text.trim(),
      'title_ar': tAr.text.trim(),
      'ar': ar.text.trim(),
      'meaning_en': mEn.text.trim(),
      'meaning_ur': mUr.text.trim(),
      'meaning_ar': mAr.text.trim(),
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
    AppLog.audit('dua.add', title);
    if (context.mounted)
      context.toast(tr('Dua added. Customers will see it now.'));
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Row(children: [
          Expanded(
              child: Text(
                  tr('Add duas that every customer can read in the app.'),
                  style: TextStyle(color: context.muted, fontSize: 13))),
          const SizedBox(width: 10),
          FilledButton.icon(
              onPressed: () => _add(context),
              icon: const Icon(Icons.add),
              label: Text(tr('Add dua'))),
        ]),
      ),
      Expanded(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Db.fs
              .collection('duas')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, s) {
            if (s.hasError) return Center(child: Text('${s.error}'));
            if (!s.hasData)
              return const Center(child: CircularProgressIndicator());
            final docs = s.data!.docs;
            if (docs.isEmpty)
              return EmptyState(
                  icon: Icons.volunteer_activism_outlined,
                  text: tr('No duas added yet'));
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              itemCount: docs.length,
              itemBuilder: (_, i) {
                final d = docs[i].data();
                final title = [
                  'title_${langId.value}',
                  'title_en',
                  'title_ur',
                  'title_ar'
                ]
                    .map((k) => '${d[k] ?? ''}')
                    .firstWhere((x) => x.isNotEmpty, orElse: () => '');
                return Dismissible(
                  key: ValueKey(docs[i].id),
                  direction: DismissDirection.endToStart,
                  background: _del(context),
                  confirmDismiss: (_) async =>
                      await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(tr('Delete this dua?')),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: Text(tr('Cancel'))),
                            FilledButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: Text(tr('Delete'))),
                          ],
                        ),
                      ) ??
                      false,
                  onDismissed: (_) {
                    AppLog.audit('dua.delete', title);
                    docs[i].reference.delete();
                  },
                  child: SCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Row(children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: context.cs.primary)),
                              Text(tr('${d['cat'] ?? ''}'),
                                  style: TextStyle(
                                      color: context.muted, fontSize: 12)),
                              const SizedBox(height: 6),
                              Text('${d['ar'] ?? ''}',
                                  textDirection: TextDirection.rtl,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 18, height: 1.8)),
                            ]),
                      ),
                      Switch(
                          value: d['active'] != false,
                          onChanged: (v) =>
                              docs[i].reference.update({'active': v})),
                    ]),
                  ),
                );
              },
            );
          },
        ),
      ),
    ]);
  }
}

class _Settings extends StatefulWidget {
  const _Settings();
  @override
  State<_Settings> createState() => _SettingsState();
}

class _SettingsState extends State<_Settings> {
  final _notice = TextEditingController();
  bool _filled = false;

  @override
  void dispose() {
    _notice.dispose();
    super.dispose();
  }

  Future<void> _set(Map<String, dynamic> m) {
    AppLog.audit('settings.update', m.toString());
    return Db.fs
        .collection('settings')
        .doc('app')
        .set(m, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: Db.fs.collection('settings').doc('app').snapshots(),
      builder: (context, s) {
        final m = s.data?.data() ?? <String, dynamic>{};
        if (s.hasData && !_filled) {
          _notice.text = '${m['siteNotice'] ?? ''}';
          _filled = true;
        }
        return ListView(padding: EdgeInsets.all(16), children: [
          SCard(
            margin: EdgeInsets.only(bottom: 12),
            child: Row(children: [
              Expanded(child: Text(tr('New registrations allowed'))),
              Switch(
                  value: m['registrationEnabled'] != false,
                  onChanged: (v) => _set({'registrationEnabled': v})),
            ]),
          ),
          SCard(
            margin: EdgeInsets.only(bottom: 12),
            child: Row(children: [
              Expanded(child: Text(tr('Ramadan page enabled'))),
              Switch(
                  value: m['ramadanEnabled'] != false,
                  onChanged: (v) => _set({'ramadanEnabled': v})),
            ]),
          ),
          SCard(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                      tr('Site notice (a banner on every Home page, empty = off)'),
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  SizedBox(height: 8),
                  TextField(controller: _notice, maxLength: 200),
                  FilledButton(
                    onPressed: () async {
                      await _set({'siteNotice': _notice.text.trim()});
                      if (context.mounted) context.toast(tr('Saved'));
                    },
                    child: Text(tr('Save notice')),
                  ),
                ]),
          ),
        ]);
      },
    );
  }
}

class _Logs extends StatefulWidget {
  const _Logs();
  @override
  State<_Logs> createState() => _LogsState();
}

class _LogsState extends State<_Logs> {
  String _w = 'auditLogs';

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: EdgeInsets.all(12),
        child: SegmentedButton<String>(
          segments: [
            ButtonSegment<String>(
                value: 'auditLogs',
                label: Text(tr('Audit')),
                icon: Icon(Icons.fact_check_outlined)),
            ButtonSegment<String>(
                value: 'errorLogs',
                label: Text(tr('Errors')),
                icon: Icon(Icons.bug_report_outlined)),
          ],
          selected: {_w},
          onSelectionChanged: (v) => setState(() => _w = v.first),
        ),
      ),
      Expanded(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Db.fs
              .collection(_w)
              .orderBy('createdAt', descending: true)
              .limit(50)
              .snapshots(),
          builder: (context, s) {
            if (s.hasError) return Center(child: Text('${s.error}'));
            if (!s.hasData) return Center(child: CircularProgressIndicator());
            final docs = s.data!.docs;
            if (docs.isEmpty)
              return EmptyState(icon: Icons.inbox, text: tr('No logs'));
            return ListView.builder(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              itemCount: docs.length,
              itemBuilder: (_, i) {
                final m = docs[i].data();
                final ts = m['createdAt'];
                final dt = ts is Timestamp ? ts.toDate() : null;
                final audit = _w == 'auditLogs';
                return SCard(
                  margin: EdgeInsets.only(bottom: 8),
                  padding: EdgeInsets.all(12),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            audit
                                ? '${m['action'] ?? ''}'
                                : '${m['message'] ?? ''}',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: audit
                                    ? context.cs.primary
                                    : Colors.redAccent)),
                        if (audit && '${m['detail'] ?? ''}'.isNotEmpty)
                          Text('${m['detail']}'),
                        Text(
                            '${audit ? (m['email'] ?? '') : (m['uid'] ?? '')}${dt == null ? '' : '  |  ${dt.day}/${dt.month} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}'}',
                            style:
                                TextStyle(color: context.muted, fontSize: 11)),
                      ]),
                );
              },
            );
          },
        ),
      ),
    ]);
  }
}

class _Reports extends StatelessWidget {
  const _Reports();
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final t0 = DateTime(now.year, now.month, now.day);
    final days = [for (int i = 13; i >= 0; i--) t0.subtract(Duration(days: i))];
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: Db.fs
          .collection('users')
          .where('createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(days.first))
          .snapshots(),
      builder: (context, us) =>
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: Db.fs.collection('feedback').limit(300).snapshots(),
        builder: (context, fs) {
          if (us.hasError || fs.hasError)
            return Center(child: Text('${us.error ?? fs.error}'));
          if (!us.hasData || !fs.hasData)
            return Center(child: CircularProgressIndicator());
          final per = List<int>.filled(14, 0);
          for (final d in us.data!.docs) {
            final ts = d.data()['createdAt'];
            if (ts is Timestamp) {
              final dt = ts.toDate();
              final k = DateTime(dt.year, dt.month, dt.day)
                  .difference(days.first)
                  .inDays;
              if (k >= 0 && k < 14) per[k]++;
            }
          }
          final mx = per.fold<int>(1, (a, b) => b > a ? b : a);
          final st = <String, int>{'new': 0, 'reviewed': 0, 'resolved': 0};
          for (final d in fs.data!.docs) {
            final s = '${d.data()['status'] ?? 'new'}';
            st[s] = (st[s] ?? 0) + 1;
          }
          return ListView(padding: EdgeInsets.all(16), children: [
            SCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '${tr('New signups (14 days)')}: ${per.fold<int>(0, (a, b) => a + b)}',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                    SizedBox(height: 12),
                    SizedBox(
                      height: 136,
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (int i = 0; i < 14; i++)
                              Expanded(
                                child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Text('${per[i]}',
                                          style: TextStyle(
                                              fontSize: 9,
                                              color: context.muted)),
                                      Container(
                                        height: 80 * per[i] / mx + 3,
                                        margin:
                                            EdgeInsets.symmetric(horizontal: 2),
                                        decoration: BoxDecoration(
                                            color: context.cs.primary
                                                .withOpacity(
                                                    per[i] > 0 ? 1 : .25),
                                            borderRadius:
                                                BorderRadius.circular(4)),
                                      ),
                                      Text('${days[i].day}',
                                          style: TextStyle(
                                              fontSize: 9,
                                              color: context.muted)),
                                    ]),
                              ),
                          ]),
                    ),
                  ]),
            ),
            SizedBox(height: 12),
            SCard(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('Feedback by status'),
                        style: TextStyle(fontWeight: FontWeight.w800)),
                    SizedBox(height: 8),
                    for (final e in st.entries)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 3),
                        child: Row(children: [
                          Expanded(child: Text(tr(e.key))),
                          Text('${e.value}',
                              style: TextStyle(fontWeight: FontWeight.w800))
                        ]),
                      ),
                  ]),
            ),
          ]);
        },
      ),
    );
  }
}
