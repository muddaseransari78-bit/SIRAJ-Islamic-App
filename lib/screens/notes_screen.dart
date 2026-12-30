import '../core/i18n.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/db.dart';
import '../core/ui.dart';

class NotesScreen extends StatelessWidget {
  const NotesScreen({super.key});

  Future<void> _edit(
      BuildContext context, DocumentSnapshot<Map<String, dynamic>>? doc) async {
    final c =
        TextEditingController(text: (doc?.data()?['text'] ?? '') as String);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cs.surface,
        title: Text(doc == null ? 'New note' : 'Edit note'),
        content: TextField(
            controller: c,
            autofocus: true,
            minLines: 4,
            maxLines: 8,
            decoration: InputDecoration(hintText: tr('Write your note...'))),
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
    if (ok != true || c.text.trim().isEmpty) return;
    if (doc == null) {
      await Db.col('notes').add({
        'text': c.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      await doc.reference.update(
          {'text': c.text.trim(), 'updatedAt': FieldValue.serverTimestamp()});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Notes'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, null),
        icon: Icon(Icons.add),
        label: Text(tr('Add note')),
      ),
      body: AppBg(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Db.col('notes')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, s) {
            if (s.hasError) return Center(child: Text('${s.error}'));
            if (!s.hasData) return Center(child: CircularProgressIndicator());
            final docs = s.data!.docs;
            if (docs.isEmpty) {
              return EmptyState(
                  icon: Icons.edit_note, text: tr('No notes yet'));
            }
            return ListView.builder(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 90),
              itemCount: docs.length + 1,
              itemBuilder: (_, k) {
                if (k == 0)
                  return PageHero(
                      icon: Icons.edit_note_rounded,
                      title: tr('Notes'),
                      sub: '${docs.length}');
                final i = k - 1;
                final d = docs[i];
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
                      onTap: () => _edit(context, d),
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text('${d.data()['text'] ?? ''}',
                              style: TextStyle(fontSize: 15))),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
