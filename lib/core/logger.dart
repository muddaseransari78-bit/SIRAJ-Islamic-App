import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Error log (from users) and audit log (admin actions) - Firestore me
class AppLog {
  static DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);

  static String _cut(String s, int n) => s.length > n ? s.substring(0, n) : s;

  static void error(Object e, StackTrace? st) {
    try {
      final u = FirebaseAuth.instance.currentUser;
      if (u == null) return;
      final now = DateTime.now();
      if (now.difference(_last).inSeconds < 10) return; // spam se bachao
      _last = now;
      FirebaseFirestore.instance.collection('errorLogs').add({
        'uid': u.uid,
        'message': _cut(e.toString(), 300),
        'stack': _cut(st?.toString() ?? '', 800),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  static void audit(String action, [String detail = '']) {
    try {
      final u = FirebaseAuth.instance.currentUser;
      if (u == null) return;
      FirebaseFirestore.instance.collection('auditLogs').add({
        'uid': u.uid,
        'email': u.email ?? '',
        'action': action,
        'detail': _cut(detail, 300),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}
