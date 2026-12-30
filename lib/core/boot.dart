import 'package:firebase_core/firebase_core.dart';
import '../firebase_options.dart';
import 'i18n.dart';
import 'quran.dart';

/// Heavy start-up work (Firebase, Quran text, translations).
/// It runs in the background WHILE the splash animation plays, so the app window
/// opens at once instead of waiting on a black screen.
class Boot {
  static Future<Object?>? _f;

  /// Returns null when everything is ready, or the error.
  static Future<Object?> run() => _f ??= _go();

  static Future<Object?> _go() async {
    try {
      await Future.wait<void>([
        Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
        Quran.load(),
        loadTranslations(),
      ]);
      return null;
    } catch (e) {
      return e;
    }
  }
}
