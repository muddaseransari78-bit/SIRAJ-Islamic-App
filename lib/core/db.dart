import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'prefs.dart';

class Db {
  /// Message shown on the login page (for example "your account was disabled").
  static String? notice;

  static FirebaseFirestore get fs => FirebaseFirestore.instance;
  static User? get me => FirebaseAuth.instance.currentUser;

  /// True while nobody is signed in. SIRAJ works for guests too: Quran, prayer times,
  /// Qibla, Tasbeeh, calendar and duas need no account. Saving data needs one.
  static bool get isGuest => me == null;

  static String get uid => me?.uid ?? '_guest';
  static DocumentReference<Map<String, dynamic>> get user =>
      fs.collection('users').doc(uid);
  static CollectionReference<Map<String, dynamic>> col(String name) =>
      user.collection(name);

  static String key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static String today() => key(DateTime.now());

  static const _guestKey = 'guest_settings';

  /// users/{uid} document with default settings. For a guest: the settings saved on the phone.
  static Future<Map<String, dynamic>> ensureUser() async {
    if (isGuest) {
      final g = Prefs.getMap(_guestKey);
      return <String, dynamic>{
        'city': 'Lahore',
        'country': 'Pakistan',
        'method': 1,
        ...g
      };
    }
    final ref = user;
    final snap = await ref.get();
    if (snap.exists && snap.data() != null) return snap.data()!;
    final data = <String, dynamic>{
      'name': me?.displayName ?? '',
      'email': me?.email ?? '',
      'city': 'Lahore',
      'country': 'Pakistan',
      'method': 1,
      'theme': 'night',
      'createdAt': FieldValue.serverTimestamp(),
    };
    await ref.set(data, SetOptions(merge: true));
    return data;
  }

  /// Saves settings to the account, or on the phone for a guest.
  static Future<void> saveSettings(Map<String, dynamic> m) async {
    if (isGuest) {
      final g = Prefs.getMap(_guestKey)..addAll(m);
      await Prefs.setMap(_guestKey, g);
      return;
    }
    await user.set(m, SetOptions(merge: true));
  }

  /// Streams for screens that are shown to guests too: an empty stream instead of a permission error.
  static Stream<DocumentSnapshot<Map<String, dynamic>>> userStream() => isGuest
      ? const Stream<DocumentSnapshot<Map<String, dynamic>>>.empty()
      : user.snapshots();
}
