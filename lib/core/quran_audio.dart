import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'db.dart';
import 'quran.dart';

/// One audio player for the whole app. Because it lives outside the Surah page,
/// the recitation keeps playing when you press Back, and the mini player
/// (bottom of the main screen) shows what is playing.
class QuranAudio {
  QuranAudio._();

  static const reciters = <String, String>{
    'Alafasy_128kbps': 'Mishary Alafasy',
    'Abdul_Basit_Murattal_192kbps': 'Abdul Basit (Murattal)',
    'Husary_128kbps': 'Mahmoud Khalil Al-Husary',
    'Minshawy_Murattal_128kbps': 'Al-Minshawi (Murattal)',
  };

  static final AudioPlayer _ap = AudioPlayer();
  static bool _wired = false;

  static int? surah;
  static int? ayah;
  static bool paused = false;
  static String reciter = 'Alafasy_128kbps';

  /// Bumped on every change; pages and the mini player listen to it.
  static final ValueNotifier<int> tick = ValueNotifier<int>(0);
  static void _changed() => tick.value++;

  static bool get active => surah != null && ayah != null;
  static bool isPlaying(int s) => active && surah == s;

  static void _wire() {
    if (_wired) return;
    _wired = true;
    _ap.onPlayerComplete.listen((_) => _next());
  }

  static String _url(int s, int a) =>
      'https://everyayah.com/data/$reciter/${s.toString().padLeft(3, '0')}${a.toString().padLeft(3, '0')}.mp3';

  /// true = started, false = could not play (no internet ...)
  static Future<bool> play(int s, int a) async {
    _wire();
    surah = s;
    ayah = a;
    paused = false;
    _changed();
    try {
      await _ap.stop();
      await _ap.play(UrlSource(_url(s, a)));
      return true;
    } catch (_) {
      surah = null;
      ayah = null;
      _changed();
      return false;
    }
  }

  static Future<void> toggle() async {
    if (!active) return;
    if (paused) {
      await _ap.resume();
      paused = false;
    } else {
      await _ap.pause();
      paused = true;
    }
    _changed();
  }

  static Future<void> stop() async {
    await _ap.stop();
    surah = null;
    ayah = null;
    paused = false;
    _changed();
  }

  static Future<void> setReciter(String r) async {
    reciter = r;
    _changed();
    if (active) await play(surah!, ayah!);
  }

  static void _countRead(int s, int a) {
    if (Db.isGuest) return;
    try {
      Db.col('readProgress').doc('$s').get().then((d) {
        final cur = (d.data()?['ayah'] as num?)?.toInt() ?? 0;
        if (a > cur) {
          Db.col('readProgress').doc('$s').set(
              {'surah': s, 'ayah': a, 'total': Quran.count(s)},
              SetOptions(merge: true));
        }
      }).catchError((_) {});
      Db.col('activity').doc(Db.today()).set(
          {'reads': FieldValue.increment(1), 'date': Db.today()},
          SetOptions(merge: true));
    } catch (_) {}
  }

  static void _next() {
    final s = surah, a = ayah;
    if (s == null || a == null) return;
    _countRead(s, a);
    final total = Quran.count(s);
    if (a < total) {
      play(s, a + 1);
    } else {
      stop();
    }
  }
}
