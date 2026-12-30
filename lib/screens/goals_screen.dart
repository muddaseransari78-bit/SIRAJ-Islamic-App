import '../core/i18n.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/db.dart';
import '../core/ui.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});
  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    _c.clear();
    await Db.col('goals').add(
        {'title': t, 'done': false, 'createdAt': FieldValue.serverTimestamp()});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Goals'))),
      body: AppBg(
        child: Column(children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: Db.col('goals')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, s) {
                if (s.hasError) return Center(child: Text('${s.error}'));
                if (!s.hasData)
                  return Center(child: CircularProgressIndicator());
                final docs = s.data!.docs;
                final done = docs.where((d) => d.data()['done'] == true).length;
                if (docs.isEmpty) {
                  return EmptyState(
                      icon: Icons.flag_outlined,
                      text: tr('Add your first goal'));
                }
                return ListView(padding: EdgeInsets.all(16), children: [
                  PageHero(
                      icon: Icons.flag_outlined,
                      title: tr('Goals'),
                      sub:
                          '$done ${tr('of')} ${docs.length} ${tr('completed')}'),
                  Reveal(
                    from: RevealFrom.zoom,
                    child: Glass(
                      radius: 26,
                      padding: EdgeInsets.symmetric(vertical: 22),
                      child: Center(
                        child: PulsePop(
                          trigger: done,
                          color: context.cs.primary,
                          ringSize: 190,
                          child: SizedBox(
                            width: 130,
                            height: 130,
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                  begin: 0,
                                  end: docs.isEmpty ? 0 : done / docs.length),
                              duration: Duration(milliseconds: 900),
                              curve: Curves.easeInOutCubic,
                              builder: (_, v, __) =>
                                  Stack(alignment: Alignment.center, children: [
                                SizedBox(
                                  width: 130,
                                  height: 130,
                                  child: CircularProgressIndicator(
                                      value: v,
                                      strokeWidth: 11,
                                      backgroundColor:
                                          context.cs.outline.withOpacity(.5)),
                                ),
                                Text('${(v * 100).round()}%',
                                    style: TextStyle(
                                        fontFamily: 'serif',
                                        fontSize: 32,
                                        color: context.bright)),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 12),
                  for (int i = 0; i < docs.length; i++)
                    FadeSlide(
                      index: i + 1,
                      child: Dismissible(
                        key: ValueKey(docs[i].id),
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
                        onDismissed: (_) => docs[i].reference.delete(),
                        child: SCard(
                          margin: EdgeInsets.only(bottom: 10),
                          padding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: CheckboxListTile(
                            contentPadding: EdgeInsets.symmetric(horizontal: 8),
                            controlAffinity: ListTileControlAffinity.leading,
                            value: docs[i].data()['done'] == true,
                            onChanged: (v) =>
                                docs[i].reference.update({'done': v ?? false}),
                            title: Text(
                              '${docs[i].data()['title'] ?? ''}',
                              style: TextStyle(
                                decoration: docs[i].data()['done'] == true
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: docs[i].data()['done'] == true
                                    ? context.muted
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ]);
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _c,
                    onSubmitted: (_) => _add(),
                    decoration: InputDecoration(
                        hintText: tr('e.g. Read 1 page of Quran every day')),
                  ),
                ),
                SizedBox(width: 10),
                IconButton.filled(onPressed: _add, icon: Icon(Icons.add)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
