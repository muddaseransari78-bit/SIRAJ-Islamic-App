import 'i18n.dart';
import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'db.dart';

class PrayerData {
  final Map<String, String>
      times; // Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha -> "HH:mm"
  final String hijri;
  final double lat, lng;
  final String city, country;
  const PrayerData(
      this.times, this.hijri, this.lat, this.lng, this.city, this.country);
}

class PrayerService {
  static PrayerData? _cache;
  static String _key = '';
  static Future<PrayerData>? _inflight;
  static String _inKey = '';

  static const methods = <int, String>{
    1: 'Karachi (Univ. of Islamic Sciences)',
    2: 'ISNA (North America)',
    3: 'Muslim World League',
    4: 'Umm al-Qura (Makkah)',
    5: 'Egyptian General Authority',
  };
  static const schools = <int, String>{
    1: 'Hanafi (Asr later)',
    0: "Shafi'i / Maliki / Hanbali"
  };

  static void clearCache() {
    _cache = null;
    _inflight = null;
  }

  /// GPS se location le kar user doc me save karta hai. null = kamyab, warna error message
  static Future<String?> detectLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled())
        return 'Location (GPS) is turned off on your phone. Please turn it on.';
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied)
        p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied ||
          p == LocationPermission.deniedForever) {
        return 'Location permission was not granted. Please allow it in the phone settings.';
      }
      final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low,
              timeLimit: Duration(seconds: 20)));
      await Db.saveSettings(
          {'useGps': true, 'lat': pos.latitude, 'lng': pos.longitude});
      clearCache();
      return null;
    } catch (e) {
      return '${tr('Could not get your location')}: $e';
    }
  }

  /// User ki saved settings (city ya GPS, method, Asr school) se timings laata hai
  static Future<PrayerData> load({bool force = false}) async {
    final s = await Db.ensureUser();
    final city = ((s['city'] ?? 'Lahore') as String).trim();
    final country = ((s['country'] ?? 'Pakistan') as String).trim();
    final method = (s['method'] is int) ? s['method'] as int : 1;
    final school = (s['school'] is int) ? s['school'] as int : 1;
    final gps = s['useGps'] == true && s['lat'] is num && s['lng'] is num;
    final lat = gps ? (s['lat'] as num).toDouble() : 0.0;
    final lng = gps ? (s['lng'] as num).toDouble() : 0.0;
    final key =
        '$city|$country|$method|$school|${gps ? '$lat,$lng' : ''}|${Db.today()}';
    if (!force && _cache != null && _key == key) return _cache!;
    if (!force && _inflight != null && _inKey == key) return _inflight!;
    final f = _fetch(city, country, method, school, gps, lat, lng);
    _inflight = f;
    _inKey = key;
    try {
      final d = await f;
      _cache = d;
      _key = key;
      return d;
    } finally {
      if (_inKey == key) _inflight = null;
    }
  }

  static Future<PrayerData> _fetch(String city, String country, int method,
      int school, bool gps, double lat, double lng) async {
    final Uri uri;
    if (gps) {
      final d = DateTime.now();
      final ds =
          '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
      uri = Uri.https('api.aladhan.com', '/v1/timings/$ds', {
        'latitude': '$lat',
        'longitude': '$lng',
        'method': '$method',
        'school': '$school',
      });
    } else {
      uri = Uri.https('api.aladhan.com', '/v1/timingsByCity', {
        'city': city,
        'country': country,
        'method': '$method',
        'school': '$school'
      });
    }
    final r = await http.get(uri).timeout(const Duration(seconds: 15));
    if (r.statusCode != 200) {
      throw Exception(
          '${tr('City or country not found')} ($city, $country). ${tr('Please check the spelling.')}');
    }
    final data = jsonDecode(r.body)['data'];
    final t = Map<String, dynamic>.from(data['timings'] as Map);
    final times = <String, String>{
      for (final k in ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'])
        k: (t[k] as String).substring(0, 5),
    };
    final h = data['date']['hijri'];
    final hijri = '${h['day']} ${h['month']['en']} ${h['year']} AH';
    final m = data['meta'];
    return PrayerData(
        times,
        hijri,
        (m['latitude'] as num).toDouble(),
        (m['longitude'] as num).toDouble(),
        gps ? 'My location' : city,
        gps ? '' : country);
  }
}
