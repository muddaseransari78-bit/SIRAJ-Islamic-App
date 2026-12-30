import 'package:flutter/services.dart' show rootBundle;
import 'i18n.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'db.dart';
import 'prayer_service.dart';

/// Notification at every prayer time (works without internet, also when the app is closed).
/// Works for guests too: the switches are kept on the phone when nobody is signed in.
class Notifier {
  static final FlutterLocalNotificationsPlugin _p =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static bool? _hasAdhan;

  static const _names = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

  /// True when assets/audio/adhan.mp3 is inside the app (the file must also be copied to
  /// android/app/src/main/res/raw by patch_android). Without it the normal phone sound is used.
  static Future<bool> _adhanBundled() async {
    if (_hasAdhan != null) return _hasAdhan!;
    try {
      await rootBundle.load('assets/audio/adhan.mp3');
      _hasAdhan = true;
    } catch (_) {
      _hasAdhan = false;
    }
    return _hasAdhan!;
  }

  static Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _p.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher')));
    final a = _p.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    // new channel ids: Android never changes the sound of a channel that already exists
    await a?.createNotificationChannel(const AndroidNotificationChannel(
      'prayer_times_v2',
      'Prayer times',
      description: 'Prayer time reminders',
      importance: Importance.max,
    ));
    if (await _adhanBundled()) {
      await a?.createNotificationChannel(const AndroidNotificationChannel(
        'prayer_azan_v2',
        'Prayer times (Azan)',
        description: 'Prayer time with azan',
        importance: Importance.max,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('adhan'),
      ));
    }
    _ready = true;
  }

  static Future<bool> _permission() async {
    final a = _p.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final ok = await a?.requestNotificationsPermission();
    try {
      // Android 12+: needed so the notification comes exactly at the prayer time
      await a?.requestExactAlarmsPermission();
    } catch (_) {}
    return ok ?? true;
  }

  static Future<NotificationDetails> _details(bool azan) async {
    final withAzan = azan && await _adhanBundled();
    return NotificationDetails(
      android: withAzan
          ? const AndroidNotificationDetails(
              'prayer_azan_v2',
              'Prayer times (Azan)',
              channelDescription: 'Prayer time with azan',
              importance: Importance.max,
              priority: Priority.high,
              sound: RawResourceAndroidNotificationSound('adhan'),
              playSound: true,
              category: AndroidNotificationCategory.alarm,
              audioAttributesUsage: AudioAttributesUsage.alarm,
              visibility: NotificationVisibility.public,
            )
          : const AndroidNotificationDetails(
              'prayer_times_v2',
              'Prayer times',
              channelDescription: 'Prayer time reminders',
              importance: Importance.max,
              priority: Priority.high,
              playSound: true,
              visibility: NotificationVisibility.public,
            ),
    );
  }

  /// true = switched on, false = permission was not granted
  static Future<bool> setEnabled(bool on) async {
    await _init();
    if (on && !await _permission()) {
      await Db.saveSettings({'notify': false});
      return false;
    }
    await Db.saveSettings({'notify': on});
    await syncFromSettings();
    return true;
  }

  static Future<void> setAzan(bool on) async {
    await Db.saveSettings({'azan': on});
    await syncFromSettings();
  }

  /// Shows a notification right now, so you can check the sound.
  static Future<bool> testNow() async {
    try {
      await _init();
      if (!await _permission()) return false;
      final s = await Db.ensureUser();
      await _p.show(
          99,
          'SIRAJ',
          tr('This is a test of the prayer notification.'),
          await _details(s['azan'] == true));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _schedule(int id, String title, String body, DateTime dt,
      NotificationDetails d) async {
    final when = tz.TZDateTime.from(dt, tz.UTC);
    try {
      await _p.zonedSchedule(id, title, body, when, d,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime);
    } catch (_) {
      // exact alarms not allowed on this phone: a few minutes of delay is possible, but it still comes
      await _p.zonedSchedule(id, title, body, when, d,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime);
    }
  }

  static Future<void> syncFromSettings() async {
    try {
      await _init();
      final s = await Db.ensureUser();
      await _p.cancelAll();
      if (s['notify'] != true) return;
      final d = await PrayerService.load();
      final now = DateTime.now();
      final details = await _details(s['azan'] == true);
      for (int day = 0; day < 5; day++) {
        for (int i = 0; i < _names.length; i++) {
          final hm = d.times[_names[i]]!.split(':');
          final dt = DateTime(now.year, now.month, now.day + day,
              int.parse(hm[0]), int.parse(hm[1]));
          if (!dt.isAfter(now)) continue;
          await _schedule(
            day * 10 + i,
            '${tr(_names[i])} ${tr('time')}',
            '${tr('It is time for prayer')}  |  ${d.times[_names[i]]}',
            dt,
            details,
          );
        }
      }
    } catch (_) {}
  }
}
