import 'i18n.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// alquran.cloud (free API): translations and page / hizb / ruku ranges
class QuranApi {
  static const base = 'https://api.alquran.cloud/v1';
  static const editions = <String, String>{
    'off': 'Translation off',
    'en.sahih': 'English (Saheeh International)',
    'ur.jalandhry': 'اردو (فتح محمد جالندھری)',
  };
  static final Map<String, List<String>> _tr = {};
  static final Map<String, List<List<int>>> _rng = {};
  static final Map<int, List<String>> _taj = {};

  static Future<dynamic> _get(String path) async {
    final r = await http
        .get(Uri.parse('$base/$path'))
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200)
      throw Exception(
          '${tr('Could not load')} (${r.statusCode}). ${tr('Please check your internet connection.')}');
    return jsonDecode(utf8.decode(r.bodyBytes))['data'];
  }

  static Future<List<String>> translation(int surah, String edition) async {
    final k = '$surah|$edition';
    if (_tr.containsKey(k)) return _tr[k]!;
    final d = await _get('surah/$surah/$edition');
    return _tr[k] = (d['ayahs'] as List).map((a) => '${a['text']}').toList();
  }

  static Future<List<String>> tajweed(int surah) async {
    if (_taj.containsKey(surah)) return _taj[surah]!;
    final d = await _get('surah/$surah/quran-tajweed');
    return _taj[surah] =
        (d['ayahs'] as List).map((a) => '${a['text']}').toList();
  }

  /// type: page (604), hizbQuarter (240), ruku (556), manzil (7) -> [[surah, ayah], ...]
  static Future<List<List<int>>> range(String type, int n) async {
    final k = '$type|$n';
    if (_rng.containsKey(k)) return _rng[k]!;
    final d = await _get('$type/$n');
    return _rng[k] = (d['ayahs'] as List)
        .map<List<int>>((a) => [
              (a['surah']['number'] as num).toInt(),
              (a['numberInSurah'] as num).toInt()
            ])
        .toList();
  }
}
