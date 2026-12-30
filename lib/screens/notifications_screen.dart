import '../core/i18n.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' hide Icon, Icons;
import '../core/db.dart';
import '../core/ui.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    if (!Db.isGuest)
      Db.user.set(
          {'seenAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Notifications'))),
      body: AppBg(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: Db.fs
              .collection('announcements')
              .orderBy('createdAt', descending: true)
              .limit(50)
              .snapshots(),
          builder: (context, s) {
            if (s.hasError) return Center(child: Text('${s.error}'));
            if (!s.hasData) return Center(child: CircularProgressIndicator());
            final docs =
                s.data!.docs.where((d) => d.data()['active'] == true).toList();
            if (docs.isEmpty)
              return EmptyState(
                  icon: Icons.notifications_none, text: tr('No notifications'));
            return ListView.builder(
              padding: EdgeInsets.all(16),
              itemCount: docs.length,
              itemBuilder: (_, i) {
                final ts = docs[i].data()['createdAt'];
                final dt = ts is Timestamp ? ts.toDate() : null;
                return FadeSlide(
                  index: i,
                  child: SCard(
                    margin: EdgeInsets.only(bottom: 10),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.campaign, color: context.cs.primary),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${docs[i].data()['text'] ?? ''}'),
                                  if (dt != null)
                                    Text('${dt.day}/${dt.month}/${dt.year}',
                                        style: TextStyle(
                                            color: context.muted,
                                            fontSize: 11)),
                                ]),
                          ),
                        ]),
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
